import json, subprocess, re, sys
sys.path.insert(0,"projeto")
F="exportacao/Revolta_de_Manuel_Congo_FINAL.mp4"
def run(c): return subprocess.run(c,capture_output=True,text=True)
R={}
pr=json.loads(run(["ffprobe","-v","error","-show_format","-show_streams","-of","json",F]).stdout)
v=[s for s in pr["streams"] if s["codec_type"]=="video"][0]; a=[s for s in pr["streams"] if s["codec_type"]=="audio"][0]
R["duracao_s"]=float(pr["format"]["duration"]); R["tamanho_MB"]=round(int(pr["format"]["size"])/1e6,1)
R["video"]=f'{v["codec_name"]} {v["profile"]} {v["width"]}x{v["height"]} {v["r_frame_rate"]} {v["pix_fmt"]} DAR {v.get("display_aspect_ratio")}'
R["audio"]=f'{a["codec_name"]} {a["sample_rate"]} Hz {a["channels"]} canais'
R["erros_decodificacao"]=run(["ffmpeg","-v","error","-i",F,"-f","null","-"]).stderr.strip() or "nenhum"
e=run(["ffmpeg","-i",F,"-af","ebur128=peak=true","-f","null","-"]).stderr
s=e[e.rfind("Summary:"):]
R["loudness_integrado_LUFS"]=float(re.search(r"I:\s+(-?[\d.]+) LUFS",s).group(1)); R["LRA"]=float(re.search(r"LRA:\s+([\d.]+) LU",s).group(1)); R["pico_dBFS"]=float(re.search(r"Peak:\s+(-?[\d.]+) dBFS",s).group(1))
# loudness por capítulo (somente vozes + trilha)
tl=json.load(open("projeto/tmp/linha_do_tempo.json")); edl=json.load(open("projeto/edl.json"))
caps={}
for x in edl:
    t0=tl["marcas"][str(x["n"])]; d=x["dv"]
    o=run(["ffmpeg","-ss",str(t0+0.5),"-t",str(d-1),"-i",F,"-af","ebur128","-f","null","-"]).stderr
    caps[x["n"]]=float(re.findall(r"I:\s+(-?[\d.]+) LUFS",o)[-1])
R["loudness_por_capitulo"]=caps
# trilha sozinha sob a voz (estimativa): cartela do capítulo 5
t=tl["marcas"]["5"]-2.2
o=run(["ffmpeg","-ss",str(t),"-t","1.8","-i",F,"-af","ebur128","-f","null","-"]).stderr
R["trilha_em_cartela_LUFS"]=float(re.findall(r"I:\s+(-?[\d.]+) LUFS",o)[-1])
# cobertura das legendas: todas as palavras transcritas aparecem nas legendas
from legendas import FIX
d=json.load(open("legendas/transcricao_bruta.json"))
srt=open("legendas/Legendas.srt",encoding="utf-8").read()
blocos=[b for b in srt.strip().split("\n\n")]
texto=" ".join(" ".join(b.split("\n")[2:]) for b in blocos)
kk={e["clip"]:e["keep"] for e in edl}
orig=" ".join(w[2].strip() for k in d for s in d[k] for w in s["words"] if any(a-0.05<=(w[0]+w[1])/2<=b+0.05 for a,b in kk[k]))
for a_,b_ in FIX: orig=orig.replace(a_,b_)
norm=lambda x: re.sub(r"[^\wÀ-ú]+"," ",x.replace("“","").replace("”","")).lower().split()
R["palavras_transcritas"]=len(norm(orig)); R["palavras_legendadas"]=len(norm(texto))
R["legendas"]=len(blocos)
linhas=[l for b in blocos for l in b.split("\n")[2:]]
R["max_linhas_por_legenda"]=max(len(b.split("\n"))-2 for b in blocos); R["max_caracteres_linha"]=max(len(l) for l in linhas)
def tsec(x): h,m,s=x.split(":"); return int(h)*3600+int(m)*60+float(s.replace(",","."))
tt=[(tsec(b.split("\n")[1].split(" --> ")[0]),tsec(b.split("\n")[1].split(" --> ")[1])) for b in blocos]
R["sobreposicoes"]=sum(1 for i in range(len(tt)-1) if tt[i][1]>tt[i+1][0]); R["menor_duracao_legenda_s"]=round(min(b-a for a,b in tt),2)
json.dump(R,open("projeto/auditoria.json","w"),ensure_ascii=False,indent=1); print(json.dumps(R,ensure_ascii=False,indent=1))
