# Monta a trilha (Satie -> Chopin) com a duração exata do vídeo e normaliza em -23 LUFS.
import json,subprocess
edl=json.load(open("projeto/edl.json")); cr=json.load(open("projeto/creditos.json"))
tot=12+sum(round(e["dv"],3) for e in edl)+sum(p["dur"] for p in cr)
X=round(12+sum(round(e["dv"],3) for e in edl[:6])-1.0,2)
fc=(f"[0:a]atrim=0:{X+8},afade=t=in:d=2,afade=t=out:st={X}:d=8,aresample=48000[s];"
    f"[1:a]afade=t=in:d=6,adelay={int(X*1000)}|{int(X*1000)},aresample=48000[c];"
    f"[s][c]amix=inputs=2:duration=longest:normalize=0,atrim=0:{tot:.2f},afade=t=out:st={tot-5:.2f}:d=5[m]")
subprocess.run(["ffmpeg","-v","error","-y","-i","recursos/musica/satie_gymnopedie1.ogg","-i","recursos/musica/chopin_nocturne_em_op72.ogg","-filter_complex",fc,"-map","[m]","-ac","2","audio/trilha_bruta.wav"],check=True)
r=subprocess.run(["ffmpeg","-i","audio/trilha_bruta.wav","-af","loudnorm=I=-23:TP=-3:print_format=json","-f","null","-"],capture_output=True,text=True).stderr
m=json.loads(r[r.rfind("{"):r.rfind("}")+1])
subprocess.run(["ffmpeg","-v","error","-y","-i","audio/trilha_bruta.wav","-af",f"loudnorm=I=-23:TP=-3:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:linear=true,aresample=48000","audio/trilha.wav"],check=True)
print("total",round(tot,2),"transição",X)
