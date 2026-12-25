import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import bpy, math, sys
from mathutils import Vector, Matrix, Quaternion
S=QUELLEN+"/shooter-asset-library/assets/"
EYE=Vector((0,-.10,1.70))
def nmat(n,c,met=0,ro=.6):
    m=bpy.data.materials.get(n) or bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value=(*c,1); b.inputs["Metallic"].default_value=met; b.inputs["Roughness"].default_value=ro; return m
def R2(f0,p0,f1,p1):
    def fr(f,p):
        f=f.normalized(); p=(p-f*p.dot(f)).normalized(); return Matrix((f,p,f.cross(p))).transposed()
    return fr(f1,p1)@fr(f0,p0).inverted()
def rifle():
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=S+"weapons/q-guns50-shotgun-4.glb")
    new=[o for o in bpy.data.objects if o not in old]; ms=[o for o in new if o.type=='MESH']
    for o in ms:
        mw=o.matrix_world.copy(); o.parent=None; o.data.transform(mw); o.matrix_world=Matrix()
    for o in new:
        if o.type!='MESH': bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in ms: o.select_set(True)
    bpy.context.view_layer.objects.active=ms[0]
    if len(ms)>1: bpy.ops.object.join()
    return ms[0]
def norm(o,L,axis_long):
    vs=[v.co for v in o.data.vertices]
    lo=Vector([min(v[i] for v in vs) for i in range(3)]); hi=Vector([max(v[i] for v in vs) for i in range(3)])
    return lo,hi
def axe():
    import bmesh
    bm=bmesh.new()
    # handle: curved, along +Z, head at top
    n=14; ring=[]
    for i in range(n+1):
        t=i/n; z=t*.62; y=.018*math.sin(t*5.5)-.012*t; w=.0125+.006*(1-t)**6; d=.020+.010*(1-t)**8
        ring.append([bm.verts.new((w*math.cos(a),y+d*math.sin(a),z)) for a in [k*math.tau/10 for k in range(10)]])
    for a,b in zip(ring,ring[1:]):
        for k in range(10): bm.faces.new((a[k],a[(k+1)%10],b[(k+1)%10],b[k]))
    bm.faces.new(ring[0][::-1]); bm.faces.new(ring[-1])
    for f in bm.faces: f.material_index=0; f.smooth=True
    # head: loft sections along -Y (blade forward)
    sec=[(.055,.016,.030),(.035,.021,.032),(-.02,.021,.030),(-.05,.012,.030),(-.09,.007,.045),(-.125,.0035,.066),(-.142,.0003,.074)]
    pr=[]
    for y,w,h in sec:
        zc=.585-(.012 if y<-.05 else 0)
        pr.append([bm.verts.new(c) for c in((w,y,zc-h),(w,y,zc+h*.8),(-w,y,zc+h*.8),(-w,y,zc-h))])
    fs=[]
    for a,b in zip(pr,pr[1:]):
        for k in range(4): fs.append(bm.faces.new((a[k],b[k],b[(k+1)%4],a[(k+1)%4])))
    fs.append(bm.faces.new(pr[0])); fs.append(bm.faces.new(pr[-1][::-1]))
    for f in fs: f.material_index=1
    for f in fs[-6:-2]: f.material_index=2
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new("Axe"); bm.to_mesh(me); bm.free()
    for m in(nmat("GunWood",(.2,.1,.05)),nmat("GunMetal",(.05,.05,.05),1,.5),nmat("Edge",(.6,.6,.6),1,.25)): me.materials.append(m)
    o=bpy.data.objects.new("Axe",me); bpy.context.scene.collection.objects.link(o); return o
def hands(poses,name):
    arm=bpy.data.objects["Armature"]
    bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='POSE')
    for pb in arm.pose.bones: pb.matrix_basis=Matrix()
    for side,(wrist,fdir,pdir,curl,thumb,pole) in poses.items():
        s=1 if side=='l' else -1
        rest=arm.data.bones["hand_"+side].matrix_local.to_3x3()
        R=R2(Vector((s,0,0)),Vector((0,0,-1)),Vector(fdir),Vector(pdir))
        e=bpy.data.objects.new("t",None); bpy.context.scene.collection.objects.link(e)
        e.matrix_world=Matrix.Translation(wrist)@(R@rest).to_4x4()
        p=bpy.data.objects.new("p",None); bpy.context.scene.collection.objects.link(p); p.location=pole
        # analytic two-bone IK: set upper/lower world matrices
        ub=arm.data.bones["upperarm_"+side]; lb=arm.data.bones["lowerarm_"+side]; hb=arm.data.bones["hand_"+side]
        sh=ub.head_local.copy(); w=Vector(wrist); l1=(lb.head_local-ub.head_local).length; l2=(hb.head_local-lb.head_local).length
        d=(w-sh); 
        if d.length>l1+l2-.01: sh+=d.normalized()*(d.length-(l1+l2-.01)); d=w-sh
        L=d.length; a=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(0,l1*l1-a*a)); u=d.normalized(); pv=(Vector(pole)-sh); pv=(pv-u*pv.dot(u)).normalized()
        el=sh+u*a+pv*h
        def orient(b,h0,t1,restdir):
            q=restdir.rotation_difference((t1-h0)); return Matrix.Translation(h0)@(q.to_matrix()@b.matrix_local.to_3x3()).to_4x4()
        for b,m in((ub,orient(ub,sh,el,lb.head_local-ub.head_local)),(lb,orient(lb,el,w,hb.head_local-lb.head_local)),(hb,e.matrix_world)):
            arm.pose.bones[b.name].matrix=m; bpy.context.view_layer.update()
        ax=Vector((s,0,0)).cross(Vector((0,0,-1)))
        for f in("index","middle","ring","pinky"):
            for k,c in zip(("01","02","03"),curl if not isinstance(curl,dict) else curl[f]):
                n=f"{f}_{k}_{side}"; r=arm.data.bones[n].matrix_local.to_3x3()
                arm.pose.bones[n].matrix_basis=(r.inverted()@Matrix.Rotation(math.radians(c),3,ax)@r).to_4x4()
        for k,(cx,cy,cz) in zip(("01","02","03"),thumb):
            n=f"thumb_{k}_{side}"; r=arm.data.bones[n].matrix_local.to_3x3()
            M=Matrix.Rotation(math.radians(cx),3,'X')@Matrix.Rotation(math.radians(cy*s),3,'Y')@Matrix.Rotation(math.radians(cz*s),3,'Z')
            arm.pose.bones[n].matrix_basis=(r.inverted()@M@r).to_4x4()
    bpy.ops.object.mode_set(mode='OBJECT'); bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); out=[]
    import bmesh
    for part in("Gloves2","Coat"):
        src=bpy.data.objects[part]; restx=[abs(v.co.x) for v in src.data.vertices]
        me=bpy.data.meshes.new_from_object(src.evaluated_get(dg)); me.transform(src.matrix_world)
        sides=[('l' if v.co.x>0 else 'r') for v in src.data.vertices]
        if part=="Coat" or len(poses)<2:
            bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
            bmesh.ops.delete(bm,geom=[v for v in bm.verts if (part=="Coat" and restx[v.index]<.30) or sides[v.index] not in poses],context='VERTS'); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new(name+"_"+part,me); bpy.context.scene.collection.objects.link(o); out.append(o)
    return out
def export(objs,path):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.data.transform(Matrix.Translation(-EYE)); o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_animations=False)
def shot(objs,path,extra=False):
    for o in bpy.data.objects:
        if o.type=='MESH': o.hide_render=o not in objs
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.show_cavity=True; sc.display.shading.color_type='MATERIAL'
    if "vc" not in bpy.data.objects:
        for n in("vc","vc2"):
            c=bpy.data.objects.new(n,bpy.data.cameras.new(n)); sc.collection.objects.link(c)
        bpy.data.objects["vc2"].data.type='ORTHO'; bpy.data.objects["vc2"].data.ortho_scale=1.3
    c=bpy.data.objects["vc"]; c.location=(0,0,0); c.rotation_euler=(math.pi/2,0,math.pi); c.data.angle_y=math.radians(55); c.data.sensor_fit='VERTICAL'; c.data.clip_start=.01
    # char faces -Y: camera default looks -Z; rot x 90 looks +Y; z 180 -> -Y
    c2=bpy.data.objects["vc2"]; c2.location=(-2,-.3,-.2); c2.rotation_euler=(math.pi/2,0,-math.pi/2)
    sc.render.resolution_x=960; sc.render.resolution_y=540
    for n,cam in(("a",c),("b",c2)):
        sc.camera=cam; sc.render.filepath=path+n+".png"; bpy.ops.render.render(write_still=True)
