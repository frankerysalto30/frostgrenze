class_name Player
extends CharacterBody3D
## Eigener Spieler (Steuerung, Werte, Waffen, Bauen) oder Abbild eines Mitspielers (nur Darstellung)
const WALK:=3.4
const RUN:=5.7
const GUN_MAG:=5
const WPN:={"rifle":1,"rifle2":1,"axe":2,"axe2":2}
var pid:=1
var pname:=""
var mine:=false
var color:=Color(0.10,0.13,0.10)
# Werte
var hp:=100.0
var body:=36.9
var wet:=0.0
var stamina:=100.0
var bag:=start_bag()	## 40 Faecher, die ersten 10 sind die Schnellleiste
var sel:=0			## gewaehltes Fach der Schnellleiste
var cloth:={"head":0,"body":0,"hands":0,"feet":0}
var mag:=5
var sled:=Sled.new(self)	## Rodel, siehe sled.gd
var riding:=false			## Mitspieler rodelt (Abbild)
var sled3:Node3D
var skill:=Skills.new(self)	## Fertigkeiten, siehe skills.gd
var downed:=false
var down_t:=0.0
# Umgebung
var shelter:=0.0
var roofed:=false
var feels:=-10.0
var heat:=0.0
# Steuerung
var cam:Camera3D
var yaw:=0.0
var pitch:=0.0
var wpn:=1        # 1 Gewehr, 2 Axt, 0 nichts davon in der Hand
var vm:={}
var arms:Arms
var vmr:Node3D
var aim:=0.0
var busy:=0.0
var act_kind:=""
var recoil:=0.0
var swing_hit:=false
var bob:=0.0
var step_d:=0.0
var wall_near:=0.0
var light:SpotLight3D
var torch:=false
var target:Act
var hold_t:=0.0
var holding:Act
var revive_t:=0.0
var muzzle:OmniLight3D
var hurt_fx:=0.0
var shiver_t:=0.0
var env_t:=0.0
var send_t:=0.0
var regen_block:=0.0
var lock:=false     # Menue offen
var build_i:=-1
var ghost:MeshInstance3D
var ghost_t:=""
var ghost_ok:=false
var ghost_xf:=Transform3D()
var ghost_rot:=0.0
var ghost_msg:=""
var build_last:=1		## damit B dort weitermacht, wo man aufgehoert hat
var last_sel:=1		## vorher gewaehltes Schnellfach
var fixed:={}		## gesperrte Faecher: Sortieren und Einlagern lassen sie in Ruhe
var autorun:=false
var run_on:=false		## Rennen als Umschalter
var aim_on:=false
var rep_t:=0.0
var spawn_grace:=2.0
var full_t:=0.0		## warme Mahlzeit im Bauch, haelt Kaelte ab
var bed:=Vector3.ZERO	## Aufwachort, ZERO: Huette
var sleeping:=false
var seat:=-1			## Sitz in der Raupe, setzt trip.gd: 0 Fahrer, 1 Beifahrer, 2 und 3 Ladeflaeche
var hand3:Node3D		## sichtbarer Wurfgegenstand
var hand_id:=""
var cool:=0.0		## geglaettete Aenderung der Koerpertemperatur pro Sekunde
var vit_t:=0.0
var breath:GPUParticles3D
# Abbild
var hum:Human
var net_pos:=Vector3.ZERO
var net_yaw:=0.0
var net_speed:=0.0
var tag:Label3D
var gun3:Node3D
var axe3:Node3D
var better:=false		## haelt die bessere Waffe (Zielfernrohr, Stahlaxt)
var anim_t:=0.0

func _ready()->void:
	collision_layer=2; collision_mask=1; floor_max_angle=deg_to_rad(50); floor_snap_length=0.35
	var cs:=CollisionShape3D.new(); var c:=CapsuleShape3D.new(); c.radius=0.32; c.height=1.8; cs.shape=c; cs.position.y=0.9; add_child(cs)
	light=SpotLight3D.new(); light.light_color=Color(1.0,0.93,0.80); light.light_energy=5.5; light.spot_range=34; light.spot_angle=27; light.spot_angle_attenuation=0.8; light.spot_attenuation=0.9; light.shadow_enabled=true; light.light_volumetric_fog_energy=0.6; light.visible=false
	if mine: _setup_own()
	else:
		_setup_other()
func _setup_own()->void:
	cam=Camera3D.new(); cam.fov=Game.cfg.fov; cam.near=0.04; cam.far=1500; cam.position.y=1.68; add_child(cam); cam.current=true; cam.add_child(light); light.position=Vector3(0.22,-0.18,0.1); light.rotation_degrees=Vector3(-1.5,1,0)
	vmr=Node3D.new(); cam.add_child(vmr); arms=Arms.new(); vmr.add_child(arms); vm={1:arms.rifle,2:arms.axe}
	muzzle=OmniLight3D.new(); muzzle.light_color=Color(1,0.75,0.4); muzzle.omni_range=12; muzzle.light_energy=0; muzzle.position=Vector3(0.12,-0.1,-1.2); cam.add_child(muzzle)
	ghost=MeshInstance3D.new(); ghost.visible=false; ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; World.add_child(ghost); show_weapon(); _breath(cam,Vector3(0,-0.13,-0.32),0.16)
static func dress(n:Node)->void:
	for m in n.find_children("*","MeshInstance3D",true,false):
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var mn:String=(m.mesh.surface_get_material(i) as Material).resource_name; m.set_surface_override_material(i,weapon_mat(mn))
static var wm:={}
static func weapon_mat(n:String)->Material:
	if wm.has(n): return wm[n]
	var r:Material
	match n:
		"bolt_action_rifle_7_62": r=Mats.ph("rifle")
		"bolt_action_rifle_7_62_accesories": r=Mats.ph("rifle_acc")
		"bolt_action_rifle_7_62_accesories_glass": var g:=StandardMaterial3D.new(); g.albedo_color=Color(0.03,0.04,0.06); g.metallic=0.6; g.roughness=0.08; r=g
		"axe_03": r=Mats.ph("axe")
		"hatchet": r=Mats.ph("hatchet")
		"M_Gloves": r=Human.cloth(Color(0.19,0.135,0.09),0.62); r.set_shader_parameter("frost",0.0); r.set_shader_parameter("weave",0.4)
		"M_Parka","M_Coat": r=Human.cloth(Color(0.17,0.20,0.145)); r.set_shader_parameter("frost",0.0)
		"Material_2","Material_4","GunWood": r=Mats.surf("w_wood","Wood060",{"scale":5.0,"normal_strength":0.3,"tint":Color(0.50,0.29,0.17),"saturation":0.9,"local_space":true,"rough_add":0.12,"spec":0.2,"swap_xy":true})
		"Edge": r=Mats.surf("w_edge","Metal063",{"scale":3.0,"tint":Color(0.85,0.87,0.9),"metallic":0.9,"local_space":true,"rough_add":0.1})
		_: r=Mats.surf("w_metal","Metal063",{"scale":2.5,"tint":Color(0.24,0.24,0.25),"metallic":0.55,"spec":0.35,"local_space":true,"rough_add":0.25})
	if not n.begins_with("Material") : wm[n]=r
	return r
func _setup_other()->void:
	hum=Human.new(); add_child(hum); add_child(light); light.position=Vector3(0.2,1.55,-0.25); color=[Color(0.10,0.13,0.10),Color(0.09,0.12,0.17),Color(0.17,0.10,0.07),Color(0.14,0.13,0.09)][World.pidx(pid)%4]; hum.player_look(cloth,color)
	gun3=(load("res://assets/models/rifle.glb") as PackedScene).instantiate(); axe3=(load("res://assets/models/axe.glb") as PackedScene).instantiate()
	for g in [gun3,axe3]: hum.hand.add_child(g); dress(g); for m in g.find_children("*","MeshInstance3D",true,false): m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tag=Label3D.new(); tag.text=pname; tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED; tag.position.y=2.12; tag.pixel_size=0.0032; tag.font_size=40; tag.outline_size=8; tag.modulate=Color(0.9,0.9,0.85,0.8); add_child(tag); net_pos=position; _breath(self,Vector3(0,1.62,-0.22),0.5)
## Atemwolke, bei eigenem Blick nur angedeutet
func _breath(par:Node3D,at_p:Vector3,al:float)->void:
	breath=GPUParticles3D.new(); breath.amount=9; breath.lifetime=1.5; breath.one_shot=true; breath.explosiveness=0.55; breath.emitting=false; breath.position=at_p; breath.local_coords=false; breath.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm:=ParticleProcessMaterial.new(); pm.direction=Vector3(0,-0.1,-1); pm.spread=14; pm.initial_velocity_min=0.25; pm.initial_velocity_max=0.55; pm.damping_min=0.3; pm.damping_max=0.4; pm.gravity=Vector3(0.06,0.10,0.03); pm.scale_min=0.6; pm.scale_max=1.3; pm.angle_min=-180; pm.angle_max=180
	var c:=Curve.new(); c.add_point(Vector2(0,0.25)); c.add_point(Vector2(1,1)); var ct:=CurveTexture.new(); ct.curve=c; pm.scale_curve=ct; var g:=Gradient.new(); g.set_color(0,Color(1,1,1,0)); g.set_color(1,Color(1,1,1,0)); g.add_point(0.25,Color(1,1,1,1)); var gt:=GradientTexture1D.new(); gt.gradient=g; pm.color_ramp=gt
	var q:=QuadMesh.new(); q.size=Vector2(0.24,0.24); var m:=StandardMaterial3D.new(); m.albedo_texture=load("res://assets/tex/puff.png"); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo=true; m.albedo_color=Color(0.9,0.94,1.0,al); m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; q.material=m; breath.process_material=pm; breath.draw_pass_1=q; par.add_child(breath)
	var t:=Timer.new(); t.wait_time=randf_range(3.0,3.8); t.autostart=true; t.timeout.connect(func()->void: if not downed and World.wx.indoor<0.6 and aim<0.2: breath.restart()); add_child(t)
static func start_bag()->Array:
	var b:=Bag.empty(Bag.SIZE); var i:=0
	for e in [["rifle",1],["axe",1],["bandage",1],["food",1]]: b[i]={"id":e[0],"n":e[1]}; i+=1
	b[10]={"id":"wood","n":6}; b[11]={"id":"ammo","n":10}; return b
func count(id:String)->int: return Bag.count(bag,id)
## Eigene Menge plus alles in nahen Truhen. Damit wird gebaut, hergestellt und geheizt.
func have(id:String)->int: return count(id)+World.near_count(position,id)
func in_hand()->String: return bag[sel].get("id","")
## Nach jeder Aenderung am Rucksack: Hand und Anzeige nachziehen
func bag_changed()->void:
	var w:int=WPN.get(in_hand(),0)
	if w!=wpn:
		wpn=w; if act_kind in ["reload","bolt","swing"]: act_kind=""
		busy=0.35; act_kind="draw"
	if vm.size(): show_weapon()
	if World.hud and mine: World.hud.bag_changed()
func select(i:int)->void:
	if act_kind=="reload" or busy>0.5: return
	set_build(-1); if i==sel: return
	last_sel=sel; sel=i; bag_changed(); Sfx.ui("pickup",-16); World.hud.show_name(Bag.title(in_hand()) if in_hand()!="" else "")
## Legt in den Rucksack; was nicht passt, faellt als Beutel zu Boden
func put(id:String,n:int,want:=-1)->void:
	var r:=Bag.add(bag,id,n,want,Bag.HOT); if want<0 and World.hud: World.hud.feed(id,n-r)
	if r>0: World.c_drop.rpc_id(1,id,r,drop_pos()); World.hud.msg("Der Rucksack ist voll. Der Rest liegt vor dir.",3)
	bag_changed()
func drop_pos()->Vector3:
	var o:=position+Vector3(0,1.0,0); var f:=Vector3(0,0,-1).rotated(Vector3.UP,yaw); var w:=ray(o,f,1.1,1); var q:=o+f*(maxf(0.2,o.distance_to(w.position)-0.35) if w else 1.0); var r:=ray(q,Vector3.DOWN,3.0,1)
	return r.position if r else position
## Zieht Kleidung aus einem Fach an, das bisher Getragene kommt an dessen Stelle
func wear(i:int)->bool:
	var w:=Bag.wear(bag[i].get("id","")); if w.is_empty(): return false
	var old:int=cloth[w[0]]; cloth[w[0]]=w[1]; bag[i]={"id":"%s%d"%[w[0],old],"n":1} if old>0 else {}
	bag_changed(); Sfx.ui("pickup",-8); return true
func take_off(s:String,to:int)->void:
	if cloth[s]<1 or not bag[to].is_empty(): return
	bag[to]={"id":"%s%d"%[s,cloth[s]],"n":1}; cloth[s]=0; bag_changed(); Sfx.ui("pickup",-8)
func show_weapon()->void:
	if mine and light: var gl:=count("lamp")>0; light.spot_range=52.0 if gl else 34.0; var dp:=Orte.deep(position); light.spot_angle=(46.0 if gl else 40.0) if dp else (36.0 if gl else 27.0); light.spot_angle_attenuation=0.45 if dp else 0.8; light.light_energy=(9.0 if gl else 7.0) if dp else (8.0 if gl else 5.5)	# Grubenlampe
	if arms: arms.show_for(wpn if build_i<0 else -1,in_hand())
	var id:=in_hand() if (in_hand() in Thrown.KINDS or in_hand() in Arms.HELD) and build_i<0 else ""
	if id!=hand_id:
		hand_id=id; if hand3: hand3.queue_free(); hand3=null
		if id!="": hand3=Thrown.model(id) if id in Thrown.KINDS else Arms.item(id); hand3.position=Vector3(0.232,-0.215,-0.50); hand3.rotation=Vector3(-0.45,0.0,0.20); arms.hand.add_child(hand3)
func mag_size()->int: return 8 if in_hand()=="rifle2" else GUN_MAG
func insul()->float:
	var s:=0.0
	for k in cloth:
		s+=Game.INSUL[k][cloth[k]]
	return s
func data()->Dictionary: return {"bag":bag,"sel":sel,"cloth":cloth,"hp":hp,"body":body,"wet":wet,"mag":mag,"pos":position,"full":full_t,"bed":bed,"fix":fixed.keys(),"skill":skill.xp}
func load_data(d:Dictionary)->void:
	skill.load_from(d.get("skill",{}))
	if d.has("bag"): bag=Bag.clean(d.bag,Bag.SIZE); sel=clampi(d.get("sel",0),0,Bag.HOT-1)
	elif d.has("inv"):
		# Spielstand aus 0.2: Mengen in Faecher einsortieren, Waffen dazulegen
		bag=start_bag(); for i in range(2,Bag.SIZE): bag[i]={}
		for k in ["bandage","food","wood","ammo","scrap","cloth"]: Bag.add(bag,k,int(d.inv.get(k,0)),-1,2 if k in ["bandage","food"] else Bag.HOT)
	fixed={}; for i in d.get("fix",[]): fixed[i]=true
	wpn=WPN.get(in_hand(),0); full_t=d.get("full",0.0); bed=d.get("bed",Vector3.ZERO); show_weapon()
	cloth.merge(d.get("cloth",{}),true); hp=maxf(30,d.get("hp",100)); body=maxf(35.5,d.get("body",36.9)); wet=d.get("wet",0.0); mag=d.get("mag",5); if d.has("pos"): position=d.pos+Vector3(0,0.3,0)

func _process(d:float)->void:
	if not mine: _other(d); return
	_vitals(d); _view(d); _interact(d); _building(d)
	send_t-=d
	if send_t<=0: send_t=0.05; World.p_state.rpc(position,yaw,pitch,Vector2(velocity.x,velocity.z).length() if is_on_floor() else -1.0,((wpn+(10 if in_hand() in ["rifle2","axe2"] else 0)) if build_i<0 else 0)+(20 if sled.on else 0),torch,downed,cloth)
func _unhandled_input(e:InputEvent)->void:
	if not mine or lock: return
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var s:float=0.0021*Game.cfg.sens*lerpf(1.0,0.6*Game.cfg.aim_sens,aim); yaw-=e.relative.x*s; pitch=clampf(pitch-e.relative.y*s*(-1.0 if Game.cfg.inv_y else 1.0),-1.5,1.5); return
	if downed: return
	if e is InputEventMouseButton and e.pressed and build_i>=0:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: set_build(posmod(build_i+1,Build.ORDER.size()))
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			set_build(posmod(build_i-1,Build.ORDER.size()))
	if e is InputEventMouseButton and build_i>=0 and not e.is_action("undo"):
		if e.is_action_pressed("fire"): place()
		elif e.is_action_pressed("aim"): set_build(-1)
		elif e.is_action_pressed("mark"): copy_part()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: select(posmod(sel+(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1),Bag.HOT))
	for i in Bag.HOT: if e.is_action_pressed("slot%d"%i): select(i)
	if e.is_action_pressed("reload") and build_i>=0:
		if Input.is_key_pressed(KEY_SHIFT): repair_all()
		else: repair()
	if e.is_action_pressed("reload") and build_i<0: reload()
	if e.is_action_pressed("stash"): stash()
	if e.is_action_pressed("fill"): fill()
	if e.is_action_pressed("undo"): World.c_undo.rpc_id(1)
	if e.is_action_pressed("autorun"): autorun=not autorun; World.hud.toast("Du läufst von selbst weiter. {back} hält an." if autorun else "Angehalten")
	if e.is_action_pressed("sprint") and Game.cfg.run_toggle: run_on=not run_on
	if e.is_action_pressed("aim") and Game.cfg.aim_toggle: aim_on=not aim_on
	if e.is_action_pressed("last") and build_i<0: select(last_sel)
	if e.is_action_pressed("mark"): mark()
	if e.is_action_pressed("light"): torch=not torch; light.visible=torch; show_weapon(); Sfx.ui("empty",-12)
	if e.is_action_pressed("build") and seat<0:
		if build_i>=0: set_build(-1)
		else: World.hud.parts.toggle(); get_viewport().set_input_as_handled()
	if e.is_action_pressed("rotate"): ghost_rot+=PI/4
	if e.is_action_pressed("heal"): heal()
	if e.is_action_pressed("eat"): eat()
	if e.is_action_pressed("demolish") and build_i>=0: demolish()
func switch(w:int)->void:
	for i in Bag.HOT: if WPN.get(bag[i].get("id",""),0)==w: select(i); return
func _physics_process(d:float)->void:
	if not mine: return
	if seat>=0: spawn_grace-=d; stamina=minf(100,stamina+9.0*d); return
	if climb_t>0: _climb(d); return
	if sled.on: spawn_grace-=d; stamina=minf(100,stamina+5.0*d); sled.step(d); return
	spawn_grace-=d; var mv:=Vector2.ZERO; var cold:=clampf((35.2-body)/3.0,0,1)
	if not lock and not downed: mv=Input.get_vector("left","right","fwd","back")
	if autorun:
		if mv.y>0.1 or downed or seat>=0: autorun=false
		elif not (lock and World.hud.mode!="map"): mv.y=-1.0; mv=mv.limit_length(1.0)
	if run_on and mv.y>-0.1: run_on=false
	if sleeping and mv.length()>0.3: wake_up()
	var run:=(Input.is_action_pressed("sprint") if not Game.cfg.run_toggle else run_on) and mv.y<-0.1 and stamina>1.0 and aim<0.3 and not lock and not downed
	var sp:=(RUN*(1.06 if World.story.jobs.up("schuhe") else 1.0) if run else WALK)*(1.0-0.38*cold)*lerpf(1.0,0.55,aim)*(0.62 if World.story.dawn.carries(pid) else 1.0); var dir:=Vector3(mv.x,0,mv.y).rotated(Vector3.UP,yaw)
	stamina=clampf(stamina+(-11.0*(1.0-skill.f("lauf"))*(0.75 if World.story.legend.has("stag") else 1.0) if run and mv.length()>0.1 else 9.0*(1.0-0.5*cold))*d,0,100)
	if run: wet=minf(100,wet+d*0.10)
	if run and mv.length()>0.1 and is_on_floor(): skill.up("lauf",Vector2(velocity.x,velocity.z).length()*d/30.0)
	var acc:=11.0 if is_on_floor() else 2.5; velocity.x=lerpf(velocity.x,dir.x*sp,minf(1,acc*d)); velocity.z=lerpf(velocity.z,dir.z*sp,minf(1,acc*d))
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not lock and not downed and stamina>8: velocity.y=4.7; stamina-=6
	else:
		velocity.y-=13.5*d
	var vy:=velocity.y; _step_up(d); move_and_slide()
	if is_on_floor() and vy<-11.0 and spawn_grace<0: hurt((-vy-10.0)*9.0,Vector3.ZERO)
	if not Orte.deep(position) and position.y<World.ter.height(position.x,position.z)-1.5: position.y=World.ter.height(position.x,position.z)+0.2; velocity.y=0
	var fs:=Vector2(velocity.x,velocity.z).length()
	if is_on_floor() and fs>0.6:
		step_d+=fs*d; bob+=fs*d*2.1
		if step_d>(1.9 if run else 1.45): step_d=0; footstep(1.0 if run else 0.6)
## Leiter: erst senkrecht, dann auf die Plattform (oder umgekehrt)
var climb_t:=0.0
var climb_a:=Vector3.ZERO
var climb_b:=Vector3.ZERO
func climb(to:Vector3)->void:
	if climb_t>0 or downed: return
	climb_a=position; climb_b=to; climb_t=1.0; set_build(-1); step_d=0
func _climb(d:float)->void:
	var o:=climb_t; climb_t=maxf(0,climb_t-d/2.6); var k:=1.0-climb_t; var up:=climb_b.y>climb_a.y; var h:=smoothstep(0.80,1.0,k) if up else smoothstep(0.0,0.20,k); var v:=clampf(k/0.85,0,1) if up else clampf((k-0.15)/0.85,0,1)
	position=Vector3(lerpf(climb_a.x,climb_b.x,h),lerpf(climb_a.y,climb_b.y,v),lerpf(climb_a.z,climb_b.z,h)); velocity=Vector3.ZERO; spawn_grace=maxf(spawn_grace,0.3)
	if int(o*7.0)!=int(climb_t*7.0): Sfx.at("wood%d"%(randi()%3),position,-14,10)
	if climb_t<=0: position=climb_b
func _step_up(_d:float)->void:
	# kleine Stufen (Fundament, Schwelle) hochsteigen
	var h:=Vector3(velocity.x,0,velocity.z); if not is_on_floor() or h.length()<0.5: return
	var m:=h.normalized()*0.12
	if test_move(global_transform,m):
		for s in [0.2,0.38,0.52]:
			var up:=global_transform.translated(Vector3(0,s,0))
			if not test_move(global_transform,Vector3(0,s,0)) and not test_move(up,m*2.0):
				var r:=ray(global_position+m*3.5+Vector3(0,s+0.05,0),Vector3.DOWN,s+0.1,1)
				if r and r.normal.y>0.75: position.y+=s; return
func ray(o:Vector3,dir:Vector3,l:float,mask:int)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(o,o+dir*l,mask,[get_rid()]); return get_world_3d().direct_space_state.intersect_ray(q)
func footstep(v:float)->void:
	var r:=ray(position+Vector3(0,0.3,0),Vector3.DOWN,0.8,1); var wood:bool=not r.is_empty() and r.collider.name!="Ground"; Sfx.at("%s%d"%["wood" if wood else "snow",randi()%(3 if wood else 4)],position,linear_to_db(v)-11.0,12.0)

func _vitals(d:float)->void:
	env_t-=d
	if env_t<=0: env_t=0.25; _sense()
	var wx:Weather=World.wx; var ex:=1.0-shelter; var eff:=wx.temp-wx.wind()*15.0*ex+shelter*7.0; if Orte.deep(position): eff=1.0	# unter Tage gleichmaessig kuehl
	feels=eff+heat
	full_t=maxf(0,full_t-d); var comfort:=9.0-insul()*2.45+wet*0.13-(5.0 if full_t>0 else 0.0); var dl:=feels-comfort
	if not downed:
		if dl<0:
			body-=minf(0.028,-dl*0.00046)*World.lv().cold*(1.0-skill.f("frost"))*(0.9 if World.story.jobs.up("wolle") else 1.0)*d
			if body<36.4: skill.up("frost",d/20.0)
		else:
			body=move_toward(body,37.0,minf(0.06,dl*0.0036)*d)
	body=clampf(body,24.0,37.2); cool=lerpf(cool,minf(0.0,dl*0.00046*World.lv().cold) if body<37.0 or dl<0 else 0.0,minf(1,d*1.5)); vit_t-=d; if vit_t<=0: vit_t=0.5; World.p_vitals.rpc(hp,body)
	if not roofed: wet=minf(100,wet+d*(0.22*wx.storm+0.015))
	wet=maxf(0,wet-d*(heat*0.035+(0.12 if roofed else 0.0)))
	if body<32.5 and not downed: damage((32.5-body)*0.55*d+0.25*d)
	regen_block-=d
	if body>35.8 and regen_block<=0 and hp<100 and not downed: hp=minf(100,hp+0.55*d)
	wx.indoor=move_toward(wx.indoor,shelter if roofed else 0.0,d*0.9); hurt_fx=move_toward(hurt_fx,0,d*1.4)
	shiver_t-=d
	if body<35.0 and shiver_t<=0 and not downed: shiver_t=randf_range(4,8); Sfx.ui("shiver",-9)
	if hp<30 and fmod(Time.get_ticks_msec()/1000.0,1.0)<d and not downed: Sfx.ui("heart",-6)
	if downed:
		down_t-=d
		if down_t<=0: respawn()
func _sense()->void:
	var o:=position+Vector3(0,1.4,0); var b:=0
	for i in 8: var a:=TAU*i/8; if ray(o,Vector3(cos(a),0.06,sin(a)),7.0,1): b+=1
	roofed=not ray(o,Vector3.UP,9.0,1).is_empty(); shelter=clampf(b/8.0*(0.62 if roofed else 0.38)+(0.38 if roofed else 0.0),0,1); if roofed and b>=7: shelter=1.0
	heat=0.0
	for s in World.structs.values(): if s.fuel>0: heat=maxf(heat,s.heat(position+Vector3(0,0.5,0)))
	heat=maxf(heat,World.warm(position+Vector3(0,0.5,0)))
	if World.pz.powered and World.st.to_local(position).abs().x<8 and absf(World.st.to_local(position).z+1)<6: heat=maxf(heat,30.0)
	if Orte.deep(position): roofed=true; shelter=1.0
	if seat>=0:
		var run:bool=World.story.state.hp>0 and World.story.state.ice!=1
		if seat<2: roofed=true; shelter=0.95; heat=maxf(heat,42.0 if run else 6.0)
		else: roofed=false; shelter=0.35; heat=maxf(heat,14.0 if run else 0.0)
func hurt(a:float,from:Vector3)->void:
	if downed or spawn_grace>0: return
	hurt_fx=minf(1.0,hurt_fx+0.35+a/60.0); recoil+=0.03; regen_block=9.0; Sfx.ui("hurt",-6); World.hud.hit_from(from); damage(a)
	if from!=Vector3.ZERO: velocity+=(position-from).normalized()*2.5
func damage(a:float)->void:
	hp-=a
	if hp<=0 and not downed:
		hp=0; downed=true; down_t=45.0 if World.players.size()>1 else 4.0; set_build(-1); release(); World.hud.msg("Du bist am Boden. %s"%("Dein Mitspieler kann dir aufhelfen." if World.players.size()>1 else ""),5); World.c_story.rpc_id(1,"downed")
func revive()->void: if downed: downed=false; hp=35; body=maxf(body,34.5); spawn_grace=2.0; World.hud.msg("Du bist wieder auf den Beinen.",3)
func respawn()->void:
	downed=false; hp=70; body=36.5; wet=0; spawn_grace=4.0; velocity=Vector3.ZERO
	var lost:={}; for k in ["wood","scrap","cloth","ammo"]: var g:=Bag.take(bag,k,floori(count(k)*World.lv().loss)); if g>0: lost[k]=g
	bag_changed(); if lost: World.c_lost.rpc_id(1,lost,position)
	var far:=World.story.trip.away(); position=World.spawn_pos(); var home:=has_bed() and not far; if home: position=bed+Vector3(0,0.3,0)
	show_weapon()
	World.hud.msg("Du wachst %s auf.%s"%["in deinem Bett" if home else ("neben der Raupe" if far else "in der Hütte")," Ein Teil deiner Vorräte liegt noch dort, wo du gefallen bist. Der Kompass zeigt die Stelle." if lost else ""],8)
func has_bed()->bool: return bed!=Vector3.ZERO and World.structs.values().any(func(s:Structure)->bool: return s.type=="bed" and s.position.distance_to(bed)<1.0)
## Schrei des Heulers: Waerme und Atem weg
func chill()->void:
	if downed: return
	body-=0.9; stamina=maxf(0,stamina-45); hurt_fx=maxf(hurt_fx,0.5); Sfx.ui("shiver",-7); World.hud.msg("Der Schrei geht durch Mark und Bein: -0,9 °C. Deckung hilft.",3)
func lie_down(s:Structure)->void:
	if not roofed or shelter<0.7: World.hud.msg("Hier zieht es. Ein Bett braucht Wände und ein Dach.",3); return
	bed=s.position; sleeping=false
	if World.wx.dayl>0.3: World.hud.msg("Hier wachst du künftig auf. Schlafen geht erst nachts.",4); return
	for e in World.enemies.values(): if not e.dead and not e.sleep and e.kind!="ren" and e.position.distance_to(position)<25.0: World.hud.msg("Hier wachst du künftig auf. Aber draußen bewegt sich etwas, schlafen geht jetzt nicht.",4); return
	sleeping=true; World.hud.msg("Du schläfst. Bewegen zum Aufstehen.",4); World.c_sleep.rpc_id(1,true)
func wake_up()->void:
	if not sleeping: return
	sleeping=false; World.c_sleep.rpc_id(1,false)
	if World.wx.dayl>0.05: hp=minf(100,hp+40); stamina=100; World.hud.msg("Guten Morgen. Tag %d."%World.day,4)
func heal()->void: if count("bandage")>0 and hp<98: Bag.take(bag,"bandage",1); bag_changed(); hp=minf(100,hp+45*(1.0+skill.f("heil"))); Sfx.ui("pickup"); World.hud.msg("Verband angelegt",2); skill.up("heil",5)
func eat()->void: if count("food")>0: Bag.take(bag,"food",1); bag_changed(); hp=minf(100,hp+15); body=minf(37.0,body+0.7); stamina=100; Sfx.ui("empty",-6); World.hud.msg("Konserve gegessen: +0,7 °C",2)
func eat_meat(cooked:bool)->void:
	Bag.take(bag,"meal" if cooked else in_hand(),1); bag_changed(); Sfx.ui("empty",-6)
	if cooked: hp=minf(100,hp+30); body=minf(37.2,body+1.2); stamina=100; full_t=480.0 if World.structs.values().any(func(s:Structure)->bool: return s.type=="table" and s.position.distance_to(position)<3.0) else 300.0; World.hud.msg("Warme Mahlzeit: +1,2 °C, und %d Minuten lang frierst du weniger"%roundi(full_t/60.0),4)
	else: hp=maxf(5,hp-12); World.hud.msg("Roh bekommt dir das nicht. Brate es am Feuer.",3)
func drink()->void: bag[sel]={"id":"thermos0","n":1}; bag_changed(); Sfx.ui("empty",-6); body=minf(37.2,body+1.5); full_t=maxf(full_t,240.0); World.hud.msg("Heißer Tee: +1,5 °C. Am Feuer kannst du die Kanne neu füllen.",3)
func throw()->void:
	var id:=in_hand(); if Bag.take(bag,id,1)<1: return
	var o:=cam.global_position; var f:=-cam.global_basis.z; var at:=o+f*0.6 if ray(o,f,0.8,1).is_empty() else o
	World.c_throw.rpc_id(1,id,at,f*15.0+Vector3.UP*2.5+velocity*0.5); World.p_anim.rpc("swing"); Sfx.ui("swing",-8); busy=0.8; bag_changed()
## Leere Haende: Schneeball. Macht kaum Schaden, aber Laerm am Aufschlagort
func snowball()->void:
	if roofed or Orte.deep(position): busy=0.2; return
	act_kind="toss"; busy=0.7; var o:=cam.global_position; var f:=-cam.global_basis.z; if not ray(o,f,0.8,1).is_empty(): return
	World.c_throw.rpc_id(1,"snow",o+f*0.6,f*17.0+Vector3.UP*2.0+velocity*0.5); World.p_anim.rpc("swing"); Sfx.ui("swing",-12)
func give(it:Dictionary)->void:
	var any:=false
	for k in it: if Game.INFO.has(k): put(k,it[k]); any=true
	if any: Sfx.ui("pickup",-4)
func has(c:Dictionary)->bool:
	for k in c:
		if have(k)<c[k]:
			return false
	return true
func pay(c:Dictionary)->void:
	var rest:={}; for k in c: var g:=Bag.take(bag,k,c[k]); if g<c[k]: rest[k]=c[k]-g
	# Fehlendes aus nahen Truhen. Beim Mitspieler vorab abziehen, der Host schickt danach den gueltigen Stand
	if rest: if not multiplayer.is_server(): World.near_take(position,rest.duplicate())
	if rest: World.c_use.rpc_id(1,rest,position)
	bag_changed()
## Alles aus dem Rucksack, wovon in nahen Truhen schon etwas liegt, dort einlagern. Schnellleiste und Patronen bleiben.
func stash()->void:
	var o:={}
	for i in range(Bag.HOT,Bag.SIZE):
		var id:String=bag[i].get("id",""); if fixed.has(i) or id in ["","ammo"] or World.near_count(position,id)<1: continue
		o[id]=o.get(id,0)+Bag.take_at(bag,i,bag[i].n)
	if o.is_empty(): World.hud.msg("Keine Truhe in der Nähe, in der davon schon etwas liegt." if World.near_chests(position).size() else "Hier ist keine Truhe in der Nähe.",3); return
	bag_changed(); World.c_stash.rpc_id(1,o,position); Sfx.ui("pickup",-8)
## Patronen, Verbaende, Essen und angefangene Stapel in Schnellleiste und gesperrten Faechern aus nahen Truhen ergaenzen
const FILL:={"ammo":40,"bandage":3,"food":3}
func fill()->void:
	if World.near_chests(position).is_empty(): World.hud.msg("Hier ist keine Truhe in der Nähe.",3); return
	var d:={}; for id in FILL: if count(id)<FILL[id]: d[id]=FILL[id]-count(id)
	for i in Bag.SIZE:
		var id:String=bag[i].get("id",""); if id=="" or not (i<Bag.HOT or fixed.has(i)): continue
		var n:int=Bag.top(id)-bag[i].n; if n>0: d[id]=maxi(d.get(id,0),n)
	var room:=bag.duplicate(true); var ask:={}
	for id in d: var n:=mini(d[id],World.near_count(position,id)); n-=Bag.add(room,id,n,-1,Bag.HOT); if n>0: ask[id]=n
	if ask.is_empty(): World.hud.toast("Alles aufgefüllt, oder in den nahen Truhen ist nichts davon."); return
	World.c_fill.rpc_id(1,ask,position)
## Markierung fuer alle an die Stelle setzen, auf die man schaut
func mark()->void:
	var r:=ray(cam.global_position,-cam.global_basis.z,260,1|4|8); if r.is_empty(): return
	World.p_mark.rpc(r.position,r.collider is Enemy and not r.collider.dead and r.collider.kind!="ren")
func add_fuel(s:Structure)->void:
	if s.fuel>0 and s.type!="torch" and in_hand() in ["meat","fish"]:
		Bag.take(bag,in_hand(),1); put("meal",1); Sfx.ui("empty",-8); return
	if s.fuel>0 and s.type!="torch" and in_hand()=="thermos0":
		bag[sel]={"id":"thermos","n":1}; bag_changed(); Sfx.ui("empty",-8); World.hud.msg("Der Tee dampft. Er bleibt heiß, bis du ihn trinkst.",3); return
	if have("wood")<1: World.hud.msg("Kein Holz. Mit der Axt Bäume fällen.",3); return
	if s.fuel>World.FUEL_MAX-60: World.hud.msg("Mehr passt nicht hinein.",2); return
	pay({"wood":1}); World.c_fuel.rpc_id(1,s.id); Sfx.ui("wood1",-6)

func _interact(d:float)->void:
	if lock or downed: target=null; release(); World.hud.prompt("",0); return
	var o:=cam.global_position; var f:=-cam.global_basis.z; target=null; revive_t=maxf(0,revive_t-d*2)
	World.hud.peek([])
	if seat>=0:
		var t:=find_target(o,f) if seat>1 else null; var box_:bool=t!=null and t.get_parent()==World.structs.get(World.story.state.cargo)
		World.hud.prompt("[E] Ladefläche öffnen" if box_ else World.story.trip.hint(self),0)
		if Input.is_action_just_pressed("use"): if box_: t.use.call()
		if Input.is_action_just_pressed("use") and not box_: World.c_story.rpc_id(1,"unseat")
		return
	for p in World.players.values():
		if p!=self and p.downed and p.position.distance_to(position)<2.3 and f.dot((p.position+Vector3(0,0.5,0)-o).normalized())>0.6:
			World.hud.prompt("[E] halten: %s aufhelfen"%p.pname,revive_t/3.0)
			if Input.is_action_pressed("use"): revive_t+=d*(2.0+1.0*(1.0+skill.f("heil"))); if revive_t>=3.0: revive_t=0; skill.up("heil",8); World.c_revive.rpc_id(1,p.pid)
			return
	target=find_target(o,f)
	if holding and (holding!=target or not Input.is_action_pressed("use")): release()
	var txt:String=target.label.call() if target else ""
	if txt=="": hold_t=0; World.hud.prompt("",0); return
	if target.get_parent() is Structure and target.get_parent().items.size(): World.hud.peek(target.get_parent().items)
	if target.held.is_valid():
		if Input.is_action_just_pressed("use"): holding=target; target.held.call(true)
		World.hud.prompt("[E] "+txt,1.0 if holding else 0.0); return
	if target.hold<=0:
		World.hud.prompt("[E] "+txt,0); if Input.is_action_just_pressed("use"): target.use.call(); rep_t=0.45
		elif target.rep and Input.is_action_pressed("use"):
			rep_t-=d; if rep_t<=0: rep_t=0.16; target.use.call()
	else:
		if Input.is_action_pressed("use"):
			hold_t+=d
			if hold_t>=target.hold:
				hold_t=-0.6; target.use.call()
		else:
			hold_t=0
		World.hud.prompt("[E] halten: "+txt,maxf(0,hold_t)/target.hold)
func find_target(o:Vector3,f:Vector3)->Act:
	var r:=ray(o,f,2.7,9)
	if r.is_empty(): return null
	if r.collider is Act: return r.collider
	# Act liegt oft im Inneren des Gegenstands: ein Stueck weiter suchen
	var r2:=ray(o,f,minf(2.7,o.distance_to(r.position)+0.75),8)
	return r2.collider if r2 and r2.collider is Act else null
func release()->void:
	if holding:
		if is_instance_valid(holding):
			holding.held.call(false)
	holding=null

const AIM1:=Vector3(-0.125,0.0905,0.05)		## Auge genau hinter Kimme und Korn
const AIM2:=Vector3(-0.1115,0.0735,0.07)	## Auge hinter dem Zielfernrohr
var run_k:=0.0
var swing_n:=0
var pose_p:=Vector3.ZERO
var pose_r:=Vector3.ZERO
var kick_p:=Vector3.ZERO
var kick_r:=Vector3.ZERO
func _view(d:float)->void:
	var cold:=clampf((35.0-body)/2.5,0,1); recoil=lerpf(recoil,0,minf(1,d*9)); var t:=Time.get_ticks_msec()/1000.0; var fs:=Vector2(velocity.x,velocity.z).length(); var mvk:=clampf(fs/WALK,0,1.4) if is_on_floor() else 0.0
	rotation.y=yaw; var shake:=Vector2(sin(t*31.0),cos(t*27.0))*0.0022*cold if Game.cfg.shake else Vector2.ZERO; var bk:=1.0 if Game.cfg.bob else 0.0
	cam.rotation=Vector3(pitch+recoil*0.9+shake.x,shake.y,sin(bob*0.5)*0.004*mvk*bk); cam.position=Vector3(sin(bob*0.5)*0.022*mvk*bk*(1-aim),1.68+absf(sin(bob*0.5))*0.035*mvk*bk*(1-aim*0.8),0)
	if sled.on: cam.position=Vector3(0,1.05,0.05); cam.rotation.z-=sled.node.rotation.z*0.35 if Game.cfg.shake else 0.0
	if downed: cam.position.y=0.45; cam.rotation.z=0.5
	var can:=not lock and not downed and build_i<0 and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or Game.args.has("bot")
	var glas:=in_hand()=="binoc"; var want:=1.0 if can and (wpn==1 or glas) and (Input.is_action_pressed("aim") if not Game.cfg.aim_toggle else aim_on) and act_kind!="reload" else 0.0; aim=move_toward(aim,want,d*5.0); cam.fov=lerpf(Game.cfg.fov,Game.cfg.fov*(0.16 if glas else (0.66 if in_hand()!="rifle2" else 0.30)),smoothstep(0,1,aim))*(1.0+0.14*smoothstep(5.0,16.0,sled.v if sled.on else 0.0))
	var w:=ray(cam.global_position,-cam.global_basis.z,1.15,1); wall_near=lerpf(wall_near,1.0-cam.global_position.distance_to(w.position)/1.15 if w else 0.0,minf(1,d*9))
	if aim_on and not (wpn==1 or glas): aim_on=false
	busy=maxf(0,busy-d*(1.0+skill.f("schuss") if act_kind in ["reload","bolt"] else 1.0)); if busy<=0 and act_kind!="": if act_kind=="reload": _reloaded()
	if busy<=0: act_kind=""
	if can and busy<=0 and Input.is_action_pressed("fire") and not Game.args.has("bot") and not seat in [0,1]: attack()
	# Haltung der Waffe
	var free:=1.0-smoothstep(0,1,aim); var look:=Vector2(angle_difference(arms.last_look.x,yaw),pitch-arms.last_look.y); arms.last_look=Vector2(yaw,pitch); arms.lag=arms.lag.lerp((look/maxf(d,0.001)*0.012).clampf(-0.09,0.09),minf(1,d*9))
	var sway:=Vector3(sin(bob*0.5)*0.011,-absf(cos(bob*0.5))*0.010,absf(sin(bob*0.5))*0.004)*mvk*(0.12+0.88*free)*maxf(bk,0.35)+Vector3(sin(t*1.1)*0.0016,sin(t*1.7)*0.0024,0)*(0.35+0.65*free)+Vector3(shake.x,shake.y,0)*1.5
	var side:=clampf(velocity.dot(global_basis.x)/WALK,-1,1); var p:=sway+Vector3(arms.lag.x*0.10,-arms.lag.y*0.08,0)*free; var rot:=Vector3(-arms.lag.y*0.55,arms.lag.x*0.6,arms.lag.x*0.5-side*0.045+cos(bob*0.5)*0.012*mvk*bk)*(0.15+0.85*free)
	if not is_on_floor(): p.y+=clampf(-velocity.y*0.006,-0.03,0.03)*free
	if wpn==1:
		p+=(AIM2 if in_hand()=="rifle2" else AIM1)*smoothstep(0,1,aim)
		var since:=(Arms.BOLT_T if act_kind=="bolt" else Arms.LOAD_T)-busy if act_kind in ["bolt","reload"] else 0.0; if act_kind=="": arms.ejected=false
		arms.act(act_kind,since)
		if act_kind=="bolt": var k:=Arms.bump(since,0.14,0.34,0.72,0.92); rot+=Vector3(-0.05,0.03,-0.16)*k*(0.35+0.65*free); p+=Vector3(-0.012,-0.012,0.02)*k*free
		if act_kind=="reload":
			var k:=Arms.bump(since,0.0,0.30,1.95,2.28); rot+=Vector3(0.20,0.24,-0.34)*k*(1.0-0.55*Arms.ramp(since,1.15,1.45)); p+=Vector3(-0.045,0.012,0.0)*k; var knock:=Arms.bump(since,1.02,1.07,1.07,1.2); p.y+=0.012*knock; rot.x+=0.05*knock
		if fs>WALK+0.6 and aim<0.1 and act_kind=="": run_k=move_toward(run_k,1.0,d*4.5)
		else: run_k=move_toward(run_k,0.0,d*6.0)
		var rk:=smoothstep(0,1,run_k); rot+=Vector3(-0.22,0.62,0.20)*rk; p+=Vector3(-0.055,-0.075,0.05)*rk; p.x+=sin(bob*0.5)*0.016*rk; p.y+=cos(bob)*0.008*rk
	elif wpn==2:
		if act_kind=="swing":
			var q:=1.0-busy/0.72; arms.swing(q); var l=[0.0,0.16,-0.14][swing_n%3]; var k:=Arms.bump(q,0.0,0.3,0.6,1.0); rot+=Vector3(0,0,l)*k; p+=Vector3(l*0.35,absf(l)*0.12,0)*k
			if q>0.40 and not swing_hit: swing_hit=true; _axe_hit()
		else: arms.swing(0.0)
		if act_kind!="swing" and fs>WALK+0.6: rot+=Vector3(-0.10,0.12,-0.14); p+=Vector3(0.01,-0.05,0.02)
	if act_kind=="draw": p.y-=0.35*busy/0.35
	rot.x-=wall_near*0.75; p+=Vector3(0,-0.05,0.16)*wall_near
	muzzle.light_energy=lerpf(muzzle.light_energy,0,minf(1,d*22))
	if wpn==0:
		if act_kind=="use": var k:=sin(clampf(1.0-busy/0.5,0,1)*PI); p+=Vector3(-0.13,0.10,0.10)*k; rot+=Vector3(0.5,0.2,0.2)*k
		if act_kind=="toss": var k:=clampf(1.0-busy/0.5,0,1); p+=Vector3(0.0,0.05,-0.28)*sin(k*PI); rot.x-=0.8*sin(k*PI)
		pose_p=pose_p.lerp(p,minf(1,d*14)); pose_r=pose_r.lerp(rot,minf(1,d*14)); arms.hand.position=pose_p; arms.hand.rotation=pose_r; return
	# Rueckstoss als Feder obendrauf
	var dd:=minf(d,0.05); arms.vel+=(-kick_p*260.0-arms.vel*22.0)*dd; kick_p+=arms.vel*dd; arms.rvel+=(-kick_r*230.0-arms.rvel*20.0)*dd; kick_r+=arms.rvel*dd
	var h:Node3D=vm[wpn]; pose_p=pose_p.lerp(p,minf(1,d*18)); pose_r=pose_r.lerp(rot,minf(1,d*18)); h.rotation=pose_r+kick_r*(0.3+0.7*free); h.position=pose_p+kick_p*(0.5+0.5*free)
func attack()->void:
	if World.story.dawn.carries(pid): busy=0.6; World.c_story.rpc_id(1,"horndrop",null); return
	if wpn==1:
		if mag>0: shoot()
		elif count("ammo")>0: reload()
		else: busy=0.4; Sfx.ui("empty"); World.hud.msg("Keine Patronen mehr",2)
	elif wpn==0:
		busy=0.5; act_kind="toss" if in_hand() in Thrown.KINDS else "use"
		match in_hand():
			"food": eat()
			"bandage": heal()
			"meat","fish": eat_meat(false)
			"thermos": drink()
			"thermos0": World.hud.msg("Leer. Mit der Kanne in der Hand am Feuer neu füllen.",2)
			"binoc": pass
			"meal": eat_meat(true)
			"molotov","flare","lure": throw()
			"rodel":
				if sled.on: sled.stop()
				else: sled.start()
			"": snowball()
			"wood","scrap","cloth","steel": World.hud.msg("Bauen mit {build}",2)
			_: if in_hand()!="": wear(sel)
	elif stamina>5:
		busy=0.72; act_kind="swing"; swing_n+=1; swing_hit=false; stamina-=7*(1.0-skill.f("axt")); Sfx.ui("swing",-6); World.p_anim.rpc("swing")
func shoot()->void:
	mag-=1; busy=0.95; act_kind="bolt"; arms.ejected=false; arms.shot(); recoil=0.06; muzzle.light_energy=9
	get_tree().create_timer(0.28).timeout.connect(func()->void: if World.running: Sfx.ui("bolt",-9))
	var sp:=lerpf(0.034,0.0012,aim)+clampf(velocity.length()/RUN,0,1)*0.02; sp*=1.0-skill.f("schuss"); var f:=(-cam.global_basis.z+cam.global_basis.x*randf_range(-sp,sp)+cam.global_basis.y*randf_range(-sp,sp)).normalized(); var o:=cam.global_position
	var r:=ray(o,f,260,1|4); var e:Vector3=r.position if r else o+f*260; World.p_shot.rpc(o+cam.global_basis*Vector3(0.12,-0.08,-1.1),e,r.normal if r else Vector3.UP,not r.is_empty() and not r.collider is Enemy)
	if r and r.collider is Enemy:
		var z:int=r.collider.zone(r.position); var hd:=z==2; var k:float=r.collider.armor(z)
		World.c_hit.rpc_id(1,r.collider.id,(150.0 if hd else 58.0)*(1.45 if in_hand()=="rifle2" else 1.0)*(1.0+skill.f("schuss")*0.5)*k,f); skill.up("schuss",2.0 if hd else 1.0); World.hud.hitmark(hd)
		if k<0.5: World.p_impact.rpc(r.position,r.normal,"chop1"); World.hud.toast("Der Eispanzer hält. Ziel auf den Kopf oder nimm Feuer.")
func _axe_hit()->void:
	var o:=cam.global_position; var f:=-cam.global_basis.z; var best:Enemy=null; var bd:=2.5
	for e in World.enemies.values():
		var v:Vector3=e.global_position+Vector3(0,1.2,0)-o; if v.length()<bd and f.dot(v.normalized())>0.72 and not e.dead: best=e; bd=v.length()
	if best: World.c_hit.rpc_id(1,best.id,(38.0 if in_hand()!="axe2" else 62.0)*(1.0+skill.f("axt"))*best.armor(1),f); skill.up("axt",1.5); World.hud.hitmark(false); recoil=0.02; return
	var r:=ray(o,f,2.5,1)
	if r:
		recoil=0.025
		if r.collider.has_meta("tree"): for i in (2 if in_hand()=="axe2" else 1)*(2 if randf()<skill.f("holz") else 1): World.c_chop.rpc_id(1,r.collider.get_meta("tree"),f)
		if r.collider.has_meta("tree"): skill.up("holz",0.4)
		World.p_impact.rpc(r.position,r.normal,"chop%d"%(randi()%3) if r.collider.has_meta("tree") or r.collider.has_meta("st") else "hit")
func reload()->void:
	if wpn!=1 or mag>=mag_size() or count("ammo")<=0 or busy>0: return
	busy=Arms.LOAD_T; act_kind="reload"; arms.ejected=true; Sfx.ui("reload",-5)
func _reloaded()->void: var n:=Bag.take(bag,"ammo",maxi(0,mag_size()-mag)); mag+=n; bag_changed()

# ---------- Bauen ----------
func set_build(i:int)->void:
	build_i=i; if i>=0: build_last=i
	if vm.size(): show_weapon()
	if ghost: ghost.visible=i>=0
	if World.hud: World.hud.build_changed(i)
func _building(_d:float)->void:
	if build_i<0: return
	var ty:String=Build.ORDER[build_i]
	if ghost_t!=ty: ghost_t=ty; ghost.mesh=Build.get_mesh(ty)
	var o:=cam.global_position; var f:=-cam.global_basis.z; var r:=ray(o,f,6.0,1); var p:Vector3=r.position if r else o+f*5.0
	var res:=World.snap(ty,p,yaw+ghost_rot,r); ghost_xf=res[0]; ghost_msg=res[1]; ghost_ok=ghost_msg=="" and has(Build.DEFS[ty].cost)
	if ghost_msg=="" and not ghost_ok: ghost_msg="Es fehlt Material: "+Build.cost_have(Build.DEFS[ty].cost,self)
	ghost.visible=true; ghost.global_transform=ghost_xf; ghost.scale=Vector3.ONE*1.005; ghost.material_override=Mats.get_m("ghost_ok" if ghost_ok else "ghost_bad")
## Bauteil, auf das man schaut
func looked()->Structure:
	var r:=ray(cam.global_position,-cam.global_basis.z,5.0,1|16); return World.structs.get(r.collider.get_meta("st")) if r and r.collider.has_meta("st") else null
func repair()->void:
	var s:=looked(); if s==null or s.type=="sack": World.hud.msg("Zum Ausbessern ein gebautes Teil anschauen",2); return
	if s.hp>=Build.DEFS[s.type].hp: World.hud.msg("%s ist unbeschädigt."%Build.DEFS[s.type].name,2); return
	if not has({"wood":1}): World.hud.msg("Kein Holz",2); return
	pay({"wood":1}); World.c_repair.rpc_id(1,s.id); skill.up("hand",0.5)
func repair_all()->void:
	var a:=World.damaged(position); if a.is_empty(): World.hud.msg("Im Umkreis ist nichts beschädigt.",2); return
	var n:=0; for s in a: n+=Build.repair_cost(s)
	var w:=mini(n,have("wood")); if w<1: World.hud.msg("Kein Holz",2); return
	pay({"wood":w}); World.c_repair_all.rpc_id(1,position,w); skill.up("hand",0.5*w); World.hud.toast("%d Bauteile ausgebessert, %d Holz%s"%[a.size(),w,"" if w==n else ". Für den Rest fehlt Holz"])
## Angeschautes Bauteil uebernehmen, mitsamt Drehung
func copy_part()->void:
	var s:=looked(); if s==null or not Build.ORDER.has(s.type): World.hud.msg("Zum Übernehmen ein gebautes Teil anschauen",2); return
	ghost_rot=s.rotation.y-yaw; set_build(Build.ORDER.find(s.type)); Sfx.ui("pickup",-14)
func place()->void:
	if not ghost_ok: World.hud.msg(ghost_msg,2); Sfx.ui("empty",-6); return
	var ty:String=Build.ORDER[build_i]; pay(Build.DEFS[ty].cost); World.c_build.rpc_id(1,ty,ghost_xf); skill.up("hand",0.5)
func demolish()->void:
	var r:=ray(cam.global_position,-cam.global_basis.z,5.0,16)
	if r and r.collider.has_meta("st"): World.c_demolish.rpc_id(1,r.collider.get_meta("st"))
	else:
		World.hud.msg("Zum Abreißen ein gebautes Teil anschauen",2)

# ---------- Mitspieler ----------
func net(p:Vector3,y:float,pi:float,sp:float,w:int,l:bool,dn:bool,c:Dictionary)->void:
	net_pos=p; net_yaw=y; pitch=pi; net_speed=sp; torch=l; downed=dn
	if position.distance_to(p)>6: position=p
	if wpn!=w%10: wpn=w%10
	better=(w/10)%2==1
	if riding!=(w>=20):
		riding=w>=20
		if riding: sled3=Sled.model(); add_child(sled3)
		else: sled3.queue_free(); sled3=null
	if c!=cloth: cloth=c.duplicate(); hum.player_look(cloth,color)
func anim(n:String)->void: if hum: hum.play(n,1.3,true); anim_t=0.45
func _other(d:float)->void:
	var ov:=position; position=position.lerp(net_pos,minf(1,d*14)) if seat<0 else World.story.raupe.transform*Trip.SEATS[seat]; yaw=lerp_angle(yaw,net_yaw,minf(1,d*14)); hum.rotation.y=yaw; light.visible=torch and not downed; light.rotation=Vector3(pitch,yaw,0); light.position=Vector3(0.2,1.55,0)+Basis(Vector3.UP,yaw)*Vector3(0,0,-0.45)
	gun3.visible=wpn==1 and not downed; axe3.visible=wpn==2 and not downed; gun3.get_node("Scope").visible=better; axe3.get_node("Axe").visible=not better; axe3.get_node("Axe2").visible=better; anim_t-=d; tag.modulate=Color(1,0.4,0.3) if downed else Color(0.9,0.9,0.85,0.8); tag.text=pname+(" (am Boden)" if downed else ""); tag.visible=true
	var gb:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch*0.8)*Basis(Vector3.UP,PI); gun3.global_transform=Transform3D(gb,hum.hand.global_position+gb*Vector3(0.0,0.05,0.06))
	if axe_b==Basis(): var hb:=hum.sk.get_bone_global_rest(hum.sk.find_bone("hand_r")).basis.orthonormalized(); axe_b=hb.inverse()*Basis(Vector3(0,-1,0),Vector3(0,0,1),Vector3(-1,0,0)); axe_o=hb.inverse()*Vector3(-0.085,-0.03,-0.14)
	axe3.transform=Transform3D(axe_b,axe_o)
	if downed: hum.play("death"); return
	if riding: hum.play("kneel"); hum.position=Vector3(0,0.16,0); sled3.rotation.y=yaw; return
	if anim_t>0: return
	var sf:="_gun" if wpn==1 else ("_axe" if wpn==2 else "")
	if net_speed<0: hum.play("jump"+sf)
	elif net_speed<0.4:
		hum.play("idle"+sf)
	elif net_speed<2.4:
		hum.play("walk"+sf,maxf(0.7,net_speed/1.5))
	elif net_speed<4.6:
		hum.play("jog"+sf,net_speed/3.6)
	else:
		hum.play("sprint"+sf,net_speed/6.0)
	hum.position=Vector3.ZERO; if ov==position: pass
static var axe_b:=Basis()
static var axe_o:=Vector3.ZERO
