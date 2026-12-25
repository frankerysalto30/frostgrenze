# Gewehr (Poly Haven, CC0) mit Armen; Verschluss, Magazin, Zielfernrohr und beide Arme einzeln, Griffe als Formschluessel
import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import re
exec(open(HERE+"/fpv.py").read())
OUT=ROOT+"/assets/models/"
bpy.ops.wm.open_mainfile(filepath=HERE+"/human2.blend")
def take(path):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new=[o for o in bpy.data.objects if o not in old]
    for o in new:
        if o.type=='MESH': o.data=o.data.copy(); mw=o.matrix_world.copy(); o.parent=None; o.data.transform(mw); o.matrix_world=Matrix()
    return {o.name:o for o in new if o.type=='MESH'}
def decimate(o,r):
    m=o.modifiers.new("d",'DECIMATE'); m.ratio=r; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier="d")
def join(os,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os: o.select_set(True)
    bpy.context.view_layer.objects.active=os[0]; bpy.ops.object.join() if len(os)>1 else None; os[0].name=name; return os[0]
def arm(side,name,poses):
    """poses: [(Formname, Griff)], die erste ist die Grundform"""
    base=None
    for pn,ps in poses:
        got=hands({side:ps},"tmp")
        if base is None:
            base=got
            for o,q in zip(base,("Gloves","Parka")): o.name=f"{name}_{q}"; o.shape_key_add(name="Basis")
        else:
            for b,o in zip(base,got):
                k=b.shape_key_add(name=pn); assert len(o.data.vertices)==len(b.data.vertices)
                for i,v in enumerate(o.data.vertices): k.data[i].co=v.co
                bpy.data.objects.remove(o)
    return base
def shift(o,T):
    if o.data.shape_keys:
        for k in o.data.shape_keys.key_blocks:
            for p in k.data: p.co=T@p.co
    o.data.transform(T)
def pivot(o,c):
    """Drehpunkt setzen, Netz bleibt an Ort und Stelle"""
    o.data.transform(Matrix.Translation(-Vector(c))); o.location=Vector(c)
def export10(objs,path,back=True):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_animations=False,export_materials='EXPORT',export_image_format='NONE',export_morph_normal=True)
def shots(objs,path,keys=()):
    """Blick aus dem Auge und von der Seite; keys schaltet Formen"""
    for o in objs:
        if o.data.shape_keys:
            for k in o.data.shape_keys.key_blocks[1:]: k.value=1.0 if (o.name.split("_")[0]+":"+k.name) in keys else 0.0
    shot(objs,path)
if __name__=="__main__":
    RX,CY,GZ=-.125,-.77,1.535
    g=take(QUELLEN+"/ph/bolt_action_rifle_7_62/bolt_action_rifle_7_62.gltf"); N="bolt_action_rifle_7_62"
    main=g[N]; bpy.context.view_layer.objects.active=main; bpy.ops.object.select_all(action='DESELECT'); main.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
    mag=[];rest=[]
    for o in [o for o in bpy.data.objects if o.type=='MESH' and (o.name==N or o.name.startswith(N+"."))]:
        vs=[v.co for v in o.data.vertices]; lo=min(v.x for v in vs); hi=max(v.x for v in vs); zl=min(v.z for v in vs); zh=max(v.z for v in vs)
        (mag if lo>-.245 and hi<-.155 and zl<.012 and zh<.013 else rest).append(o)
    R=join(rest+[g[N+"_trigger"]],"Rifle"); M=join(mag,"Mag"); A=g[N+"_bolt_a"]; A.name="Bolt"; B=g[N+"_bolt_b"]; B.name="BoltBody"; S=g[N+"_scope"]; S.name="Scope"; W=g[N+"_wrap"]; W.name="Wrap"; L=g[N+"_bullet_54mm"]; L.name="Round"
    print("MAG",len(M.data.polygons),"REST",len(R.data.polygons)); decimate(S,.5)
    parts=[R,M,A,B,S,W,L]
    # Weltmodell: Lauf nach -Y, Ursprung am Griff
    world=[]
    for o in [R,M,A,B,S,W]:
        c=o.copy(); c.data=o.data.copy(); bpy.context.scene.collection.objects.link(c); world.append(c)
    rot=Matrix.Rotation(-math.pi/2,4,'Z')
    scp=[world[4],world[5]]; wr=join([world[0],world[1],world[2],world[3]],"W"); decimate(wr,.45); decimate(scp[1],.4); decimate(scp[0],.5); sw=join(scp,"WScope")
    for o in (wr,sw): o.data.transform(rot@Matrix.Translation(Vector((.33,0,.01))))
    T=Matrix.Translation((RX,CY,GZ))@rot
    for o in parts: o.data.transform(T)
    P=lambda x,y,z: T@Vector((x,y,z))
    curl={"index":(28,38,20),"middle":(58,66,40),"ring":(62,70,42),"pinky":(64,70,42)}
    th=((10,0,32),(0,0,42),(0,0,36))
    grip=P(-.37,0,-.005)
    AR=arm('r',"ArmR",[("Grip",(grip+Vector((-.048,.075,-.035)),(.30,-.88,.02),(.92,.30,.10),curl,th,(-.55,.1,1.1))),
        ("Bolt",(P(-.262,-.045,.018)+Vector((-.035,.115,-.028)),(.18,-.95,.22),(.70,.20,.66),{"index":(35,55,30),"middle":(45,60,35),"ring":(55,65,40),"pinky":(60,65,40)},((0,10,35),(0,10,25),(0,0,15)),(-.55,.1,1.1)))])
    AL=arm('l',"ArmL",[("Hold",(P(-.02,0,.0)+Vector((.066,.045,-.058)),(-.60,-.72,.15),(-.10,.15,.97),(38,48,30),((0,10,55),(0,10,25),(0,10,20)),(.45,-.1,1.05))),
        ("Mag",(P(-.20,0,-.035)+Vector((.060,.070,-.050)),(-.55,-.70,.35),(-.62,.30,.70),(40,50,30),((0,10,40),(0,10,25),(0,10,15)),(.45,.0,1.05)))])
    objs=parts+AR+AL
    for o in objs: shift(o,Matrix.Translation(-EYE)) if o.data.shape_keys else o.data.transform(Matrix.Translation(-EYE))
    ax=P(-.237,0,.051)-EYE; pivot(A,ax); pivot(B,ax)
    vis=[o for o in objs if o not in (L,)]
    shots(vis,BILDER+"/m0_"); shots(vis,BILDER+"/m1_",("ArmR:Bolt","ArmL:Mag"))
    export10(objs,OUT+"fp_rifle.glb")
    for o in (wr,sw): o.name={"W":"Rifle","WScope":"Scope"}.get(o.name.split(".")[0],o.name)
    export10([wr,sw],OUT+"rifle.glb"); print("DONE")
