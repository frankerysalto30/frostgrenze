import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import numpy as np, math, random
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
O=ROOT+"/assets/tex/"; random.seed(3); rng=np.random.default_rng(3)
def branch(name,S=1024):
    im=Image.new("RGBA",(S,S),(38,46,34,0)); d=ImageDraw.Draw(im); snow=Image.new("L",(S,S),0); ds=ImageDraw.Draw(snow)
    def needles(p,q,L,w):
        n=int(math.dist(p,q)/2.6); ang=math.atan2(q[1]-p[1],q[0]-p[0])
        for i in range(n):
            t=i/n; x=p[0]+(q[0]-p[0])*t; y=p[1]+(q[1]-p[1])*t
            for s in(-1,1):
                a=ang+s*random.uniform(.55,1.05); l=L*random.uniform(.7,1.1)*(1-.35*t); g=random.uniform(.6,1.25)
                e=(x+math.cos(a)*l,y+math.sin(a)*l); d.line([(x,y),e],fill=(int(40*g),int(52*g),int(36*g),255),width=w)
                if random.random()<.30: ds.line([(x,y),e],fill=random.randint(120,255),width=w+1)
        d.line([p,q],fill=(66,50,38,255),width=w+2)
    # main stem from bottom centre (v=1) to top
    a0=(S/2,S-4); a1=(S/2,60)
    for i in range(17):
        t=i/17; y=a0[1]+(a1[1]-a0[1])*t
        for s in(-1,1):
            L=(S*.43)*(1-t)**.75*random.uniform(.8,1.05)+30; a=random.uniform(.55,.8)
            q=(S/2+s*math.sin(a+.35)*L,y-math.cos(a+.35)*L*.85)
            needles((S/2,y),q,34,3)
            if L>150:
                for k in(.35,.6):
                    m=(S/2+(q[0]-S/2)*k,y+(q[1]-y)*k); needles(m,(m[0]+s*L*.10,m[1]-L*.30),28,3)
    needles(a0,a1,36,3); d.line([a0,a1],fill=(66,50,38,255),width=8)
    A=np.asarray(im).astype(float); sn=np.asarray(snow)/255.
    blob=gaussian_filter(rng.standard_normal((S,S)),22); blob=(blob-blob.min())/(blob.max()-blob.min())
    m=np.clip(sn*np.clip((blob-.38)*5,0,1)*1.1,0,1)[...,None]
    A[...,:3]=A[...,:3]*(1-m)+np.array([205,212,220])*m
    out=Image.fromarray(A.astype(np.uint8),"RGBA").resize((512,512),Image.LANCZOS)
    B=np.asarray(out).copy(); al=B[...,3]; # bleed colour
    base=B[...,:3].astype(float); w=(al/255.)[...,None]; bl=np.stack([gaussian_filter(base[...,i]*w[...,0],6) for i in range(3)],-1)/(gaussian_filter(w[...,0],6)[...,None]+1e-3)
    B[...,:3]=np.where(al[...,None]<128,np.clip(bl,0,255),base); Image.fromarray(B).save(O+name)
branch("branch.png")
S=512; im=Image.new("RGBA",(S,S),(120,100,66,0)); d=ImageDraw.Draw(im)
for _ in range(150):
    x=random.gauss(S/2,55); a=random.gauss(0,.33); L=random.uniform(160,470); g=random.uniform(.55,1.1); pts=[]
    for k in range(9):
        t=k/8; pts.append((x+math.sin(a)*L*t+a*90*t*t,S-math.cos(a)*L*t+abs(a)*70*t*t))
    d.line(pts,fill=(int(132*g),int(112*g),int(76*g),255),width=3)
im.resize((256,256),Image.LANCZOS).save(O+"grass.png")
# frost overlay: ridged crystal noise, alpha = distance to centre stored in R, crystals in G
S=512; y,x=np.mgrid[0:S,0:S]; acc=np.zeros((S,S))
for i,sg in enumerate((40,18,8,3,1.2)):
    z=gaussian_filter(rng.standard_normal((S,S)),sg,mode='wrap'); z/=np.abs(z).max(); acc+=(1-np.abs(z)*2.2)**3*(.6**i)
acc=(acc-acc.min())/(acc.max()-acc.min()); Image.fromarray((acc*255).astype(np.uint8)).save(O+"frost.png")
# flame/smoke soft sprite
r=np.hypot(x-S/2,y-S/2)/(S/2); z=gaussian_filter(rng.standard_normal((S,S)),26); z=(z-z.min())/(z.max()-z.min())
a=np.clip(1-r,0,1)**1.3*np.clip(z*1.9-.35,0,1); Image.fromarray(np.dstack([np.full((S,S,3),255,np.uint8),(a/a.max()*255).astype(np.uint8)])).resize((128,128)).save(O+"puff.png")
bg=Image.new("RGBA",(512,256),(90,95,105,255)); 
for i,n in enumerate(("branch.png","grass.png")): t=Image.open(O+n).resize((256,256)); bg.paste(t,(i*256,0),t)
bg.save(BILDER+"/br.png")
