# phtex.py <groesse> <modell[:zielname]>...  Farb-, Normal- und ARM-Bild nach assets/ph
import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import sys,glob,os
from PIL import Image
D=ROOT+"/assets/ph/"; os.makedirs(D,exist_ok=True); s=int(sys.argv[1])
for a in sys.argv[2:]:
    m,_,z=a.partition(":"); 
    for k,q in (("diff","d"),("nor_gl","n"),("arm","a")):
        f=[x for x in glob.glob(QUELLEN+f"/ph/*/textures/{m}_{k}_*k.*")]; 
        if not f: print("fehlt",m,k); continue
        im=Image.open(f[0]).convert("RGB"); im=im.resize((min(s,im.width),)*2,Image.LANCZOS) if im.width>s else im; im.save(f"{D}{z or m}_{q}.jpg",quality=88 if q!="n" else 91); 
