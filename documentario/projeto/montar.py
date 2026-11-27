# Monta o documentário completo.
import json, subprocess, sys, os
sys.path.insert(0,"projeto"); from legendas import wrap
T="projeto/tmp/"; FPS=30; CARD=2.4; OPEN=16.0
edl=json.load(open("projeto/edl.json")); broll=json.load(open("projeto/broll.json"))
cues=json.load(open("projeto/cues.json")); creds=json.load(open("projeto/creditos.json"))
NOTAS={8:[("8a",2.9,7.6),("8b",24.3,7.4)]}
ENC=["-c:v","libx264","-crf","16","-preset","fast","-pix_fmt","yuv420p","-r","30","-c:a","pcm_s16le","-ar","48000","-ac","2"]
def run(c):
    r=subprocess.run(c,capture_output=True,text=True)
    if r.returncode: print(" ".join(c)); print(r.stderr[-2500:]); raise SystemExit(1)
def still(png,dur,out,fi=0.5,fo=0.5):
    run(["ffmpeg","-y","-loop","1","-framerate","30","-t",str(dur),"-i",png,"-f","lavfi","-t",str(dur),"-i","anullsrc=r=48000:cl=stereo",
         "-vf",f"format=yuv420p,fade=t=in:st=0:d={fi},fade=t=out:st={dur-fo}:d={fo}","-shortest"]+ENC+[out])
def capitulo(e,out):
    n=e["n"]; D=round(e["dv"],3); pre=T+f"clipes/cap{n}"
    inp=["-loop","1","-framerate","30","-t",str(D),"-i",f"recursos/graficos/plate_{n}.png","-i",pre+"_v.mp4","-i",pre+"_a.wav"]
    fc=["[0:v]format=yuv420p,setsar=1[bg]","[1:v]setpts=PTS-STARTPTS[cv]","[bg][cv]overlay=200:70:eof_action=repeat[s0]"]
    idx=3; cur="s0"; k=0
    items=[(key,b["t"],b["dur"],T+f"broll_{key}.mp4",False,b.get("fade_out",0.6)) for key,b in broll.items() if b["cap"]==n]
    items+=[(key,b["t"]+0.3,b.get("cap_dur",b["dur"]-0.6),f"recursos/graficos/legenda_{key}.png",True,0.5) for key,b in broll.items() if b["cap"]==n]
    items+=[(key,t0,d,f"recursos/graficos/nota_{key}.png",True,0.5) for key,t0,d in NOTAS.get(n,[])]
    for key,t0,d,f,isimg,fout in items:
        inp+= (["-loop","1","-framerate","30","-t",str(d),"-i",f] if isimg else ["-i",f])
        fo=0.5 if isimg else 0.6
        fc.append(f"[{idx}:v]format=yuva420p,trim=duration={d},fade=t=in:st=0:d={fo}:alpha=1,fade=t=out:st={d-fout}:d={fout}:alpha=1,setpts=PTS-STARTPTS+{t0}/TB[o{k}]")
        fc.append(f"[{cur}][o{k}]overlay=0:0:eof_action=pass[s{k+1}]"); cur=f"s{k+1}"; idx+=1; k+=1
    fc.append(f"[{cur}]fade=t=in:st=0:d=0.35,fade=t=out:st={D-0.35}:d=0.35,format=yuv420p[vout]")
    fc.append(f"[2:a]apad,atrim=0:{D},afade=t=in:d=0.05,afade=t=out:st={D-0.08}:d=0.08[aout]")
    run(["ffmpeg","-y"]+inp+["-filter_complex",";".join(fc),"-map","[vout]","-map","[aout]","-t",str(D)]+ENC+[out])
    return D
if __name__=="__main__":
    seq=[]; t=0.0; srt=[]
    run(["ffmpeg","-y","-i",T+"abertura.mp4","-f","lavfi","-t",str(OPEN),"-i","anullsrc=r=48000:cl=stereo","-shortest"]+ENC+[T+"seg_00_abertura.mkv"])
    seq.append(T+"seg_00_abertura.mkv"); t+=OPEN
    marcas={}
    for e in edl:
        n=e["n"]
        still(f"recursos/graficos/card_{n}.png",CARD,T+f"seg_{n:02d}a_card.mkv",0.45,0.45); seq.append(T+f"seg_{n:02d}a_card.mkv"); t+=CARD
        D=capitulo(e,T+f"seg_{n:02d}b_cap.mkv"); seq.append(T+f"seg_{n:02d}b_cap.mkv")
        marcas[n]=t
        for a,b,txt in cues[e["clip"]]: srt.append((t+a,t+min(b,D-0.05),txt))
        t+=D; print("capítulo",n,"ok",round(t,2),flush=True)
    marcas["creditos"]=t
    for k,pg in enumerate(creds):
        still(f"recursos/graficos/creditos_{k+1}.png",pg["dur"],T+f"seg_90_cred{k+1}.mkv",0.7,0.7); seq.append(T+f"seg_90_cred{k+1}.mkv"); t+=pg["dur"]
    open(T+"lista.txt","w").write("".join(f"file '{os.path.abspath(s)}'\n" for s in seq))
    run(["ffmpeg","-y","-f","concat","-safe","0","-i",T+"lista.txt","-c","copy",T+"montagem.mkv"])
    json.dump(dict(total=t,marcas=marcas),open(T+"linha_do_tempo.json","w"),indent=1)
    # legendas SRT e ASS
    def ts(x,sep=","):
        h=int(x//3600); m=int(x%3600//60); s=x%60
        return f"{h:02d}:{m:02d}:{int(s):02d}{sep}{int(round((s-int(s))*1000)):03d}" if sep=="," else f"{h}:{m:02d}:{s:05.2f}"
    with open("legendas/Legendas.srt","w",encoding="utf-8") as f:
        for i,(a,b,x) in enumerate(srt,1): f.write(f"{i}\n{ts(a)} --> {ts(b)}\n{wrap(x)}\n\n")
    head="""[Script Info]
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
WrapStyle: 2
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Leg,Inter Medium,46,&H00FFFFFF,&H00FFFFFF,&H00101418,&H96000000,0,0,0,0,100,100,0.3,0,1,2.8,1.2,2,260,260,44,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
    with open("legendas/legendas.ass","w",encoding="utf-8") as f:
        f.write(head)
        for a,b,x in srt: f.write(f"Dialogue: 0,{ts(a,'.')},{ts(b,'.')},Leg,,0,0,0,,{wrap(x).replace(chr(10),'\\N')}\n")
    print("total",round(t,2),"legendas",len(srt))
