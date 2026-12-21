"""Check of the clips: phonetic Latin transcription (keeps the feminine
endings the Arabic transcriber normalises away, BK-110 lesson) and
duration. Needs GEMINI_API_KEY."""
import base64, glob, json, os, subprocess, time, urllib.request
KEY = os.environ["GEMINI_API_KEY"]
for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "takes", "*.mp3"))):
    dur = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f],
                         capture_output=True, text=True).stdout.strip()
    body = {"contents": [{"parts": [
        {"inlineData": {"mimeType": "audio/mp3", "data": base64.b64encode(open(f, "rb").read()).decode()}},
        {"text": "Transcribe exactly what is spoken, as a phonetic Latin transliteration (keep every vowel and word ending as heard, e.g. 'ʿalayki' vs 'ʿalayk'). Output only the transliteration."}]}]}
    req = urllib.request.Request(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent",
        data=json.dumps(body).encode(), headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
    for a in range(3):
        try:
            d = json.load(urllib.request.urlopen(req, timeout=120)); break
        except Exception as e:
            time.sleep(15)
    t = d["candidates"][0]["content"]["parts"][0]["text"].strip()
    print(f"{os.path.basename(f):32s} {float(dur):4.1f}s  {t}")
