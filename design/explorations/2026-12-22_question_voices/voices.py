"""BK-119: generates and checks the clips of voices.json (draft TTS, D18).

Arabic Laomedeia, English Puck, same voice model and trimming as
../2026-12-21_bk056_words/. One difference: no prefix. On 2026-12-22 the voice
read "Say excitedly in Egyptian Arabic" aloud (L23), so Egyptian Arabic is asked
for with languageCode ar-EG in the voice settings. The text is spoken exactly as
written in voices.json.

Each clip is transcribed, without telling the models the expected text, by two
transcription models (words) and by a third one in phonetic Latin letters (keeps
the feminine endings). gemini-3.5-flash of check.py was overloaded, and
gemini-3-flash-preview did not report the spoken prefix.
Needs GEMINI_API_KEY in the environment (never in a file). Clips and report.json
go to the output folder, not to content/.

Usage: python voices.py <output folder> [--jobs N] [--redo] [file ...]
  --redo  makes a new attempt for the named clips, at most 3 attempts per clip
"""
import argparse, base64, concurrent.futures, difflib, json, os, re, subprocess
import threading, time, unicodedata, urllib.error, urllib.request

KEY = os.environ["GEMINI_API_KEY"]
HERE = os.path.dirname(os.path.abspath(__file__))
TTS = "gemini-3.8-flash-tts"
# Limits per day on this key: 100 requests for the voice models and for gemini-3.5-transcribe.
WORD_MODELS = (("gemini-3.5-transcribe", "gemini-3.5-flash-lite"), ("gemini-transcribe-1",))
LATIN_MODELS = ("gemini-4-helium", "gemini-3.5-flash-lite")  # the second when the first is overloaded
MAX_ATTEMPTS = 3
TRIM = ("silenceremove=start_periods=1:start_threshold=-45dB:"
        "stop_periods=-1:stop_threshold=-45dB:stop_duration=0.3")
LOCK = threading.Lock()


def call(model, body, waits=(5, 15, 30, 45, 0)):
    req = urllib.request.Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
    error = None
    for wait in waits:
        try:
            with urllib.request.urlopen(req, timeout=45) as r:
                return json.load(r)["candidates"][0]["content"]["parts"][0]
        except urllib.error.HTTPError as e:
            text = e.read().decode(errors="replace")
            error = f"{model} HTTP {e.code}: {' '.join(re.findall(r'metric: .*?model: [a-z0-9.-]+', text)) or text[:200]}"
            if "per_day" in text:  # waiting does not help
                break
            if e.code not in (429, 500, 502, 503, 504):
                break
        except (OSError, KeyError, IndexError) as e:
            error = f"{type(e).__name__}: {e}"
        time.sleep(wait)
    raise RuntimeError(error)


def spoken(clip):
    text = clip["text"]
    if clip["locale"] == "en":  # capital and full stop only: same words, calmer ending
        text = text[0].upper() + text[1:]
        text = text if text[-1] in ".!?\"" else text + "."
    return text


def speak(clip, path, model):
    arabic = clip["locale"] == "ar"
    config = {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": "Laomedeia" if arabic else "Puck"}}}
    if arabic:
        config["languageCode"] = "ar-EG"
    part = call(model, {"contents": [{"parts": [{"text": spoken(clip)}]}], "generationConfig": {
        "responseModalities": ["AUDIO"], "speechConfig": config}})["inlineData"]
    fmt = [] if part["mimeType"] == "audio/wav" else ["-f", "s16le", "-ar", "24000", "-ac", "1"]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *fmt, "-i", "-", "-af", TRIM,
                    "-b:a", "96k", path], input=base64.b64decode(part["data"]), check=True)


def listen(path, how, models):
    with open(path, "rb") as f:
        audio = base64.b64encode(f.read()).decode()
    body = {"contents": [{"parts": [
        {"inlineData": {"mimeType": "audio/mp3", "data": audio}}, {"text": how}]}],
        "generationConfig": {"temperature": 0}}
    for model in models:
        try:
            return call(model, body, (2, 6, 0))["text"].strip()
        except RuntimeError as e:
            error = e
    raise error


WORDS = ("Transcribe every single word that is spoken, including quiet words at the start or the end. "
         "Write Arabic speech in Arabic script in the dialect as spoken, English speech in English. "
         "Output only the transcription.")
LATIN = ("Transcribe exactly what is spoken, as a phonetic Latin transliteration (keep every vowel and word "
         "ending as heard, e.g. 'ʿalayki' vs 'ʿalayk'). Output only the transliteration.")


def plain(text):
    text = "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c))
    for a, b in (("ى", "ي"), ("ة", "ه"), ("ـ", ""), ("ئ", "ي")):
        text = text.replace(a, b)
    return " ".join(re.sub(r"[^\w\s]", " ", text.lower()).split())


def work(clip, args, report):
    file = clip["file"]
    path = os.path.join(args.out, file)
    entry = report.get(file, {"text": clip["text"], "attempts": []})
    if entry["attempts"] and not args.redo:
        return
    if len(entry["attempts"]) >= MAX_ATTEMPTS:
        print("LIMIT", file)
        return
    try:
        take = f"{path[:-4]}.take{len(entry['attempts']) + 1}.mp3"
        voice = TTS
        if not os.path.exists(take):  # a take left without a check is checked now
            speak(clip, take, args.tts)
            voice = args.tts
        words = [listen(take, WORDS, models) for models in WORD_MODELS]
        latin = listen(take, LATIN, LATIN_MODELS)
    except (RuntimeError, subprocess.CalledProcessError) as e:
        print("ERROR", file, e)  # no clip was judged: not counted as an attempt
        return
    seconds = float(subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", take],
        capture_output=True, text=True, check=True).stdout)
    ratio = max(difflib.SequenceMatcher(None, plain(clip["text"]), plain(w)).ratio() for w in words)
    foreign = clip["locale"] == "ar" and any(len(re.findall("[A-Za-z]{2,}", w)) > 1 for w in words)
    result = "FOREIGN" if foreign else "same" if ratio == 1 else "DIFF"
    entry["attempts"].append({"take": os.path.basename(take), "voice": voice, "seconds": round(seconds, 2), "words": words,
                              "latin": latin, "match": round(ratio, 2), "result": result})
    with LOCK:
        report[file] = entry
        with open(os.path.join(args.out, "report.json"), "w", encoding="utf-8") as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
        print(f"{result} {ratio:.2f} {seconds:4.1f}s {file}\n     text  {clip['text']}\n"
              f"     heard {' | '.join(words)}\n     latin {latin}", flush=True)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("files", nargs="*")
    p.add_argument("--plan", default=os.path.join(HERE, "voices.json"), help="the list of clips")
    p.add_argument("--jobs", type=int, default=6)
    p.add_argument("--tts", default=TTS, help="another voice model, e.g. when the daily limit is reached")
    p.add_argument("--redo", action="store_true")
    args = p.parse_args()
    if args.redo and not args.files:
        p.error("--redo needs the names of the clips")
    os.makedirs(args.out, exist_ok=True)
    with open(args.plan, encoding="utf-8") as f:
        clips = json.load(f)["clips"]
    unknown = set(args.files) - {c["file"] for c in clips}
    if unknown:
        p.error(f"not in voices.json: {sorted(unknown)}")
    path = os.path.join(args.out, "report.json")
    report = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    todo = [c for c in clips if not args.files or c["file"] in args.files]
    with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(lambda c: work(c, args, report), todo))


if __name__ == "__main__":
    main()
