import json, urllib.request, urllib.parse, time, os, re, sys
UA={"User-Agent":"SchoolDocumentaryBot/1.0 (educational, non-commercial)"}
names={"Benedito Calixto - Fazenda":"calixto_fazenda.jpg","plantation 01":"ferrez_cafezal_1882.jpg","Escravos colhendo":"ferrez_colheita_1883.jpg","coffee farm by marc ferrez 1885":"ferrez_terreiro_1885.jpg","Habitation de n":"rugendas_habitacao.jpg","Capitao-mato":"rugendas_capitao_mato.jpg","Feitors":"debret_feitores.jpg","Clerget":"clerget_paraiba_do_sul_1861.jpg","Igreja Matriz":"vassouras_matriz.jpg","Duque de Caxias":"caxias.jpg","lent et douloureux":"../musica/satie_gymnopedie1.ogg","Nocturne in Em":"../musica/chopin_nocturne_em_op72.ogg","Nocturne 21 in C minor":"../musica/chopin_nocturne_cminor_b108.ogg","Forèt vierge":"rugendas_mata_virgem.jpg","Navio Negreiro":"rugendas_navio_negreiro.jpg","(1 of 4)":"mapa_niemeyer_1839_p1.jpg","(2 of 4)":"mapa_niemeyer_1839_p2.jpg","(3 of 4)":"mapa_niemeyer_1839_p3.jpg","(4 of 4)":"mapa_niemeyer_1839_p4.jpg"}
fontes=[]
for f in ["recursos/candidatos.jsonl","recursos/candidatos2.jsonl"]:
  for l in open(f):
    d=json.loads(l)
    if "Gymnopedie No. 1.." in d["title"] or "Chopin, Nocturne" in d["title"]: continue
    for k,v in names.items():
      if k not in d["title"]: continue
      orig=d["url"].split("?")[0]
      urls=[orig]
      if not v.endswith(".ogg"):
        p=orig.split("/wikipedia/commons/")[1]; fn=p.split("/")[-1]
        urls=["https://upload.wikimedia.org/wikipedia/commons/thumb/"+p+"/%dpx-"%w+fn for w in (1920,1280,960,500,330) if w<(d["w"] or 0)]+[orig]
      out=os.path.normpath("recursos/imagens/"+v); d["arquivo"]=out; fontes.append(d)
      if os.path.exists(out) and os.path.getsize(out)>0: continue
      for i in range(10):
        url=urls[min(i,len(urls)-1)] if i<len(urls) else urls[-1]
        try:
          import subprocess
          r=subprocess.run(["curl","-sf","--max-time","180","-A",UA["User-Agent"],"-o",out,url])
          if r.returncode or os.path.getsize(out)<2000 or open(out,"rb").read(15).startswith(b"<!DOCTYPE"): raise Exception("curl falhou %d"%r.returncode)
          data=open(out,"rb").read(); d["baixado_de"]=url; print("ok",v,len(data),url[-60:],flush=True); break
        except Exception as e: print("retry",v,str(e)[:60],flush=True); time.sleep(10)
      time.sleep(3)
json.dump(fontes,open("recursos/fontes_midia.json","w"),ensure_ascii=False,indent=1)
