"""Phonetic check of a clip: Latin transliteration of exactly what is said,
to hear the feminine endings (baṭala, liffi) that an Arabic transcript may
normalise away. Needs GEMINI_API_KEY."""
import base64, json, os, sys, urllib.request
KEY = os.environ["GEMINI_API_KEY"]
Q = ("Transliterate into Latin letters exactly the sounds you hear, syllable by syllable, "
     "without correcting grammar. Pay special attention to word endings: is the second word "
     "'batal' or 'batala'? Is the verb 'liff' or 'liffi'? Answer: transliteration | batal or batala | liff or liffi")
for f in sys.argv[1:]:
    body = {"contents": [{"parts": [{"inlineData": {"mimeType": "audio/mp3",
            "data": base64.b64encode(open(f, "rb").read()).decode()}}, {"text": Q}]}]}
    req = urllib.request.Request(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent",
        data=json.dumps(body).encode(), headers={"Content-Type": "application/json", "x-goog-api-key": KEY})
    d = json.load(urllib.request.urlopen(req, timeout=120))
    print(os.path.basename(f), "|", d["candidates"][0]["content"]["parts"][-1]["text"].strip().replace("\n", " / "))
