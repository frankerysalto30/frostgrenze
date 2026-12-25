import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import bpy, bmesh, math
from mathutils import Vector
SRC=QUELLEN+"/shooter-asset-library/assets/characters/"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC+"q-basechars-superhero-male-fullbody.glb")
for n in("Icosphere",):
    if n in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects[n])
arm=bpy.data.objects["Armature"]; body=bpy.data.objects["SuperHero_Male"]; body.name="Body"
bpy.context.view_layer.update()
vgn={g.index:g.name for g in body.vertex_groups}
def dom(v):
    return vgn[max(v.groups,key=lambda g:g.weight).group] if v.groups else ""
mw=body.matrix_world
info=[(dom(v),mw@v.co) for v in body.data.vertices]
def mat(n,c):
    m=bpy.data.materials.new(n); m.use_nodes=True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*c,1); return m
def part(name,test,off,smooth,col,remesh=0,solid=0.0,ramp=None,cuts=(),hem=False):
    o=body.copy(); o.data=body.data.copy(); o.name=name; bpy.context.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    keep=[test(*info[v.index]) for v in bm.verts]
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not all(keep[v.index] for v in f.verts)],context='FACES')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=0.0008)
    for co,no in cuts:
        bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=Vector(co),plane_no=Vector(no),clear_outer=True)
    bm.normal_update()
    if hem:
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_center_median().z<hz-.01 and f.normal.x*(1 if f.calc_center_median().x>0 else -1)<-.25],context='FACES')
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bm.normal_update()
    bm.verts.ensure_lookup_table(); org=[(v.co.copy(),v.normal.copy()) for v in bm.verts]
    # offset first, then smooth with offset compensation
    for it in range(smooth):
        bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=0.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    bm.normal_update()
    for v in bm.verts:
        v.co+=v.normal*(off+smooth*0.0004+(ramp(mw@v.co) if ramp else 0))
    for it in range(3):
        bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=0.4,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    for v,(o0,n0) in zip(bm.verts,org):
        dd=(v.co-o0).dot(n0)
        if dd<off: v.co+=n0*(off-dd)
    if hem:
        for v in bm.verts:
            if v.co.z<1.25 and abs(v.co.x)<.4:
                k=min(1,(1.25-v.co.z)/.25); a=math.atan2((v.co.y-.03)/.165,v.co.x/.215)
                ex,ey=.215*math.cos(a),.03+.165*math.sin(a)
                r0=math.hypot(v.co.x,v.co.y-.03); r1=math.hypot(ex,ey-.03)
                if r1>r0: v.co.x+=(ex-v.co.x)*k; v.co.y+=(ey-v.co.y)*k
        for it in range(4): bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if v.co.z<1.25 and not v.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=False)
    if remesh: bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0)
    bm.to_mesh(o.data); bm.free()
    o.data.materials.clear(); o.data.materials.append(mat("M_"+name,col))
    for p in o.data.polygons: p.use_smooth=True; p.material_index=0
    bpy.context.view_layer.objects.active=o
    def app(m): bpy.ops.object.modifier_move_to_index(modifier=m.name,index=0); bpy.ops.object.modifier_apply(modifier=m.name)
    if remesh:
        m=o.modifiers.new("R","REMESH"); m.mode='VOXEL'; m.voxel_size=remesh; m.use_smooth_shade=True; app(m)
        m=o.modifiers.new("S","SMOOTH"); m.factor=.5; m.iterations=6; app(m)
        o.vertex_groups.clear()
        m=o.modifiers.new("D","DATA_TRANSFER"); m.object=body; m.use_vert_data=True; m.data_types_verts={'VGROUP_WEIGHTS'}; m.vert_mapping='POLYINTERP_NEAREST'
        bpy.ops.object.datalayout_transfer(modifier="D"); app(m)
    if solid:
        m=o.modifiers.new("T","SOLIDIFY"); m.thickness=solid; m.offset=-1; app(m)
    return o
ARM=("clavicle","upperarm","lowerarm")
zs={b.name:(arm.matrix_world@b.head_local) for b in arm.data.bones}
print("Z",{k:tuple(round(x,3) for x in zs[k]) for k in("pelvis","thigh_l","calf_l","foot_l","ball_l","neck_01","Head","hand_l","lowerarm_l","spine_01")})
hz=zs["thigh_l"].z; kz=zs["calf_l"].z; fz=zs["foot_l"].z; nz=zs["neck_01"].z; Hz=zs["Head"].z; hx=abs(zs["hand_l"].x)
wr=.012
HEAD=lambda b,p:b in("Head","neck_01") and abs(p.x)<.2
part("Parka",lambda b,p:(b.startswith(("spine","clavicle","upperarm","lowerarm","hand")) or b in("neck_01","Head","pelvis") or b.startswith("thigh")), .020,26,(.12,.13,.10),solid=.008,ramp=lambda p:.012 if abs(p.x)<.24 else 0,hem=True,
 cuts=[((0,0,hz-.05),(0,0,-1)),((hx-.012,0,0),(1,0,0)),((-hx+.012,0,0),(-1,0,0)),((0,0,nz+.045),(0,0,1))])
part("Pants",lambda b,p:b.startswith(("thigh","calf","foot")) or b in("pelvis","spine_01"), .012,14,(.08,.08,.085),cuts=[((0,0,fz+.07),(0,0,-1)),((0,0,1.1),(0,0,1))])
part("Boots",lambda b,p:b.startswith(("foot","ball","calf")), .016,4,(.05,.04,.03),remesh=.012,cuts=[((0,0,fz+.2),(0,0,1))])
part("Gloves",lambda b,p:b.startswith(("hand","index","middle","ring","pinky","thumb","lowerarm")), .0045,1,(.04,.035,.03),cuts=[((0,0,0),(0,0,0.0001))][:0])
part("Beanie",HEAD,.011,10,(.10,.06,.05),solid=.006,cuts=[((0,-.08,Hz+.150),(0,-.25,-1))])
part("Mask",HEAD,.007,6,(.05,.05,.055),cuts=[((0,-.08,Hz+.082),(0,.3,1)),((0,0,nz+.01),(0,0,-1))])
part("Scarf",HEAD,.034,14,(.14,.11,.08),solid=.01,cuts=[((0,-.08,Hz+.012),(0,.1,1)),((0,0,nz-.0),(0,0,-1))])
hb=part("BodyP",lambda b,p:b in("Head","neck_01") or b.startswith(("hand","index","middle","ring","pinky","thumb")),0,0,(1,1,1))
hb.data.materials.clear(); hb.data.materials.append(body.data.materials[0])
for o in bpy.data.objects: print(o.name,o.type,len(o.data.vertices) if o.type=='MESH' else '')
bpy.ops.wm.save_as_mainfile(filepath=HERE+"/human.blend")
bpy.ops.export_scene.gltf(filepath=ROOT+"/assets/models/human.glb",export_format='GLB',export_image_format='JPEG',export_yup=True,export_animations=False,use_visible=False)
# preview
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='MATERIAL'; sc.display.shading.show_cavity=True
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=2.1
sc.render.resolution_x=700; sc.render.resolution_y=700
body.hide_render=True
for i,a in enumerate((0,35,180)):
    r=math.radians(a); cam.location=(4*math.sin(r),-4*math.cos(r),.92); cam.rotation_euler=(math.pi/2,0,r)
    sc.render.filepath=BILDER+f"/h{i}.png"; bpy.ops.render.render(write_still=True)
