# Zwei Aexte (Poly Haven, CC0) in der rechten Hand, dazu Weltmodelle
import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
src=open(HERE+"/fp10.py").read(); exec(src.split('if __name__')[0])
def one(p,sc,lift,name):
    d=take(p); o=list(d.values())[0]; o.name=name; o.data.transform(Matrix.Scale(sc,4)@Matrix.Translation((0,0,lift))); return o
a=one(QUELLEN+"/ph/wooden_axe_03/wooden_axe_03.gltf",1.0,.224,"Axe"); b=one(QUELLEN+"/ph/hatchet/hatchet.gltf",1.75,.075,"Axe2"); w=[]
for o,n in((a,"AxeW"),(b,"Axe2W")): c=o.copy(); c.data=o.data.copy(); bpy.context.scene.collection.objects.link(c); c.name=n; w.append(c); decimate(c,.5)
def TT(g,rx,ry,rz): return Matrix.Translation(Vector(g))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(rx),4,'X')@Matrix.Rotation(math.radians(ry),4,'Y')
B=Vector((-.25,-.58,1.35)); T=TT(B,30,12,0)
K={"Wind":TT((-.33,-.40,1.60),-28,24,-10),"Hit":TT((-.13,-.66,1.44),82,6,20),"Follow":TT((-.03,-.55,1.24),118,0,42)}
for o in(a,b): o.data.transform(T@Matrix.Scale(.92,4))
def grip(D):
    R=D.to_3x3(); return (tuple(D@Vector((B.x-.040,B.y+.035,B.z+.085))),tuple(R@Vector((.30,-.90,.05))),tuple(R@Vector((.93,.25,-.05))),(62,68,42),((0,0,25),(0,0,20),(0,0,20)),(-.5,.1,1.0))
AR=arm('r',"ArmR",[("Grip",grip(Matrix()))]+[(k,grip(M@T.inverted())) for k,M in K.items()])
S=Matrix.Translation(-EYE); ks=[]
for k,M in K.items():
    e=bpy.data.objects.new("K_"+k,None); bpy.context.scene.collection.objects.link(e); e.matrix_world=S@M@T.inverted()@S.inverted(); ks.append(e)
for o in [a,b]+AR: shift(o,Matrix.Translation(-EYE)) if o.data.shape_keys else o.data.transform(Matrix.Translation(-EYE))

import itertools
bpy.context.view_layer.update()
for i,k in enumerate(K):
    m=a.data.copy(); a.data.transform(ks[i].matrix_world); shots([a]+AR,BILDER+"/n%d_"%i,("ArmR:"+k,)); a.data=m
export10([a,b]+AR+ks,OUT+"fp_axe.glb"); a.name="x1"; b.name="x2"; w[0].name="Axe"; w[1].name="Axe2"; export10(w,OUT+"axe.glb"); print("DONE")
