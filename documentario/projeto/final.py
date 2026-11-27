# Mixagem final (trilha com ducking automático sob as vozes) + legendas + exportação H.264/AAC.
import subprocess
fc=("[0:a]asplit=2[vk][vm];[1:a]aresample=48000[mu];"
    "[mu][vk]sidechaincompress=threshold=0.015:ratio=8:attack=40:release=1000:makeup=1[md];"
    "[vm][md]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.93:level=false[a];"
    "[0:v]ass=legendas/legendas.ass:fontsdir=recursos/fontes[v]")
subprocess.run(["ffmpeg","-y","-i","projeto/tmp/montagem.mkv","-i","audio/trilha.wav","-filter_complex",fc,"-map","[v]","-map","[a]",
  "-c:v","libx264","-crf","23","-preset","slow","-profile:v","high","-level","4.1","-pix_fmt","yuv420p","-r","30","-g","60",
  "-c:a","aac","-b:a","192k","-ar","48000","-movflags","+faststart","-metadata","title=Vozes da Resistência — A Revolta de Manuel Congo (1838)",
  "exportacao/Revolta_de_Manuel_Congo_FINAL.mp4"],check=True)
