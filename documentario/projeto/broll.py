# Renderiza imagens históricas com movimento lento (Ken Burns) e legenda de crédito.
import subprocess, numpy as np, sys, json
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageOps
sys.path.insert(0,"projeto"); from graficos import TIT, ITA, BODY, ACC, CREAM, MUTED, spaced
W,H,FPS=1920,1080,30
BG=Image.open("recursos/graficos/fundo_escuro.png").convert("RGB")
def ease(t): return t*t*(3-2*t)
def grade(im,sepia=0.0,sat=0.85):
    im=im.convert("RGB")
    im=ImageEnhance.Color(im).enhance(sat)
    if sepia>0:
        g=ImageOps.grayscale(im); s=ImageOps.colorize(g,(28,18,10),(240,226,198))
        im=Image.blend(im,s,sepia)
    return im
def vignette():
    y,x=np.mgrid[0:H,0:W]; d=np.sqrt(((x-W/2)/(W/1.5))**2+((y-H/2)/(H/1.25))**2)
    return Image.fromarray((np.clip(1-0.6*np.clip(d,0,1)**2.2,0,1)*255).astype(np.uint8))
VIG=vignette()
def caption_layer(lines):
    lay=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(lay)
    grad=Image.new("L",(W,220)); gd=ImageDraw.Draw(grad)
    for i in range(220): gd.line([(0,i),(W,i)],fill=int(170*(1-i/220)**1.6))
    lay.paste(Image.new("RGBA",(W,220),(8,5,3,255)),(0,0),grad)
    y=40
    d.text((70,y),lines[0],font=ITA(34),fill=CREAM); y+=44
    for l in lines[1:]: d.text((70,y),l,font=BODY(24),fill=MUTED); y+=30
    return lay
def render(spec,out):
    src=grade(Image.open(spec["img"]),spec.get("sepia",0.0),spec.get("sat",0.85))
    dur=spec["dur"]; n=int(round(dur*FPS)); mode=spec.get("mode","cover")
    z0,z1=spec.get("zoom",(1.0,1.08)); c0=spec.get("c0",(0.5,0.5)); c1=spec.get("c1",c0)
    cap=None
    p=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{H}","-r",str(FPS),"-i","-",
        "-c:v","libx264","-crf","16","-preset","fast","-pix_fmt","yuv420p",out],stdin=subprocess.PIPE)
    sw,sh=src.size
    if mode=="contain":
        # imagem inteira sobre o fundo texturizado, com sombra
        maxh=spec.get("maxh",900); s=min(maxh/sh,1500/sw); tw,th=int(sw*s),int(sh*s)
        big=src.resize((tw*2,th*2),Image.LANCZOS)
    for i in range(n):
        t=ease(i/max(1,n-1)); z=z0+(z1-z0)*t; cx=c0[0]+(c1[0]-c0[0])*t; cy=c0[1]+(c1[1]-c0[1])*t
        if mode=="cover":
            base=max(W/sw,H/sh)*z  # escala de exibição
            vw,vh=W/base,H/base     # janela na imagem original
            x0=min(max(cx*sw-vw/2,0),sw-vw); y0=min(max(cy*sh-vh/2,0),sh-vh)
            fr=src.transform((W,H),Image.AFFINE,(1/base,0,x0,0,1/base,y0),resample=Image.BICUBIC)
            fr=Image.composite(fr,Image.new("RGB",(W,H),(0,0,0)),VIG)
        else:
            fr=BG.copy(); s2=z
            w2,h2=int(tw*s2),int(th*s2)
            # transformação sub-pixel da imagem centralizada
            a=(big.size[0]/w2)
            ox=(W-w2)/2; oy=(H-h2)/2+spec.get("dy",20)
            sh_=Image.new("L",(W,H),0); ImageDraw.Draw(sh_).rectangle([ox+12,oy+16,ox+w2+12,oy+h2+16],fill=200); sh_=sh_.filter(ImageFilter.GaussianBlur(18))
            fr=Image.composite(Image.new("RGB",(W,H),(4,3,2)),fr,sh_)
            layer=big.transform((W,H),Image.AFFINE,(a,0,-ox*a,0,a,-oy*a),resample=Image.BICUBIC)
            mask=Image.new("L",(W,H),0); ImageDraw.Draw(mask).rectangle([ox,oy,ox+w2-1,oy+h2-1],fill=255)
            fr.paste(layer,(0,0),mask)
            ImageDraw.Draw(fr).rectangle([ox-8,oy-8,ox+w2+7,oy+h2+7],outline=ACC,width=1)
        if cap is not None:
            fr=fr.convert("RGBA"); fr.alpha_composite(cap); fr=fr.convert("RGB")
        p.stdin.write(fr.tobytes())
    p.stdin.close(); p.wait()
if __name__=="__main__":
    specs=json.load(open(sys.argv[1]))
    for k,s in specs.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]: continue
        render(s,f"projeto/tmp/broll_{k}.mp4"); print("ok",k,flush=True)
