# Gera os elementos gráficos (identidade visual) do documentário.
import numpy as np, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter
_t=ImageDraw.ImageDraw.text; _l=ImageDraw.ImageDraw.textlength
def _text(self,*a,**k): k.setdefault("features",["lnum"]); return _t(self,*a,**k)
def _tlen(self,*a,**k): k.setdefault("features",["lnum"]); return _l(self,*a,**k)
ImageDraw.ImageDraw.text=_text; ImageDraw.ImageDraw.textlength=_tlen
F="recursos/fontes/"; G="recursos/graficos/"
W,H=1920,1080
BG=(22,16,11); ACC=(184,153,106); CREAM=(238,227,203); MUTED=(170,154,124)
def font(name,size): return ImageFont.truetype(F+name+".ttf",size)
TIT=lambda s:font("CormorantGaramond-600",s); TITB=lambda s:font("CormorantGaramond-700",s)
ITA=lambda s:font("CormorantGaramond-500Italic",s); BODY=lambda s:font("EBGaramond-400",s); BODYM=lambda s:font("EBGaramond-500",s)
rng=np.random.default_rng(7)
def textura(base=BG,strength=10,vig=0.55):
    y,x=np.mgrid[0:H,0:W]
    n=rng.normal(0,1,(H//4,W//4)); n=np.array(Image.fromarray(((n-n.min())/np.ptp(n)*255).astype(np.uint8)).resize((W,H),Image.BICUBIC),dtype=float)/255-0.5
    fine=rng.normal(0,0.5,(H,W))
    d=np.sqrt(((x-W/2)/(W/1.6))**2+((y-H/2)/(H/1.3))**2); v=1-vig*np.clip(d,0,1)**2
    img=np.zeros((H,W,3))
    for c in range(3): img[...,c]=(base[c]+n*strength*2+fine*strength*0.5)*v
    return Image.fromarray(np.clip(img,0,255).astype(np.uint8))
def spaced(d,xy,text,f,fill,sp=6,anchor_center=False):
    w=sum(d.textlength(ch,font=f)+sp for ch in text)-sp
    x,y=xy
    if anchor_center: x-=w/2
    for ch in text: d.text((x,y),ch,font=f,fill=fill); x+=d.textlength(ch,font=f)+sp
    return w
def wrap(d,text,f,maxw):
    out=[];cur=""
    for w in text.split():
        t=(cur+" "+w).strip()
        if d.textlength(t,font=f)<=maxw: cur=t
        else: out.append(cur);cur=w
    out.append(cur); return out
def ornament(d,cx,y,w=160,col=ACC):
    d.line([(cx-w,y),(cx-14,y)],fill=col,width=1); d.line([(cx+14,y),(cx+w,y)],fill=col,width=1)
    d.polygon([(cx,y-6),(cx+6,y),(cx,y+6),(cx-6,y)],outline=col)
if __name__=="__main__":
    base=textura(); base.save(G+"fundo_escuro.png")
    PX,PY,PW,PH=200,70,484,860
    caps=json.load(open("projeto/capitulos.json"))
    for c in caps:
        im=base.copy(); 
        sh=Image.new("L",(W,H),0); ImageDraw.Draw(sh).rectangle([PX-6,PY-6+14,PX+PW+6+14,PY+PH+6+14],fill=190); sh=sh.filter(ImageFilter.GaussianBlur(22))
        im=Image.composite(Image.new("RGB",(W,H),(5,3,2)),im,sh)
        d=ImageDraw.Draw(im)
        d.rectangle([PX-9,PY-9,PX+PW+8,PY+PH+8],outline=ACC,width=1)
        d.rectangle([PX-4,PY-4,PX+PW+3,PY+PH+3],fill=(10,7,5))
        X=820; y=250
        spaced(d,(X,y),f"CAPÍTULO {c['n']}",TIT(30),ACC,sp=7); y+=56
        for ln in wrap(d,c["titulo"],TIT(76),960): d.text((X,y),ln,font=TIT(76),fill=CREAM); y+=82
        y+=22; d.line([(X,y),(X+120,y)],fill=ACC,width=2); y+=30
        for ln in wrap(d,c["pergunta"],ITA(38),900): d.text((X,y),ln,font=ITA(38),fill=MUTED); y+=48
        if c.get("nota"):
            y+=34
            for ln in wrap(d,c["nota"],BODY(26),860): d.text((X,y),ln,font=BODY(26),fill=(150,135,108)); y+=34
        im.save(G+f"plate_{c['n']}.png")
        # cartela de capítulo
        im=base.copy(); d=ImageDraw.Draw(im)
        spaced(d,(W/2,400),f"CAPÍTULO {c['n']}",TIT(34),ACC,sp=9,anchor_center=True)
        ornament(d,W/2,462)
        yy=500
        for ln in wrap(d,c["titulo"],TIT(92),1500):
            d.text((W/2,yy),ln,font=TIT(92),fill=CREAM,anchor="ma"); yy+=100
        im.save(G+f"card_{c['n']}.png")
    # notas históricas (sobreposições com transparência)
    for k,txt in json.load(open("projeto/notas.json")).items():
        f=BODY(30); tmp=ImageDraw.Draw(Image.new("RGB",(10,10)))
        lines=wrap(tmp,txt,f,760); bw=820; bh=56+len(lines)*40
        im=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
        x0,y0=W-bw-70,60
        d.rectangle([x0,y0,x0+bw,y0+bh],fill=(18,13,9,225),outline=ACC+(255,),width=1)
        spaced(d,(x0+28,y0+18),"NOTA HISTÓRICA",TIT(22),ACC,sp=4)
        for i,l in enumerate(lines): d.text((x0+28,y0+50+i*40),l,font=f,fill=CREAM)
        im.save(G+f"nota_{k}.png")
    print("ok")
