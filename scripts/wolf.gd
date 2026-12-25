class_name Wolf
extends Node3D
## Wolf oder Rentier (tools/wolf.py) mit im Code berechneter Bewegung. Gleiche Bedienung wie Human: play(Name, Tempo).
const LAYERS:=6
var sk:Skeleton3D
var cur:=""
var rate:=1.0
var ph:=0.0
var t:=0.0
var mix_:={"lie":0.0,"bite":0.0,"run":0.0,"walk":0.0,"howl":0.0,"hurt":0.0,"sit":0.0}
var ix:={}
var off:=randf()*TAU
static var body_mesh:={}
static var mats:={}
static var horn_m:StandardMaterial3D
var ren:=false
static var eye_m:StandardMaterial3D
static var tooth_m:StandardMaterial3D
## dog: derselbe Koerper als Schlittenhund, mit anderem Fell und warmen Augen
## old: Legende (legend.gd), helles Fell und beim Hirsch ein Geweih aus Eis
func _init(deer:=false,dog:=false,old:=false)->void:
	ren=deer; var mk:=2 if dog else (1 if ren else 0)+(3 if old else 0)
	var s:Node3D=(load("res://assets/models/%s.glb"%("ren" if ren else "wolf")) as PackedScene).instantiate(); add_child(s); sk=s.find_children("*","Skeleton3D",true,false)[0]
	for i in sk.get_bone_count(): ix[sk.get_bone_name(i)]=[i,sk.get_bone_rest(i),sk.get_bone_global_rest(i).basis.orthonormalized()]
	if eye_m==null:
		eye_m=StandardMaterial3D.new(); eye_m.albedo_color=Color(0.6,0.8,0.9); eye_m.emission_enabled=true; eye_m.emission=Color(0.55,0.85,1.0); eye_m.emission_energy_multiplier=1.8
		tooth_m=StandardMaterial3D.new(); tooth_m.albedo_color=Color(0.72,0.68,0.55); tooth_m.roughness=0.4
		horn_m=StandardMaterial3D.new(); horn_m.albedo_color=Color(0.30,0.24,0.18); horn_m.roughness=0.8
	if not mats.has(mk):
		var a:=[]
		for i in LAYERS:
			var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/fur.gdshader"); m.set_shader_parameter("t_noise",Mats.noise()); m.set_shader_parameter("layer",float(i)/(LAYERS-1)); a.append(m)
			if ren: m.set_shader_parameter("lift",0.12); m.set_shader_parameter("len",0.016); m.set_shader_parameter("back",Color(0.44,0.36,0.29)); m.set_shader_parameter("belly",Color(0.80,0.76,0.69))
		if dog: for m in a: m.set_shader_parameter("back",Color(0.10,0.10,0.115)); m.set_shader_parameter("belly",Color(0.86,0.84,0.80))
		if old: for m in a: m.set_shader_parameter("back",Color(0.34,0.36,0.41) if not ren else Color(0.70,0.76,0.82)); m.set_shader_parameter("belly",Color(0.90,0.92,0.95))
		for i in LAYERS-1: a[i].next_pass=a[i+1]
		mats[mk]=a
	for m in sk.find_children("*","MeshInstance3D",true,false):
		m.extra_cull_margin=0.6
		if m.name=="Wolf":
			if not body_mesh.has(ren): body_mesh[ren]=_with_rest(m.mesh)
			m.mesh=body_mesh[ren]; m.material_override=mats[mk][0]
		elif ren: m.material_override=(horn_m if not old else Enemy.ice()) if m.name=="Antlers" else (Mats.get_m("black") if not (old and m.name=="Eyes") else eye_m)
		elif dog and m.name=="Eyes": var em:=StandardMaterial3D.new(); em.albedo_color=Color(0.16,0.09,0.04); em.roughness=0.15; m.material_override=em
		else: m.material_override=eye_m if m.name=="Eyes" else tooth_m
## Ruheform in CUSTOM0/1 ablegen, damit das Fellmuster beim Laufen am Koerper haftet
static func _with_rest(src:Mesh)->ArrayMesh:
	var a:=src.surface_get_arrays(0); var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]; var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]; var c0:=PackedFloat32Array(); var c1:=PackedFloat32Array()
	for i in v.size(): c0.append_array([v[i].x,v[i].y,v[i].z]); c1.append_array([n[i].x,n[i].y,n[i].z])
	a[Mesh.ARRAY_CUSTOM0]=c0; a[Mesh.ARRAY_CUSTOM1]=c1; var o:=ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); return o
func play(a:String,sp:=1.0,force:=false)->void:
	rate=sp
	if a!=cur or force: cur=a; t=0.0
func lie_now()->void: play("death"); mix_.lie=1.0; _pose()
func _rot(b:String,x:float,y:=0.0,z:=0.0)->void:
	var e=ix[b]; var g:Basis=e[2]; sk.set_bone_pose_rotation(e[0],((e[1] as Transform3D).basis.orthonormalized()*g.inverse()*Basis.from_euler(Vector3(x,y,z))*g).get_rotation_quaternion())
func _process(d:float)->void:
	t+=d; var want:={"lie":cur=="death","bite":cur=="z_attack" and t<0.7,"run":cur=="jog","walk":cur=="z_walk","howl":cur=="howl","hurt":cur=="hit" and t<0.35,"sit":cur=="sit"}
	for k in mix_: mix_[k]=move_toward(mix_[k],1.0 if want[k] else 0.0,d*(9.0 if k in ["bite","hurt"] else (2.6 if k=="lie" else 5.0)))
	if mix_.lie>=1.0 and t>2.0: return
	ph+=d*(6.0*rate if cur=="z_walk" else 11.5*rate if cur=="jog" else 0.0); _pose()
func _pose()->void:
	var w:float=mix_.walk; var r:float=mix_.run; var l:float=smoothstep(0.0,1.0,mix_.lie); var b:float=mix_.bite; var h:float=smoothstep(0.0,1.0,mix_.howl); var hu:float=mix_.hurt; var live:=1.0-l; var tm:=Time.get_ticks_msec()/1000.0+off; var br:=sin(tm*1.9)*0.012
	# Trab: Beinpaare ueber Kreuz. Galopp: Vorder- und Hinterbeine jeweils fast zusammen
	var legs:={"f_l":[0.0,0.0],"f_r":[PI,0.55],"h_l":[PI,PI+0.2],"h_r":[0.0,PI+0.65]}
	for k in legs:
		var a:=0.0; var fl:=0.0
		for q in [[w,0.42,0.70,legs[k][0]],[r,0.78,1.15,legs[k][1]]]: var p:float=ph+q[3]; a+=q[0]*q[1]*sin(p); fl+=q[0]*q[2]*maxf(0.0,cos(p))
		a*=live; fl*=live; var s:String=k.right(1); var out:=l*(0.25 if s=="l" else -0.12)
		if k[0]=="f": _rot("fa_"+s,a+l*0.55+b*0.35,0,out); _rot("fb_"+s,-fl-l*0.5-b*0.2); _rot("fc_"+s,fl*0.45+l*0.5)
		else: _rot("ha_"+s,a*0.9+l*0.45+fl*0.25,0,out); _rot("hb_"+s,-fl*0.75-l*0.35); _rot("hc_"+s,fl*0.6)
	var g:=sin(ph+0.3)*r*live
	_rot("root",g*0.10+b*0.10,0,l*1.45); sk.set_bone_pose_position(ix.root[0],(ix.root[1] as Transform3D).origin+Vector3(l*0.10,absf(sin(ph))*0.02*w*live+cos(ph)*0.045*r*live-l*(0.53 if not ren else 0.64)-hu*0.05+b*0.03,-b*0.16))
	var si:float=smoothstep(0.0,1.0,mix_.sit)
	if si>0.0:
		_rot("root",si*0.62); sk.set_bone_pose_position(ix.root[0],(ix.root[1] as Transform3D).origin+Vector3(0,-0.20*si,0.0))
		for q in ["l","r"]: _rot("fa_"+q,-si*0.62); _rot("ha_"+q,si*0.75); _rot("hb_"+q,-si*1.75); _rot("hc_"+q,si*1.0)
	_rot("spine",-g*0.16+br); _rot("hips",g*0.20,sin(ph)*0.06*w*live); _rot("chest",g*0.08-br,-sin(ph)*0.05*w*live)
	_rot("neck",-0.18*w-0.30*r-0.12*b+h*0.65-l*0.25+hu*0.3,sin(tm*0.6)*0.18*(1.0-w-r)*live); _rot("head",0.10*w+0.18*r+0.22*b+h*0.42+hu*0.3,sin(tm*0.6)*0.12*(1.0-w-r)*live); _rot("jaw",-0.05-r*0.12-b*0.62-h*0.38-l*0.18)
	_rot("tail1",-0.25*r+sin(ph)*0.07*live-h*0.3,sin(tm*1.3)*0.15*live+sin(ph)*0.1*w); _rot("tail2",-0.75*r-0.2*w,sin(tm*1.3-0.7)*0.2*live)
