class_name Passage
extends Node3D
## Zweite Karte fuer das Finale: Passstrasse, Hafen Kaltenfjord und das Schiff. Liegt weit weg vom Tal (OX)
## und wird erst bei der Abfahrt gebaut. Alles haengt nur von festen Seeds ab, ist also bei allen gleich.
## Die Strasse fuehrt von z=0 nach Norden (negatives z) bis zur Kaimauer.
const OX:=3000.0
const STEP:=4.0
const NX:=81
const NZ:=311
const Z0:=60.0
const X0:=OX-(NX-1)*STEP/2.0
const LOG_Z:=-190.0		## umgestuerzte Baeume
const ICE_Z:=-470.0		## Passhoehe, der Motor friert ein
const AVA_Z:=-600.0		## hier loest sich die Lawine
const AVA_END:=-800.0
const GATE_Z:=-905.0	## Tor zum Hafen
const PORT_Z:=-945.0
const QUAY:=-1030.0
const SEA:=-0.6
var H:=PackedFloat32Array()
var _n:=FastNoiseLite.new()
var _m:=FastNoiseLite.new()
var trunks:={}			## Hindernisse nah an der Strasse: z-Abschnitt -> [Vector3(x,z,Radius)]
var logs:=[]			## [Node3D, Act]
var gate:=[]			## die beiden Fluegel
var acts:=Node3D.new()
var ship:Node3D
var gang:Node3D
var ropes:=[]
var smoke:GPUParticles3D
var snowwall:Node3D
var rumble:AudioStreamPlayer3D
var at_:={}

static func cx(z:float)->float: return OX+(34.0*sin(z*0.0075)+9.0*sin(z*0.019+1.0)-7.57)*smoothstep(-930.0,-780.0,z)*(1.0-smoothstep(0.0,40.0,z)*0.5)
static func ry(z:float)->float: return lerpf(lerpf(10.0,62.0,smoothstep(-20.0,-470.0,z)),2.2,smoothstep(-490.0,-915.0,z))
static func half(z:float)->float: return lerpf(8.0,72.0,smoothstep(-915.0,-960.0,z))
## Richtung der Strasse als Drehung um y
static func dir(z:float)->float: return atan2(-(cx(z-5.0)-cx(z)),5.0)
func _raw(x:float,z:float)->float:
	var d:=absf(x-cx(z)); var w:=half(z); var n1:=_n.get_noise_2d(x,z); var n2:=_m.get_noise_2d(x,z)
	var h:=ry(z)+n2*0.25+smoothstep(w-1.0,w+9.0,d)*(1.0+n2*2.2)+smoothstep(w+2.0,w+66.0,d)*(56.0+n1*44.0)+smoothstep(12.0,58.0,z)*46.0
	var s:=smoothstep(QUAY+2.0,QUAY-3.0,z); return lerpf(h,SEA+smoothstep(96.0,158.0,d)*(74.0+n1*30.0),s)
func hi(i:int,j:int)->float: return H[clampi(j,0,NZ-1)*NX+clampi(i,0,NX-1)]
func height(x:float,z:float)->float:
	var fx:=clampf((x-X0)/STEP,0,NX-1.001); var fz:=clampf((z-(Z0-(NZ-1)*STEP))/STEP,0,NZ-1.001); var i:=int(fx); var j:=int(fz); fx-=i; fz-=j
	var a:=hi(i,j); var b:=hi(i+1,j); var c:=hi(i,j+1); var d:=hi(i+1,j+1); var h:=a+(b-a)*fx+(c-a)*fz if fx+fz<1.0 else d+(c-d)*(1-fx)+(b-d)*(1-fz)
	return maxf(h,2.3) if z>QUAY and z<QUAY+16.0 and absf(x-OX)<62.0 else h
func at(x:float,z:float,o:=0.0)->Vector3: return Vector3(x,height(x,z)+o,z)
func is_ice(_x:float,z:float)->bool: return z<QUAY
func normal(x:float,z:float)->Vector3: return Vector3(height(x-1,z)-height(x+1,z),2.0,height(x,z-1)-height(x,z+1)).normalized()

func build()->void:
	name="Passage"; _n.seed=77; _n.frequency=0.011; _n.fractal_octaves=3; _m.seed=31; _m.frequency=0.05; _m.fractal_octaves=3; H.resize(NX*NZ)
	for j in NZ: for i in NX: H[j*NX+i]=_raw(X0+i*STEP,Z0-(NZ-1)*STEP+j*STEP)
	add_child(acts); _ground(); _woods(); var g:=Geo.new(41); _road(g); _port(g); g.split(self,60.0); var b:=StaticBody3D.new(); b.collision_layer=1; b.collision_mask=0; g.add_shapes(b); add_child(b)
	_logs(); _gate(); _ship(); _avalanche()
func _ground()->void:
	var m:=Terrain.mat(); const CI:=40; const CJ:=31; var zz:=Z0-(NZ-1)*STEP
	for cj in (NZ-1)/CJ:
		for ci in (NX-1)/CI:
			var v:=PackedVector3Array(); var n:=PackedVector3Array(); var c:=PackedColorArray(); var ix:=PackedInt32Array()
			for j in CJ+1:
				for i in CI+1:
					var gi:int=ci*CI+i; var gj:int=cj*CJ+j; var x:=X0+gi*STEP; var z:=zz+gj*STEP
					v.append(Vector3(x,hi(gi,gj),z)); n.append(Vector3(hi(gi-1,gj)-hi(gi+1,gj),2*STEP,hi(gi,gj-1)-hi(gi,gj+1)).normalized()); c.append(Color((1.0-smoothstep(1.5,6.5,absf(x-cx(z))))*0.8*smoothstep(-960.0,-930.0,z),0.75 if z<QUAY and hi(gi,gj)<0.6 else 0.0,0))
			for j in CJ:
				for i in CI: var a:int=j*(CI+1)+i; ix.append_array([a,a+1,a+CI+1,a+1,a+CI+2,a+CI+1])
			var arr:=[]; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX]=v; arr[Mesh.ARRAY_NORMAL]=n; arr[Mesh.ARRAY_COLOR]=c; arr[Mesh.ARRAY_INDEX]=ix
			var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); am.surface_set_material(0,m); var mi:=MeshInstance3D.new(); mi.mesh=am; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var b:=StaticBody3D.new(); b.collision_layer=1; b.collision_mask=0; b.name="Ground"; var cs:=CollisionShape3D.new(); var hs:=HeightMapShape3D.new(); hs.map_width=NX; hs.map_depth=NZ; var q:=PackedFloat32Array(); q.resize(NX*NZ)
	for i in q.size(): q[i]=H[i]/STEP
	hs.map_data=q; cs.shape=hs; cs.scale=Vector3.ONE*STEP; b.position=Vector3(OX,0,Z0-(NZ-1)*STEP/2.0); b.add_child(cs); add_child(b)
	# offenes Meer hinter der Karte
	var p:=PlaneMesh.new(); p.size=Vector2(1600,900); var sm:=StandardMaterial3D.new(); sm.albedo_color=Color(0.52,0.60,0.68); sm.roughness=0.55; p.material=sm; var pi:=MeshInstance3D.new(); pi.mesh=p; pi.position=Vector3(OX,SEA-0.05,QUAY-150.0-450.0+STEP); pi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pi)
func _block(x:float,z:float,r:float)->void:
	var k:=floori(z/20.0); if not trunks.has(k): trunks[k]=[]
	trunks[k].append(Vector3(x,z,r))
func _woods()->void:
	var r:=RandomNumberGenerator.new(); r.seed=512; var f:=World.forest; var gr:={}; var bd:=StaticBody3D.new(); bd.collision_layer=1; bd.collision_mask=0; add_child(bd)
	for i in 1500:
		var z:=r.randf_range(-1020.0,50.0); var s:=-1.0 if r.randf()<0.5 else 1.0; var d:=half(z)+3.0+pow(r.randf(),1.4)*68.0; var x:=cx(z)+s*d; var sc:=r.randf_range(0.7,1.2); var w:=r.randi()%4; var hh:=height(x,z); var roll:=r.randf(); var rot:=r.randf()*TAU
		if roll<smoothstep(30.0,66.0,hh) or normal(x,z).y<0.72 or absf(x-OX)>150.0: continue
		if hh>44.0 or r.randf()<0.12: w=4+w%2; sc*=0.8
		var k:=Vector2i(floori(z/70.0),w); if not gr.has(k): gr[k]=[]
		gr[k].append(Transform3D(Basis(Vector3.UP,rot).scaled(Vector3.ONE*sc),at(x,z,-0.1)))
		if d<half(z)+22.0: var cs:=CollisionShape3D.new(); cs.shape=f.cap; cs.position=at(x,z,2.9); bd.add_child(cs); _block(x,z,0.35)
	var near:float=[24.0,34.0,50.0][Game.cfg.quality]
	for k in gr:
		var cen:Vector3=gr[k][0].origin
		for lod in 2:
			var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=f.meshes[k.y][lod]; mm.instance_count=gr[k].size(); for i in gr[k].size(): mm.set_instance_transform(i,Transform3D(Basis(),-cen)*gr[k][i])
			var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.position=cen; add_child(mi)
			if lod==0: mi.visibility_range_end=near+30.0
			else: mi.visibility_range_begin=near+30.0; mi.visibility_range_end=320.0
	for vr in 3:
		var m:=Forest.rock_mesh(50+vr); var cv:=m.create_convex_shape(true,true); var xs:=[]
		for i in 60:
			var z:=r.randf_range(-930.0,40.0); var s:=-1.0 if r.randf()<0.5 else 1.0; var sz:=r.randf_range(0.7,2.8); var x:=cx(z)+s*(half(z)+1.5+sz+r.randf()*26.0); xs.append(Transform3D((Basis(Vector3.UP,r.randf()*TAU)*Basis(Vector3.RIGHT,r.randf_range(-0.3,0.3))).scaled(Vector3.ONE*sz),at(x,z,-0.2*sz))); _block(x,z,sz*0.95)
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=m; mm.instance_count=xs.size()
		for i in xs.size(): mm.set_instance_transform(i,xs[i]); var cs:=CollisionShape3D.new(); cs.shape=cv; cs.transform=xs[i]; bd.add_child(cs)
		var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; add_child(mi)
## Schneestangen am Strassenrand: im Sturm die einzige Orientierung
func _road(g:Geo)->void:
	var z:=8.0; var i:=0
	while z>-900.0:
		for s in [-1.0,1.0]:
			var x:float=cx(z)+s*6.6; var p:=at(x,z); var lean:=sin(i*1.7+s)*0.06
			g.cyl("beam",p+Vector3(0,1.1,0),0.035,0.045,2.4,Vector3(lean,0,lean),false,6); g.cyl("redpaint",p+Vector3(0,2.0,0),0.042,0.042,0.4,Vector3(lean,0,lean),false,6); g.cyl("lamp_warm" if i%3==0 else "redpaint",p+Vector3(0,2.32,0),0.045,0.045,0.08,Vector3(lean,0,lean),false,6)
		z-=16.0; i+=1
	# liegen gebliebene Fahrzeuge erzaehlen, dass es andere versucht haben
	for e in [[-112.0,5.4,0.5],[-398.0,-5.6,2.6],[-560.0,5.8,0.2],[-852.0,-5.2,3.5]]:
		var x:float=cx(e[0])+e[1]*1.55; Places.truck(g,Transform3D(Basis(Vector3.UP,dir(e[0])+e[2])*Basis(Vector3.BACK,0.10),at(x,e[0],-0.35))); for k in [-2.2,0.0,2.2]: var o:=Vector2(0,k).rotated(-dir(e[0])-e[2]); _block(x+o.x,e[0]+o.y,1.3)
	# Schild auf der Passhoehe
	var p:=at(cx(-452.0)+7.4,-452.0); for s in [-0.7,0.7]: g.cyl("beam",p+Vector3(s,1.1,0),0.06,0.07,2.6)
	g.box("planks",p+Vector3(0,1.9,0),Vector3(1.9,0.7,0.06)); var l:=Label3D.new(); l.text="KALTENFJORD-PASS\n1 284 m"; l.position=p+Vector3(0,1.9,0.04); l.pixel_size=0.004; l.font_size=48; l.outline_size=0; l.modulate=Color(0.10,0.08,0.06); l.shaded=true; add_child(l)
func act(size:Vector3,p:Vector3,l:Callable,u:Callable,h:=0.0)->Act: var a:=Act.make(size,p,l,u,h); acts.add_child(a); return a

# ---------- Stationen ----------
func _logs()->void:
	for i in 3:
		var z:float=LOG_Z+[0.0,1.7,-1.6][i]; var n:=Node3D.new(); n.position=at(cx(z),z); n.rotation.y=[0.10,-0.14,0.22][i]+dir(z); add_child(n); var g:=Geo.new(60+i); g.cyl("bark",Vector3(0,0.42,0),0.26,0.42,17.0,Vector3(0,0,PI/2),false,12); g.blob("snowroof",Vector3(0,0.74,0),Vector3(15.0,0.30,0.55)); g.solid(Vector3(0,0.4,0),Vector3(17.0,0.8,0.7))
		for k in 16: var x:=-7.5+k; g.cyl("bark",Vector3(x,0.7+0.25*sin(k*2.1),0.3*sin(k*1.3)),0.012,0.04,1.3,Vector3(sin(k*1.9),0,sin(k*2.7)*0.8),false,5)
		n.add_child(g.body()); var a:=Act.make(Vector3(9.0,1.5,1.5),Vector3([0.0,-1.0,1.0][i],0.6,0),func()->String: return "Baumstamm zersägen",func()->void: World.c_story.rpc_id(1,"log",i),4.0); n.add_child(a); logs.append(n)
	at_.log=at(cx(LOG_Z),LOG_Z,1.5)
func _gate()->void:
	var z:=GATE_Z; var o:=at(cx(z),z); var g:=Geo.new(8)
	for s in [-1.0,1.0]:
		g.box("concrete",Vector3(s*4.2,1.6,0),Vector3(1.0,3.6,1.0)); g.box("lamp_red",Vector3(s*4.2,3.5,0),Vector3(0.25,0.2,0.25),Vector3.ZERO,false)
		for k in 9: var q:=Vector3(s*(5.6+k*1.9),0,0); var hy:=height(o.x+q.x,z)-o.y; g.box("concrete",Vector3(q.x,hy+0.8,sin(k*2.0)*0.12),Vector3(1.85,2.6,0.32),Vector3(0,0,sin(k*3.1)*0.03)); g.cyl("rust",Vector3(q.x,hy+2.35,0),0.02,0.02,1.9,Vector3(0,0,PI/2),false,5); _block(o.x+q.x,z,0.9)
		_block(o.x+s*4.2,z,0.8)
	var b:=g.body(); b.position=o; add_child(b)
	for s in [-1.0,1.0]:
		var w:=Geo.new(); for y in [0.5,1.3,2.1]: w.box("rust",Vector3(-s*1.85,y,0),Vector3(3.6,0.14,0.10))
		for k in 6: w.box("rust",Vector3(-s*(0.3+k*0.62),1.3,0),Vector3(0.10,2.0,0.06))
		w.solid(Vector3(-s*1.85,1.3,0),Vector3(3.6,2.2,0.12)); var n:=Node3D.new(); n.position=o+Vector3(s*3.7,0,0); n.add_child(w.body()); add_child(n); gate.append(n)
	act(Vector3(1.4,1.6,1.4),o+Vector3(4.2,1.2,0),func()->String: return "" if World.story.state.get("gate",false) else "Tor aufkurbeln",func()->void: World.c_story.rpc_id(1,"gate"),7.0); at_.gate=o+Vector3(0,2.0,0)
func _port(g:Geo)->void:
	g.box("concrete",Vector3(OX,0.0,QUAY+6.0),Vector3(124.0,4.6,16.0)); g.box("beam",Vector3(OX,2.42,QUAY-1.7),Vector3(124.0,0.30,0.5))
	for i in 7: g.box("black",Vector3(OX-54.0+i*18.0,1.3,QUAY-2.15),Vector3(0.7,2.2,0.35),Vector3.ZERO,false)
	# Lagerhalle links, Container rechts, Kran am Kai
	var w:=Geo.new(5); w.box("corr",Vector3(0,3.0,-7.0),Vector3(26,6.4,0.2)); w.box("corr",Vector3(-13,3.0,0),Vector3(0.2,6.4,14)); w.box("corr",Vector3(13,3.0,0),Vector3(0.2,6.4,14)); for s in [-1.0,1.0]: w.box("corr",Vector3(s*8.6,3.0,7.0),Vector3(8.8,6.4,0.2)); w.box("corr",Vector3(0,7.1,s*3.7),Vector3(26.6,0.14,8.2),Vector3(s*0.28,0,0)); w.box("snowroof",Vector3(0,7.24,s*3.7),Vector3(26.6,0.20,8.2),Vector3(s*0.28,0,0),false)
	w.box("corr",Vector3(0,5.2,7.0),Vector3(8.4,2.0,0.2)); for i in 5: Places.crate(w,Vector3(-9.0+i*1.6,-0.05,-5.2+0.3*sin(i*2.0)),1.1,i*0.4)
	Places.merge(g,w,Transform3D(Basis(Vector3.UP,PI/2),at(OX-46.0,-988.0))); at_.hall=at(OX-37.0,-988.0)
	var cm:=["redpaint","green","rust","corr","yellow"]
	for e in [[34,-968,0.0,0],[37.5,-968.3,0.05,0],[35.5,-968,0.0,1],[46,-975,1.5,0],[30,-990,1.62,0],[-14,-960,0.3,0],[16,-1000,0.05,0],[4,-992,1.4,0],[-32,-976,0.2,0],[-8,-1000,0.7,0],[-20,-1004,1.5,0],[52,-996,0.1,0],[52,-996,0.1,1]]:
		var p:=at(OX+e[0],e[1]); var m:String=cm[absi(int(e[0]*3+e[1]))%5]; var b:=Basis(Vector3.UP,e[2]); var o:=p+Vector3(0,1.25+e[3]*2.5,0); g.box(m,o,Vector3(2.4,2.45,6.0),Vector3(0,e[2],0)); g.box("snowroof",o+Vector3(0,1.26,0),Vector3(2.3,0.14,5.9),Vector3(0,e[2],0),false)
		for k in 9: for s in [-1.0,1.0]: g.box(m,o+b*Vector3(s*1.22,0,-2.7+k*0.67),Vector3(0.05,2.3,0.22),Vector3(0,e[2],0),false)
		if e[3]==0: for k in [-2.0,0.0,2.0]: var q:=p+b*Vector3(0,0,k); _block(q.x,q.z,1.3)
	for e in [[-3,-985],[-1.9,-985.4],[-2.4,-984.2],[22,-1012],[23.1,-1012.5],[-30,-1014],[8,-966]]: Places.barrel(g,at(OX+e[0],e[1]))
	for e in [[6,-1006,1.2],[7.4,-1006.5,1.0],[-9,-1012,1.2],[-10.5,-1011,0.9],[26,-978,1.2]]: Places.crate(g,at(OX+e[0],e[1],-0.04),e[2],e[0])
	for e in [[-24,-1010],[2,-1014],[28,-1010],[-8,-972],[20,-962]]:
		var p:=at(OX+e[0],e[1]); g.cyl("darksteel",p+Vector3(0,2.6,0),0.06,0.09,5.4); g.box("darksteel",p+Vector3(0,5.2,-0.5),Vector3(0.08,0.08,1.1),Vector3.ZERO,false); g.box("lamp_warm",p+Vector3(0,5.1,-1.0),Vector3(0.22,0.10,0.4),Vector3.ZERO,false)
		var l:=OmniLight3D.new(); l.position=p+Vector3(0,4.8,-1.0); l.light_color=Color(1,0.72,0.42); l.light_energy=2.6; l.omni_range=17; l.distance_fade_enabled=true; l.distance_fade_begin=90; add_child(l)
	var k:=at(OX+44.0,-1021.0); for x in [-3.0,3.0]: for z in [-2.5,2.5]: g.box("yellow",k+Vector3(x,5.5,z),Vector3(0.4,11.0,0.4))
	g.box("yellow",k+Vector3(0,11.2,-6.0),Vector3(1.1,1.0,26.0)); g.box("yellow",k+Vector3(0,11.0,0),Vector3(6.6,0.5,5.6)); g.box("darksteel",k+Vector3(0,7.8,-13.0),Vector3(0.05,6.0,0.05),Vector3.ZERO,false); g.box("rust",k+Vector3(1.8,9.6,0),Vector3(2.0,2.0,2.2))
	# Poller mit den Leinen
	for i in 2:
		var p:=Vector3(OX+[-26.0,24.0][i],2.3,QUAY+1.0); g.cyl("darksteel",p+Vector3(0,0.35,0),0.30,0.22,0.7,Vector3.ZERO,true); at_["line%d"%i]=p+Vector3(0,0.6,0)
		act(Vector3(1.3,1.4,1.3),p+Vector3(0,0.6,0),func()->String: return "Leine loseisen" if World.story.can_line(i) else "",func()->void: World.c_story.rpc_id(1,"line",i),4.0)
	at_.gang=Vector3(OX-1.0,2.3,QUAY+0.2); act(Vector3(2.6,2.2,2.0),at_.gang+Vector3(0,1.0,-1.0),func()->String: return "An Bord gehen" if World.story.can_board() else "",func()->void: World.c_story.rpc_id(1,"board"),0.6)

# ---------- Das Schiff ----------
static func ship_mats()->void:
	Mats.surf("s_red","Metal063",{"scale":0.25,"tint":Color(1.5,0.20,0.13),"metallic":0.05,"rough_add":0.25,"snow":0.35,"local_space":true}); Mats.surf("s_black","Metal063",{"scale":0.25,"tint":Color(0.075,0.08,0.09),"metallic":0.15,"rough_add":0.3,"local_space":true}); Mats.surf("s_white","Metal063",{"scale":0.3,"tint":Color(1.15,1.12,1.05),"metallic":0.05,"rough_add":0.3,"snow":0.5,"local_space":true}); Mats.surf("s_deck","DiamondPlate008A",{"scale":0.5,"tint":Color(0.34,0.40,0.36),"metallic":0.3,"rough_add":0.3,"snow":0.55,"local_space":true})
## Halbe Rumpfbreite: s von -1 (Heck) bis 1 (Bug), t von 0 (Kiel) bis 1 (Deck)
static func hull(s:float,t:float)->float:
	var bow:=1.0-pow(clampf((s-0.35)/0.65,0,1),2.2)*lerpf(1.0,0.94,t); var stern:=1.0-pow(clampf((-s-0.6)/0.4,0,1),2.5)*lerpf(0.75,0.22,t); return 9.0*bow*stern*lerpf(0.72,1.0,sqrt(t))
func _ship()->void:
	ship_mats(); ship=Node3D.new(); ship.position=Vector3(OX,SEA,QUAY-13.2); add_child(ship); at_.ship=Vector3(OX,9.0,QUAY-10.0)
	const L:=46.0; const SN:=36; var bands:=[["s_black",0.0,0.22],["s_red",0.22,1.0]]; var am:ArrayMesh=null; var mats:=[]
	var pt:=func(s:float,t:float,sd:float)->Vector3: return Vector3(s*L+pow(clampf(s,0,1),3.0)*t*5.0,-1.5+t*(7.6+pow(absf(s),3.0)*2.2),sd*Passage.hull(s,t))
	for b in bands:
		var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tn:=2 if b[0]=="s_black" else 6
		for sd in [-1.0,1.0]:
			for i in SN:
				for j in tn:
					var s0:=-1.0+2.0*i/SN; var s1:=-1.0+2.0*(i+1)/SN; var t0:float=lerpf(b[1],b[2],float(j)/tn); var t1:float=lerpf(b[1],b[2],float(j+1)/tn); var q:=[pt.call(s0,t0,sd),pt.call(s1,t0,sd),pt.call(s1,t1,sd),pt.call(s0,t1,sd)]
					for k in ([0,2,1,0,3,2] if sd>0 else [0,1,2,0,2,3]): st.add_vertex(q[k])
		for j in tn:	# Heckspiegel
			var t0:float=lerpf(b[1],b[2],float(j)/tn); var t1:float=lerpf(b[1],b[2],float(j+1)/tn); var q:=[pt.call(-1.0,t0,-1.0),pt.call(-1.0,t0,1.0),pt.call(-1.0,t1,1.0),pt.call(-1.0,t1,-1.0)]
			for k in [0,2,1,0,3,2]: st.add_vertex(q[k])
		st.index(); st.generate_normals(); am=st.commit(am); mats.append(b[0])
	var ds:=SurfaceTool.new(); ds.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SN: var s0:=-1.0+2.0*i/SN; var s1:=-1.0+2.0*(i+1)/SN; var q:=[pt.call(s0,0.90,-0.98),pt.call(s1,0.90,-0.98),pt.call(s1,0.90,0.98),pt.call(s0,0.90,0.98)]; for k in [0,1,2,0,2,3]: ds.set_normal(Vector3.UP); ds.add_vertex(q[k])
	am=ds.commit(am); mats.append("s_deck"); for i in mats.size(): am.surface_set_material(i,Mats.get_m(mats[i]))
	var hm:=MeshInstance3D.new(); hm.mesh=am; ship.add_child(hm)
	var g:=Geo.new(3); var W:="s_white"; g.solid(Vector3(0,2.3,0),Vector3(78,6.2,17.2)); const D:=5.35
	for e in [[Vector3(-12,D+1.5,0),Vector3(30,3.0,14)],[Vector3(-11,D+4.4,0),Vector3(24,2.8,12)],[Vector3(-7,D+7.2,0),Vector3(15,2.8,11)],[Vector3(-4,D+10.0,0),Vector3(8.5,2.8,14.5)]]:
		g.box(W,e[0],e[1]); g.box("s_deck",e[0]+Vector3(0,e[1].y/2+0.05,0),Vector3(e[1].x+1.0,0.12,e[1].z+1.0),Vector3.ZERO,false)
		var n:=int(e[1].x/2.0); for i in n: for s in [-1.0,1.0]: g.box("lamp_warm" if (i*7+int(e[0].y))%3 else "black",e[0]+Vector3(-e[1].x/2+1.0+i*2.0,0.35,s*(e[1].z/2+0.02)),Vector3(0.75,0.75,0.06),Vector3.ZERO,false)
	g.box("lamp_warm",Vector3(0.28,D+10.4,0),Vector3(0.06,1.0,13.4),Vector3.ZERO,false); for i in 8: g.box(W,Vector3(0.32,D+10.4,-6.5+i*1.86),Vector3(0.10,1.1,0.18),Vector3.ZERO,false)
	g.cyl("yellow",Vector3(-19,D+9.0,0),1.7,2.1,6.5,Vector3(0,0,0.08),false,20); g.cyl("black",Vector3(-19.3,D+12.0,0),1.75,1.75,1.0,Vector3(0,0,0.08),false,20); g.cyl(W,Vector3(-4,D+15.5,0),0.12,0.25,8.5); g.box(W,Vector3(-4,D+17.0,0),Vector3(0.2,0.2,5.0),Vector3.ZERO,false); g.box("lamp_red",Vector3(-4,D+19.9,0),Vector3(0.3,0.3,0.3),Vector3.ZERO,false)
	g.cyl("yellow",Vector3(17,D+3.0,0),0.35,0.55,6.0); g.box("yellow",Vector3(23.5,D+6.8,0),Vector3(14.0,0.5,0.5),Vector3(0,0,0.18),false); for i in 4: Places.crate(g,Vector3(26.0+i*1.7,D,-2.0+i),1.3,i*0.5)
	for s in [-1.0,1.0]:
		g.blob("yellow",Vector3(-16,D+6.2,s*7.2),Vector3(7.0,2.0,2.4)); g.box("darksteel",Vector3(-18.5,D+6.6,s*6.8),Vector3(0.2,2.6,0.2),Vector3.ZERO,false); g.box("darksteel",Vector3(-13.5,D+6.6,s*6.8),Vector3(0.2,2.6,0.2),Vector3.ZERO,false)
		for i in 30: var ss:=-0.86+i*0.058; var p:Vector3=pt.call(ss,0.9,s*0.97); g.cyl(W,p+Vector3(0,0.55,0),0.03,0.03,1.1,Vector3.ZERO,false,5)
		for i in 29: var p:Vector3=pt.call(-0.86+i*0.058,0.9,s*0.97); var q:Vector3=pt.call(-0.86+(i+1)*0.058,0.9,s*0.97); for y in [0.6,1.08]: var v:=q-p; g.box(W,(p+q)/2+Vector3(0,y,0),Vector3(v.length(),0.04,0.04),Vector3(0,atan2(-v.z,v.x),0),false)
	ship.add_child(g.body())
	for e in [[24.0,8.4],[-24.0,8.4]]: var l:=Label3D.new(); l.text="NORDSTERN"; l.font=Ui.head; l.font_size=160; l.pixel_size=0.011; l.outline_size=0; l.modulate=Color(0.75,0.75,0.72); l.position=Vector3(e[0],3.6,e[1]+0.75); ship.add_child(l); break
	for x in [-30.0,4.0,30.0]: var sp:=SpotLight3D.new(); sp.position=Vector3(x,D+8.0,7.0); sp.rotation_degrees=Vector3(-20,180,0); sp.light_color=Color(1,0.93,0.8); sp.light_energy=14; sp.spot_range=75; sp.spot_angle=38; sp.light_volumetric_fog_energy=1.0; ship.add_child(sp)
	smoke=GPUParticles3D.new(); var pm:=ParticleProcessMaterial.new(); pm.direction=Vector3(0.7,1,0.3); pm.spread=12; pm.initial_velocity_min=2.0; pm.initial_velocity_max=3.4; pm.gravity=Vector3(0.5,0.1,0.3); pm.scale_min=2.0; pm.scale_max=5.0; pm.color=Color(0.20,0.20,0.21,0.35); var sq:=QuadMesh.new(); sq.size=Vector2(1.6,1.6); sq.material=_puffm(); smoke.process_material=pm; smoke.draw_pass_1=sq; smoke.amount=40; smoke.lifetime=7.0; smoke.preprocess=7.0; smoke.position=Vector3(-19.4,D+13.0,0); smoke.visibility_aabb=AABB(Vector3(-30,-5,-30),Vector3(70,50,70)); ship.add_child(smoke)
	# Fahrrinne: dunkles Wasser und Schollen
	var wm:=StandardMaterial3D.new(); wm.albedo_color=Color(0.02,0.045,0.06); wm.roughness=0.06; wm.metallic_specular=0.9; var wp:=PlaneMesh.new(); wp.size=Vector2(150,25); wp.material=wm; var wi:=MeshInstance3D.new(); wi.mesh=wp; wi.position=Vector3(OX+18.0,SEA+0.06,QUAY-14.5); add_child(wi)
	var wp2:=PlaneMesh.new(); wp2.size=Vector2(420,22); wp2.material=wm; var w2:=MeshInstance3D.new(); w2.mesh=wp2; w2.position=Vector3(OX+270.0,SEA+0.04,QUAY-60.0); w2.rotation.y=0.22; add_child(w2)
	var r:=RandomNumberGenerator.new(); r.seed=4; var fl:=Geo.new(); for i in 46: var x:=r.randf_range(-55,92); var z:=(-25.0+r.randf_range(-2.0,1.5)) if absf(x)<48 or r.randf()<0.4 else r.randf_range(-24,-4); fl.box("snowroof",Vector3(OX+x,SEA+0.08,QUAY+z),Vector3(r.randf_range(1.2,4.5),0.35,r.randf_range(1.0,3.2)),Vector3(r.randf_range(-.05,.05),r.randf()*3.0,r.randf_range(-.05,.05)),false)
	var fm:=MeshInstance3D.new(); fm.mesh=fl.mesh(); add_child(fm)
	# Gangway und Leinen
	var gg:=Geo.new(); var a:Vector3=at_.gang+Vector3(0,0.1,-0.6); var b2:=Vector3(OX-1.0,SEA+D+0.1,QUAY-4.6); var v:=b2-a; var tl:=atan2(v.y,-v.z); gg.box("planks_in",(a+b2)/2,Vector3(1.5,0.12,v.length()),Vector3(tl,0,0)); for s in [-0.72,0.72]: gg.box("steel",(a+b2)/2+Vector3(s,0.95,0),Vector3(0.05,0.05,v.length()),Vector3(tl,0,0),false)
	gang=gg.body(); add_child(gang)
	for i in 2:
		var p0:Vector3=at_["line%d"%i]; var p1:=Vector3(p0.x+[-9.0,9.0][i],SEA+6.0,QUAY-5.4 if i==0 else QUAY-5.2); var rg:=Geo.new(); var last:=p0
		for k in range(1,9): var t:=k/8.0; var p:=p0.lerp(p1,t)-Vector3(0,sin(t*PI)*0.8,0); var d:=p-last; rg.cyl("tarp",(p+last)/2,0.05,0.05,d.length()+0.03,Basis(Quaternion(Vector3.UP,d.normalized())).get_euler(),false,6); last=p
		var m:=MeshInstance3D.new(); m.mesh=rg.mesh(); add_child(m); ropes.append(m)
static func _puffm()->StandardMaterial3D:
	var m:=StandardMaterial3D.new(); m.albedo_texture=load("res://assets/tex/puff.png"); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo=true; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; return m
func _avalanche()->void:
	var ball:=Forest.rock_mesh(58); ball.surface_set_material(0,Mats.get_m("snowroof"))
	snowwall=Node3D.new(); snowwall.visible=false; add_child(snowwall)
	for e in [[170,8.0,Vector3(27,3.5,5),3.0,Color(0.88,0.91,0.96,0.95)],[130,15.0,Vector3(32,8,9),4.5,Color(0.82,0.86,0.93,0.7)]]:
		var p:=GPUParticles3D.new(); var pm:=ParticleProcessMaterial.new(); pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents=e[2]; pm.direction=Vector3(0,0.5,-1); pm.spread=50; pm.initial_velocity_min=2.0; pm.initial_velocity_max=8.0; pm.gravity=Vector3(0,-1.5,0); pm.scale_min=0.6; pm.scale_max=1.4; pm.color=e[4]; pm.angle_min=-180; pm.angle_max=180
		var q:=QuadMesh.new(); q.size=Vector2(e[1],e[1]); q.material=_puffm(); p.process_material=pm; p.draw_pass_1=q; p.amount=e[0]; p.lifetime=e[3]*0.6; p.position=Vector3(0,e[2].y,0); p.local_coords=false; p.visibility_aabb=AABB(Vector3(-60,-30,-60),Vector3(120,80,120)); p.emitting=false; snowwall.add_child(p)
	var r:=RandomNumberGenerator.new(); r.seed=12
	for i in 34: var m:=MeshInstance3D.new(); m.mesh=ball; var sz:=r.randf_range(1.6,4.6); m.scale=Vector3(sz*1.3,sz,sz); m.position=Vector3(-27.0+i*1.64,sz*0.18,r.randf_range(-1.5,4.0)); m.set_meta("w",r.randf_range(1.2,2.4)); snowwall.add_child(m)
	rumble=AudioStreamPlayer3D.new(); rumble.stream=Sfx.loop("rumble"); rumble.unit_size=22; rumble.max_db=0; rumble.volume_db=-2; rumble.max_distance=260; rumble.bus="Effekte"; snowwall.add_child(rumble)
## Lawine an Stelle z zeigen, z>900: keine
func show_ava(z:float)->void:
	var on:=z<900.0
	if on!=snowwall.visible: snowwall.visible=on; for c in snowwall.get_children(): if c is GPUParticles3D: c.emitting=on
	if on:
		var t:=Time.get_ticks_msec()/1000.0; for c in snowwall.get_children(): if c is MeshInstance3D: c.rotation.x=-t*c.get_meta("w")*2.0; c.position.y=c.scale.y*0.18+absf(sin(t*2.0*c.get_meta("w")+c.position.x))*1.2
		snowwall.position=at(cx(z),z); snowwall.rotation.y=dir(z); if not rumble.playing: rumble.play()
	elif rumble.playing: rumble.stop()
## Stand der Stationen anzeigen
func refresh(s:Dictionary)->void:
	for i in 3: _gone(logs[i],s.log[i])
	for i in 2: var y:=(1.9 if i==0 else -1.9) if s.gate else 0.0; if absf(gate[i].rotation.y-y)>0.01: create_tween().tween_property(gate[i],"rotation:y",y,0.5)
	for i in 2: ropes[i].visible=not s.lines[i]
	gang.visible=s.trip==2
static func _gone(n:Node3D,off:bool)->void:
	if n.visible==not off: return
	n.visible=not off; for c in n.find_children("*","CollisionShape3D",true,false): c.set_deferred("disabled",off)
## Wie tief die Raupe in Hindernissen steckt (0: frei). Reine Rechnung, fuer den Fahrer
func pen(x:float,z:float,r:float,s:Dictionary)->float:
	var o:=0.0; var f:=Vector2(-sin(r),-cos(r)); var q:=Vector2(-f.y,f.x); var c:=Vector2(x,z)
	for e in [Vector2(-1.5,2.8),Vector2(0,2.9),Vector2(1.5,2.8),Vector2(-1.5,0.4),Vector2(1.5,0.4),Vector2(-1.4,-2.2),Vector2(1.4,-2.2)]:
		var p:Vector2=c+q*e.x+f*e.y; var k:=floori(p.y/20.0)
		for j in [k-1,k,k+1]: for t in trunks.get(j,[]): o+=maxf(0.0,t.z+0.25-Vector2(p.x-t.x,p.y-t.y).length())
		o+=maxf(0.0,absf(p.x-cx(p.y))-half(p.y)-4.0)+maxf(0.0,QUAY+9.0-p.y)+maxf(0.0,p.y-16.0)
		if s.log.has(false) and p.y>LOG_Z-12.0: o+=maxf(0.0,LOG_Z+3.0-p.y)
		if not s.gate and p.y>GATE_Z-9.0: o+=maxf(0.0,GATE_Z+0.4-p.y)
	return o
