class_name Human
extends Node3D
## Figur aus CC0-Basis (Quaternius) mit in Blender gebauter Winterkleidung; fuer Mitspieler und Gegner
var sk:Skeleton3D
var ap:AnimationPlayer
var hand:BoneAttachment3D
var cur:=""
static var lib:AnimationLibrary
static func cloth(c:Color,r:=0.95)->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/cloth.gdshader"); m.set_shader_parameter("tint",c); m.set_shader_parameter("rough",r); m.set_shader_parameter("t_noise",Mats.noise()); return m
func part(n:String)->MeshInstance3D: return sk.get_node_or_null(n)
func _init()->void:
	var s:Node3D=(load("res://assets/models/human.glb") as PackedScene).instantiate(); add_child(s); s.rotation.y=PI
	sk=s.find_children("*","Skeleton3D",true,false)[0]
	if lib==null: lib=load("res://assets/models/anims.res")
	ap=AnimationPlayer.new(); add_child(ap); ap.root_node=ap.get_path_to(sk.get_parent()) if is_inside_tree() else NodePath("../"+String(get_path_to(sk.get_parent()))); ap.add_animation_library("",lib); ap.playback_default_blend_time=0.22
	hand=BoneAttachment3D.new(); sk.add_child(hand); hand.bone_name="hand_r"
	for m in sk.find_children("*","MeshInstance3D",true,false): m.extra_cull_margin=1.0
func play(a:String,sp:=1.0,force:=false)->void:
	if a==cur and not force: ap.speed_scale=sp; return
	cur=a; ap.speed_scale=sp; if force: ap.stop(true)
	ap.play(a)
func player_look(c:Dictionary,col:Color)->void:
	part("Body").visible=false; part("BodyP").visible=true
	for n in ["Eyebrows","Eyes"]: part(n).visible=true
	part("Mask").material_override=cloth(Color(0.045,0.045,0.05)); part("Scarf").material_override=cloth(Color(0.14,0.11,0.08)); part("Pants").material_override=cloth(Color(0.07,0.07,0.075)); part("Boots").material_override=cloth(Color(0.06,0.045,0.035),0.7); part("Gloves").material_override=cloth(Color(0.05,0.045,0.04),0.8)
	part("Beanie").visible=c.get("head",0)>0; part("Beanie").material_override=cloth([Color.BLACK,Color(0.16,0.06,0.05),Color(0.20,0.15,0.10)][c.get("head",0)])
	part("Parka").material_override=cloth([col*0.7,col,col*0.85,Color(0.42,0.17,0.05)][c.get("body",0)])
func husk_look(v:int)->void:
	part("BodyP").visible=false; var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/husk.gdshader"); var src:=part("Body").mesh.surface_get_material(0) as BaseMaterial3D; if src: m.set_shader_parameter("t_col",src.albedo_texture); if src.normal_texture: m.set_shader_parameter("t_nrm",src.normal_texture)
	m.set_shader_parameter("t_noise",Mats.noise()); part("Body").material_override=m
	var em:=StandardMaterial3D.new(); em.albedo_color=Color(0.7,0.85,0.95); em.emission_enabled=true; em.emission=Color(0.45,0.8,1.0); em.emission_energy_multiplier=1.6; part("Eyes").material_override=em
	part("Eyebrows").visible=false; part("Mask").visible=false; part("Gloves").visible=v%4==3; part("Boots").visible=v%2==0; part("Scarf").visible=v%3==0; part("Beanie").visible=v%5==0; part("Parka").visible=v%3!=1
	for n in ["Parka","Pants","Scarf","Beanie","Boots","Gloves"]:
		var c:=cloth([Color(0.10,0.095,0.075),Color(0.075,0.085,0.095),Color(0.10,0.07,0.05)][(v+n.length())%3]); c.set_shader_parameter("frost",0.3); c.set_shader_parameter("torn",0.42 if n in ["Parka","Pants"] else 0.0); part(n).material_override=c
