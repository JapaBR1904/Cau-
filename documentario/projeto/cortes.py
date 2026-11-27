# Gera a lista de cortes (EDL) a partir dos timestamps de palavras do Whisper.
import json
ORDEM=[("1000382169",1,"A sociedade escravista no Vale do Paraíba"),
       ("1000380028",2,"Café e trabalho escravizado"),
       ("1000382137",3,"Quem foi Manuel Congo?"),
       ("1000382134",4,"Quem foi Mariana Crioula?"),
       ("1000382171",5,"A fuga coletiva de 1838"),
       ("1000382175",6,"Por que organizar um quilombo?"),
       ("1000382174",7,"A reação de proprietários e autoridades"),
       ("1000381675",8,"Repressão e destino dos participantes"),
       ("1000380031",9,"O que essa revolta revela")]
GAP_MAX=0.45   # pausas maiores que isto são encurtadas
GAP_KEEP=0.28  # pausa mantida
PRE,POST=0.15,0.35
d=json.load(open("legendas/transcricao_bruta.json"))
edl=[]
for k,n,t in ORDEM:
    words=[w for s in d[k] for w in s["words"]]
    # vídeos 6 e 7: a pergunta lida em voz alta já aparece na tela; começa após o "?"
    if n in (6,7):
        q=next(i for i,w in enumerate(words) if w[2].strip().endswith("?"))
        words=words[q+1:]
    keep=[]; a=max(0,words[0][0]-PRE); prev=words[0][1]
    for w in words[1:]:
        if w[0]-prev>GAP_MAX:
            keep.append([a,prev+GAP_KEEP/2]); a=w[0]-GAP_KEEP/2
        prev=w[1]
    keep.append([a,prev+POST])
    keep=[[round(x,3),round(y,3)] for x,y in keep]
    dur=sum(y-x for x,y in keep)
    edl.append(dict(clip=k,n=n,titulo=t,keep=keep,dur=round(dur,2),raw=round(words[-1][1],2)))
    print(n,k,len(keep),"trechos",round(dur,1),"s")
print("total",round(sum(e["dur"] for e in edl),1))
json.dump(edl,open("projeto/edl.json","w"),ensure_ascii=False,indent=1)
