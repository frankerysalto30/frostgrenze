class_name Raupe
extends AnimatableBody3D
## Das Schneefahrzeug. Was schon eingebaut ist, sieht man ihm an.
const PLATES:=44
var tr:=[]			## Laufketten [links, rechts] als MultiMesh
var show_:={}		## Teil -> Node3D
var roll:=[0.0,0.0]
var lamps:=[]
var cover:Node3D
var wheel_n:=[]
static func mats()->void:
	Mats.surf("r_paint","Metal063",{"scale":0.6,"tint":Color(1.05,0.20,0.11),"metallic":0.25,"rough_add":0.3,"snow":0.62,"saturation":0.9})
	Mats.surf("r_paint_in","Metal063",{"scale":0.6,"tint":Color(0.9,0.18,0.1),"metallic":0.25,"rough_add":0.3})
func _init()->void: sync_to_physics=false; collision_layer=1; collision_mask=0
func _ready()->void:
	mats(); var g:=Geo.new(12); var P:="r_paint"
	g.box("darksteel",Vector3(0,0.72,0.1),Vector3(1.35,0.34,4.2)); g.box(P,Vector3(0,1.0,0.1),Vector3(2.75,0.10,4.3))
	for s in [-1,1]:
		g.box(P,Vector3(s*1.12,1.08,0.1),Vector3(0.80,0.07,4.5),Vector3.ZERO,false); g.box("black",Vector3(s*1.52,0.92,0.1),Vector3(0.03,0.22,4.3),Vector3.ZERO,false); g.box("darksteel",Vector3(s*1.1,0.45,0.1),Vector3(0.24,0.22,3.4),Vector3.ZERO,false)
		g.solid(Vector3(s*1.12,0.48,0.1),Vector3(0.75,0.9,4.4))
	# Kabine: Motorhaube, Rahmen, Scheiben, Dach
	g.box(P,Vector3(0,1.28,-1.72),Vector3(1.5,0.5,0.85)); g.box("darksteel",Vector3(0,1.26,-2.16),Vector3(1.2,0.34,0.04),Vector3.ZERO,false); for i in 7: g.box(P,Vector3(-0.5+i*0.166,1.26,-2.185),Vector3(0.05,0.36,0.03),Vector3.ZERO,false)
	g.box(P,Vector3(0,1.32,-0.55),Vector3(2.0,0.6,1.55)); g.box(P,Vector3(0,2.56,-0.55),Vector3(2.12,0.10,1.75)); g.solid(Vector3(0,2.05,-0.55),Vector3(1.95,0.95,1.5))
	for s in [-1,1]:
		for z in [[-1.27,-0.10],[-0.45,0.0],[0.19,0.0]]: g.box(P,Vector3(s*0.96,2.07,z[0]),Vector3(0.08,0.96,0.08),Vector3(-z[1]*1.5,0,0),false)
		g.box("glass",Vector3(s*0.97,2.08,-0.86),Vector3(0.015,0.86,0.72),Vector3.ZERO,false); g.box("glass",Vector3(s*0.97,2.08,-0.13),Vector3(0.015,0.86,0.56),Vector3.ZERO,false)
		g.box("darksteel",Vector3(s*1.18,1.95,-1.28),Vector3(0.05,0.28,0.18),Vector3(0,s*0.3,0),false); g.box("darksteel",Vector3(s*1.03,1.52,-0.25),Vector3(0.03,0.04,0.16),Vector3.ZERO,false)
	g.box("glass",Vector3(0,2.08,-1.31),Vector3(1.85,0.86,0.015),Vector3(-0.08,0,0),false); g.box("glass",Vector3(0,2.08,0.21),Vector3(1.85,0.86,0.015),Vector3.ZERO,false); g.box("black",Vector3(0,1.66,-0.95),Vector3(1.7,0.12,0.35),Vector3.ZERO,false)
	for x in [-0.5,0.5]: g.box("cloth",Vector3(x,1.72,-0.1),Vector3(0.55,0.16,0.5),Vector3.ZERO,false); g.box("cloth",Vector3(x,2.02,0.11),Vector3(0.52,0.55,0.12),Vector3.ZERO,false)
	g.cyl("rust",Vector3(0.72,2.3,-1.52),0.05,0.05,1.7); g.cyl("rust",Vector3(0.72,3.17,-1.48),0.05,0.05,0.18,Vector3(0.9,0,0))
	# Ladeflaeche mit Gelaender
	g.box("planks_in",Vector3(0,1.09,1.35),Vector3(2.7,0.05,1.9),Vector3.ZERO,false); g.solid(Vector3(0,1.05,1.35),Vector3(2.75,0.14,2.0))
	for s in [-1,1]:
		for z in [0.5,1.35,2.2]: g.cyl("rust",Vector3(s*1.32,1.55,z),0.025,0.025,0.95)
		for y in [1.52,2.0]: g.cyl("rust",Vector3(s*1.32,y,1.35),0.022,0.022,1.75,Vector3(PI/2,0,0))
		g.solid(Vector3(s*1.33,1.5,1.35),Vector3(0.05,0.95,1.8))
	for y in [1.52,2.0]: g.cyl("rust",Vector3(0.45,y,2.24),0.022,0.022,1.75,Vector3(0,0,PI/2))
	g.solid(Vector3(0.45,1.5,2.25),Vector3(1.75,0.95,0.05)); for y in [0.45,0.78]: g.box("rust",Vector3(-0.9,y,2.42),Vector3(0.6,0.03,0.18))
	# Raeumschild
	g.box("yellow",Vector3(0,0.55,-2.78),Vector3(3.2,0.85,0.06),Vector3(0.12,0,0)); g.box("yellow",Vector3(0,1.02,-2.80),Vector3(3.2,0.16,0.05),Vector3(-0.5,0,0),false); g.box("darksteel",Vector3(0,0.12,-2.75),Vector3(3.2,0.10,0.08),Vector3(0.12,0,0),false)
	for s in [-1,1]: g.box("darksteel",Vector3(s*0.55,0.62,-2.35),Vector3(0.12,0.14,0.9),Vector3(0.1,0,0),false)
	var mi:=MeshInstance3D.new(); mi.mesh=g.mesh(); add_child(mi); g.add_shapes(self)
	for i in 4:
		var l:=MeshInstance3D.new(); var c:=CylinderMesh.new(); c.top_radius=0.09; c.bottom_radius=0.09; c.height=0.08; l.mesh=c; l.rotation.x=PI/2; l.position=Vector3(-0.72+i*0.48,2.70,-1.36); l.material_override=Mats.get_m("lamp_off"); add_child(l)
		if i in [0,3]: var sp:=SpotLight3D.new(); sp.position=l.position+Vector3(0,0,-0.1); sp.rotation_degrees=Vector3(-9,8 if i==0 else -8,0); sp.spot_range=48; sp.spot_angle=33; sp.light_energy=9.0; sp.light_color=Color(1,0.92,0.78); sp.light_volumetric_fog_energy=0.8; sp.shadow_enabled=i==0; sp.visible=false; add_child(sp); lamps.append([l,sp])
		else: lamps.append([l,null])
	# Laufraeder und Ketten
	for s in [-1,1]:
		var w:=Geo.new()
		for k in 5: w.cyl("darksteel",Vector3(s*1.12,0.40,-1.55+k*0.82),0.27,0.27,0.5,Vector3(0,0,PI/2),false,18); w.cyl("rust",Vector3(s*1.40,0.40,-1.55+k*0.82),0.13,0.15,0.05,Vector3(0,0,PI/2),false,12)
		var wm:=MeshInstance3D.new(); wm.mesh=w.mesh(); add_child(wm)
		var pg:=Geo.new(); pg.box("black",Vector3.ZERO,Vector3(0.74,0.03,0.21),Vector3.ZERO,false); pg.box("darksteel",Vector3(0,-0.035,0),Vector3(0.72,0.06,0.035),Vector3.ZERO,false)
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=pg.mesh(); mm.instance_count=PLATES; var mmi:=MultiMeshInstance3D.new(); mmi.multimesh=mm; mmi.position.x=s*1.12; add_child(mmi); tr.append(mmi); _track(tr.size()-1,0.0)
	show_["track"]=tr[0]
	var b:=Geo.new(); b.box("black",Vector3(0,0,0),Vector3(0.42,0.26,0.24)); for x in [-0.14,0.14]: b.cyl("steel",Vector3(x,0.15,0),0.022,0.022,0.05); b.cyl("redpaint",Vector3(x*1.6,0.10,-0.14),0.012,0.012,0.4,Vector3(0.6,0,0.5))
	_part("battery",b,Vector3(-0.55,1.28,0.42))
	var pu:=Geo.new(); pump(pu); _part("pump",pu,Vector3(0.0,1.60,-1.72))
	var h:=Geo.new(); h.box(P,Vector3(0,0,0),Vector3(1.5,0.05,0.85),Vector3.ZERO,false); _part("hood",h,Vector3(0,1.56,-1.72))
	for i in 3: var c:=Geo.new(); canister(c); _part("fuel%d"%i,c,Vector3(0.35+i*0.26,1.36,0.48))
	cover=Node3D.new(); add_child(cover); var cv:=Geo.new(); cv.box("snowroof",Vector3(0,2.68,-0.55),Vector3(2.15,0.16,1.8),Vector3.ZERO,false); cv.box("snowroof",Vector3(0,1.18,1.35),Vector3(2.5,0.18,1.7),Vector3.ZERO,false); cv.box("snowroof",Vector3(0,1.62,-1.72),Vector3(1.45,0.12,0.8),Vector3.ZERO,false); var cm:=MeshInstance3D.new(); cm.mesh=cv.mesh(); cover.add_child(cm)
func _part(n:String,g:Geo,p:Vector3)->void: var m:=MeshInstance3D.new(); m.mesh=g.mesh(); m.position=p; add_child(m); show_[n]=m
static func canister(g:Geo)->void: g.box("green",Vector3.ZERO,Vector3(0.17,0.46,0.34)); g.box("darksteel",Vector3(0,0.26,0.0),Vector3(0.03,0.05,0.24),Vector3.ZERO,false); g.cyl("darksteel",Vector3(0,0.25,-0.13),0.03,0.03,0.07); for y in [-0.12,0.0,0.12]: g.box("green",Vector3(0,y,0),Vector3(0.18,0.02,0.28),Vector3.ZERO,false)
static func pump(g:Geo)->void:
	g.box("steel",Vector3.ZERO,Vector3(0.40,0.16,0.18)); g.cyl("darksteel",Vector3(0.26,0,0),0.08,0.08,0.12,Vector3(0,0,PI/2),false,18)
	for i in 4: g.cyl("steel",Vector3(-0.14+i*0.09,0.13,0),0.022,0.028,0.12); g.cyl("yellow",Vector3(-0.14+i*0.09,0.20,0.0),0.014,0.014,0.05)
## Lauf einer Kettenplatte um die Raeder: gerade Strecken und zwei Halbkreise
func _track(k:int,off:float)->void:
	var L:=3.3; var R:=0.36; var U:=2*L+TAU*R; var mm:=(tr[k] as MultiMeshInstance3D).multimesh
	for i in PLATES:
		var s:=fposmod(i*U/PLATES+off,U); var p:Vector3; var a:float
		if s<L: p=Vector3(0,0.05,-L/2+s); a=0.0
		elif s<L+PI*R: a=(s-L)/R; p=Vector3(0,0.05+R-cos(a)*R,L/2+sin(a)*R)
		elif s<2*L+PI*R: a=PI; p=Vector3(0,0.05+2*R,L/2-(s-L-PI*R))
		else: a=PI+(s-2*L-PI*R)/R; p=Vector3(0,0.05+R-cos(a)*R,-L/2+sin(a)*R)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,-a),p+Vector3(0,0,0.09)))
## Auf dem Gelaende aufsetzen: Neigung aus vier Punkten unter den Ketten
func stand(ter:Terrain,x:float,z:float,ry:float)->void:
	var hs:=[]; for o in [Vector2(-1.1,-1.8),Vector2(1.1,-1.8),Vector2(-1.1,1.8),Vector2(1.1,1.8)]: var q:Vector2=Vector2(x,z)+o.rotated(-ry); hs.append(ter.height(q.x,q.y))
	var f:float=(hs[0]+hs[1])/2; var b:float=(hs[2]+hs[3])/2; var l:float=(hs[0]+hs[2])/2; var r:float=(hs[1]+hs[3])/2
	transform=Transform3D(Basis(Vector3.UP,ry)*Basis(Vector3.RIGHT,atan2(f-b,3.6))*Basis(Vector3.BACK,atan2(r-l,2.2)),Vector3(x,maxf((f+b)/2,(l+r)/2)+0.02,z))
## Abstand eines Punktes zum Umriss
func gap(p:Vector3)->float: var l:=transform.affine_inverse()*p; return Vector2(maxf(0,absf(l.x)-1.6),maxf(0,absf(l.z+0.2)-2.6)).length()
func drive_tracks(l:float,r:float)->void: roll[0]+=l; roll[1]+=r; _track(0,roll[0]); _track(1,roll[1])
func set_parts(inst:Dictionary,fuel:int,lit:bool)->void:
	for n in ["battery","pump","track"]: show_[n].visible=inst.get(n,false)
	show_.hood.visible=inst.get("pump",false); show_.pump.visible=false; for i in 3: show_["fuel%d"%i].visible=i<fuel
	cover.visible=inst.is_empty() and fuel==0
	for l in lamps:
		(l[0] as MeshInstance3D).material_override=Mats.get_m("lamp_white" if lit else "lamp_off")
		if l[1]: l[1].visible=lit
