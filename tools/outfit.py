# Winterausruestung fuer Mitspieler, auf das vorhandene Skelett gebaut; legt die Teile zu human.glb dazu
import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import bpy,bmesh,math,random
from mathutils import Vector,Matrix,noise
bpy.ops.wm.open_mainfile(filepath=HERE+"/human.blend")
arm=bpy.data.objects["Armature"]; body=bpy.data.objects["Body"]
J={b.name:(arm.matrix_world@b.head_local) for b in arm.data.bones}; 
for k in("pelvis","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","lowerarm_l","hand_l","thigh_l","calf_l","foot_l","ball_l"): print("J",k,[round(x,3) for x in J[k]])
def mat(n,c):
    m=bpy.data.materials.new("M_"+n); m.use_nodes=True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*c,1); m.diffuse_color=(*c,1); return m
def tube(bm,pts,seg=20):
    """pts: [(Mitte, rx, ry)]; Querschnitte senkrecht zur Laufrichtung, Enden rund"""
    rings=[]; n=len(pts)
    for i,(c,rx,ry) in enumerate(pts):
        c=Vector(c); d=(Vector(pts[min(i+1,n-1)][0])-Vector(pts[max(i-1,0)][0])).normalized(); a=Vector((1,0,0)) if abs(d.x)<.7 else Vector((0,1,0)); v=d.cross(a).normalized(); u=v.cross(d).normalized()
        if abs(d.x)<.7: ex,ey=u,v
        else: ex,ey=u,v
        rings.append([bm.verts.new(c+ex*rx*math.cos(t)+ey*ry*math.sin(t)) for t in [k*math.tau/seg for k in range(seg)]])
    for a,b in zip(rings,rings[1:]):
        for k in range(seg): bm.faces.new((a[k],a[(k+1)%seg],b[(k+1)%seg],b[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
def ball(bm,c,r): 
    m=Matrix.Translation(c)@Matrix.Diagonal((*r,1)); bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=14,radius=1,matrix=m)
def box(bm,c,s,rot=None):
    m=Matrix.Translation(c)@((rot or Matrix()).to_4x4())@Matrix.Diagonal((*s,1)); bmesh.ops.create_cube(bm,size=1,matrix=m)
def finish(name,build,col,vox=.011,smooth=5,disp=None,cut=None,bone=None,ratio=1.0,flat=False):
    bm=bmesh.new(); build(bm); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    def app(m): bpy.ops.object.modifier_apply(modifier=m.name)
    if vox:
        m=o.modifiers.new("R","REMESH"); m.mode='VOXEL'; m.voxel_size=vox; app(m)
        m=o.modifiers.new("S","SMOOTH"); m.factor=.5; m.iterations=smooth; app(m)
    if cut or disp:
        bm=bmesh.new(); bm.from_mesh(o.data)
        for co,no in cut or []: bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=Vector(co),plane_no=Vector(no),clear_outer=True)
        bm.normal_update()
        if disp:
            nn=[(v,v.normal.copy(),disp(v.co)) for v in bm.verts]
            for v,n,d in nn: v.co+=n*d
        bm.to_mesh(o.data); bm.free()
    if ratio<1: m=o.modifiers.new("d",'DECIMATE'); m.ratio=ratio; app(m)
    for p in o.data.polygons: p.use_smooth=not flat
    o.data.materials.append(mat(name,col))
    if bone:
        for b,w in bone.items(): o.vertex_groups.new(name=b).add(range(len(o.data.vertices)),w,'REPLACE')
    else:
        m=o.modifiers.new("D","DATA_TRANSFER"); m.object=body; m.use_vert_data=True; m.data_types_verts={'VGROUP_WEIGHTS'}; m.vert_mapping='POLYINTERP_NEAREST'; bpy.ops.object.datalayout_transfer(modifier="D"); app(m)
        for it in range(2): bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_smooth(group_select_mode='ALL',factor=.5,repeat=6); bpy.ops.object.mode_set(mode='OBJECT')
        bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    o.parent=arm; mm=o.modifiers.new("Armature","ARMATURE"); mm.object=arm; print("O",name,len(o.data.vertices)); return o
P=J["pelvis"]; N=J["neck_01"]; H=J["Head"]; ys=J["spine_02"].y
def fold(p,a,f): return a*noise.noise(Vector((p.x*f,p.y*f,p.z*f*2.2)))
# ---- Daunenparka: Rumpf bis zum Oberschenkel, Aermel, Quersteppung
ztop=N.z+.02; zhem=J["thigh_l"].z-.20
def coat(bm):
    zs=[(zhem,.212,.178,.032),(zhem+.10,.212,.180,.034),(J["pelvis"].z+.02,.200,.170,.028),(J["spine_02"].z,.190,.155,.006),(J["spine_03"].z,.205,.158,-.008),(J["spine_03"].z+.12,.205,.150,-.005),(N.z-.05,.150,.118,.0),(N.z+.02,.098,.095,.0)]
    tube(bm,[((0,ys+.005+dy,z),rx,ry) for z,rx,ry,dy in zs],28)
    for s in(1,-1):
        a=J["upperarm_l"]; b=J["lowerarm_l"]; c=J["hand_l"]; f=lambda v,k=0:(v.x*s,v.y,v.z)
        i=Vector((.07,a.y,a.z-.02)); tube(bm,[(f(i),.10,.10),(f(a),.094,.098),(f(a.lerp(b,.5)),.082,.086),(f(b),.080,.086),(f(b.lerp(c,.30)),.078,.086),(f(b.lerp(c,.60)),.070,.074),(f(b.lerp(c,.80)),.062,.064),(f(b.lerp(c,.95)),.054,.056)],20)
def quilt(p):
    ax=abs(p.x); q=.078
    if ax>.235: t=(ax-.235)/q; amp=.0085
    else: t=(p.z-zhem-.03)/q; amp=.0095
    w=abs(math.sin(math.pi*t))**.55*amp-.004
    if p.z<zhem+.03 and ax<.235: w=.004
    k=1.0
    if ax<.235 and p.y<ys and ax<.022: k=0; w=-.002   # Reissverschluss
    return w+fold(p,.007,9)
finish("Coat",coat,(.12,.14,.10),disp=quilt,vox=.0095,smooth=4,ratio=.5,cut=[((0,0,zhem),(0,0,-1)),((0,0,ztop),(0,0,1)),((J["hand_l"].x-.012,0,0),(1,0,0)),((-J["hand_l"].x+.012,0,0),(-1,0,0))])
# Kapuze liegt im Nacken, Fellrand
finish("Hood",lambda bm:(tube(bm,[((.115*math.cos(t),ys+.028-.112*math.sin(t),N.z+.045-.035*math.sin(t)),.040,.046) for t in [math.radians(x) for x in range(-65,250,15)]],14),ball(bm,(0,ys+.115,N.z-.005),(.115,.062,.105))),(.12,.14,.10),disp=lambda p:fold(p,.010,14),smooth=4,ratio=.5,bone={"spine_03":.75,"neck_01":.25})
finish("Fur",lambda bm:tube(bm,[((.118*math.cos(t),ys+.022-.118*math.sin(t),N.z+.085-.030*math.sin(t)),.019,.021) for t in [math.radians(x) for x in range(-70,255,12)]],10),(.25,.2,.14),disp=lambda p:.010*noise.noise(p*70)+.006*noise.noise(p*33),vox=.006,smooth=1,ratio=.55,bone={"spine_03":.7,"neck_01":.3})
# ---- Hose
def pants(bm):
    tube(bm,[((0,ys+.022,P.z+.10),.165,.135),((0,ys+.034,P.z-.02),.172,.142),((0,ys+.036,P.z-.10),.165,.135)],24)
    for s in(1,-1):
        a=J["thigh_l"]; b=J["calf_l"]; c=J["foot_l"]; f=lambda v:(v.x*s,v.y,v.z)
        tube(bm,[(f(a+Vector((-.01,0,.02))),.098,.108),(f(a.lerp(b,.35)),.094,.100),(f(a.lerp(b,.75)),.080,.086),(f(b),.076,.082),(f(b.lerp(c,.35)),.078,.086),(f(b.lerp(c,.62)),.074,.080),(f(b.lerp(c,.78)),.066,.070)],20)
def pf(p):
    kn=math.exp(-((p.z-J["calf_l"].z)/.10)**2)+.8*math.exp(-((p.z-J["foot_l"].z-.17)/.09)**2); return fold(p,.010+.010*kn,8)+.0045*kn*math.sin(p.z*95+3*noise.noise(p*6))
finish("Trousers",pants,(.08,.08,.075),disp=pf,vox=.011,smooth=5,ratio=.55)
# ---- Stiefel mit Sohle und Fellstulpe
def boots(bm):
    for s in(1,-1):
        c=J["foot_l"]; b=J["ball_l"]; k=J["calf_l"]; x=c.x*s; bx=b.x*s; dy=b.y-c.y
        tube(bm,[((x,c.y,c.z+.17),.074,.080),((x,c.y,c.z+.06),.066,.074),((x,c.y+.008,c.z-.01),.060,.078),((x,c.y+.012,.045),.050,.080)],18)
        tube(bm,[((x,c.y+.075,.052),.040,.036),((x,c.y+.03,.060),.050,.050),((x+(bx-x)*.5,c.y+dy*.5,.062),.052,.054),((bx,b.y,.050),.056,.044),((bx,b.y-.065,.045),.048,.036),((bx,b.y-.098,.042),.026,.026)],18)
finish("Boots2",boots,(.06,.045,.035),disp=lambda p:fold(p,.005,22),vox=.008,smooth=3,ratio=.5,cut=[((0,0,.022),(0,0,-1))])
def soles(bm):
    for s in(1,-1):
        c=J["foot_l"]; b=J["ball_l"]; x=c.x*s; bx=b.x*s; pts=[(c.y+.105,.036,x),(c.y+.07,.052,x),(c.y,.053,x),((c.y+b.y)/2,.050,(x+bx)/2),(b.y,.059,bx),(b.y-.06,.052,bx),(b.y-.103,.030,bx)]
        rows=[[(xx-w,y),(xx+w,y)] for y,w,xx in pts]; v0=[[bm.verts.new((q[0],q[1],z)) for q in r] for r in rows for z in(0.0,)]; v1=[[bm.verts.new((q[0],q[1],.030)) for q in r] for r in rows]
        for i in range(len(rows)-1):
            a,b2,c2,d=v0[i],v0[i+1],v1[i],v1[i+1]
            for f in((a[0],a[1],b2[1],b2[0]),(c2[0],d[0],d[1],c2[1]),(a[0],b2[0],d[0],c2[0]),(a[1],c2[1],d[1],b2[1])): bm.faces.new(f)
        bm.faces.new((v0[0][0],v1[0][0],v1[0][1],v0[0][1])); bm.faces.new((v0[-1][0],v0[-1][1],v1[-1][1],v1[-1][0]))
finish("Soles",soles,(.02,.02,.02),vox=0,flat=True)
def cuffs(bm):
    for s in(1,-1):
        c=J["foot_l"]; ball_=[((c.x*s+.074*math.cos(t),c.y+.080*math.sin(t),c.z+.178),.018,.024) for t in [k*math.tau/16 for k in range(17)]]; tube(bm,ball_,10)
finish("Cuffs",cuffs,(.25,.2,.14),disp=lambda p:.008*noise.noise(p*70)+.004*noise.noise(p*33),vox=.007,smooth=1,ratio=.6)
# ---- Handschuhe: vorhandene, am Handgelenk gekuerzt und dicker
g=bpy.data.objects["Gloves"].copy(); g.data=g.data.copy(); g.name="Gloves2"; bpy.context.scene.collection.objects.link(g); bm=bmesh.new(); bm.from_mesh(g.data); bm.normal_update()
for v in bm.verts: v.co+=v.normal*.0045
bmesh.ops.delete(bm,geom=[v for v in bm.verts if abs(v.co.x)<J["hand_l"].x-.05],context='VERTS'); bm.to_mesh(g.data); bm.free()
# ---- Fellmuetze mit Ohrenklappen, Schneebrille
hc=Vector((0,H.y-.012,H.z+.095))
def hat(bm):
    ball(bm,hc+Vector((0,.012,.050)),(.106,.124,.082))
finish("Hat2",hat,(.16,.10,.07),disp=lambda p:fold(p,.004,20),cut=[(hc+Vector((0,0,.035)),(0,.10,-1))],bone={"Head":1.0},ratio=.5)
def hatfur(bm):
    tube(bm,[((.100*math.cos(t),hc.y+.012+.118*math.sin(t),hc.z+.052-.010*math.sin(t)),.018,.034) for t in [k*math.tau/22 for k in range(23)]],10)
    for s in(1,-1): tube(bm,[((s*.098,hc.y+.028,hc.z+.03),.034,.017),((s*.098,hc.y+.022,hc.z-.02),.036,.017),((s*.090,hc.y+.008,hc.z-.068),.030,.015),((s*.080,hc.y+.0,hc.z-.095),.016,.011)],12)
finish("HatFur",hatfur,(.25,.2,.14),disp=lambda p:.009*noise.noise(p*70)+.005*noise.noise(p*33),vox=.006,smooth=1,bone={"Head":1.0},ratio=.5)
def beard(bm):
    # Bart: Bogen am Kiefer, Kinn, Schnurrbart
    tube(bm,[((.082*math.sin(t),hc.y+.022-.098*math.cos(t),hc.z-.062-.026*math.cos(t)),.020,.034) for t in [math.radians(x) for x in range(-78,79,13)]],10)
    ball(bm,(0,hc.y-.078,hc.z-.112),(.046,.030,.050)); tube(bm,[((x,hc.y-.108+abs(x)*.35,hc.z-.040-abs(x)*.35),.011,.010) for x in (-.045,-.025,0,.025,.045)],8)
finish("Beard",beard,(.3,.27,.23),disp=lambda p:.007*noise.noise(p*60)+.005*noise.noise(Vector((p.x*90,p.y*90,p.z*18))),vox=.005,smooth=1,bone={"Head":1.0},ratio=.5)
def lens(bm):
    pts=[]; 
    for k in range(13):
        t=math.radians(-62+k*124/12); w=.030*(1-.35*max(0,1-abs(k-6)/1.2)*.5); pts.append(((.088*math.sin(t),hc.y+.012-.106*math.cos(t),hc.z+.005),.009,w))
    tube(bm,pts,12)
finish("Lens",lens,(.02,.02,.03),vox=.005,smooth=2,bone={"Head":1.0},ratio=.5)
def strap(bm): tube(bm,[((.096*math.cos(t),hc.y+.010+.114*math.sin(t),hc.z+.008),.004,.015) for t in [math.radians(x) for x in range(-52,233,15)]],8)
finish("Strap",strap,(.03,.03,.03),vox=0,bone={"Head":1.0})
# ---- Rucksack mit Schlafrolle, Guertel mit Taschen
bz=J["spine_03"].z-.03; by=ys+.235
def pack(bm):
    box(bm,(0,by,bz),(.29,.15,.40)); box(bm,(0,by+.085,bz-.07),(.21,.06,.20)); box(bm,(0,by+.01,bz+.215),(.27,.16,.05))
    for s in(1,-1): box(bm,(s*.165,by,bz-.08),(.06,.11,.20))
finish("Pack",pack,(.10,.09,.06),vox=.012,smooth=9,disp=lambda p:fold(p,.010,10),bone={"spine_03":.6,"spine_02":.4},ratio=.5)
def roll(bm):
    pts=[((x,by+.0,bz+.292),.062*(1-.12*(abs(math.sin(x*28))>.96)),.062) for x in [-.20+i*.40/16 for i in range(17)]]; tube(bm,pts,16)
finish("Roll",roll,(.14,.12,.09),vox=.009,smooth=2,disp=lambda p:fold(p,.006,16),bone={"spine_03":1.0},ratio=.5)
def belts(bm):
    z=P.z+.045; tube(bm,[((.212*math.cos(t),ys+.032+.186*math.sin(t),z),.006,.022) for t in [k*math.tau/28 for k in range(29)]],6)
    for x,y,s in((.12,-.140,1),(-.13,-.137,1),(.208,.0,2)): box(bm,(x,ys+y,z-.03),(.075,.05,.10) if s==1 else (.05,.085,.12))
finish("Belt",belts,(.05,.04,.03),vox=0,bone={"pelvis":.5,"spine_01":.5})
def straps(bm):
    for s in(1,-1): tube(bm,[((s*.115,by-.07,bz+.17),.026,.007),((s*.120,ys+.05,bz+.248),.026,.007),((s*.125,ys-.08,bz+.215),.026,.007),((s*.128,ys-.166,bz+.09),.026,.007),((s*.132,ys-.172,bz-.05),.026,.007),((s*.170,ys-.12,bz-.15),.026,.007),((s*.185,ys+.06,bz-.17),.026,.007),((s*.13,by-.07,bz-.17),.026,.007)],8)
finish("Straps",straps,(.05,.045,.03),vox=0,bone={"spine_03":.55,"spine_02":.45})
bpy.ops.wm.save_as_mainfile(filepath=HERE+"/human2.blend")
bpy.ops.object.select_all(action='SELECT')
for o in bpy.data.objects:
    if o.type not in('MESH','ARMATURE'): o.select_set(False)
bpy.ops.export_scene.gltf(filepath=ROOT+"/assets/models/human.glb",export_format='GLB',export_image_format='JPEG',export_yup=True,export_animations=False,use_selection=True)
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='MATERIAL'; sc.display.shading.show_cavity=True
new="Beard Coat Hood Fur Trousers Boots2 Soles Cuffs Hat2 HatFur Lens Strap Pack Roll Belt Straps Gloves2 BodyP Mask".split()
for o in bpy.data.objects:
    if o.type=='MESH': o.hide_render=o.name not in new
cam=bpy.data.objects.new("cc",bpy.data.cameras.new("cc")); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=2.05; sc.render.resolution_x=640; sc.render.resolution_y=640
for i,a in enumerate((0,40,180)):
    r=math.radians(a); cam.location=(4*math.sin(r),-4*math.cos(r),.95); cam.rotation_euler=(math.pi/2,0,r); sc.render.filepath=BILDER+f"/h{i}.png"; bpy.ops.render.render(write_still=True)
