"""Instruction clips of the second and third engines (BK-057 match identical,
BK-059 sort by colour), same voices and settings as the first game. Arabic: Laomedeia with the Egyptian prefix of
BK-109; English: Puck, no prefix (the prefix was spoken, D64 note of
2026-12-08). Writes <name>.mp3 here (raw takes). Needs GEMINI_API_KEY.
"""
import base64, json, os, subprocess, sys, time, urllib.request

KEY = os.environ["GEMINI_API_KEY"]
MODEL = "gemini-3.8-flash-tts"
OUT = os.path.dirname(os.path.abspath(__file__))
AR = "Say excitedly in Egyptian Arabic: "
CLIPS = {
    "ar_instr_match_identical": (AR + "دوّر على الشكل اللي زيّه بالظبط، ودوس عليه!", "Laomedeia"),
    "ar_instr_match_identical_girl": (AR + "دوّري على الشكل اللي زيّه بالظبط، ودوسي عليه!", "Laomedeia"),
    "en_instr_match_identical": ("Find the one that is the same, and tap it!", "Puck"),
    "ar_instr_sort_color": (AR + "حطّ كل شكل في السَّلّة اللي بلونه!", "Laomedeia"),
    "ar_instr_sort_color_girl": (AR + "حُطّي كل شكل في السَّلّة اللي بلونه!", "Laomedeia"),
    "en_instr_sort_color": ("Put each shape in the basket of its colour!", "Puck"),
}
only = sys.argv[1:]
for name, (text, voice) in CLIPS.items():
    if only and name not in only:
        continue
    path = f"{OUT}/{name}.mp3"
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
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *fmt, "-i", "-", "-b:a", "96k", path],
                   input=pcm, check=True)
    print("ok", name); time.sleep(4)
