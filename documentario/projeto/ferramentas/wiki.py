import json, sys, time, urllib.request, urllib.parse
UA={"User-Agent":"SchoolDocumentaryBot/1.0 (educational, non-commercial)"}
def get(host, params):
    params["format"]="json"
    url=f"https://{host}/w/api.php?"+urllib.parse.urlencode(params)
    for i in range(8):
        try: return json.load(urllib.request.urlopen(urllib.request.Request(url,headers=UA),timeout=30))
        except Exception as e: print("retry",e,file=sys.stderr); time.sleep(10*(i+1))
host, title = sys.argv[1], sys.argv[2]
d=get(host, dict(action="query",prop="extracts",explaintext=1,redirects=1,titles=title))
for p in d["query"]["pages"].values(): print(p.get("title"), "\n", p.get("extract","NONE"))
