# Constrói as legendas a partir das palavras do Whisper, remapeadas para a linha do tempo editada.
import json, re
FIX=[("cafeíra","cafeeira"),("batadas","chibatadas"),("maus tratos","maus-tratos"),
     ("A revolta de Manuel Congo","A Revolta de Manuel Congo"),
     ("o Rei do Quilombo","o “Rei do Quilombo”"),("a Rainha do Quilombo","a “Rainha do Quilombo”")]
MAXC=42
def remap(keep,t):
    off=0
    for a,b in keep:
        if t<a: return off if a-t<0.6 else None
        if t<=b: return off+(t-a)
        off+=b-a
    return off if t-keep[-1][1]<0.6 else None
def cues_for(clip,keep,d):
    words=[]
    for s in d[clip]:
        for w in s["words"]:
            m=(w[0]+w[1])/2
            if not any(a-0.05<=m<=b+0.05 for a,b in keep): continue  # palavra fora dos trechos mantidos
            a0=remap(keep,max(w[0],keep[0][0])); a1=remap(keep,min(w[1],keep[-1][1]))
            words.append([a0,a1,w[2].strip()])
    # agrupa em frases curtas: quebra em pontuação ou quando passar de 2 linhas
    FUNC={"a","o","as","os","da","do","de","das","dos","e","que","para","na","no","nas","nos","um","uma","com","em","pela","pelo","sua","seu","ao","à","mas","onde","entre","como","mais","dos","se","eles","ela","ele","muito","receber"}
    cues=[];cur=[]
    def text(ws): return " ".join(w[2] for w in ws)
    i=0
    while i<len(words):
        w=words[i]; cur.append(w)
        t=text(cur); end_punct=w[2][-1] in ".?!"; soft=w[2][-1] in ",;:"
        last=i==len(words)-1
        long_=len(t)>66 or (cur[-1][1]-cur[0][0])>5.2
        if end_punct or (soft and len(t)>40) or last:
            cues.append(cur);cur=[]
        elif long_:
            # recua até não terminar em palavra funcional
            k=len(cur)
            while k>3 and cur[k-1][2].lower().strip(",") in FUNC: k-=1
            cues.append(cur[:k]); cur=cur[k:]
        i+=1
    if cur: cues.append(cur)
    # junta fragmentos curtos (<=2 palavras) ao trecho anterior
    m=[]
    for c in cues:
        if m and len(c)<=2 and len(text(m[-1]+c))<=90: m[-1]=m[-1]+c
        else: m.append(c)
    cues=m
    out=[]
    for c in cues:
        t=text(c)
        for a,b in FIX: t=t.replace(a,b)
        out.append([round(c[0][0],3),round(c[-1][1],3),t])
    # garante continuidade mínima e sem sobreposição
    for i in range(len(out)):
        if i+1<len(out): out[i][1]=min(max(out[i][1],out[i][0]+1.0),out[i+1][0]-0.04)
        else: out[i][1]=max(out[i][1],out[i][0]+1.0)
    return out
def wrap(t):
    if len(t)<=MAXC: return t
    ws=t.split(); best=None
    for i in range(1,len(ws)):
        a=" ".join(ws[:i]); b=" ".join(ws[i:])
        sc=max(len(a),len(b))+(100 if a.count("“")>a.count("”") else 0)
        if best is None or sc<best[0]: best=(sc,a,b)
    return best[1]+"\n"+best[2]
if __name__=="__main__":
    d=json.load(open("legendas/transcricao_bruta.json")); edl=json.load(open("projeto/edl.json"))
    allc={}
    for e in edl:
        c=cues_for(e["clip"],e["keep"],d); allc[e["clip"]]=c
        print("== cap",e["n"])
        for a,b,t in c:
            w=wrap(t); assert all(len(x)<=MAXC+6 for x in w.split("\n")), w
            print(f"{a:6.2f}-{b:6.2f} {w!r}")
    json.dump(allc,open("projeto/cues.json","w"),ensure_ascii=False,indent=1)
