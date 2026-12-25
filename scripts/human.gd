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
## Teile der Winterausruestung, nur fuer Menschen; Gegner behalten die zerrissene Kleidung
const OUTFIT:=["Coat","Hood","Fur","Trousers","Boots2","Soles","Cuffs","Hat2","HatFur","Lens","Strap","Pack","Roll","Belt","Straps","Gloves2","Beard"]
const RAGS:=["Parka","Pants","Scarf","Beanie","Boots","Gloves"]
func player_look(c:Dictionary,col:Color)->void:
	part("Body").visible=false; part("BodyP").visible=true; var hd:int=c.get("head",0); var bd:int=c.get("body",0); var hn:int=c.get("hands",0); var ft:int=c.get("feet",0)
	for n in RAGS: part(n).visible=false
	for n in OUTFIT: part(n).visible=true
	for n in ["Eyebrows","Eyes","Mask"]: part(n).visible=true
	var fur:=Color(0.30,0.25,0.18); part("Mask").material_override=cloth(Color(0.055,0.055,0.06))
	part("Coat").material_override=cloth([col*0.75,col,col*0.9,Color(0.42,0.17,0.05)][bd],0.72); part("Hood").material_override=part("Coat").material_override; part("Hood").visible=bd>=1; part("Fur").visible=bd>=2; part("Fur").material_override=cloth(fur)
	part("Trousers").material_override=cloth(Color(0.085,0.082,0.075)); part("Boots2").material_override=cloth([Color(0.055,0.04,0.03),Color(0.075,0.052,0.036),Color(0.12,0.115,0.10)][ft],0.6); part("Soles").material_override=cloth(Color(0.02,0.02,0.02),0.8); part("Cuffs").visible=ft>=1; part("Cuffs").material_override=cloth(fur)
	part("Beanie").visible=hd<2; part("Beanie").material_override=cloth([Color(0.07,0.07,0.075),Color(0.20,0.07,0.055),Color.BLACK][hd]); part("Hat2").visible=hd>=2; part("HatFur").visible=hd>=2; part("Hat2").material_override=cloth(Color(0.15,0.10,0.07),0.7); part("HatFur").material_override=cloth(fur*0.9)
	var gl:=StandardMaterial3D.new(); gl.albedo_color=Color(0.02,0.022,0.03); gl.metallic=0.4; gl.roughness=0.12; part("Lens").material_override=gl; part("Lens").visible=hd>=1; part("Strap").visible=hd>=1; part("Strap").material_override=cloth(Color(0.03,0.03,0.03))
	part("Pack").material_override=cloth(Color(0.125,0.115,0.075)); part("Roll").material_override=cloth(col.lerp(Color(0.16,0.13,0.09),0.6)); part("Belt").material_override=cloth(Color(0.06,0.045,0.03),0.6); part("Straps").material_override=part("Belt").material_override
	# Haendler Juri: Vollbart statt Maske und Brille, Fellmantel, kein Rucksack
	var ju:bool=c.get("beard",false); part("Beard").visible=ju; part("Beard").material_override=cloth(Color(0.33,0.30,0.26))
	if ju:
		for n in ["Mask","Lens","Strap","Pack","Roll","Straps"]: part(n).visible=false
		part("Coat").material_override=cloth(Color(0.20,0.13,0.08)); part("Hood").material_override=part("Coat").material_override; part("Fur").material_override=cloth(Color(0.42,0.36,0.27))
	part("Gloves2").material_override=cloth([Color(0.05,0.045,0.04),Color(0.10,0.07,0.045),Color(0.16,0.11,0.07)][hn],0.7)
func husk_look(v:int)->void:
	for n in OUTFIT: part(n).visible=false
	part("BodyP").visible=false; var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/husk.gdshader"); var src:=part("Body").mesh.surface_get_material(0) as BaseMaterial3D; if src: m.set_shader_parameter("t_col",src.albedo_texture); if src.normal_texture: m.set_shader_parameter("t_nrm",src.normal_texture)
	m.set_shader_parameter("t_noise",Mats.noise()); part("Body").material_override=m
	var em:=StandardMaterial3D.new(); em.albedo_color=Color(0.7,0.85,0.95); em.emission_enabled=true; em.emission=Color(0.45,0.8,1.0); em.emission_energy_multiplier=1.6; part("Eyes").material_override=em
	part("Eyebrows").visible=false; part("Mask").visible=false; part("Gloves").visible=v%4==3; part("Boots").visible=v%2==0; part("Scarf").visible=v%3==0; part("Beanie").visible=v%5==0; part("Parka").visible=v%3!=1
	for n in ["Parka","Pants","Scarf","Beanie","Boots","Gloves"]:
		var c:=cloth([Color(0.10,0.095,0.075),Color(0.075,0.085,0.095),Color(0.10,0.07,0.05)][(v+n.length())%3]); c.set_shader_parameter("frost",0.3); c.set_shader_parameter("torn",0.42 if n in ["Parka","Pants"] else 0.0); part(n).material_override=c
