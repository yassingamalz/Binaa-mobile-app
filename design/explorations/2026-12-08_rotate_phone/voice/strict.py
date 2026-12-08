import base64,json,os,sys,urllib.request
KEY=os.environ["GEMINI_API_KEY"]
def strict(f):
    body={"contents":[{"parts":[{"inlineData":{"mimeType":"audio/mp3","data":base64.b64encode(open(f,'rb').read()).decode()}},{"text":"Write down every single word you hear, in order, including quiet, whispered or fast words at the very start. Give timestamps in seconds for each phrase."}]}]}
    req=urllib.request.Request("https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent",data=json.dumps(body).encode(),headers={"Content-Type":"application/json","x-goog-api-key":KEY})
    d=json.load(urllib.request.urlopen(req,timeout=120)); return d["candidates"][0]["content"]["parts"][-1]["text"].strip().replace("\n"," / ")
if __name__=="__main__":
    for f in sys.argv[1:]: print(os.path.basename(f),"|",strict(f))
