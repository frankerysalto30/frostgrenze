extends Node
## Einzelne Modelle vor schlichtem Hintergrund: --test=look --look=wolf,...
func _ready()->void: run.call_deferred()
func run()->void:
	for c in get_tree().root.get_children(): if c is CanvasItem or c.name=="Main": c.queue_free()
	var r:=Node3D.new(); add_child(r); var e:=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(0.42,0.46,0.52); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color(0.6,0.7,0.85); e.environment.ambient_light_energy=0.6; e.environment.tonemap_mode=Environment.TONE_MAPPER_AGX; r.add_child(e)
	var s:=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-35,35,0); s.light_energy=1.6; s.shadow_enabled=true; r.add_child(s); var fl:=MeshInstance3D.new(); var pm:=PlaneMesh.new(); pm.size=Vector2(60,60); fl.mesh=pm; var m:=StandardMaterial3D.new(); m.albedo_color=Color(0.7,0.74,0.8); fl.material_override=m; r.add_child(fl)
	var c:=Camera3D.new(); c.fov=40; r.add_child(c); c.current=true
	for n in Game.args.get("look","wolf").split(","):
		var h:=Node3D.new(); r.add_child(h); var from:=Vector3(3.2,1.6,-4.6); var to:=Vector3(0,0.55,0)
		if n=="wolf":
			var i:=0
			for a in [["z_idle",0.0],["z_walk",0.0],["jog",0.0],["z_attack",0.0],["howl",0.0],["death",0.0]]: var w:=Wolf.new(); h.add_child(w); w.position=Vector3((i%3)*1.35-1.3,0,(i/3)*2.0-0.8); w.play(a[0]); w.ph=1.0; i+=1
		else: _more(n,h); from=h.get_meta("from",from); to=h.get_meta("to",to)
		c.look_at_from_position(from,to); await get_tree().create_timer(0.55).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/r/l_%s.png"%n); h.queue_free()
	get_tree().quit()
func _more(_n:String,_h:Node3D)->void: pass
