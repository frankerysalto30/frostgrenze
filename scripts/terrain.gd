class_name Terrain
extends Node3D
## Tal aus einem festen Seed: auf jedem Rechner identisch, muss also nicht uebertragen werden
const N:=257
const STEP:=2.0
const HALF:=(N-1)*STEP/2.0
const LAKE:=Vector2(-95,40)
const LAKE_R:=48.0
# Bauplaetze: Mitte, Radius flach, Radius Uebergang
const PADS:={"cabin":[Vector2(0,20),9.0,24.0],"station":[Vector2(112,-88),19.0,42.0],"camp":[Vector2(-78,-98),13.0,28.0],"farm":[Vector2(96,92),12.0,26.0]}
const PATHS:=[[Vector2(0,28),Vector2(22,-10),Vector2(48,-48),Vector2(84,-66),Vector2(112,-68)],[Vector2(22,-10),Vector2(-22,-44),Vector2(-58,-78),Vector2(-78,-90)],[Vector2(4,30),Vector2(34,62),Vector2(66,78),Vector2(90,88)]]
var H:=PackedFloat32Array()
var col:=PackedColorArray()
var pad_y:={}
var _n1:=FastNoiseLite.new()
var _n2:=FastNoiseLite.new()
var lake_y:=-4.0
var far:Passage	## zweite Karte: Pass und Hafen, nur waehrend der Fahrt

func base(x:float,z:float)->float:
	var h:=_n1.get_noise_2d(x,z)*13.0+_n2.get_noise_2d(x,z)*2.0
	var r:=Vector2(x,z).length()+_n1.get_noise_2d(x*1.7+99,z*1.7)*26.0
	var k:=smoothstep(158.0,250.0,r)
	h+=k*(46.0+absf(_n2.get_noise_2d(x*0.6,z*0.6))*34.0+_n2.get_noise_2d(x*2.3,z*2.3)*9.0)
	return h

static func seg_dist(p:Vector2,a:Vector2,b:Vector2)->float:
	var ab:=b-a; var t:=clampf((p-a).dot(ab)/ab.length_squared(),0,1); return p.distance_to(a+ab*t)
static func path_dist(p:Vector2)->float:
	var d:=1e9
	for path in PATHS:
		for i in path.size()-1: d=minf(d,seg_dist(p,path[i],path[i+1]))
	return d

func generate()->void:
	_n1.seed=4711; _n1.frequency=0.0075; _n1.fractal_octaves=3
	_n2.seed=815; _n2.frequency=0.035; _n2.fractal_octaves=4
	for k in PADS: pad_y[k]=base(PADS[k][0].x,PADS[k][0].y)
	pad_y["station"]=maxf(pad_y["station"],1.0)
	lake_y=-5.0
	H.resize(N*N); col.resize(N*N)
	for j in N:
		for i in N:
			var x:=i*STEP-HALF; var z:=j*STEP-HALF; var p:=Vector2(x,z); var h:=base(x,z); var c:=Color(0,0,0,1)
			var dl:=p.distance_to(LAKE)+_n2.get_noise_2d(x*0.7,z*0.7)*12.0
			h=lerpf(lake_y,h,smoothstep(LAKE_R-3.0,LAKE_R+26.0,dl)); h=lerpf(h,maxf(h,lake_y+0.25),1.0 if dl>LAKE_R-3.0 else 0.0)
			if dl<LAKE_R-3.0: h=lake_y
			c.g=1.0-smoothstep(LAKE_R-9.0,LAKE_R-2.0,dl)
			for k in PADS:
				var d:=p.distance_to(PADS[k][0]); h=lerpf(pad_y[k],h,smoothstep(PADS[k][1],PADS[k][2],d))
			var pd:=path_dist(p)+_n2.get_noise_2d(x*2,z*2)*1.5
			if pd<7.0:
				var sm:=(base(x-6,z)+base(x+6,z)+base(x,z-6)+base(x,z+6))/4.0-0.25
				var near_pad:=false
				for k in PADS: if p.distance_to(PADS[k][0])<PADS[k][2]: near_pad=true
				if not near_pad: h=lerpf(sm,h,smoothstep(2.0,7.0,pd))
				c.r=(1.0-smoothstep(1.0,3.6,pd))*0.9
			H[j*N+i]=h; col[j*N+i]=c
	_build()

func hi(i:int,j:int)->float: return H[clampi(j,0,N-1)*N+clampi(i,0,N-1)]
## exakt passend zur Dreiecksteilung der Kollision
func height(x:float,z:float)->float:
	if far and x>1000.0: return far.height(x,z)
	var fx:=clampf((x+HALF)/STEP,0,N-1.001); var fz:=clampf((z+HALF)/STEP,0,N-1.001); var i:=int(fx); var j:=int(fz); fx-=i; fz-=j
	var a:=hi(i,j); var b:=hi(i+1,j); var c:=hi(i,j+1); var d:=hi(i+1,j+1)
	if fx+fz<1.0: return a+(b-a)*fx+(c-a)*fz
	return d+(c-d)*(1-fx)+(b-d)*(1-fz)
func normal(x:float,z:float)->Vector3:
	return Vector3(height(x-1,z)-height(x+1,z),2.0,height(x,z-1)-height(x,z+1)).normalized()
func is_ice(x:float,z:float)->bool: return far.is_ice(x,z) if far and x>1000.0 else Vector2(x,z).distance_to(LAKE)<LAKE_R+4 and col[clampi(roundi((z+HALF)/STEP),0,N-1)*N+clampi(roundi((x+HALF)/STEP),0,N-1)].g>0.45
func at(x:float,z:float,o:=0.0)->Vector3: return Vector3(x,height(x,z)+o,z)

static func mat()->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/terrain.gdshader")
	m.set_shader_parameter("t_noise",Mats.noise()); m.set_shader_parameter("s_nrm",load("res://assets/tex/Snow006_n.jpg")); m.set_shader_parameter("r_col",load("res://assets/tex/Rock030_c.jpg")); m.set_shader_parameter("r_nrm",load("res://assets/tex/Rock030_n.jpg"))
	return m
func _build()->void:
	var m:=mat()
	const C:=64
	for cj in (N-1)/C:
		for ci in (N-1)/C:
			var v:=PackedVector3Array(); var n:=PackedVector3Array(); var c:=PackedColorArray(); var ix:=PackedInt32Array()
			for j in C+1:
				for i in C+1:
					var gi:int=ci*C+i; var gj:int=cj*C+j
					v.append(Vector3(gi*STEP-HALF,hi(gi,gj),gj*STEP-HALF)); n.append(Vector3(hi(gi-1,gj)-hi(gi+1,gj),2*STEP,hi(gi,gj-1)-hi(gi,gj+1)).normalized()); c.append(col[gj*N+gi])
			for j in C:
				for i in C:
					var a:int=j*(C+1)+i; ix.append_array([a,a+1,a+C+1,a+1,a+C+2,a+C+1])
			var arr:=[]; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX]=v; arr[Mesh.ARRAY_NORMAL]=n; arr[Mesh.ARRAY_COLOR]=c; arr[Mesh.ARRAY_INDEX]=ix
			var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); am.surface_set_material(0,m)
			var mi:=MeshInstance3D.new(); mi.mesh=am; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	_ring(m)
	var b:=StaticBody3D.new(); b.collision_layer=1; b.collision_mask=0; b.name="Ground"; var cs:=CollisionShape3D.new(); var hs:=HeightMapShape3D.new(); hs.map_width=N; hs.map_depth=N
	var half:=PackedFloat32Array(); half.resize(N*N)
	for i in N*N: half[i]=H[i]/STEP
	hs.map_data=half; cs.shape=hs; cs.scale=Vector3.ONE*STEP; b.add_child(cs); add_child(b)

## Hohe Berge rund um das Tal, nur Kulisse. Haengt an festen Koordinaten, beruehrt das begehbare Gelaende nicht.
func _ring(m:Material)->void:
	const S:=11.0; const K:=64; var W:=K*2+1; var nr:=FastNoiseLite.new(); nr.seed=77; nr.frequency=0.0052; nr.fractal_type=FastNoiseLite.FRACTAL_RIDGED; nr.fractal_octaves=5; nr.fractal_gain=0.40
	var h:=PackedFloat32Array(); h.resize(W*W)
	for j in W:
		for i in W:
			var x:=(i-K)*S; var z:=(j-K)*S; var q:=maxf(absf(x),absf(z))-HALF; var e:=height(x,z); var r:=Vector2(x,z).length()
			if q<0.0: h[j*W+i]=e-9.0; continue
			var k:=smoothstep(0.0,190.0,q); var rid:=clampf(nr.get_noise_2d(x,z)*0.5+0.5,0,1); var big:=_n1.get_noise_2d(x*0.35+300,z*0.35)*0.5+0.5
			h[j*W+i]=e-3.0*(1.0-k)+k*(40.0+pow(rid,1.6)*(135.0+big*115.0))-smoothstep(560.0,700.0,r)*60.0
	var st:=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
	for j in W: for i in W: var a:int=clampi(i,1,W-2); var b:int=clampi(j,1,W-2); st[0].append(Vector3((i-K)*S,h[j*W+i],(j-K)*S)); st[1].append(Vector3(h[b*W+a-1]-h[b*W+a+1],2*S,h[(b-1)*W+a]-h[(b+1)*W+a]).normalized()); st[2].append(Color(0,0,0,1))
	for j in W-1:
		for i in W-1:
			var mx:=maxf(maxf(absf((i-K)*S),absf((i+1-K)*S)),maxf(absf((j-K)*S),absf((j+1-K)*S))); if mx<HALF-1.0: continue
			var a:int=j*W+i; st[3].append_array([a,a+1,a+W,a+1,a+W+1,a+W])
	var arr:=[]; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX]=st[0]; arr[Mesh.ARRAY_NORMAL]=st[1]; arr[Mesh.ARRAY_COLOR]=st[2]; arr[Mesh.ARRAY_INDEX]=st[3]
	var am:=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); am.surface_set_material(0,m); var mi:=MeshInstance3D.new(); mi.mesh=am; mi.name="Bergkette"; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
