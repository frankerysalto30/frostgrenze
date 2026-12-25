class_name Mats
extends RefCounted
## Zentrale Materialien (alle Texturen: ambientCG, CC0)
static var _c:={}
static var _noise:NoiseTexture2D
static var _nimg:ImageTexture

static func noise()->Texture2D:
	if _nimg==null:
		var n:=FastNoiseLite.new(); n.seed=11; n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency=0.012; n.fractal_octaves=5
		var im:=n.get_seamless_image(512,512); im.generate_mipmaps(); _nimg=ImageTexture.create_from_image(im)
	return _nimg

static func surf(key:String,tex:String,o:={})->ShaderMaterial:
	if _c.has(key): return _c[key]
	var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/surf.gdshader")
	m.set_shader_parameter("t_col",load("res://assets/tex/%s_c.jpg"%tex)); m.set_shader_parameter("t_nrm",load("res://assets/tex/%s_n.jpg"%tex)); m.set_shader_parameter("t_rgh",load("res://assets/tex/%s_r.jpg"%tex))
	m.set_shader_parameter("t_noise",noise())
	for k in o: m.set_shader_parameter(k,o[k])
	_c[key]=m; return m

## Stoffe der gescannten Modelle (Poly Haven, CC0): Farbe, Normalen, dazu Verschattung/Rauheit/Metall in einem Bild
static func ph(n:String)->StandardMaterial3D:
	if _c.has("ph_"+n): return _c["ph_"+n]
	var m:=StandardMaterial3D.new(); m.albedo_texture=load("res://assets/ph/%s_d.jpg"%n); m.normal_enabled=true; m.normal_texture=load("res://assets/ph/%s_n.jpg"%n); var a:Texture2D=load("res://assets/ph/%s_a.jpg"%n)
	m.ao_enabled=true; m.ao_texture=a; m.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED; m.roughness_texture=a; m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.metallic=1.0; m.metallic_texture=a; m.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	_c["ph_"+n]=m; return m
## Gescannter Gegenstand aus props.glb; mit Schnee, wenn er draussen steht
static func prop(key:String,t:String,snow:float)->Material:
	if t=="glass": return get_m("glass")
	var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/prop.gdshader"); m.set_shader_parameter("t_noise",noise()); m.set_shader_parameter("snow",snow)
	for k in [["t_col","d"],["t_nrm","n"],["t_arm","a"]]: m.set_shader_parameter(k[0],load("res://assets/ph/%s_%s.jpg"%[t,k[1]]))
	_c[key]=m; return m
static func get_m(n:String)->Material:
	if _c.has(n): return _c[n]
	if n.begins_with("ph:"): return prop(n,n.substr(3),0.0)
	if n.begins_with("phs:"): return prop(n,n.substr(4),0.85)
	match n:
		"planks": return surf(n,"Wood060",{"scale":0.9,"tint":Color(1.55,1.42,1.28),"saturation":0.28,"snow":0.62,"swap_xy":true})
		"planks_h": return surf(n,"Wood060",{"scale":0.9,"tint":Color(1.45,1.34,1.22),"saturation":0.28,"snow":0.62})
		"planks_in": return surf(n,"Wood060",{"scale":0.8,"tint":Color(0.72,0.68,0.63),"saturation":0.28})
		"beam": return surf(n,"WoodSiding008",{"scale":0.7,"tint":Color(0.85,0.74,0.66),"saturation":0.5,"snow":0.6,"swap_xy":true})
		"floor": return surf(n,"Planks023A",{"scale":0.5,"tint":Color(0.9,0.85,0.8),"saturation":0.6})
		"newwood": return surf(n,"Wood060",{"scale":0.9,"tint":Color(1.30,1.16,0.98),"saturation":0.38,"snow":0.58,"swap_xy":true})
		"newwood_h": return surf(n,"Wood060",{"scale":0.9,"tint":Color(1.22,1.08,0.90),"saturation":0.36,"snow":0.0})
		"snowroof": return surf(n,"Snow006",{"scale":0.3,"tint":Color(0.80,0.84,0.90),"snow":1.0})
		"concrete": return surf(n,"Concrete044D",{"scale":0.35,"tint":Color(1.02,1.01,0.98),"snow":0.60})
		"concrete_in": return surf(n,"Concrete044D",{"scale":0.35,"tint":Color(0.50,0.50,0.48)})
		"concrete_floor": return surf(n,"Concrete012",{"scale":0.4,"tint":Color(0.40,0.39,0.37)})
		"brick": return surf(n,"Bricks066",{"scale":0.45,"tint":Color(0.85,0.80,0.78),"snow":0.55})
		"rock": return surf(n,"Rock030",{"scale":0.35,"tint":Color(0.85,0.86,0.90),"saturation":0.5,"snow":0.80,"normal_strength":1.3})
		"rock_in": return surf(n,"Rock030",{"scale":0.35,"tint":Color(0.80,0.78,0.78),"saturation":0.5,"normal_strength":1.6})
		"beam_in": return surf(n,"WoodSiding008",{"scale":0.7,"tint":Color(0.95,0.80,0.66),"saturation":0.5,"swap_xy":true})
		"rust": return surf(n,"Metal047B",{"scale":0.6,"tint":Color(0.62,0.55,0.50),"saturation":0.7,"metallic":0.45,"snow":0.58})
		"rust_in": return surf(n,"Metal047B",{"scale":0.6,"tint":Color(0.5,0.45,0.42),"saturation":0.7,"metallic":0.4})
		"steel": return surf(n,"Metal063",{"scale":0.6,"tint":Color(0.42,0.43,0.44),"metallic":0.7,"rough_add":0.25,"snow":0.55})
		"darksteel": return surf(n,"Metal063",{"scale":0.7,"tint":Color(0.13,0.13,0.135),"metallic":0.75,"rough_add":0.25})
		"plate": return surf(n,"DiamondPlate008A",{"scale":0.7,"tint":Color(0.45,0.45,0.45),"metallic":0.7})
		"corr": return surf(n,"CorrugatedSteel005",{"scale":0.4,"tint":Color(0.42,0.44,0.44),"saturation":0.5,"metallic":0.5,"rough_add":0.2,"snow":0.62})
		"green": return surf(n,"Metal063",{"scale":0.6,"tint":Color(0.42,0.52,0.36),"metallic":0.25,"rough_add":0.3,"snow":0.6,"saturation":0.6})
		"green_in": return surf(n,"Metal063",{"scale":0.6,"tint":Color(0.30,0.38,0.30),"metallic":0.25,"rough_add":0.3})
		"gore": return surf(n,"Snow006",{"scale":0.7,"tint":Color(0.42,0.05,0.04),"rough_add":-0.25})
		"redpaint": return surf(n,"Metal063",{"scale":0.6,"tint":Color(0.85,0.13,0.09),"metallic":0.2,"rough_add":0.25})
		"yellow": return surf(n,"Metal063",{"scale":0.6,"tint":Color(1.2,0.75,0.10),"metallic":0.2,"rough_add":0.25})
		"bark": return surf(n,"Bark007",{"scale":0.9,"tint":Color(0.36,0.29,0.25),"saturation":0.25,"snow":0.45,"local_space":true,"normal_strength":1.6})
		"cloth": return surf(n,"Snow006",{"scale":2.0,"tint":Color(0.18,0.17,0.14),"local_space":true})
		"tarp": return surf(n,"Snow006",{"scale":0.5,"tint":Color(0.26,0.30,0.22),"snow":0.7})
	var m:=StandardMaterial3D.new(); _c[n]=m
	match n:
		"icicle": m.albedo_color=Color(0.72,0.85,0.95,0.62); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness=0.08; m.metallic_specular=0.9; m.rim_enabled=true; m.rim=0.4
		"mine_ice": m.albedo_color=Color(0.25,0.48,0.62,0.85); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness=0.06; m.metallic_specular=0.9; m.emission_enabled=true; m.emission=Color(0.05,0.22,0.36); m.emission_energy_multiplier=0.5
		"ore": m.albedo_color=Color(0.62,0.66,0.72); m.metallic=0.85; m.roughness=0.28; m.emission_enabled=true; m.emission=Color(0.10,0.13,0.17); m.emission_energy_multiplier=0.35
		"black": m.albedo_color=Color(0.02,0.02,0.022); m.roughness=0.7
		"glass": m.albedo_color=Color(0.55,0.65,0.7,0.22); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness=0.12; m.metallic_specular=0.8
		"bottle": m.albedo_color=Color(0.035,0.075,0.03); m.roughness=0.1; m.metallic_specular=0.8
		"paper": m.albedo_color=Color(0.62,0.58,0.48); m.roughness=0.95
		"ember": m.albedo_color=Color(0.1,0.03,0.0); m.emission_enabled=true; m.emission=Color(1.0,0.28,0.04); m.emission_energy_multiplier=3.0
		"lamp_warm": m.albedo_color=Color(0.3,0.2,0.1); m.emission_enabled=true; m.emission=Color(1.0,0.62,0.3); m.emission_energy_multiplier=4.0
		"lamp_white": m.albedo_color=Color(0.8,0.8,0.8); m.emission_enabled=true; m.emission=Color(0.85,0.95,1.0); m.emission_energy_multiplier=4.0
		"lamp_red": m.albedo_color=Color(0.3,0.02,0.01); m.emission_enabled=true; m.emission=Color(1.0,0.07,0.03); m.emission_energy_multiplier=5.0
		"lamp_green": m.albedo_color=Color(0.02,0.3,0.05); m.emission_enabled=true; m.emission=Color(0.1,1.0,0.25); m.emission_energy_multiplier=4.0
		"lamp_off": m.albedo_color=Color(0.10,0.10,0.10); m.roughness=0.3
		"ghost_ok": m.albedo_color=Color(0.4,0.9,0.55,0.35); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		"ghost_bad": m.albedo_color=Color(0.95,0.25,0.2,0.35); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_: push_warning("Material fehlt: "+n)
	return m
