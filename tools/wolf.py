# Wolf oder Rentier aus weich verschmolzenen Kapseln, mit Knochen und Gewichten: python3 tools/wolf.py <Projektordner> [ren]
import sys,numpy as np,bpy
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter
P=sys.argv[1]; REN="ren" in sys.argv[2:]; V=np.array
# Blender-Achsen: x Seite, y nach vorn, z nach oben (in Godot blickt er damit nach -z)
def both(n,a,b,ra,rb): return [(n+"_l",V([-a[0],a[1],a[2]]),V([-b[0],b[1],b[2]]),ra,rb),(n+"_r",V(a),V(b),ra,rb)]
C=[("spine",V([0,-.05,.66]),V([0,.12,.65]),.128,.15),("chest",V([0,.14,.63]),V([0,.36,.62]),.165,.172),("chest",V([0,.30,.70]),V([0,.40,.74]),.11,.10),("hips",V([0,-.16,.665]),V([0,-.38,.655]),.118,.118),
 ("neck",V([0,.40,.72]),V([0,.62,.87]),.168,.118),("head",V([0,.66,.90]),V([0,.73,.91]),.098,.090),("head",V([0,.76,.885]),V([0,.925,.852]),.060,.038),("jaw",V([0,.74,.838]),V([0,.905,.815]),.040,.024),
 ("tail1",V([0,-.46,.67]),V([0,-.62,.55]),.042,.075),("tail2",V([0,-.62,.55]),V([0,-.76,.34]),.075,.022)]
C+=both("head",(.052,.655,.965),(.074,.635,1.065),.040,.008)
C+=both("fa",(.085,.34,.60),(.105,.24,.43),.092,.058)+both("fb",(.105,.24,.43),(.10,.29,.19),.054,.034)+both("fc",(.10,.29,.19),(.10,.31,.05),.033,.032)+both("fc",(.10,.31,.035),(.10,.365,.026),.041,.034)
C+=both("ha",(.080,-.34,.61),(.105,-.25,.40),.118,.074)+both("hb",(.105,-.25,.40),(.10,-.47,.235),.068,.036)+both("hc",(.10,-.47,.235),(.10,-.43,.05),.036,.031)+both("hc",(.10,-.43,.035),(.10,-.375,.026),.041,.034)
U=.12 if REN else 0   # Rentier: laengere Beine, Rumpf sitzt hoeher
if REN:
    C=[("spine",V([0,-.05,.78]),V([0,.12,.78]),.150,.160),("chest",V([0,.12,.76]),V([0,.32,.755]),.168,.165),("chest",V([0,.28,.85]),V([0,.36,.88]),.085,.080),("hips",V([0,-.16,.79]),V([0,-.36,.795]),.145,.125),
     ("neck",V([0,.36,.84]),V([0,.58,1.03]),.135,.080),("neck",V([0,.40,.76]),V([0,.55,.93]),.085,.055),("head",V([0,.60,1.06]),V([0,.68,1.04]),.066,.062),("head",V([0,.70,1.03]),V([0,.90,.955]),.054,.040),("head",V([0,.88,.955]),V([0,.915,.94]),.040,.036),("jaw",V([0,.70,.995]),V([0,.885,.925]),.030,.022),
     ("tail1",V([0,-.45,.84]),V([0,-.51,.78]),.030,.034),("tail2",V([0,-.51,.78]),V([0,-.55,.71]),.034,.014)]
    C+=both("head",(.050,.585,1.08),(.150,.555,1.105),.026,.010)
    C+=both("fa",(.080,.30,.72),(.095,.24,.53),.080,.046)+both("fb",(.095,.24,.53),(.090,.27,.27),.040,.026)+both("fc",(.090,.27,.27),(.090,.28,.06),.024,.026)+both("fc",(.090,.28,.045),(.090,.32,.028),.034,.030)
    C+=both("ha",(.080,-.32,.74),(.100,-.24,.52),.115,.060)+both("hb",(.100,-.24,.52),(.092,-.42,.30),.050,.028)+both("hc",(.092,-.42,.30),(.092,-.39,.06),.027,.027)+both("hc",(.092,-.39,.045),(.092,-.35,.028),.034,.030)
h=.0085; lo=V([-.24,-.86,-.03]); hi=V([.24,1.02,1.12+U]); ax=[np.arange(lo[i],hi[i],h) for i in range(3)]; X=np.stack(np.meshgrid(*ax,indexing='ij'),-1).astype(np.float32)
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
amt=(.45 if REN else 1)*np.clip((z-.36-U)/.22,0,1)*np.clip((.74-y)/.1,0,1)*(1+.9*np.exp(-((y-.45)/.2)**2)); D-=.0040*amt*N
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
if REN:
    for n,(a,b,p) in list(B.items()):
        if n[1:2] not in "abc" or n[0] not in "fh": B[n]=((a[0],a[1],a[2]+U),(b[0],b[1],b[2]+U),p)
    B["neck"]=((0,.36,.84),(0,.58,1.03),"chest"); B["head"]=((0,.59,1.05),(0,.90,.96),"neck"); B["jaw"]=((0,.69,1.0),(0,.88,.925),"head"); B["tail1"]=((0,-.44,.84),(0,-.51,.78),"hips"); B["tail2"]=((0,-.51,.78),(0,-.56,.70),"tail1")
    for s,x in(("l",-1),("r",1)):
        for n,a,b,p in(("fa",(.085,.30,.72),(.095,.24,.53),"chest"),("fb",(.095,.24,.53),(.09,.27,.27),"fa"),("fc",(.09,.27,.27),(.09,.31,.03),"fb"),("ha",(.08,-.32,.74),(.10,-.24,.52),"hips"),("hb",(.10,-.24,.52),(.092,-.42,.30),"ha"),("hc",(.092,-.42,.30),(.092,-.37,.03),"hb")):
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
from mathutils import Matrix,Vector
def eyes(bm):
    for s in(-1,1): bmesh.ops.create_uvsphere(bm,u_segments=10,v_segments=8,radius=.0125,matrix=Matrix.Translation((s*.056,.797,.922)))
def teeth(z,s0):
    def f(bm):
        for s in(-1,1):
            for i,(y,l) in enumerate(((.925,.030),(.905,.016),(.885,.013),(.86,.013),(.835,.012))): bmesh.ops.create_cone(bm,segments=6,radius1=.0055,radius2=.0004,depth=l,matrix=Matrix.Translation((s*(.017+.012*i/2),y-(.02 if s0>0 else 0),z+s0*l/2))@(Matrix.Rotation(0 if s0>0 else 3.14159,4,'X')))
    return f
def antlers(bm):
    def tube(a,b,ra,rb):
        a,b=Vector(a),Vector(b); d=b-a; m=Matrix.Translation((a+b)/2)@d.to_track_quat('Z','Y').to_matrix().to_4x4(); bmesh.ops.create_cone(bm,cap_ends=True,segments=7,radius1=ra,radius2=rb,depth=d.length*1.04,matrix=m)
    for s in(-1,1):
        L=[(.035,.60,1.11),(.10,.52,1.22),(.20,.42,1.36),(.25,.40,1.50),(.22,.47,1.64),(.17,.55,1.72)]; q=[(s*x,y,z) for x,y,z in L]; r=[.017,.015,.0135,.012,.010,.007]
        for i in range(5): tube(q[i],q[i+1],r[i],r[i+1])
        tube(q[5],(s*.13,.63,1.77),.007,.002); tube(q[4],(s*.27,.54,1.75),.007,.002); tube(q[3],(s*.31,.47,1.60),.008,.002); tube(q[2],(s*.24,.32,1.42),.008,.002)
        tube(q[0],(s*.055,.72,1.17),.011,.009); tube((s*.055,.72,1.17),(s*.045,.79,1.24),.009,.002); tube((s*.055,.72,1.17),(s*.075,.79,1.18),.008,.002); tube(q[1],(s*.14,.62,1.31),.010,.007); tube((s*.14,.62,1.31),(s*.13,.69,1.38),.007,.002)
def deer_eyes(bm):
    for s in(-1,1): bmesh.ops.create_uvsphere(bm,u_segments=10,v_segments=8,radius=.014,matrix=Matrix.Translation((s*.053,.685,1.062)))
def nose(bm): bmesh.ops.create_uvsphere(bm,u_segments=12,v_segments=8,radius=.030,matrix=Matrix.Translation((0,.938,.948)))
ob=[o,extra("Eyes","head",deer_eyes),extra("Antlers","head",antlers),extra("Nose","head",nose)] if REN else [o,extra("Eyes","head",eyes),extra("Teeth","head",teeth(.835,-1)),extra("TeethJ","jaw",teeth(.832,1))]
for q in ob: q.parent=ao; m=q.modifiers.new("a","ARMATURE"); m.object=ao
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=P+("/assets/models/ren.glb" if REN else "/assets/models/wolf.glb"),export_format='GLB',export_yup=True,export_animations=False,export_skins=True)
print("Punkte",len(me.vertices),"Flaechen",len(me.polygons))
