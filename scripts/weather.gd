class_name Weather
extends Node3D
## Himmel, Sonne, Nebel, Schneefall. Uhrzeit, Sturm und Temperatur kommen vom Host.
var hour:=9.0
var storm:=0.0      # 0..1 sichtbar (geglaettet)
var storm_t:=0.0    # Zielwert
var temp:=-12.0
var env:Environment
var sun:DirectionalLight3D
var sky:ShaderMaterial
var snow:GPUParticles3D
var pmat:ParticleProcessMaterial
var hf:GPUParticlesCollisionHeightField3D
var gust:GPUParticles3D	## schnelle, langgezogene Flocken, nur im Sturm
var gmat:ParticleProcessMaterial
var drift:GPUParticles3D	## Schneeschwaden dicht ueber dem Boden
var wind_a:AudioStreamPlayer
var storm_a:AudioStreamPlayer
var indoor:=0.0
var dayl:=1.0
var fog_n:=0.0			## Nebelnacht, geglaettet
var deep:=false		## Kamera unter Tage: kein Himmel, kein Wind, kein Schnee
func _ready()->void:
	env=Environment.new(); var we:=WorldEnvironment.new(); we.environment=env; add_child(we)
	sky=ShaderMaterial.new(); sky.shader=preload("res://shaders/sky.gdshader"); sky.set_shader_parameter("t_noise",Mats.noise()); var s:=Sky.new(); s.sky_material=sky; s.radiance_size=Sky.RADIANCE_SIZE_128; s.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env.sky=s; env.background_mode=Environment.BG_SKY; env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.0; env.tonemap_white=6.0
	env.fog_enabled=true; env.fog_sky_affect=0.55; env.fog_sun_scatter=0.12; env.fog_aerial_perspective=0.0
	env.glow_enabled=true; env.glow_intensity=0.5; env.glow_bloom=0.04; env.glow_hdr_threshold=1.1; env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled=true; env.adjustment_contrast=1.12; env.adjustment_saturation=1.02
	sun=DirectionalLight3D.new(); sun.shadow_enabled=true; sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance=110; sun.light_angular_distance=0.6; sun.shadow_blur=1.3; add_child(sun)
	snow=GPUParticles3D.new(); pmat=ParticleProcessMaterial.new(); pmat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; pmat.emission_box_extents=Vector3(16,9,16); pmat.gravity=Vector3.ZERO; pmat.direction=Vector3.DOWN; pmat.spread=14; pmat.initial_velocity_min=1.0; pmat.initial_velocity_max=1.7; pmat.scale_min=0.6; pmat.scale_max=1.5; pmat.turbulence_enabled=true; pmat.turbulence_noise_strength=0.6; pmat.turbulence_noise_scale=3.0; pmat.turbulence_influence_min=0.03; pmat.turbulence_influence_max=0.10; pmat.collision_mode=ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	snow.process_material=pmat; snow.lifetime=5.0; snow.preprocess=4.0; snow.visibility_aabb=AABB(Vector3(-40,-20,-40),Vector3(80,40,80)); snow.local_coords=false; snow.collision_base_size=0.02
	var q:=QuadMesh.new(); q.size=Vector2(0.028,0.028); var m:=StandardMaterial3D.new(); m.albedo_texture=load("res://assets/tex/puff.png"); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.albedo_color=Color(2.4,2.5,2.7,1.0); m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; m.disable_receive_shadows=true; m.proximity_fade_enabled=false; m.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance=0.25; m.distance_fade_max_distance=1.2; q.material=m; snow.draw_pass_1=q; add_child(snow)
	gmat=ParticleProcessMaterial.new(); gmat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; gmat.emission_box_extents=Vector3(12,6,12); gmat.gravity=Vector3.ZERO; gmat.spread=6.0; gmat.scale_min=0.6; gmat.scale_max=1.6; gmat.collision_mode=ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	gust=GPUParticles3D.new(); gust.process_material=gmat; gust.lifetime=1.4; gust.preprocess=1.4; gust.local_coords=false; gust.collision_base_size=0.02; gust.visibility_aabb=snow.visibility_aabb; gust.transform_align=GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var gq:=QuadMesh.new(); gq.size=Vector2(0.022,0.13); var gm:=m.duplicate() as StandardMaterial3D; gm.billboard_mode=BaseMaterial3D.BILLBOARD_DISABLED; gm.cull_mode=BaseMaterial3D.CULL_DISABLED; gm.albedo_color=Color(2.2,2.3,2.5,0.75); gq.material=gm; gust.draw_pass_1=gq; add_child(gust)
	var dm:=gmat.duplicate() as ParticleProcessMaterial; dm.emission_box_extents=Vector3(16,0.4,16); dm.collision_mode=ParticleProcessMaterial.COLLISION_DISABLED; dm.direction=Vector3(0.9,0.02,0.45).normalized(); dm.initial_velocity_min=5.0; dm.initial_velocity_max=8.0; dm.scale_min=0.7; dm.scale_max=1.5
	drift=GPUParticles3D.new(); drift.process_material=dm; drift.lifetime=2.6; drift.preprocess=2.6; drift.local_coords=false; drift.visibility_aabb=snow.visibility_aabb; drift.transform_align=GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	var fade:=Curve.new(); fade.add_point(Vector2(0,0)); fade.add_point(Vector2(0.4,1)); fade.add_point(Vector2(1,0)); var ft:=CurveTexture.new(); ft.curve=fade; dm.alpha_curve=ft
	var dq:=QuadMesh.new(); dq.size=Vector2(5.5,2.2); var dmt:=gm.duplicate() as StandardMaterial3D; dmt.vertex_color_use_as_albedo=true; dmt.albedo_color=Color(1.0,1.05,1.12,0.13); dmt.proximity_fade_enabled=true; dmt.proximity_fade_distance=0.9; dmt.distance_fade_min_distance=1.0; dmt.distance_fade_max_distance=5.0; dq.material=dmt; drift.draw_pass_1=dq; add_child(drift)
	hf=GPUParticlesCollisionHeightField3D.new(); hf.size=Vector3(36,30,36); hf.resolution=GPUParticlesCollisionHeightField3D.RESOLUTION_512; hf.update_mode=GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED; add_child(hf)
	wind_a=AudioStreamPlayer.new(); wind_a.stream=Sfx.loop("wind"); wind_a.autoplay=true; wind_a.volume_db=-20; wind_a.bus="Wetter"; add_child(wind_a); storm_a=AudioStreamPlayer.new(); storm_a.stream=Sfx.loop("storm"); storm_a.autoplay=true; storm_a.volume_db=-60; storm_a.bus="Wetter"; add_child(storm_a); apply_quality(); _look(1.0)
func apply_quality()->void:
	var q:int=Game.cfg.quality; env.ssao_enabled=q>=1 and Game.cfg.ssao; env.adjustment_brightness=Game.cfg.bright; env.ssao_intensity=2.2; env.ssao_radius=1.2; env.ssil_enabled=q>=2; env.volumetric_fog_enabled=q>=1 and Game.cfg.rays; env.volumetric_fog_length=48; env.volumetric_fog_gi_inject=0.0; env.volumetric_fog_ambient_inject=0.35; env.volumetric_fog_sky_affect=0.0; env.ssr_enabled=q>=2
	var fl:float=[0.4,1.0,1.8][Game.cfg.flakes]; snow.amount=int([1800,4500,8000][q]*fl); gust.amount=int([2500,5000,9000][q]*fl); q=Game.cfg.shadow-1 if Game.cfg.shadow>0 else q; drift.amount=int([25,50,80][q]*minf(1.0,fl)); sun.directional_shadow_max_distance=[45,70,130][q]; sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q>=2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_split_1=0.10 if q>=2 else 0.22; RenderingServer.directional_shadow_atlas_set_size([2048,4096,4096][q],true)
func daylight(h:float)->float: return smoothstep(7.0,9.2,h)*(1.0-smoothstep(15.6,17.6,h))
## Bewoelkung: haengt nur von Tag und Stunde ab, ist also bei allen gleich. 1 = klar
func clearness()->float: var t:=World.day*24.0+hour; return smoothstep(-0.35,0.75,sin(t*0.23-6.9)+0.55*sin(t*0.61+1.0))*(1.0-storm)
func aurora()->float: return (1.0-smoothstep(0.0,0.12,dayl))*smoothstep(0.25,0.8,clearness())*(0.55+0.45*sin(World.day*2.1+hour*0.7))
## Bodennebel in den Senken, am staerksten kurz nach Sonnenaufgang
func mist()->float: return smoothstep(6.0,7.6,hour)*(1.0-smoothstep(8.6,10.8,hour))*(1.0-storm)
func wind()->float: return 0.18+0.82*storm
func _look(d:float)->void:
	dayl=daylight(hour); storm=move_toward(storm,storm_t,d*0.05); var low:=clampf(1.0-absf(dayl-0.5)*2.0,0,1)*(1.0-storm)
	var k:=clampf((hour-7.0)/(17.4-7.0),0,1); var el:=6.0+20.0*sin(k*PI); var az:=lerpf(-130.0,-230.0,k)
	if dayl<=0.02: el=38.0; az=-160.0
	sun.rotation_degrees=Vector3(-el,az,0)
	var cl:=clearness(); var dc:=Color(1.0,0.95,0.89).lerp(Color(1.0,0.89,0.75),cl).lerp(Color(1.0,0.62,0.36),low); sun.light_color=dc.lerp(Color(0.55,0.68,1.0),1.0-smoothstep(0.0,0.15,dayl)); sun.light_energy=lerpf(0.10+0.12*cl,lerpf(1.05,2.35,cl),dayl)*(1.0-storm*0.85); sun.light_volumetric_fog_energy=0.6
	var hz:=Color(0.035,0.045,0.065).lerp(Color(0.60,0.655,0.72),dayl).lerp(Color(0.70,0.52,0.44),low*0.45); var zn:=Color(0.010,0.014,0.026).lerp(Color(0.32,0.385,0.47).lerp(Color(0.13,0.25,0.47),cl),dayl); hz=hz.lerp(Color(0.62,0.70,0.80),cl*dayl*(1.0-low)*0.7)
	hz=hz.lerp(Color(0.05,0.055,0.065).lerp(Color(0.52,0.55,0.59),dayl),storm); zn=zn.lerp(hz*0.85,storm)
	sky.set_shader_parameter("horizon",hz); sky.set_shader_parameter("zenith",zn); sky.set_shader_parameter("cover",lerpf(lerpf(0.86,0.36,cl),1.0,storm)); sky.set_shader_parameter("night",1.0-smoothstep(0.0,0.3,dayl)); sky.set_shader_parameter("glow",Color(1.0,0.78,0.52).lerp(Color(1.0,0.52,0.24),low)*dayl*(1.0-storm)); sky.set_shader_parameter("aurora",aurora()); sky.set_shader_parameter("halo",cl*dayl*smoothstep(0.35,0.8,cl))
	env.ambient_light_color=Color(0.40,0.50,0.70).lerp(Color(0.62,0.70,0.83).lerp(Color(0.46,0.62,0.92),cl),dayl).lerp(Color(0.30,0.72,0.55),aurora()*0.5); env.ambient_light_energy=lerpf(0.115+0.05*aurora(),lerpf(0.68,0.50,cl),dayl)*(1.0-storm*0.25)*lerpf(1.0,0.42,indoor)
	env.fog_sky_affect=lerpf(lerpf(0.5,0.12,cl),0.95,storm); env.background_energy_multiplier=1.0; env.fog_light_color=hz; env.fog_light_energy=1.0; env.fog_height=-1.0; env.fog_height_density=0.085*mist(); env.fog_density=lerpf(lerpf(0.0046,0.0021,cl),0.060,storm*storm); env.volumetric_fog_density=lerpf(0.004,0.03,storm)*lerpf(1.0,0.35,indoor); env.volumetric_fog_albedo=Color(0.8,0.85,0.92)
	fog_n=move_toward(fog_n,1.0 if World.running and World.story and World.story.nights.kind()=="fog" else 0.0,d*0.03)
	if fog_n>0: env.fog_density=lerpf(env.fog_density,0.085,fog_n); env.fog_light_color=hz.lerp(Color(0.10,0.115,0.13),fog_n*(1.0-dayl)); env.fog_sky_affect=lerpf(env.fog_sky_affect,1.0,fog_n)
	RenderingServer.global_shader_parameter_set("g_wind",wind())
	snow.amount_ratio=lerpf(0.10,1.0,storm); snow.speed_scale=lerpf(0.8,1.5,storm); var w:=Vector3(0.9,0,0.45)*(0.35+storm*8.5); pmat.gravity=Vector3.ZERO; pmat.direction=(w+Vector3.DOWN*1.4).normalized(); var v:=(w+Vector3.DOWN*1.4).length(); pmat.initial_velocity_min=v*0.8; pmat.initial_velocity_max=v*1.2; pmat.spread=lerpf(16,7,storm); pmat.emission_box_extents=Vector3(16,9,16)
	gust.visible=storm>0.12; gust.amount_ratio=clampf(storm*1.1-0.1,0.02,1.0); gmat.direction=pmat.direction; gmat.initial_velocity_min=v*1.1; gmat.initial_velocity_max=v*1.6; drift.visible=storm>0.2 and indoor<0.5; drift.amount_ratio=clampf(storm,0.05,1.0)
	var c:=get_viewport().get_camera_3d(); deep=c!=null and c.global_position.y<-40.0; sun.visible=not deep; snow.visible=not deep
	if deep: gust.visible=false; drift.visible=false; env.ambient_light_color=Color(0.5,0.55,0.65); env.ambient_light_energy=0.85; env.fog_light_color=Color(0.01,0.012,0.016); env.fog_density=0.012; env.fog_height_density=0.0; env.fog_sky_affect=1.0; env.volumetric_fog_density=0.012
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if deep else Environment.REFLECTION_SOURCE_SKY
	wind_a.volume_db=lerpf(-17.0,-8.0,storm)-indoor*9.0; storm_a.volume_db=linear_to_db(maxf(0.001,storm))-4.0-indoor*14.0
	if deep: wind_a.volume_db=-34.0; storm_a.volume_db=-60.0
func _process(d:float)->void:
	_look(d); var c:=get_viewport().get_camera_3d()
	if c:
		var w:=Vector3(0.9,0,0.45)*(0.35+storm*8.5); snow.global_position=c.global_position+Vector3(0,3.0,0)-w*lerpf(0.0,1.2,storm); gust.global_position=c.global_position+Vector3(0,2.0,0)-w*0.85; drift.global_position=c.global_position-Vector3(0,1.3,0)-w; var g:=(c.global_position/6.0).round()*6.0
		if hf.global_position.distance_to(g)>0.1: hf.global_position=g
