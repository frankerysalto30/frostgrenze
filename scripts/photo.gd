class_name Photo
extends Node3D
## Fotomodus: freie Kamera um die eigene Figur, Stimmungen, Haltungen, Bild in den Bilder-Ordner
const REACH:=30.0
const MOODS:=["Natürlich","Warm","Kalt","Schwarzweiß","Alter Film","Kräftig"]
## [Anzeige, Animation, Stelle in Sekunden oder -1 fuer laufend]
const POSES:=[["Wie gerade","",-1.0],["Knien","kneel",0.5],["Gehen","walk",0.35],["Rennen","sprint",0.25],["Springen","jump",0.3],["Im Schnee liegen","death",0.98],["Unsichtbar","",-1.0]]
var hud:CanvasLayer
var cam:Camera3D
var me:Player
var yaw:=0.0
var pitch:=0.0
var mood:=0
var pose:=0
var blur:=false
var grid:=false
var help:=true
var hp0:=0.0
var ui:Control
var info:Label
var note:Label
var note_t:=0.0
var white:ColorRect
var busy:=false
var last:=""
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	ui=Control.new(); ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.visible=false; hud.add_child(ui); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.draw.connect(_grid)
	info=hud.lab(16,Color(0.93,0.93,0.90)); info.add_theme_stylebox_override("normal",Ui.box(Color(0.03,0.036,0.042,0.72),0.0,12)); ui.add_child(info); info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); info.grow_horizontal=Control.GROW_DIRECTION_BOTH; info.grow_vertical=Control.GROW_DIRECTION_BEGIN; info.offset_bottom=-18; info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note=hud.lab(19,Color(0.95,0.95,0.92)); ui.add_child(note); note.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); note.offset_top=26; note.offset_bottom=54; note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	white=ColorRect.new(); white.color=Color(1,1,1,0); white.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(white); white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func on()->bool: return cam!=null
func start()->void:
	var p:=World.local
	if on() or hud.mode!="" or p==null: return
	if p.downed or p.seat>=0 or p.sled.on or get_viewport().get_camera_3d()!=p.cam: hud.toast("Hier geht der Fotomodus gerade nicht."); return
	if p.build_i>=0: p.set_build(-1)
	hud._lock("photo"); Input.mouse_mode=Input.MOUSE_MODE_CAPTURED; hp0=p.hp; pose=0; mood=0; blur=false; yaw=p.yaw; pitch=-0.12
	me=Player.new(); me.pid=-7; me.pname=""; me.position=p.position; World.add_child(me); me.process_mode=Node.PROCESS_MODE_ALWAYS; me.set_process(false); me.set_physics_process(false); me.collision_layer=0; me.color=[Color(0.10,0.13,0.10),Color(0.09,0.12,0.17),Color(0.17,0.10,0.07),Color(0.14,0.13,0.09)][World.pidx(p.pid)%4]; me.cloth=p.cloth.duplicate(); me.hum.player_look(me.cloth,me.color)
	me.yaw=p.yaw; me.net_yaw=p.yaw; me.net_pos=p.position; me.wpn=p.wpn; me.better=p.in_hand() in ["axe2","rifle2"]; me.torch=p.light.visible; p.vmr.visible=false; p.light.visible=false
	cam=Camera3D.new(); cam.near=0.05; cam.far=1500; cam.fov=60; add_child(cam); cam.position=p.cam.global_position; cam.position=_clip(cam.position,cam.position+Basis(Vector3.UP,yaw)*Vector3(0.7,0.25,2.6)); cam.current=true; _turn(); _show()
func stop()->void:
	if not on(): return
	cam.queue_free(); cam=null; ui.visible=false; hud.post.set_shader_parameter("mood",0)
	if is_instance_valid(me): me.queue_free()
	var p:=World.local; if p and is_instance_valid(p): p.cam.current=true; p.show_weapon(); p.vmr.visible=true
func _clip(a:Vector3,b:Vector3)->Vector3:
	var l:=a.distance_to(b); if l<0.001: return a
	var dir:=(b-a)/l; var q:=PhysicsRayQueryParameters3D.create(a,b+dir*0.25,1); var r:=get_world_3d().direct_space_state.intersect_ray(q)
	return b if r.is_empty() else a+dir*maxf(0.0,a.distance_to(r.position)-0.25)
func _turn()->void: cam.rotation=Vector3(pitch,yaw,0)
func _key(k:int)->bool: return Input.is_physical_key_pressed(k as Key)
func _process(d:float)->void:
	if not on(): return
	var p:=World.local
	if hud.mode!="photo" or p==null: stop(); return
	if p.hp<hp0-0.5 and not get_tree().paused: hud.close(); stop(); hud.msg("Du wirst angegriffen!",2); return
	hp0=p.hp; move(Input.get_vector("left","right","fwd","back"),float(_key(KEY_E))-float(_key(KEY_Q)),d*(3.0 if Input.is_action_pressed("sprint") else 1.0))
	me.net_pos=p.position; me.visible=pose!=POSES.size()-1; me.tag.visible=false
	if POSES[pose][1]=="": me._other(d); me.tag.visible=false
	hud.post.set_shader_parameter("mood",mood); for k in ["frost","hurt","grey"]: hud.post.set_shader_parameter(k,0.0)
	if blur: _focus(d)
	p.light.visible=false
	note_t-=d; note.modulate.a=clampf(note_t,0,1); white.color.a=move_toward(white.color.a,0.0,d*2.5)
func move(v:Vector2,up:float,d:float)->void:
	var to:=cam.position+(cam.basis*Vector3(v.x,0,v.y)+Vector3.UP*up)*2.4*d; var c:=World.local.position+Vector3.UP*1.5
	if to.distance_to(c)>REACH: to=c+(to-c).normalized()*REACH
	cam.position=_clip(cam.position,to)
func _focus(d:float)->void:
	var a:=cam.attributes as CameraAttributesPractical; var o:=cam.global_position; var f:=-cam.global_basis.z; var r:=World.local.ray(o,f,80,1|2|4); var l:float=o.distance_to(r.position) if r else 80.0
	# Die eigene Figur hat hier keinen Koerper zum Anpeilen, deshalb ueber den Blickwinkel
	var m:=me.position+Vector3.UP*1.2-o; if me.visible and m.normalized().dot(f)>cos(atan(0.55/maxf(0.6,m.length()))): l=minf(l,m.length())
	a.dof_blur_far_distance=lerpf(a.dof_blur_far_distance,l*1.25+0.4,minf(1,d*7)); a.dof_blur_far_transition=l*0.9+0.6
func set_blur(b:bool)->void:
	blur=b; if not b: cam.attributes=null; return
	var a:=CameraAttributesPractical.new(); a.dof_blur_far_enabled=true; a.dof_blur_far_distance=6.0; a.dof_blur_amount=0.09; cam.attributes=a
func set_pose(i:int)->void:
	pose=wrapi(i,0,POSES.size()); var q:Array=POSES[pose]; me.hum.cur=""; me.gun3.visible=false; me.axe3.visible=false
	if q[1]!="": me.hum.ap.play(q[1],0.0); me.hum.ap.advance(0.0); me.hum.ap.seek(me.hum.ap.get_animation(q[1]).length*q[2],true); me.hum.ap.pause()
func input(e:InputEvent)->void:
	if not on() or busy: return
	if e is InputEventMouseMotion:
		var s:float=0.0022*Game.cfg.sens*cam.fov/75.0; yaw-=e.relative.x*s; pitch=clampf(pitch-e.relative.y*s*(-1.0 if Game.cfg.inv_y else 1.0),-1.5,1.5); _turn(); return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: cam.fov=maxf(12,cam.fov-3)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN: cam.fov=minf(100,cam.fov+3)
		elif e.button_index==MOUSE_BUTTON_LEFT: shoot()
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.physical_keycode:
		KEY_SPACE: shoot(); return
		KEY_F: mood=(mood+1)%MOODS.size()
		KEY_R: set_pose(pose+1)
		KEY_B: set_blur(not blur)
		KEY_G: grid=not grid; ui.queue_redraw()
		KEY_X: me.yaw+=PI/4; me.net_yaw=me.yaw; me.hum.rotation.y=me.yaw
		KEY_H: help=not help
		KEY_O: if last!="": OS.shell_open(last.get_base_dir())
		_: return
	_show()
func _show()->void:
	ui.visible=true; info.visible=help
	info.text="Bewegen: %s %s %s %s, Q und E für die Höhe, %s schneller, Mausrad zoomt\nF Farben: %s     R Haltung: %s     X Figur drehen     B Unschärfe: %s     G Gitter     H Hilfe aus\nLeertaste oder Linksklick: Foto machen     Esc: zurück"%[Game.key("fwd"),Game.key("left"),Game.key("back"),Game.key("right"),Game.key("sprint"),MOODS[mood],POSES[pose][0],"an" if blur else "aus"]
func _grid()->void:
	if not grid: return
	for i in [1,2]: var s:=ui.size; ui.draw_line(Vector2(s.x*i/3.0,0),Vector2(s.x*i/3.0,s.y),Color(1,1,1,0.28)); ui.draw_line(Vector2(0,s.y*i/3.0),Vector2(s.x,s.y*i/3.0),Color(1,1,1,0.28))
static func folder()->String:
	var b:=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES); if b=="" or Game.args.has("test"): b=OS.get_user_data_dir()
	return b.path_join("Frostgrenze")
func shoot()->void:
	if busy: return
	busy=true; ui.visible=false; await get_tree().process_frame; await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image(); var dir:=folder(); DirAccess.make_dir_recursive_absolute(dir); var t:=Time.get_datetime_string_from_system().replace(":","-").replace("T","_"); var f:=dir.path_join("Frostgrenze_%s.png"%t); var i:=2
	while FileAccess.file_exists(f): f=dir.path_join("Frostgrenze_%s_%d.png"%[t,i]); i+=1
	var e:=img.save_png(f) if img else ERR_CANT_CREATE; busy=false
	if not on(): return
	ui.visible=true; white.color.a=0.35; Sfx.ui("empty",-10); note_t=5.0
	if e==OK: last=f; note.text="Gespeichert unter Bilder, Ordner Frostgrenze. O öffnet den Ordner."
	else: note.text="Das Foto konnte nicht gespeichert werden."
