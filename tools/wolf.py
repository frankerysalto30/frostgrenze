# Wolf aus weich verschmolzenen Kapseln, mit Knochen und Gewichten: python3 tools/wolf.py <Projektordner>
import sys,numpy as np,bpy
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter
P=sys.argv[1]; V=np.array
# Blender-Achsen: x Seite, y nach vorn, z nach oben (in Godot blickt er damit nach -z)
def both(n,a,b,ra,rb): return [(n+"_l",V([-a[0],a[1],a[2]]),V([-b[0],b[1],b[2]]),ra,rb),(n+"_r",V(a),V(b),ra,rb)]
C=[("spine",V([0,-.05,.66]),V([0,.12,.65]),.128,.15),("chest",V([0,.14,.63]),V([0,.36,.62]),.165,.172),("chest",V([0,.30,.70]),V([0,.40,.74]),.11,.10),("hips",V([0,-.16,.665]),V([0,-.38,.655]),.118,.118),
 ("neck",V([0,.40,.72]),V([0,.62,.87]),.168,.118),("head",V([0,.66,.90]),V([0,.73,.91]),.098,.090),("head",V([0,.76,.885]),V([0,.925,.852]),.060,.038),("jaw",V([0,.74,.838]),V([0,.905,.815]),.040,.024),
 ("tail1",V([0,-.46,.67]),V([0,-.62,.55]),.042,.075),("tail2",V([0,-.62,.55]),V([0,-.76,.34]),.075,.022)]
C+=both("head",(.052,.655,.965),(.074,.635,1.065),.040,.008)
C+=both("fa",(.085,.34,.60),(.105,.24,.43),.092,.058)+both("fb",(.105,.24,.43),(.10,.29,.19),.054,.034)+both("fc",(.10,.29,.19),(.10,.31,.05),.033,.032)+both("fc",(.10,.31,.035),(.10,.365,.026),.041,.034)
C+=both("ha",(.080,-.34,.61),(.105,-.25,.40),.118,.074)+both("hb",(.105,-.25,.40),(.10,-.47,.235),.068,.036)+both("hc",(.10,-.47,.235),(.10,-.43,.05),.036,.031)+both("hc",(.10,-.43,.035),(.10,-.375,.026),.041,.034)
h=.0085; lo=V([-.24,-.86,-.03]); hi=V([.24,1.02,1.12]); ax=[np.arange(lo[i],hi[i],h) for i in range(3)]; X=np.stack(np.meshgrid(*ax,indexing='ij'),-1).astype(np.float32)
def cone(X,a,b,ra,rb):
    ab=b-a; t=np.clip(((X-a)@ab)/(ab@ab),0,1); return np.linalg.norm(X-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
D=None; k=.028
for n,a,b,ra,rb in C:
    if n=="jaw": continue
    d=cone(X,a.astype(np.float32),b.astype(np.float32),ra,rb); kk=.012 if n.startswith(("head","fc","hc")) else k
    if D is None: D=d
    else: q=np.clip(.5+.5*(D-d)/kk,0,1); D=D+(d-D)*q-kk*q*(1-q)
n_=[c for c in C if c[0]=="jaw"][0]; J=cone(X,n_[1].astype(np.float32),n_[2].astype(np.float32),n_[3],n_[4]); D=np.minimum(D,J)
# struppiges Fell: grobe Straehnen, am Nacken und Ruecken am staerksten, an Pfoten und Schnauze gar nicht
rng=np.random.default_rng(3); N=gaussian_filter(rng.standard_normal(D.shape).astype(np.float32),(1.6,7,1.6)); N/=N.std(); z=X[...,2]; y=X[...,1]
amt=np.clip((z-.36)/.22,0,1)*np.clip((.74-y)/.1,0,1)*(1+.9*np.exp(-((y-.45)/.2)**2)); D-=.0040*amt*N
v,f,nr,_=marching_cubes(D,0,spacing=(h,)*3); v=v+lo; f=f[:,::-1]
me=bpy.data.meshes.new("Wolf"); bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new("Wolf"); me.from_pydata(v.tolist(),[],f.tolist()); o=bpy.data.objects.new("Wolf",me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
# aussen liegende Flaechen sicherstellen
import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
m=o.modifiers.new("d","DECIMATE"); m.ratio=9000/len(f); bpy.ops.object.modifier_apply(modifier="d")
for p in me.polygons: p.use_smooth=True
B={"root":((0,-.1,.66),(0,0,.66),None),"hips":((0,-.12,.66),(0,-.40,.66),"root"),"spine":((0,-.12,.66),(0,.12,.65),"root"),"chest":((0,.12,.65),(0,.40,.70),"spine"),"neck":((0,.40,.72),(0,.63,.88),"chest"),"head":((0,.63,.88),(0,.95,.85),"neck"),"jaw":((0,.72,.845),(0,.91,.815),"head"),"tail1":((0,-.44,.68),(0,-.62,.55),"hips"),"tail2":((0,-.62,.55),(0,-.76,.34),"tail1")}
for s,x in(("l",-1),("r",1)):
    for n,a,b,p in(("fa",(.09,.34,.60),(.105,.24,.43),"chest"),("fb",(.105,.24,.43),(.10,.29,.19),"fa"),("fc",(.10,.29,.19),(.10,.36,.03),"fb"),("ha",(.08,-.34,.61),(.105,-.25,.40),"hips"),("hb",(.105,-.25,.40),(.10,-.47,.235),"ha"),("hc",(.10,-.47,.235),(.10,-.40,.03),"hb")):
        B[n+"_"+s]=((x*a[0],a[1],a[2]),(x*b[0],b[1],b[2]),p if p in("chest","hips") else p+"_"+s)
ar=bpy.data.armatures.new("Skel"); ao=bpy.data.objects.new("Skel",ar); bpy.context.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
for n,(a,b,p) in B.items(): e=ar.edit_bones.new(n); e.head=a; e.tail=b; e.roll=0; e.parent=ar.edit_bones[p] if p else None
bpy.ops.object.mode_set(mode='OBJECT')
co=V([x.co[:] for x in me.vertices]); names=[c[0] for c in C]; dist={}
for n,a,b,ra,rb in C:
    q=n if n in B else n[:-2]
    dist[q]=np.minimum(dist.get(q,9e9),np.maximum(cone(co,a,b,ra,rb),0)+.004)
W=np.stack([dist[n]**-2.2 if n in dist else np.zeros(len(co)) for n in B],1)
for i,n in enumerate(B):   # Gewichte nicht auf die andere Seite uebergreifen lassen
    if n.endswith("_l"): W[co[:,0]>.01,i]=0
    if n.endswith("_r"): W[co[:,0]<-.01,i]=0
idx=np.argsort(-W,1)[:,:4]; ww=np.take_along_axis(W,idx,1); ww/=ww.sum(1,keepdims=True)
vg=[o.vertex_groups.new(name=n) for n in B]
for i in range(len(co)):
    for j in range(4):
        if ww[i,j]>.02: vg[idx[i,j]].add([i],float(ww[i,j]),'REPLACE')
def mat(n): x=bpy.data.materials.new(n); return x
me.materials.append(mat("Fur"))
def extra(name,bone,mk):
    bm=bmesh.new(); mk(bm); e=bpy.data.meshes.new(name); bm.to_mesh(e); bm.free(); e.materials.append(mat(name)); q=bpy.data.objects.new(name,e); bpy.context.collection.objects.link(q); g=q.vertex_groups.new(name=bone); g.add(list(range(len(e.vertices))),1.0,'REPLACE'); return q
from mathutils import Matrix
def eyes(bm):
    for s in(-1,1): bmesh.ops.create_uvsphere(bm,u_segments=10,v_segments=8,radius=.0125,matrix=Matrix.Translation((s*.056,.797,.922)))
def teeth(z,s0):
    def f(bm):
        for s in(-1,1):
            for i,(y,l) in enumerate(((.925,.030),(.905,.016),(.885,.013),(.86,.013),(.835,.012))): bmesh.ops.create_cone(bm,segments=6,radius1=.0055,radius2=.0004,depth=l,matrix=Matrix.Translation((s*(.017+.012*i/2),y-(.02 if s0>0 else 0),z+s0*l/2))@(Matrix.Rotation(0 if s0>0 else 3.14159,4,'X')))
    return f
ob=[o,extra("Eyes","head",eyes),extra("Teeth","head",teeth(.835,-1)),extra("TeethJ","jaw",teeth(.832,1))]
for q in ob: q.parent=ao; m=q.modifiers.new("a","ARMATURE"); m.object=ao
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=P+"/assets/models/wolf.glb",export_format='GLB',export_yup=True,export_animations=False,export_skins=True)
print("Punkte",len(me.vertices),"Flaechen",len(me.polygons))
