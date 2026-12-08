import base64, json, os, subprocess, sys, urllib.request, time
KEY = os.environ["GEMINI_API_KEY"]
MODEL = sys.argv[1]
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)
STYLE = {
 "ar": "Say excitedly in Egyptian Arabic:",
 "en": "Say excitedly:",
}
PHRASES = {
 "ar": ["يلّا يا بطل! لِفّ التليفون علشان نبدأ نلعب!",
        "جاهز يا بطل؟ لِفّ الموبايل كده… ويلّا نلعب!",
        "برافو عليك! لِفّ التليفون على جنبه، ويلّا نبدأ اللعب يا بطل!"],
 "en": ["Come on, champion! Turn your phone to start playing!",
        "Ready, champ? Turn your phone sideways, and let's play!",
        "Great job! Now turn your phone, superstar, and let's start the game!"],
}
VOICES = sys.argv[3].split(",")
for lang, phrases in PHRASES.items():
    for i, text in enumerate(phrases, 1):
        for voice in VOICES:
            name = f"{OUT}/{lang}_phrase{i}_{voice}"
            if os.path.exists(name + ".mp3"): continue
            body = {"contents": [{"parts": [{"text": f"{STYLE[lang]} {text}"}]}],
                    "generationConfig": {"responseModalities": ["AUDIO"],
                        "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}
            req = urllib.request.Request(
                f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent",
                data=json.dumps(body).encode(), headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
            for attempt in range(4):
                try:
                    d = json.load(urllib.request.urlopen(req, timeout=120)); break
                except Exception as e:
                    print("retry", name, e); time.sleep(30 * (attempt + 1))
            else:
                continue
            part = d["candidates"][0]["content"]["parts"][0]["inlineData"]
            pcm = base64.b64decode(part["data"])
            fmt = [] if part["mimeType"] == "audio/wav" else ["-f", "s16le", "-ar", "24000", "-ac", "1"]
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *fmt,
                            "-i", "-", "-b:a", "96k", name + ".mp3"], input=pcm, check=True)
            print("ok", name); time.sleep(6)
