import sys, json, subprocess
sys.path.insert(0,"projeto")
from PIL import Image, ImageDraw, ImageFont
from graficos import TIT, TITB, ITA, BODY, BODYM, ACC, CREAM, MUTED, spaced, ornament, wrap, textura
import broll
W,H,FPS=1920,1080,30
# 1) mapa anotado (marcação discreta de Vassouras e Paty do Alferes)
m=Image.open("recursos/imagens/mapa_niemeyer_1839_p3.jpg").convert("RGB"); d=ImageDraw.Draw(m)
cx,cy,r=1500,140,92
for k in range(3): d.ellipse([cx-r-k,cy-r*0.62-k,cx+r+k,cy+r*0.62+k],outline=(120,40,20))
d.text((cx-r+10,cy+r*0.62+8),"Vassouras · Paty do Alferes",font=ITA(34),fill=(110,35,15))
m.save("recursos/imagens/mapa_niemeyer_1839_p3_anotado.jpg",quality=95)
# 2) abertura (16 s)
mapa=broll.grade(Image.open("recursos/imagens/mapa_niemeyer_1839_p3.jpg"),sepia=0.85,sat=0.6)
def alpha_at(t,a,b,fi=1.0,fo=0.8):
    if t<a or t>b: return 0.0
    return max(0,min(1,(t-a)/fi,(b-t)/fo))
def layer(draw_fn):
    L=Image.new("RGBA",(W,H),(0,0,0,0)); draw_fn(ImageDraw.Draw(L)); return L
L_sup=layer(lambda d: spaced(d,(W/2,360),"VOZES DA RESISTÊNCIA",TIT(38),ACC,sp=12,anchor_center=True))
def _t(d):
    d.text((W/2,420),"A Revolta de Manuel Congo",font=TIT(120),fill=CREAM,anchor="ma")
L_tit=layer(_t)
def _o(d): ornament(d,W/2,592,w=220)
L_orn=layer(_o)
L_data=layer(lambda d: d.text((W/2,622),"1838 — Vale do Paraíba",font=ITA(52),fill=CREAM,anchor="ma"))
NOMES=["Cauã Maruta","Jadiel Elias","Thales Rafael","Arthur Tartari","André Vinícius","Gabriel Lopes"]
def _n(d):
    spaced(d,(W/2,250),"UM MINIDOCUMENTÁRIO DE",TIT(30),ACC,sp=9,anchor_center=True)
    for i,nm in enumerate(NOMES):
        col=i//3; row=i%3; x=W/2-300 if col==0 else W/2+300
        d.text((x,320+row*76),nm,font=TIT(58),fill=CREAM,anchor="ma")
    ornament(d,W/2,600,w=220)
    d.text((W/2,640),"Professor Nicolas Labriola",font=TIT(48),fill=CREAM,anchor="ma")
    d.text((W/2,710),"História  ·  2º EM B  ·  ETEC",font=ITA(40),fill=MUTED,anchor="ma")
    d.text((W/2,770),"Projeto Vozes da Resistência — Escravidão, liberdade e luta por direitos",font=ITA(32),fill=MUTED,anchor="ma")
L_nom=layer(_n)
L_cred=layer(lambda d: d.text((W-60,H-50),"Carta corográfica da Província do Rio de Janeiro, 1839 · Bibliothèque nationale de France",font=BODY(22),fill=(150,135,110),anchor="rs"))
import os
DUR=16.0; n=0 if os.path.exists("projeto/tmp/abertura.mp4") else int(DUR*FPS)
p=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{H}","-r",str(FPS),"-i","-","-c:v","libx264","-crf","16","-preset","fast","-pix_fmt","yuv420p","projeto/tmp/abertura.mp4"],stdin=subprocess.PIPE) if n else None
sw,sh=mapa.size
for i in range(n):
    t=i/FPS; u=broll.ease(t/DUR); z=1.0+0.35*u; cx=0.55+0.2*u; cy=0.35-0.2*u
    base=max(W/sw,H/sh)*z; vw,vh=W/base,H/base
    x0=min(max(cx*sw-vw/2,0),sw-vw); y0=min(max(cy*sh-vh/2,0),sh-vh)
    fr=mapa.transform((W,H),Image.AFFINE,(1/base,0,x0,0,1/base,y0),resample=Image.BICUBIC)
    fr=Image.composite(fr,Image.new("RGB",(W,H),(0,0,0)),broll.VIG)
    dark=0.30 if t>0.0 else 0.0
    fr=Image.blend(Image.new("RGB",(W,H),(10,7,5)),fr,0.36)
    fr=fr.convert("RGBA")
    for L,a,b in [(L_sup,1.0,7.6),(L_tit,1.8,7.6),(L_orn,2.4,7.6),(L_data,2.8,7.6),(L_nom,8.2,15.2),(L_cred,1.0,15.2)]:
        al=alpha_at(t,a,b)
        if al>0:
            l=L.copy(); l.putalpha(l.getchannel("A").point(lambda v:int(v*al))); fr.alpha_composite(l)
    fr=fr.convert("RGB")
    g=min(1,t/1.2,(DUR-t)/0.6)
    if g<1: fr=Image.blend(Image.new("RGB",(W,H),(0,0,0)),fr,max(0,g))
    p.stdin.write(fr.tobytes())
if p: p.stdin.close(); p.wait(); print("abertura ok")
# 3) páginas de créditos
bg=Image.open("recursos/graficos/fundo_escuro.png")
for k,pg in enumerate(json.load(open("projeto/creditos.json"))):
  for passo in (0,1):
      im=bg.copy(); d=ImageDraw.Draw(im); y=pg.get("y",150) if passo==0 else int((H-alt)/2)
      spaced(d,(W/2,y),pg["titulo"],TIT(40),ACC,sp=10,anchor_center=True); y+=62; ornament(d,W/2,y,w=180); y+=40
      for item in pg["itens"]:
          st=item.get("s","b"); f={"nome":TIT(56),"b":BODY(item.get("size",30)),"i":ITA(item.get("size",32)),"h":BODYM(item.get("size",30))}[st]
          col={"nome":CREAM,"b":CREAM,"i":MUTED,"h":ACC}[st]
          for ln in wrap(d,item["t"],f,item.get("w",1500)):
              d.text((W/2,y),ln,font=f,fill=col,anchor="ma"); y+=int(f.size*1.32)
          y+=item.get("gap",10)
      alt=y-pg.get("y",150)
  if True:
    im.save(f"recursos/graficos/creditos_{k+1}.png"); print("creditos",k+1,"y final",y)
