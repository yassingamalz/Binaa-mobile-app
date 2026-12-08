import base64,json,os,subprocess,urllib.request,time,sys
KEY=os.environ["GEMINI_API_KEY"]
text="Come on, champion! Turn your phone to start playing!"
for i in range(1,4):
    body={"contents":[{"parts":[{"text":text}]}],"generationConfig":{"responseModalities":["AUDIO"],"speechConfig":{"voiceConfig":{"prebuiltVoiceConfig":{"voiceName":"Puck"}}}}}
    req=urllib.request.Request("https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-tts:generateContent",data=json.dumps(body).encode(),headers={"Content-Type":"application/json","x-goog-api-key":KEY})
    d=json.load(urllib.request.urlopen(req,timeout=120))
    b=base64.b64decode(d["candidates"][0]["content"]["parts"][0]["inlineData"]["data"])
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i","-",f"en_plain_{i}.mp3"],input=b,check=True)
    time.sleep(8)
