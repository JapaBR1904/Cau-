import json, sys, time, urllib.request, urllib.parse
UA={"User-Agent":"SchoolDocumentaryBot/1.0 (educational, non-commercial)"}
def api(params):
    params.update(format="json")
    url="https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(params)
    for i in range(6):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url,headers=UA),timeout=30))
        except Exception as e:
            time.sleep(3*(i+1))
    return {}
if sys.argv[1]=="search":
    for q in sys.argv[2:]:
        r=api(dict(action="query",list="search",srnamespace=6,srlimit=12,srsearch=q))
        print("##",q)
        for x in r.get("query",{}).get("search",[]): print("  ",x["title"])
        time.sleep(1.5)
elif sys.argv[1]=="info":
    for t in sys.argv[2:]:
        r=api(dict(action="query",titles=t,prop="imageinfo",iiprop="url|size|extmetadata",iiurlwidth=2400))
        for p in r.get("query",{}).get("pages",{}).values():
            ii=p.get("imageinfo",[{}])[0]; m=ii.get("extmetadata",{})
            g=lambda k:(m.get(k,{}).get("value","") or "")[:160].replace("\n"," ")
            print(json.dumps(dict(title=t,w=ii.get("width"),h=ii.get("height"),thumb=ii.get("thumburl"),url=ii.get("url"),lic=g("LicenseShortName"),artist=g("Artist"),date=g("DateTimeOriginal"),desc=g("ImageDescription"),credit=g("Credit")),ensure_ascii=False))
        time.sleep(1)
