# Gegenstandsbilder fuer das Inventar: blender -b -P tools/icons.py -- <Projektordner> [Namen]
import bpy,sys,math,random
from mathutils import Vector,Euler
a=sys.argv[sys.argv.index("--")+1:]; P=a[0]; only=a[1:]
def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=48; s.cycles.use_denoising=False; s.render.film_transparent=True; s.render.resolution_x=s.render.resolution_y=144; s.view_settings.view_transform='Standard'
    w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(.5,.58,.7,1); w.node_tree.nodes["Background"].inputs[1].default_value=.55
def mat(n,c,r=.8,m=0,noise=.25,scale=9,bump=.25):
    M=bpy.data.materials.new(n); M.use_nodes=True; t=M.node_tree; b=t.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value=r; b.inputs["Metallic"].default_value=m
    tx=t.nodes.new("ShaderNodeTexNoise"); tx.inputs["Scale"].default_value=scale; tx.inputs["Detail"].default_value=8; co=t.nodes.new("ShaderNodeTexCoord"); t.links.new(co.outputs["Object"],tx.inputs["Vector"])
    ra=t.nodes.new("ShaderNodeValToRGB"); ra.color_ramp.elements[0].position=.3; ra.color_ramp.elements[1].position=.7; ra.color_ramp.elements[0].color=[x*(1-noise*1.6) for x in c]+[1]; ra.color_ramp.elements[1].color=[min(1,x*(1+noise)) for x in c]+[1]; t.links.new(tx.outputs["Fac"],ra.inputs["Fac"]); t.links.new(ra.outputs["Color"],b.inputs["Base Color"])
    bu=t.nodes.new("ShaderNodeBump"); bu.inputs["Strength"].default_value=bump; bu.inputs["Distance"].default_value=.02; t.links.new(tx.outputs["Fac"],bu.inputs["Height"]); t.links.new(bu.outputs["Normal"],b.inputs["Normal"]); return M
def fin(o,m,bev=0):
    o.data.materials.clear(); o.data.materials.append(m)
    if bev: b=o.modifiers.new("b","BEVEL"); b.width=bev; b.segments=3
    if bpy.app.version>=(4,1,0): bpy.ops.object.shade_smooth_by_angle()
    else: bpy.ops.object.shade_smooth(use_auto_smooth=True)
    return o
def cyl(p,r,h,rot,m,r2=None,bev=0):
    bpy.ops.mesh.primitive_cone_add(vertices=40,radius1=r,radius2=r if r2 is None else r2,depth=h,location=p,rotation=rot); return fin(bpy.context.object,m,bev)
def box(p,s,rot,m,bev=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return fin(o,m,bev)
def shoot(name,view=(1,-1.6,.9),fill=.90):
    ms=[o for o in bpy.data.objects if o.type=='MESH' and not o.hide_render]; dg=bpy.context.evaluated_depsgraph_get(); pts=[]
    for o in ms: e=o.evaluated_get(dg); me=e.to_mesh(); pts+=[e.matrix_world@v.co for v in me.vertices]
    d=Vector(view).normalized(); q=d.to_track_quat('Z','Y'); R=q.to_matrix(); X,Y=R@Vector((1,0,0)),R@Vector((0,1,0))
    xs=[p.dot(X) for p in pts]; ys=[p.dot(Y) for p in pts]; zs=[p.dot(d) for p in pts]; S=max(max(xs)-min(xs),max(ys)-min(ys)); c=X*(max(xs)+min(xs))/2+Y*(max(ys)+min(ys))/2+d*(max(zs)+5*S)
    cam=bpy.data.cameras.new("c"); cam.type='ORTHO'; cam.ortho_scale=S/fill; cam.clip_end=100*S; o=bpy.data.objects.new("c",cam); o.location=c; o.rotation_euler=q.to_euler(); bpy.context.collection.objects.link(o); bpy.context.scene.camera=o
    m=X*(max(xs)+min(xs))/2+Y*(max(ys)+min(ys))/2+d*(max(zs)+min(zs))/2
    for v,e,sz,col in(((-1.2,1.5,1.6),300,1.2,(1,.93,.82)),((1.8,.2,.8),90,2,(.7,.82,1)),((.4,1.4,-1.5),160,1,(.8,.9,1))):
        l=bpy.data.lights.new("l","AREA"); l.energy=e*S*S*.2; l.size=sz*S; l.color=col; lo=bpy.data.objects.new("l",l); pos=X*v[0]+Y*v[1]+d*v[2]; lo.location=m+pos*S; lo.rotation_euler=pos.to_track_quat('Z','Y').to_euler(); bpy.context.collection.objects.link(lo)
    bpy.context.scene.render.filepath=f"{P}/assets/icons/{name}.png"; bpy.ops.render.render(write_still=True)
def wood():
    bark=mat("b",(.13,.085,.055),.95,0,.5,14,1); end=mat("e",(.62,.43,.25),.8,0,.2,30,.2)
    for x,z in((-.21,0),(.21,0),(0,.36)):
        cyl((x,0,z),.2,1.15,(math.pi/2,0,0),bark,.19)
        for s in(-1,1): cyl((x,s*.577,z),.165,.012,(math.pi/2,0,0),end)
    return (1,-1.7,.8)
def scrap():
    r=mat("r",(.30,.13,.06),.8,.4,.6,6,.5); g=mat("g",(.30,.31,.33),.45,.9,.35,7,.2)
    box((0,0,0),(1.0,.75,.05),(0,0,.2),r,.01); box((-.15,.05,.1),(.7,.5,.05),(.18,.12,-.5),g,.01); cyl((.2,-.12,.22),.09,.95,(math.pi/2,.2,.9),r); cyl((-.28,-.22,.24),.15,.1,(.3,.1,0),g)
    bpy.ops.mesh.primitive_torus_add(location=(.28,.22,.28),rotation=(.5,.3,0),major_radius=.17,minor_radius=.05); fin(bpy.context.object,g); return (1,-1.6,1.3)
def cloth():
    for i,c in enumerate([(.17,.19,.13),(.30,.24,.16),(.12,.16,.2)]): box((0.02*i,0,.17*i),(1-.05*i,.75-.03*i,.155),(0,0,.05*(-1)**i),mat("c%d"%i,c,.98,0,.2,60,.5),.07)
    return (1,-1.5,.9)
def ammo():
    b=mat("b",(.72,.46,.14),.28,1,.12,5,.02); k=mat("k",(.55,.24,.12),.35,1,.1,5,.02)
    for i,(x,y) in enumerate(((-.3,0),(0,-.12),(.3,0),(.0,.2))): cyl((x,y,.35),.11,.7,(0,0,0),b); cyl((x,y,.74),.11,.08,(0,0,0),b,.08); cyl((x,y,.93),.08,.3,(0,0,0),k,.012); cyl((x,y,.02),.125,.04,(0,0,0),b)
    return (.6,-1.8,.6)
def food():
    m=mat("m",(.6,.61,.63),.3,1,.1,5,.05); l=mat("l",(.36,.09,.06),.6,0,.15,8,.05); c=mat("c",(.75,.68,.5),.7,0,.1,8,.05)
    cyl((0,0,.5),.4,1,(0,0,0),m,bev=.02); cyl((0,0,.5),.407,.72,(0,0,0),l); cyl((0,0,.5),.411,.2,(0,0,0),c)
    for z in(.0,1.0): 
        bpy.ops.mesh.primitive_torus_add(location=(0,0,z),major_radius=.395,minor_radius=.022); fin(bpy.context.object,m)
    return (1,-1.7,.75)
def bandage():
    w=mat("w",(.78,.75,.68),.95,0,.1,70,.6); r=mat("r",(.5,.06,.05),.8,0,.1,20,.1)
    cyl((0,0,.36),.36,.6,(math.pi/2,0,0),w,bev=.03); cyl((0,0,.36),.365,.09,(math.pi/2,0,0),r); box((.38,0,.02),(.8,.58,.035),(0,0,0),w,.01); cyl((0,-.302,.36),.1,.01,(math.pi/2,0,0),mat("d",(.35,.33,.3)));return (1,-1.6,.8)
def glb(f,ms):
    bpy.ops.import_scene.gltf(filepath=f"{P}/assets/models/{f}.glb")
    for o in list(bpy.data.objects):
        if o.type=='MESH':
            for i,m in enumerate(o.data.materials): o.data.materials[i]=ms(m.name)
def weapon(f):
    w=mat("w",(.30,.15,.07),.55,0,.35,12,.2); s=mat("s",(.16,.165,.18),.35,.9,.2,20,.05); e=mat("e",(.6,.62,.65),.25,1,.1,20,.05)
    glb(f,lambda n: w if n in("Material_2","Material_4","GunWood") else (e if n=="Edge" else s))
def turn(ang):
    d=Vector((1,0,0)); piv=bpy.data.objects.new("p",None); bpy.context.collection.objects.link(piv)
    for o in list(bpy.data.objects):
        if o.parent is None and o!=piv: o.parent=piv
    piv.rotation_euler=(ang,0,0); bpy.context.view_layer.update()
def rifle(): weapon("rifle"); turn(math.radians(40)); return (1,0,.12)
def axe(): weapon("axe"); turn(math.radians(-38)); return (1,0,.1)
def wear(part,c,r=.95,one=False,fur=None):
    def f():
        bpy.ops.import_scene.gltf(filepath=f"{P}/assets/models/human.glb"); m=mat("c",c,r,0,.25,55,.35)
        arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
        if part=="Parka":
            for b,s in(("upperarm_l",1),("upperarm_r",-1)):
                pb=arm.pose.bones[b]; mw=pb.matrix.copy(); from mathutils import Matrix; R=Matrix.Rotation(s*math.radians(52),4,'Y'); h=pb.head.copy(); pb.matrix=Matrix.Translation(h)@R@Matrix.Translation(-h)@mw
        bpy.context.view_layer.update()
        for o in list(bpy.data.objects):
            if o.type!='MESH': continue
            if o.name!=part: o.hide_render=True; continue
            for i in range(len(o.data.materials)): o.data.materials[i]=m
            if one:
                import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x<0],context='VERTS'); bm.to_mesh(o.data)
        if fur:
            F=mat("f",fur,1,0,.45,40,1.2); 
            if part=="Beanie":
                o=bpy.data.objects[part]; pts=[o.matrix_world@v.co for v in o.data.vertices]; z=min(p.z for p in pts); cx=sum(p.x for p in pts)/len(pts); cy=(max(p.y for p in pts)+min(p.y for p in pts))/2
                bpy.ops.mesh.primitive_torus_add(location=(cx,cy,z+.022),major_radius=.093,minor_radius=.027); t=bpy.context.object; t.scale=(1,1.18,1.1); fin(t,F)
        o=bpy.data.objects[part]; dg=bpy.context.evaluated_depsgraph_get(); me=o.evaluated_get(dg).to_mesh(); pts=[o.matrix_world@v.co for v in me.vertices]; zs=[p.z for p in pts]
        if part=="Boots":
            k=mat("k",(.025,.022,.02),.8,0,.2,30,.2); o.data.materials.append(k); n=len(o.data.materials)-1
            for q in o.data.polygons:
                if (o.matrix_world@q.center).z<min(zs)+.028: q.material_index=n
            if fur:
                for sx in(-1,1):
                    t=[p for p in pts if p.x*sx>0 and p.z>max(zs)-.03]; cx=sum(p.x for p in t)/len(t); cy=sum(p.y for p in t)/len(t)
                    bpy.ops.mesh.primitive_torus_add(location=(cx,cy,max(zs)-.012),major_radius=.056,minor_radius=.022); fin(bpy.context.object,F)
        if part=="Parka":
            k=mat("k",(.03,.03,.03),.5,0,.1,30,.1); top=max(zs); lo=min(zs)
            def front(x,z): t=[p.y for p in pts if abs(p.x-x)<.03 and abs(p.z-z)<.03]; return min(t) if t else -.1
            N=14
            for i in range(N):
                z=lo+.05+(top-lo-.12)*i/(N-1); box((0,front(0,z)-.004,z),(.022,.014,(top-lo)/N*1.05),(0,0,0),k,.002)
            for sx in(-1,1): z=lo+.17; box((sx*.1,front(sx*.1,z)-.004,z),(.1,.018,.09),(0,0,-sx*.25),m,.008); box((sx*.1,front(sx*.1,z)-.012,z+.045),(.105,.016,.022),(0,0,-sx*.25),k,.004)
            t=[p for p in pts if p.z>top-.03]; cy=sum(p.y for p in t)/len(t)
            bpy.ops.mesh.primitive_torus_add(location=(0,cy,top-.012),major_radius=.088,minor_radius=.034 if fur else .02,rotation=(.12,0,0)); fin(bpy.context.object,F if fur else m)
        return {"Parka":(.25,-1,.12),"Beanie":(.7,-1,.35),"Boots":(.9,-1,.5),"Gloves":(.1,-1,.35) }[part]
    return f
def mitts(c,cuff,fingers=False):
    def f():
        m=mat("c",c,.95,0,.25,18,.35); F=mat("f",cuff,1,0,.4,14,1.0); k=mat("k",(.62,.42,.32),.6,0,.08,6,.05)
        for x,r,dy in((-.42,.12,0),(.42,-.16,-.25)):
            sg=1 if x<0 else -1; R=Euler((0,r,0)).to_matrix(); at=lambda v: Vector((x,dy,0))+R@Vector(v)
            box(at((0,0,.35)),(.52,.24,.62),(0,r,0),m,.11); box(at((sg*.33,-.03,.28)),(.19,.19,.42),(0,r+sg*.6,0),m,.085)
            if fingers:
                for i in range(4): h=.2 if i in(0,3) else .26; cyl(at((-.19+.126*i,0,.66)),.066,.14,(0,r,0),m); cyl(at((-.19+.126*i,0,.70+h/2)),.055,h,(0,r,0),k,.05,.02)
            else: box(at((0,0,.68)),(.48,.22,.34),(0,r,0),m,.1)
            box(at((0,0,-.03)),(.56,.3,.24),(0,r,0),F,.09)
        return (.25,-1.7,.35)
    return f
def slab(c,fat):
    def f():
        m=mat("m",c,.45,0,.45,5,.5); F=mat("f",fat,.6,0,.15,9,.3); k=mat("k",(.85,.80,.68),.6,0,.1,10,.1)
        box((0,0,0),(1.0,.72,.26),(0,0,.1),m,.12); box((-.02,.30,.02),(.9,.16,.25),(0,0,.16),F,.07); cyl((.05,-.02,.10),.13,.12,(0,0,0),k,bev=.02); cyl((.05,-.02,.165),.07,.01,(0,0,0),m); return (.8,-1.6,1.4)
    return f
def steel():
    m=mat("m",(.34,.36,.40),.28,1,.2,6,.05)
    for x,z in((-.24,0),(.24,0),(0,.21)): box((x,0,z),(.42,1.1,.19),(0,0,0),m,.03)
    return (1,-1.5,.9)
def molotov():
    g=mat("g",(.05,.11,.03),.12,0,.2,4,.02); w=mat("w",(.62,.58,.48),.95,0,.2,40,.5); a=mat("a",(1,.35,.03),.5,0,.3,6,.1); l=mat("l",(.5,.42,.28),.8)
    cyl((0,0,.4),.24,.8,(0,0,0),g,bev=.04); cyl((0,0,.92),.23,.28,(0,0,0),g,.08); cyl((0,0,1.14),.08,.24,(0,0,0),g); cyl((0,0,.42),.244,.3,(0,0,0),l); cyl((.03,0,1.34),.085,.26,(0,.25,0),w,.05); cyl((.09,0,1.58),.10,.34,(0,.2,0),a,.0); return (1,-1.7,.4)
def flare():
    r=mat("r",(.55,.04,.03),.5,0,.1,8,.05); w=mat("w",(.75,.7,.6),.8); d=mat("d",(.1,.1,.1),.6); a=mat("a",(1,.25,.1),.4)
    q=(0,.75,0); R=Euler(q).to_matrix(); at=lambda z: R@Vector((0,0,z))
    cyl(at(0),.12,1.2,q,r,bev=.02); cyl(at(-.05),.123,.4,q,w); cyl(at(-.66),.13,.14,q,d); cyl(at(.66),.1,.14,q,d); cyl(at(.86),.09,.32,q,a,.0); return (.1,-1.8,.25)
def lure():
    r=mat("r",(.30,.17,.09),.6,.5,.4,7,.3); d=mat("d",(.08,.08,.085),.4,.6); k=mat("k",(.02,.02,.02),.7); l=mat("l",(1,.62,.2),.3)
    cyl((0,0,.5),.34,.95,(0,0,0),r,bev=.02); cyl((0,0,1.0),.36,.13,(0,0,0),d,bev=.02); cyl((0,0,.04),.36,.10,(0,0,0),d,bev=.02); cyl((0,0,1.08),.26,.05,(0,0,0),k,.17); cyl((.27,0,1.5),.022,.9,(0,.08,0),d,.012); cyl((0,-.345,.66),.065,.05,(math.pi/2,0,0),l); return (.5,-1.6,.75)
def fish():
    m=mat("m",(.30,.36,.38),.25,.3,.35,14,.15); b=mat("b",(.70,.70,.66),.3,.2,.1,14,.1); d=mat("d",(.10,.12,.12),.4,0,.2,20,.2); e=mat("e",(.02,.02,.02),.1)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24); o=fin(bpy.context.object,m); o.scale=(.75,.13,.27)
    for v in o.data.vertices: v.co.z*=1-.35*max(0,v.co.x); v.co.z-=.12*v.co.x*v.co.x
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24); u=fin(bpy.context.object,b); u.scale=(.66,.115,.20); u.location=(0,-.022,-.075)
    for s,r in((1,.65),(-1,-.65)): t=box((-.86,0,.03+.13*s),(.36,.03,.15),(0,r,0),d,.012)
    box((-.05,0,.27),(.38,.025,.16),(0,.25,0),d,.012); box((.15,-.13,-.12),(.2,.02,.1),(.3,.5,.2),d,.01); cyl((.56,-.105,.03),.032,.03,(math.pi/2,0,0),e); return (.15,-1.8,.35)
def flask(full):
    def f():
        g=mat("g",(.10,.19,.14),.32,.5,.2,6,.05); k=mat("k",(.45,.46,.48),.25,1,.1,8,.03); d=mat("d",(.06,.06,.06),.5)
        cyl((0,0,.5),.23,1.0,(0,0,0),g,bev=.03); cyl((0,0,.03),.236,.09,(0,0,0),k,bev=.01); cyl((0,0,1.03),.20,.09,(0,0,0),k,bev=.01)
        if full: cyl((0,0,1.20),.17,.26,(0,0,0),k,bev=.02)
        else: cyl((0,0,1.10),.12,.06,(0,0,0),d); cyl((.42,-.12,.13),.17,.26,(0,0,0),k,bev=.02); cyl((.42,-.12,.262),.145,.01,(0,0,0),d)
        bpy.ops.mesh.primitive_torus_add(location=(-.25,0,.55),rotation=(math.pi/2,0,0),major_radius=.2,minor_radius=.032); fin(bpy.context.object,d); return (.5,-1.7,.55)
    return f
def binoc():
    g=mat("g",(.07,.085,.06),.6,.1,.25,30,.3); k=mat("k",(.03,.03,.03),.4); l=mat("l",(.12,.20,.30),.05,.6,.1,3,0)
    for s in(-1,1):
        cyl((s*.24,0,0),.155,.55,(math.pi/2,0,0),g,.125,.02); cyl((s*.24,-.32,0),.185,.24,(math.pi/2,0,0),g,bev=.02); cyl((s*.24,-.445,0),.155,.012,(math.pi/2,0,0),l); cyl((s*.24,.36,0),.12,.18,(math.pi/2,0,0),k,bev=.02)
    box((0,.05,.02),(.4,.32,.10),(0,0,0),g,.03); cyl((0,.1,.09),.05,.22,(math.pi/2,0,0),k); return (.8,-1.5,.9)
def rifle2():
    weapon("rifle"); k=mat("k",(.05,.05,.055),.35,.8,.1,20,.05); ob=[o for o in bpy.data.objects if o.type=='MESH']; pts=[o.matrix_world@v.co for o in ob for v in o.data.vertices]; y0,y1=min(p.y for p in pts),max(p.y for p in pts); L=y1-y0; zt=max(p.z for p in pts); c=(y0+y1)/2; cx=sum(p.x for p in pts)/len(pts)
    for s in(-1,1): cyl((cx,c+s*L*.09,zt+L*.028),L*.021,L*.06,(math.pi/2,0,0),k); box((cx,c+s*L*.05,zt+L*.005),(L*.018,L*.02,L*.04),(0,0,0),k,.001)
    cyl((cx,c,zt+L*.028),L*.013,L*.2,(math.pi/2,0,0),k); turn(math.radians(40)); return (1,0,.12)
def axe2():
    w=mat("w",(.06,.055,.05),.6,0,.3,12,.2); e=mat("e",(.55,.60,.68),.18,1,.08,20,.03); glb("axe",lambda n: w if n in("Material_2","Material_4","GunWood") else e); turn(math.radians(-38)); return (1,0,.1)
def rodel():
    w=mat("w",(.30,.17,.08),.6,0,.3,10,.2); k=mat("k",(.08,.08,.09),.4,.8,.1,20,.03); c=mat("c",(.45,.10,.06),.8)
    for s in(-1,1):
        box((s*.30,0,.10),(.05,1.5,.07),(0,0,0),w,.012); box((s*.30,0,.055),(.045,1.5,.02),(0,0,0),k,.004); box((s*.30,-.80,.24),(.05,.34,.07),(-.85,0,0),w,.012)
        for y in(-.45,.1,.6): box((s*.30,y,.22),(.045,.06,.2),(0,0,0),w,.008)
    for x in(-.26,-.13,0,.13,.26): box((x,.08,.34),(.11,1.35,.03),(0,0,0),w,.01)
    cyl((0,-.92,.36),.022,.66,(0,math.pi/2,0),c); return (1.2,-1.5,.95)
ALL=dict(rodel=rodel,lure=lure,fish=fish,thermos=flask(True),thermos0=flask(False),binoc=binoc,meat=slab((.42,.05,.05),(.80,.66,.58)),meal=slab((.22,.09,.035),(.45,.27,.12)),steel=steel,molotov=molotov,flare=flare,rifle2=rifle2,axe2=axe2,
 wood=wood,scrap=scrap,cloth=cloth,ammo=ammo,food=food,bandage=bandage,rifle=rifle,axe=axe,
 head1=wear("Beanie",(.26,.09,.07)),head2=wear("Beanie",(.24,.16,.09),fur=(.42,.33,.23)),
 body0=wear("Parka",(.10,.12,.10)),body1=wear("Parka",(.16,.21,.15)),body2=wear("Parka",(.10,.14,.21),fur=(.3,.24,.17)),body3=wear("Parka",(.52,.17,.04),fur=(.55,.5,.42)),
 hands0=mitts((.10,.09,.08),(.06,.055,.05),True),hands1=mitts((.30,.10,.08),(.2,.07,.06)),hands2=mitts((.25,.16,.09),(.5,.4,.28)),
 feet0=wear("Boots",(.10,.065,.045),.5),feet1=wear("Boots",(.20,.12,.06),.8,fur=(.45,.36,.24)),feet2=wear("Boots",(.09,.11,.14),.8,fur=(.6,.6,.58)))
for n,f in ALL.items():
    if only and n not in only: continue
    fresh(); v=f(); shoot(n,v)
