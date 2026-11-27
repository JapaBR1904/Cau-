# Corta, corrige cor/exposição e trata o áudio de cada gravação.
import json, subprocess, re, os
edl=json.load(open("projeto/edl.json")); os.makedirs("projeto/tmp/clipes",exist_ok=True)
W,H=484,860
def run(cmd): return subprocess.run(cmd,capture_output=True,text=True)
def yavg(f):
    r=run(["ffmpeg","-i",f,"-vf","fps=2,signalstats,metadata=print:key=lavfi.signalstats.YAVG","-f","null","-"])
    v=[float(x) for x in re.findall(r"YAVG=([\d.]+)",r.stderr)]; return sum(v)/len(v)
for e in edl:
    src=f"originais/{e['clip']}.mp4"; n=e["n"]; out=f"projeto/tmp/clipes/cap{n}"
    y=yavg(src); bright=max(-0.08,min(0.10,(118-y)/255*0.8))
    vparts=[];aparts=[];fc=[]
    for i,(a,b) in enumerate(e["keep"]):
        fc.append(f"[0:v]trim={a}:{b},setpts=PTS-STARTPTS,fps=30[v{i}]")
        fc.append(f"[0:a]atrim={a}:{b},asetpts=PTS-STARTPTS,afade=t=in:d=0.03,afade=t=out:st={b-a-0.04:.3f}:d=0.04[a{i}]")
        vparts.append(f"[v{i}]"); aparts.append(f"[a{i}]")
    k=len(e["keep"])
    fc.append("".join(vparts)+f"concat=n={k}:v=1:a=0[vc]")
    fc.append("".join(aparts)+f"concat=n={k}:v=0:a=1[ac]")
    fc.append(f"[vc]scale={W}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={W}:{H},hqdn3d=1.5:1.5:4:4,"
              f"eq=brightness={bright:.3f}:contrast=1.05:saturation=0.9:gamma=1.0,colorbalance=rs=0.03:gs=0.01:bs=-0.03:rm=0.02:bm=-0.02,"
              f"unsharp=5:5:0.4,format=yuv420p[vo]")
    fc.append("[ac]aresample=48000,highpass=f=85,lowpass=f=12500,afftdn=nf=-30:nr=12,"
              "acompressor=threshold=0.1:ratio=2.5:attack=15:release=200[ao]")
    fv=";".join(x for x in fc if x.startswith("[0:v]") or x.startswith("[v") or x.startswith("[vc]"))
    fa=";".join(x for x in fc if x.startswith("[0:a]") or x.startswith("[a") or x.startswith("[ac]"))
    r1=run(["ffmpeg","-y","-i",src,"-filter_complex",fv,"-map","[vo]","-c:v","libx264","-crf","14","-preset","fast","-an",out+"_v.mp4"])
    r2=run(["ffmpeg","-y","-i",src,"-filter_complex",fa,"-map","[ao]","-ac","1",out+"_pre.wav"])
    if r1.returncode or r2.returncode: print(r1.stderr[-800:],r2.stderr[-800:]); raise SystemExit(1)
    # loudnorm em duas passagens
    r=run(["ffmpeg","-i",out+"_pre.wav","-af","loudnorm=I=-16:TP=-1.5:LRA=7:print_format=json","-f","null","-"])
    m=json.loads(r.stderr[r.stderr.rfind("{"):r.stderr.rfind("}")+1])
    run(["ffmpeg","-y","-i",out+"_pre.wav","-af",f"loudnorm=I=-16:TP=-1.5:LRA=7:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true,aresample=48000","-ac","2",out+"_a.wav"])
    dv=float(run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",out+"_v.mp4"]).stdout)
    da=float(run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",out+"_a.wav"]).stdout)
    e["yavg"]=round(y,1); e["brilho"]=round(bright,3); e["loud_in"]=m["input_i"]; e["dv"]=dv; e["da"]=da
    print(n,e["clip"],"YAVG",round(y,1),"bright",round(bright,3),"LUFS in",m["input_i"],"dur v/a",round(dv,2),round(da,2),flush=True)
json.dump(edl,open("projeto/edl.json","w"),ensure_ascii=False,indent=1)
