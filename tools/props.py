# baut assets/models/props.glb aus den Poly-Haven-Modellen in tools/quellen/ph (holen: polyhaven_get.py): ein Objekt je Gegenstand, Ursprung unten Mitte
import os; HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(HERE); QUELLEN=os.environ.get("FG_QUELLEN",os.path.join(HERE,"quellen")); BILDER=os.path.join(QUELLEN,"bilder"); os.makedirs(BILDER,exist_ok=True)
import bpy,glob,os,re
from mathutils import Vector,Matrix
S={ # name: (modell, nur Objekte die passen, Dreiecke, Massstab)
"barrel_red":("Barrel_01","",1400,1),"barrel_blue":("barrel_03","",1400,1),"barrel_burn":("barrel_stove","",2200,1),"radio":("vintage_radio_transceiver","",9000,1),
"crate_a":("wooden_crate_01","",2200,1),"crate_b":("wooden_crate_02","",2200,1),"crate_mil":("wooden_military_crate","",3000,1),"crate_old":("old_military_crate","CLOSED",2600,1),
"toolbox":("metal_toolbox","",3000,1),"medbox":("medical_box","",1500,1),"ammobox":("ammo_box","",1500,1),"jerrycan":("metal_jerrycan_green","",2200,1),"tyre":("old_tyre","",1400,1.25),
"rack":("worn_metal_rack","",2500,1),"daybed":("vintage_day_bed","",2700,1),"table":("painted_wooden_table","",600,1),"chair":("painted_wooden_chair_01","",724,1),"cabinet":("painted_wooden_cabinet","",2200,1),
"settle":("painted_wooden_bench","",630,1),"stool":("wooden_stool_01","",1400,1),"pot":("pot_enamel_01","",1500,1),"vice":("bench_vice_01","bench_vice",2000,1),"generator":("portable_generator","",6000,1),
"desk":("metal_office_desk","",3000,1),"suitcase":("vintage_suitcase","case_01",2000,1),"lantern":("wooden_lantern_01","",2500,1),"shelf":("wooden_bookshelf_worn","",2000,1),"lamp":("hanging_industrial_lamp","",2200,1),
"powerbox":("power_box_01","",3500,1),"saw":("handsaw_wood","",900,1),"spade":("rusted_spade_01","",1200,1),"carton":("cardboard_box_01","",1200,1),"ladder":("wooden_ladder","",1800,1),"handtruck":("hand_truck","",2500,1),
"gasmask":("old_gas_mask","",3500,1),"bucket":("wooden_bucket_01","",1500,1),"lifejacket":("life_jacket","",1800,1),"cask":("wooden_barrels_01","barrel01$",2200,1),"cans":("russian_food_cans_01","",1348,1),
"oillamp":("vintage_oil_lamp","",2500,1),"binoc":("binoculars","",2500,1),"torch6v":("vintage_flashlight","",2000,1)}
bpy.ops.wm.read_factory_settings(use_empty=True); tex=set(); out=[]
for k,(m,flt,tri,sc) in S.items():
    a=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=glob.glob(QUELLEN+f"/ph/{m}/*.gltf")[0]); new=[o for o in bpy.data.objects if o not in a]; me=[o for o in new if o.type=='MESH']
    if m=="old_military_crate":
        print("OMC",[(o.name,[round(x,2) for x in o.matrix_world.translation]) for o in me]); xs=[(sum((o.matrix_world@v.co).x for v in o.data.vertices)/len(o.data.vertices),o) for o in me]; me=[o for x,o in xs if x<0]
    elif flt: me=[o for o in me if re.search(flt,re.sub(r'\.\d+$','',o.name))]
    bpy.ops.object.select_all(action='DESELECT')
    for o in me: 
        mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw; o.select_set(True)
        for md in list(o.modifiers): o.modifiers.remove(md)
    bpy.context.view_layer.objects.active=me[0]; 
    if len(me)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; bpy.ops.object.make_single_user(object=True,obdata=True); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    n=sum(len(p.vertices)-2 for p in o.data.polygons)
    if n>tri*1.1: d=o.modifiers.new("d",'DECIMATE'); d.ratio=tri/n; bpy.ops.object.modifier_apply(modifier="d")
    vs=[v.co for v in o.data.vertices]; lo=Vector([min(v[i] for v in vs) for i in range(3)]); hi=Vector([max(v[i] for v in vs) for i in range(3)]); off=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z)) if k!="lamp" else Vector((0,0,0))
    o.data.transform(Matrix.Scale(sc,4)@Matrix.Translation(off)); ms=[]
    for s in o.material_slots:
        mt=s.material; img=[x.image for x in mt.node_tree.nodes if x.type=='TEX_IMAGE' and x.image and "_diff" in (x.image.filepath+x.image.name)]; p=re.sub(r"_diff.*","",os.path.basename(img[0].filepath or img[0].name)) if img and "glass" not in mt.name and "flame" not in mt.name else "glass"
        q=bpy.data.materials.get("ph:"+p) or bpy.data.materials.new("ph:"+p); s.material=q; ms.append(p)
        if p!="glass": tex.add(p)
    o.name="K_"+k; o.data.name="K_"+k; out.append(o)
    for x in [y for y in bpy.data.objects if y not in a and y!=o]: bpy.data.objects.remove(x)
    print("P",k,n,sum(len(p.vertices)-2 for p in o.data.polygons),[round(x,2) for x in (hi-lo)*sc],ms)
for m in list(bpy.data.materials): m.use_nodes=False
bpy.ops.object.select_all(action='DESELECT')
for o in out: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=ROOT+"/assets/models/props.glb",export_format='GLB',export_yup=True,export_animations=False,use_selection=True,export_materials='EXPORT')
print("TEX"," ".join(sorted(tex)))
