"""BK-110 (D70 "Text and voice"): the Arabic rotate-phone sentence for a girl,
same voice (Laomedeia), same model and prompt as the boy clip of BK-109
(design/explorations/2026-12-08_rotate_phone/generate_voice_samples.py,
sentence 1), feminine: «يلّا يا بطلة! لِفّي التليفون علشان نبدأ نلعب!».
Writes takes ar_girl_take<N>.mp3 next to this file. Needs GEMINI_API_KEY.
"""
import base64, json, os, subprocess, sys, time, urllib.request

KEY = os.environ["GEMINI_API_KEY"]
MODEL = "gemini-3.8-flash-tts"
OUT = os.path.dirname(os.path.abspath(__file__))
TEXT = "Say excitedly in Egyptian Arabic: يلّا يا بطلة! لِفّي التليفون علشان نبدأ نلعب!"
TAKES = int(sys.argv[1]) if len(sys.argv) > 1 else 3
for n in range(1, TAKES + 1):
    name = f"{OUT}/ar_girl_take{n}"
    if os.path.exists(name + ".mp3"):
        continue
    body = {"contents": [{"parts": [{"text": TEXT}]}],
            "generationConfig": {"responseModalities": ["AUDIO"],
                "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": "Laomedeia"}}}}}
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
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *fmt, "-i", "-", "-b:a", "96k", name + ".mp3"],
                   input=pcm, check=True)
    print("ok", name); time.sleep(5)
