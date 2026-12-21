"""BK-056 voices (draft TTS, D18): the spoken word of every CS-OBJECTS-01
picture and the instruction of ENG.SOUND_PICTURE, from words.json (Egyptian
Arabic text written with Codex CLI, D73/L42). Same voices and settings as the
instruction clips of 2026-12-14: Arabic Laomedeia with the Egyptian prefix,
English Puck without a prefix (L23). Writes raw takes into takes/ here.
Needs GEMINI_API_KEY in the environment (never in a file).
Usage: python generate.py [name ...]
"""
import base64, json, os, subprocess, sys, time, urllib.request

KEY = os.environ["GEMINI_API_KEY"]
MODEL = "gemini-3.8-flash-tts"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "takes")
AR_WORD = "Say clearly and warmly, in Egyptian Arabic, just this word: "
AR = "Say excitedly in Egyptian Arabic: "
data = json.load(open(os.path.join(HERE, "words.json"), encoding="utf-8"))
CLIPS = {}
for item, w in data["words"].items():
    CLIPS[f"ar_{item}"] = (AR_WORD + w["ar"], "Laomedeia")
    CLIPS[f"en_{item}"] = (w["en"].capitalize() + ".", "Puck")
ins = data["instruction"]
CLIPS["ar_instr_sound_picture"] = (AR + ins["boy"], "Laomedeia")
CLIPS["ar_instr_sound_picture_girl"] = (AR + ins["girl"], "Laomedeia")
CLIPS["en_instr_sound_picture"] = (ins["en"], "Puck")

os.makedirs(OUT, exist_ok=True)
only = sys.argv[1:]
for name, (text, voice) in CLIPS.items():
    if only and name not in only:
        continue
    path = os.path.join(OUT, f"{name}.mp3")
    if os.path.exists(path):
        continue
    body = {"contents": [{"parts": [{"text": text}]}],
            "generationConfig": {"responseModalities": ["AUDIO"],
                "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}
    req = urllib.request.Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
    for attempt in range(4):
        try:
            d = json.load(urllib.request.urlopen(req, timeout=120)); break
        except Exception as e:
            print("retry", name, e); time.sleep(20 * (attempt + 1))
    else:
        continue
    part = d["candidates"][0]["content"]["parts"][0]["inlineData"]
    pcm = base64.b64decode(part["data"])
    fmt = [] if part["mimeType"] == "audio/wav" else ["-f", "s16le", "-ar", "24000", "-ac", "1"]
    # Trim leading/trailing silence so the word starts at once.
    trim = "silenceremove=start_periods=1:start_threshold=-45dB:stop_periods=-1:stop_threshold=-45dB:stop_duration=0.3"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *fmt, "-i", "-", "-af", trim, "-b:a", "96k", path],
                   input=pcm, check=True)
    print("ok", name); time.sleep(4)
