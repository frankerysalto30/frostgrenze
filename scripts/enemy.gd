class_name Enemy
extends CharacterBody3D
## Gegner aller Arten. KI laeuft nur beim Host, alle anderen sehen das geglaettete Abbild.
## husk: Erfrorener. wolf: umkreist im Rudel, meidet Feuer. howler: haelt Abstand, sein Schrei nimmt Waerme und ruft andere.
## brute: Koloss, Eispanzer haelt Kugeln ab. Schwach am Kopf, und Feuer taut den Panzer.
const KINDS:={
	"husk":{"name":"Erfrorener","hp":100.0,"walk":3.0,"dmg":17.0,"reach":2.0,"smash":24.0},
	"wolf":{"name":"Wolf","hp":70.0,"walk":6.1,"dmg":13.0,"reach":2.1,"smash":0.0},
	"howler":{"name":"Heuler","hp":80.0,"walk":3.6,"dmg":8.0,"reach":1.9,"smash":10.0},
	"brute":{"name":"Koloss","hp":700.0,"walk":2.3,"dmg":38.0,"reach":3.0,"smash":130.0},
	"singer":{"name":"Der Sänger","hp":750.0,"walk":2.1,"dmg":42.0,"reach":3.3,"smash":160.0},	## Endgegner im dritten Winter, siehe heart.gd
	"lurk":{"name":"Lauerer","hp":75.0,"walk":4.3,"dmg":21.0,"reach":2.0,"smash":18.0},	## wartet im Schnee vergraben
	"heim":{"name":"Heimkehrer","hp":40.0,"walk":1.7,"dmg":0.0,"reach":0.0,"smash":0.0},	## friedlich, geht zum Gegenton, siehe dawn.gd
	"king":{"name":"Der Graue König","hp":430.0,"walk":6.4,"dmg":22.0,"reach":2.6,"smash":10.0},	## Legenden, siehe legend.gd
	"stag":{"name":"Der Eishirsch","hp":560.0,"walk":5.0,"dmg":40.0,"reach":2.0,"smash":120.0},
	"digger":{"name":"Der Gräber","hp":520.0,"walk":4.8,"dmg":30.0,"reach":2.4,"smash":30.0},
	"ren":{"name":"Rentier","hp":95.0,"walk":7.4,"dmg":0.0,"reach":0.0,"smash":0.0}}	## Wild: greift nie an, flieht vor Laerm und Bewegung
const SCREAM_R:=22.0
var kind:="husk"
var boss:=""		## Legende: king, stag oder digger. kind ist dann das verwandte Tier
var full:=1.0		## volle Lebenskraft einer Legende
var called:=0
var under:=false	## der Graeber ist unter dem Schnee (bei allen)
var rush:=Vector3.ZERO	## der Eishirsch stuermt in diese Richtung
var mound:Node3D
const LEG:={"king":"wolf","stag":"ren","digger":"lurk"}
var big:=false		## Koloss oder Saenger: schwer aufzuhalten, Eispanzer
var daze:=0.0		## aus dem Takt (Lockboje, Glocke): steht still, der Panzer haelt nicht (bei allen)
var melt:=0.0		## Panzer taut durch Feuer (bei allen)
var def:Dictionary
var id:=0
var hp:=100.0
var runner:=false
var dead:=false
var state:=0      # 0 stehen 1 wandern 2 jagen 3 schlagen 4 getroffen 5 tot
var tgt:=0
var goal:=Vector3.ZERO
var tm:=0.0
var seen:=0.0
var stuck:=0.0
var last_p:=Vector3.ZERO
var side:=0.0
var net_pos:=Vector3.ZERO
var net_yaw:=0.0
var hum:Node3D		## Human oder Wolf
var burn:=0.0		## Sekunden in Flammen (Host)
var root_t:=0.0		## in einer Falle fest
var sleep:=false	## im Eis eingeschlossen, bis er geweckt wird
var ability:=6.0
var deaf:=0.0		## nach einem Treffer hoert er eine Weile nicht auf die Lockboje
var orbit:=1.0
var dirv:=Vector3.ZERO
var fire_t:=0.0
var fear:=Vector3.ZERO	## naechste Feuerstelle, wenn sie zu nah ist
var fx:Node3D
var plates:=[]
var glow:OmniLight3D
var vo:=0.0
var hunt:=false
var hit_done:=false
var corpse:Act
var think:=0.0
var steer:=Vector3.ZERO
var home:=Vector3.ZERO
static func make(i:int,p:Vector3,k:="husk")->Enemy:
	var e:=Enemy.new(); e.id=i; e.kind=k if KINDS.has(k) else "husk"; e.def=KINDS[e.kind]; if LEG.has(k): e.boss=k; e.kind=LEG[k]
	e.big=e.kind in ["brute","singer"]; e.hp=e.def.hp; e.orbit=1.0 if i%2 else -1.0; e.ability=randf_range(3,7); e.position=p; e.net_pos=p; e.home=p; e.goal=p; e.runner=i%3==0 and e.kind=="husk"; e.vo=randf_range(1,8); return e
func _ready()->void:
	collision_layer=4; collision_mask=1; floor_max_angle=deg_to_rad(55); floor_snap_length=0.4; var cs:=CollisionShape3D.new(); var c:=CapsuleShape3D.new(); c.radius=0.30; c.height=1.8
	if big: c.radius=0.5; c.height=2.5
	if kind=="singer": c.radius=0.6; c.height=3.25
	if kind=="wolf": c.radius=0.27; c.height=1.25; cs.rotation.x=PI/2
	if kind=="ren": c.radius=0.34; c.height=1.7; cs.rotation.x=PI/2
	if boss!="": c.radius*=1.35; c.height*=1.35
	cs.shape=c; cs.position=Vector3(0,c.height/2.0,0) if not kind in ["wolf","ren"] else Vector3(0,0.56 if kind=="wolf" else 0.95,-0.05); add_child(cs)
	if kind=="ren": hum=Wolf.new(true,false,boss!=""); add_child(hum); hum.play("z_idle"); hum.scale=Vector3.ONE*(1.30+0.05*(id%4) if boss=="" else 1.85)
	if kind=="wolf": hum=Wolf.new(false,false,boss!=""); add_child(hum); hum.play("z_idle"); hum.scale=Vector3.ONE*(1.10+0.05*(id%4) if boss=="" else 1.72)
	if boss!="": glow=OmniLight3D.new(); glow.light_color=Color(0.45,0.8,1.0); glow.light_energy=0.8; glow.omni_range=6.0; glow.position=Vector3(0,2.0,-1.0) if boss=="stag" else Vector3(0,1.5,-0.7); add_child(glow)
	if kind in ["wolf","ren"]: return
	var h:=Human.new(); hum=h; h.husk_look(id); add_child(h); h.play("z_idle"); h.ap.seek(randf()*1.2); h.scale=Vector3.ONE*(0.96+0.02*(id%5))
	if big: _look_brute(h)
	if kind=="singer": _look_singer(h)
	elif kind=="howler": _look_howler(h)
	elif kind=="lurk": _look_lurk(h)
	elif kind=="heim": glow=OmniLight3D.new(); glow.light_color=Color(1.0,0.72,0.38); glow.light_energy=1.1; glow.omni_range=4.5; glow.position=Vector3(0,1.3,-0.35); add_child(glow); var em:=StandardMaterial3D.new(); em.albedo_color=Color(1.0,0.8,0.5); em.emission_enabled=true; em.emission=Color(1.0,0.66,0.30); em.emission_energy_multiplier=1.6; h.part("Eyes").material_override=em
static func ice()->StandardMaterial3D:
	if ice_m==null: ice_m=StandardMaterial3D.new(); ice_m.albedo_color=Color(0.42,0.58,0.68,0.88); ice_m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; ice_m.roughness=0.12; ice_m.metallic_specular=0.9; ice_m.emission_enabled=true; ice_m.emission=Color(0.10,0.24,0.32); ice_m.emission_energy_multiplier=0.45
	return ice_m
static var ice_m:StandardMaterial3D
static var cage_m:StandardMaterial3D
static func cage_mat()->StandardMaterial3D:
	if cage_m==null: cage_m=ice().duplicate(); cage_m.albedo_color=Color(0.45,0.62,0.72,0.20); cage_m.emission_energy_multiplier=0.15
	return cage_m
func _bone(h:Human,b:String)->BoneAttachment3D: var a:=BoneAttachment3D.new(); h.sk.add_child(a); a.bone_name=b; return a
## Eisplatten und Zacken an einem Knochen, im Koerperraum der Ruhehaltung angegeben
func _shards(h:Human,b:String,list:Array)->void:
	var i:=h.sk.find_bone(b); if i<0: return
	var a:=_bone(h,b); var inv:=h.sk.get_bone_global_rest(i).affine_inverse()
	for s in list:
		var m:=MeshInstance3D.new(); var p:=PrismMesh.new(); p.size=s[1]; m.mesh=p; m.material_override=ice(); m.transform=inv*Transform3D(Basis.from_euler(s[2]),h.sk.get_bone_global_rest(i).origin+s[0]); a.add_child(m); plates.append(m)
func _look_brute(h:Human)->void:
	h.scale=Vector3(1.55,1.38,1.6); h.part("Parka").visible=true; h.part("Scarf").visible=false; h.part("Beanie").visible=false
	var f:=1.0; var r:=RandomNumberGenerator.new(); r.seed=id
	for s in [-1.0,1.0]:
		var n:="l" if s>0 else "r"; var l:=[]
		for k in 5: l.append([Vector3(s*(0.02+0.035*k),0.09+r.randf()*0.05,-0.08+0.045*k),Vector3(0.11,0.20+r.randf()*0.16,0.09),Vector3(r.randf_range(-.4,.4),r.randf()*3.0,-s*(0.2+0.16*k))])
		_shards(h,"upperarm_"+n,l); l=[]
		for k in 3: l.append([Vector3(s*(0.05+0.07*k),0.06,-0.03+0.03*k),Vector3(0.10,0.17,0.11),Vector3(0.3,r.randf()*3.0,-s*0.5)])
		_shards(h,"lowerarm_"+n,l)
	var c:=[]
	for k in 7: c.append([Vector3(r.randf_range(-.16,.16),0.02+k*0.035,(-f if k%2 else f)*0.13),Vector3(0.18,0.26,0.10),Vector3((-0.5 if k%2 else 0.5),r.randf_range(-.5,.5),r.randf_range(-.6,.6))])
	_shards(h,"spine_03",c)
	glow=OmniLight3D.new(); glow.light_color=Color(0.45,0.8,1.0); glow.light_energy=0.7; glow.omni_range=4.0; glow.position=Vector3(0,1.9,-0.4); add_child(glow)
func _look_singer(h:Human)->void:
	h.scale=Vector3(1.75,1.85,1.75); var l:=[]; for k in 9: var a:=TAU*k/9; l.append([Vector3(cos(a)*0.10,0.20,sin(a)*0.10),Vector3(0.06,0.34+0.10*(k%3),0.05),Vector3(sin(a)*0.45,0,-cos(a)*0.45)])
	_shards(h,"Head",l); glow.light_energy=1.6; glow.omni_range=9.0; glow.position=Vector3(0,2.9,-0.5)
func _look_lurk(h:Human)->void:
	h.scale=Vector3(0.94,0.93,0.94); for n in ["Beanie","Gloves","Scarf","Parka"]: h.part(n).visible=false
	var l:=[]; for k in 6: l.append([Vector3(0.10-0.04*k,0.10+0.03*(k%3),-0.13),Vector3(0.09,0.20+0.05*(k%2),0.06),Vector3(-0.9,0.3*k,0.35-0.14*k)])
	_shards(h,"spine_03",l); l=[]; for k in 3: l.append([Vector3(-0.05+0.05*k,0.17,-0.05),Vector3(0.05,0.13,0.05),Vector3(-0.7,0,0.4-0.4*k)])
	_shards(h,"Head",l); if boss!="": h.scale=Vector3(1.6,1.5,1.6)
func _look_howler(h:Human)->void:
	h.scale=Vector3(0.86,1.10,0.86)
	for n in ["Parka","Beanie","Gloves","Boots"]: h.part(n).visible=false
	h.part("Scarf").visible=true; _shards(h,"Head",[[Vector3(-0.06,0.20,0.03),Vector3(0.05,0.24,0.05),Vector3(0.3,0,0.35)],[Vector3(0.06,0.20,0.03),Vector3(0.05,0.28,0.05),Vector3(0.3,0,-0.35)],[Vector3(0,0.22,0.06),Vector3(0.05,0.20,0.05),Vector3(0.6,0,0)]])
	glow=OmniLight3D.new(); glow.light_color=Color(0.5,0.85,1.0); glow.light_energy=0.35; glow.omni_range=5.0; glow.position=Vector3(0,1.75,-0.35); add_child(glow)
func ray(o:Vector3,t:Vector3,mask:=1)->Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o,t,mask,[get_rid()]))
## p: Ziel, r: Hoerweite, src: woher das Geraeusch kommt (ohne Angabe das Ziel selbst)
func alert(p:Vector3,r:float,src:=Vector3.INF)->void:
	if src==Vector3.INF: src=p
	if boss=="stag" or under: return
	if kind=="ren":
		if not dead and position.distance_to(src)<minf(r,60.0): scare(src)
		return
	if not dead and not sleep and state<2 and position.distance_to(src)<r: goal=p; state=1; tm=maxf(14.0,position.distance_to(p)/1.5+6.0); hunt=true	# genug Zeit, um wirklich anzukommen
func _physics_process(d:float)->void:
	if not multiplayer.is_server() or dead: return
	if burn>0:
		burn-=d; hp-=d*(22.0 if big else 14.0)
		if hp<=0: World.e_die.rpc(id); return
	if sleep:
		velocity=Vector3.ZERO; if kind=="lurk": _ambush(d)
		return
	if kind=="heim": _go_home(d); return
	if daze>0: velocity=Vector3(0,velocity.y-14*d,0); state=2 if tgt else 1; move_and_slide(); return
	if boss=="stag": _stag(d); return
	if boss=="digger" and _dig(d): return
	if boss=="king": _king()
	root_t-=d; fire_t-=d
	if fire_t<=0: fire_t=0.3; fear=World.fire_near(position+Vector3(0,0.5,0),8.5) if kind=="wolf" and boss=="" else Vector3.ZERO
	deaf-=d; tm-=d; think-=d; var pl:Player=World.players.get(tgt)
	if think<=0: think=0.2+randf()*0.1; _look_for(); pl=World.players.get(tgt)
	var want:=Vector3.ZERO; var sp:=0.0
	match state:
		0: if tm<=0: state=1; tm=randf_range(5,12); goal=home+Vector3(randf_range(-14,14),0,randf_range(-14,14))
		1:
			sp=1.0 if not hunt else (2.3 if runner else 1.7); want=goal-position; want.y=0
			if want.length()<1.5 or tm<=0: state=0; tm=randf_range(3,9); if hunt: hunt=false; home=position
		2:
			if pl==null or pl.downed: state=0; tm=2; tgt=0
			else:
				goal=pl.position; want=goal-position; var dy:=absf(want.y); want.y=0; sp=4.8 if runner else def.walk
				if kind=="wolf" and _circle(want,d): want=dirv; sp=5.2 if want.length()>0.1 else 0.0
				elif kind=="howler" and _keep_off(want,d): want=dirv; sp=3.0 if want.length()>0.1 else 0.0
				elif kind=="singer" and _sings(want.length(),d): want=Vector3.ZERO; sp=0.0
				elif _close(pl,want.length()) and (dy<1.8 or pl.seat>=0): state=3; tm=1.15; hit_done=false; World.e_anim.rpc(id,"z_attack")
				elif stuck>0.7:
					var o:=position+Vector3(0,1.1,0); var r:=ray(o,o+want.normalized()*1.3,16)
					if r and r.collider.has_meta("st"): state=3; tm=1.15; hit_done=false; stuck=0; World.e_anim.rpc(id,"z_attack")
		3:
			if pl: want=pl.position-position; want.y=0
			if tm<0.65 and not hit_done: hit_done=true; _strike(pl)
			if tm<=0: state=2 if pl else 0; tm=1
		4: if tm<=0: state=2 if tgt else 1; tm=10
		7:	# Rentier auf der Flucht
			want=position-goal; want.y=0; sp=def.walk
			if Vector2(position.x,position.z).length()>150.0: want=-Vector3(position.x,0,position.z)
			if tm<=0: state=0; tm=randf_range(2,6); home=position
		6:	# Heuler holt Luft und schreit
			if pl: want=pl.position-position; want.y=0
			if tm<0.9 and not hit_done: hit_done=true; World.e_scream(self)
			if tm<=0: state=2 if pl else 0; tm=1
	if fear!=Vector3.ZERO and state!=3:
		want=position-fear; want.y=0; sp=maxf(sp,4.0)
	if kind=="husk": sp*=World.story.omen.f("mild",1.15)
	if World.story.nights.kind()=="frost" and not Orte.deep(position) and not kind in ["wolf","ren"]: sp*=0.6	# Eisnacht
	if root_t>0: sp=0.0
	if want.length()>0.1:
		var y:=atan2(-want.x,-want.z); rotation.y=lerp_angle(rotation.y,y,minf(1,d*5))
	var dir:=Vector3.ZERO
	detour-=d; if sp>0: dir=_avoid(want.normalized().rotated(Vector3.UP,side*1.25 if detour>0 else 0.0),d)
	velocity.x=lerpf(velocity.x,dir.x*sp,minf(1,d*6)); velocity.z=lerpf(velocity.z,dir.z*sp,minf(1,d*6)); velocity.y=(velocity.y if velocity.y>0.5 else 0.0) if is_on_floor() else velocity.y-14*d
	if test_move(global_transform,dir*0.15) and is_on_floor() and sp>0 and not test_move(global_transform.translated(Vector3(0,0.4,0)),dir*0.3): position.y+=0.4
	move_and_slide(); var mv:=position.distance_to(last_p)/maxf(d,0.001); last_p=position
	if sp>0 and mv<sp*0.3: stuck+=d
	else:
		stuck=maxf(0,stuck-d*2)
	if stuck>1.2: side=-signf(side) if side!=0 else (1.0 if randf()<0.5 else -1.0); stuck=0.0; think=0; detour=randf_range(1.2,2.8)	# laenger zur selben Seite ausweichen, sonst zappelt er am Hindernis
	if not Orte.deep(position) and position.y<World.ter.height(position.x,position.z)-1.0: position.y=World.ter.height(position.x,position.z)+0.1
## Der Graue Koenig ruft zweimal sein Rudel und weicht zurueck, solange es steht
func _pack()->bool: return World.enemies.values().any(func(e:Enemy)->bool: return e!=self and e.kind=="wolf" and not e.dead and e.position.distance_to(position)<28.0)
func _king()->void:
	if called<2 and hp<full*(0.66-0.33*called): called+=1; ability=6.0; state=2 if tgt else 1; World.e_anim.rpc(id,"!howl"); Legend.wolves(position,1+World.players.size(),11.0,20.0,position); World.s_msg.rpc("Der Graue König ruft sein Rudel!",4)
func _target()->Player:
	var o:Player=null; var b:=70.0; for p:Player in World.players.values(): if not p.downed and not Orte.deep(p.position) and p.position.distance_to(position)<b: b=p.position.distance_to(position); o=p
	return o
func _go(dir:Vector3,sp:float,d:float,turn:=5.0)->void:
	velocity=Vector3(dir.x*sp,(velocity.y-14*d) if not is_on_floor() else 0.0,dir.z*sp); if dir.length()>0.1: rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),minf(1,d*turn))
	if sp>0 and is_on_floor() and test_move(global_transform,dir*0.15) and not test_move(global_transform.translated(Vector3(0,0.5,0)),dir*0.3): position.y+=0.5
	move_and_slide(); if position.y<World.ter.height(position.x,position.z)-0.5: position.y=World.ter.height(position.x,position.z)+0.1
## Eishirsch: Abstand nehmen, scharren, geradeaus stuermen. Am Baum, Felsen oder an einer Wand bleibt er benommen stehen und ist verwundbar
func _stag(d:float)->void:
	tm-=d; var p:=_target(); if p==null: _go(Vector3.ZERO,0,d); state=0; tm=2.0; return
	tgt=p.pid; var v:=p.position-position; v.y=0; var l:=v.length()
	match state:
		10:	# scharren und zielen
			if tm>0.35: rush=(v+Vector3(p.velocity.x,0,p.velocity.z)*0.25).normalized()
			_go(rush,0.0,d,8.0)
			if tm<=0: state=11; tm=2.6; hit_done=false; World.e_anim.rpc(id,"!rush")
		11:	# stuermen
			_go(rush,14.5,d,12.0)
			for q:Player in World.players.values(): if not q.downed and not hit_done and q.position.distance_to(position+rush*0.9)<def.reach: hit_done=true; World.s_hurt.rpc_id(q.pid,def.dmg,position); World.s_msg.rpc_id(q.pid,"Der Eishirsch hat dich umgerannt!",2)
			var r:=ray(position+Vector3(0,1.0,0),position+Vector3(0,1.0,0)+rush*2.3,17)
			if r and r.normal.y<0.5:
				state=12; tm=0.5; if r.collider.has_meta("st"): World.hurt_struct(r.collider.get_meta("st"),def.smash)
				velocity=Vector3.ZERO; World.e_anim.rpc(id,"!crash"); World.e_anim.rpc(id,"!daze5"); return
			if tm<=0: state=12; tm=randf_range(1.5,3.0)
		_:	# Abstand gewinnen
			var way:=-v.normalized() if l<17.0 else (v.normalized() if l>32.0 else v.normalized().rotated(Vector3.UP,orbit*1.5)); if Vector2(position.x,position.z).length()>140.0: way=-position.normalized()
			way.y=0; _go(_avoid(way.normalized(),d),def.walk+2.0,d)
			if tm<=0 and l>7.0 and _sees(p): state=10; tm=1.3; World.e_anim.rpc(id,"!paw")
			elif tm<-6.0: orbit=-orbit; tm=1.5
## Graeber: schwimmt unter dem Schnee zu dem, der sich am schnellsten bewegt, und bricht unter ihm hervor. Wer steht, ist fuer ihn unsichtbar
func _dig(d:float)->bool:
	if not under:
		called+=0; dig_t-=d
		if dig_t<=0 and root_t<=0 and state!=3 and not World.ter.is_ice(position.x,position.z): World.e_anim.rpc(id,"!dig"); dig_t=randf_range(9,13); goal=position
		return false
	dig_t-=d; think-=d
	if think<=0:
		think=0.2; var best:=1.0; tgt=0
		for p:Player in World.players.values():
			if p.downed or Orte.deep(p.position): continue
			var fast:float=Vector2(p.velocity.x,p.velocity.z).length() if p.mine else p.net_speed; if p.position.distance_to(position)<55.0 and fast>best: best=fast; tgt=p.pid; goal=p.position+Vector3(p.velocity.x,0,p.velocity.z)*0.3
		if tgt==0 and Vector2(goal.x-position.x,goal.z-position.z).length()<1.0: var t:=_target(); var c:=(t.position if t else home)+Vector3(randf_range(-13,13),0,randf_range(-13,13)); goal=c
	var v:=goal-position; v.y=0
	if (tgt!=0 and v.length()<1.5) or dig_t<=0:
		var n:=tgt; World.e_anim.rpc(id,"!up"); dig_t=randf_range(8,10); state=2 if n else 1; tm=1.0; seen=8.0
		for p:Player in World.players.values(): if not p.downed and p.position.distance_to(position)<2.7: World.s_hurt.rpc_id(p.pid,def.dmg,position)
		return true
	var to:=position+v.normalized()*minf(v.length(),(8.5 if tgt else 3.4)*d); position=Vector3(to.x,World.ter.height(to.x,to.z)+0.05,to.z); return true
var dig_t:=9.0
## Heimkehrer: gehen langsam zum Steinkreis und tun niemandem etwas
func _go_home(d:float)->void:
	var g:=World.story.dawn.ring(); var v:=g-position; v.y=0; if v.length()<5.4: World.story.dawn.home(self); return
	var dir:=_avoid(v.normalized(),d); velocity=Vector3(dir.x*def.walk,(velocity.y-14*d) if not is_on_floor() else 0.0,dir.z*def.walk); rotation.y=lerp_angle(rotation.y,atan2(-v.x,-v.z),minf(1,d*4))
	if is_on_floor() and test_move(global_transform,dir*0.15) and not test_move(global_transform.translated(Vector3(0,0.4,0)),dir*0.3): position.y+=0.4
	move_and_slide(); if position.y<World.ter.height(position.x,position.z)-0.5: position.y=World.ter.height(position.x,position.z)+0.1
## Lauerer: bricht hervor, wenn jemand nah kommt. Wer langsam geht, kommt dichter heran
func _ambush(d:float)->void:
	think-=d; if think>0: return
	think=0.15
	for p:Player in World.players.values():
		if p.downed or p.seat>=0: continue
		var fast:float=Vector2(p.velocity.x,p.velocity.z).length() if p.mine else p.net_speed
		if p.position.distance_to(position)<(7.0 if fast>4.5 else (4.6 if fast>1.0 else 2.6)): World.e_wake.rpc(id); tgt=p.pid; seen=8.0; state=2; return
func scare(from:Vector3)->void:
	if state!=7: for e in World.enemies.values(): if e!=self and e.kind=="ren" and e.state!=7 and not e.dead and e.position.distance_to(position)<25.0: e.state=7; e.goal=from; e.tm=randf_range(4,7)
	state=7; goal=from; tm=randf_range(5,8)
## Wolf: ausserhalb der Reichweite kreisen, abwechselnd zubeissen. Liefert true, solange er kreist; dirv ist dann die Laufrichtung.
func _circle(v:Vector3,d:float)->bool:
	ability-=d; var l:=v.length()
	if ability<=0:
		if l>15.0: ability=0.5
		return false
	if l>11.0: return false
	dirv=v.normalized().rotated(Vector3.UP,orbit*1.35)+v.normalized()*clampf((l-7.5)*0.5,-1.0,1.0); dirv.y=0
	if stuck>0.6: orbit=-orbit; stuck=0.0
	return true
## Saenger: singt alle paar Sekunden, das nimmt Waerme und holt Erfrorene aus dem See
func _sings(l:float,d:float)->bool:
	ability-=d; if ability>0 or l>SCREAM_R-3.0: return false
	ability=randf_range(15,19); state=6; tm=2.2; hit_done=false; World.e_anim.rpc(id,"!inhale"); return true
## Heuler: Abstand halten und regelmaessig schreien
func _keep_off(v:Vector3,d:float)->bool:
	ability-=d; var l:=v.length()
	if l>17.0: return false
	if ability<=0 and l<SCREAM_R-4.0 and seen>4.0: ability=randf_range(9,13); state=6; tm=2.2; hit_done=false; World.e_anim.rpc(id,"!inhale"); dirv=Vector3.ZERO; return true
	if l<1.6: return false
	dirv=-v if l<10.0 else Vector3.ZERO; return true
func _avoid(w:Vector3,_d:float)->Vector3:
	var o:=position+Vector3(0,0.9,0); var best:=w; var bs:=-9.0
	for a in [0.0,0.5,-0.5,1.0,-1.0,1.6,-1.6]:
		var v:=w.rotated(Vector3.UP,a); var r:=ray(o,o+v*2.0); var free:=1.0 if not r else o.distance_to(r.position)/2.0
		if r and r.collider.has_meta("st") and state==2: free=maxf(free,0.45)
		var s:=free*2.0+v.dot(w)+v.dot(steer)*0.35+(side*signf(a)*0.5 if a!=0 else 0.0); if s>bs: bs=s; best=v
	steer=best; return best
## Lockboje: Erfrorene gehen hin, bleiben im Kreis stehen und hoeren zu. Woelfe nicht, und wer getroffen oder fast beruehrt wird, auch nicht
func _listens()->bool:
	if deaf>0 or not state in [0,1,2] or kind in ["wolf","ren","singer"]: return false
	var to:=Vector3.INF
	for x:Thrown in World.thrown.values(): if x.kind=="lure" and x.lit and x.position.distance_to(position)<Thrown.LURE_R and x.position.distance_to(position)<to.distance_to(position): to=x.position
	if to==Vector3.INF: return false
	for p:Player in World.players.values(): if not p.downed and p.position.distance_to(position)<2.5: return false
	tgt=0; seen=0.0
	if Vector2(to.x-position.x,to.z-position.z).length()<2.6+(id%3)*0.6: state=0; tm=1.0; home=position; hunt=false
	else: state=1; goal=to; tm=3.0; hunt=true
	return true
func _look_for()->void:
	if kind=="ren":
		# Schleichen lohnt sich: wer langsam geht, kommt nah heran
		for p in World.players.values():
			var l:float=p.position.distance_to(position); var fast:float=Vector2(p.velocity.x,p.velocity.z).length() if p.mine else p.net_speed
			if l<(30.0 if fast>4.5 else (19.0 if fast>1.0 else 11.0))*(1.0-0.4*World.wx.storm): scare(p.position); return
		return
	if _listens(): return
	seen-=0.25; var bd:=1e9; var b:=0
	for p in World.players.values():
		if p.downed: continue
		var v:Vector3=p.position-position; var l:=v.length(); var rng:=(30.0 if kind!="wolf" else 36.0)*(1.0-0.55*World.wx.storm)*(0.75 if World.wx.dayl<0.3 and not p.torch else 1.0); if hunt: rng*=1.5
		var front:=(-global_basis.z).dot(v.normalized())>0.1; if state==2 and p.pid==tgt: rng*=1.5
		if l<rng and (front or l<7.0 or state==2) and l<bd and _sees(p): bd=l; b=p.pid
	if b!=0:
		if state<2: World.e_anim.rpc(id,"!scream"); ability=maxf(ability,1.5); state=2; for e in World.enemies.values(): if e!=self and e.kind!="ren": e.alert(World.players[b].position,18.0 if kind!="wolf" else 40.0,position)	# Ruf fuehrt zum Spieler, nicht zum Rufer
		tgt=b; seen=7.0
	elif seen<=0 and state==2:
		state=1; hunt=true; tm=12; tgt=0
func _sees(p:Player)->bool: var r:=ray(position+Vector3(0,1.6 if kind!="wolf" else 0.9,0),p.position+Vector3(0,1.4,0)); return r.is_empty() or p.seat>=0 and r.collider is Raupe
## Ist das Ziel in der Raupe, geht der Angriff auf das Fahrzeug. Auf der Ladeflaeche trifft es manchmal den Mitfahrer
func _close(pl:Player,l:float)->bool: return World.story.raupe.gap(position)<1.2 if pl.seat>=0 else l<(1.45 if not big else 2.2)
func _strike(pl:Player)->void:
	if pl and pl.seat>=0:
		_after(); if World.story.raupe.gap(position)>1.7: return
		if pl.seat>1 and randf()<0.4: World.s_hurt.rpc_id(pl.pid,def.dmg*0.6,position)
		else: World.story.trip.hurt(3.0+def.dmg*0.22); World.p_impact.rpc(position+Vector3(0,1.2,0)-global_basis.z,Vector3.UP,"hit")
		return
	if pl and pl.position.distance_to(position)<def.reach and absf(pl.position.y-position.y)<1.7 and not ray(position+Vector3(0,1.2 if kind!="wolf" else 0.8,0),pl.position+Vector3(0,1.2,0)): World.s_hurt.rpc_id(pl.pid,(def.dmg if not runner else 13.0)*(0.67 if kind=="wolf" and World.story.legend.has("king") else 1.0),position); _after(); return
	_after()
	var o:=position+Vector3(0,1.1,0); var r:=ray(o,o-global_basis.z*1.6,16); if r and r.collider.has_meta("st"): World.hurt_struct(r.collider.get_meta("st"),def.smash)
func _after()->void: if kind=="wolf": ability=randf_range(2.2,4.5); orbit=-orbit; tm=minf(tm,0.35)
## Trefferzone: 2 Kopf, 1 Koerper
func zone(p:Vector3)->int:
	if kind=="ren": return 2 if (global_transform.affine_inverse()*p).z<-0.75 else 1
	if kind=="wolf": return 2 if (global_transform.affine_inverse()*p).z<-0.50 else 1
	return 2 if p.y-global_position.y>(1.50 if kind=="husk" else (2.70 if kind=="singer" else (2.05 if big else 1.62))) else 1
## Der Eispanzer des Kolosses haelt Koerpertreffer ab, solange er nicht brennt
func armor(z:int)->float:
	if under: return 0.0
	if boss=="stag" and daze<=0: return 0.3
	return 1.0 if not big or daze>0 or melt>0 or (z==2 and kind=="brute") else (0.35 if kind=="brute" else (0.55 if z==2 else 0.22))
func take(dmg:float,dir:Vector3,by:int)->void:
	if dead or under: return
	if boss!="":
		if boss=="king" and _pack(): dmg*=0.45
		hp-=dmg*World.story.omen.f("glas",1.25); if hp<=0: World.e_die.rpc(id); return
		if boss!="stag": tgt=by; seen=10.0; state=maxi(state,2); World.e_anim.rpc(id,"!flinch")
		return
	dmg*=World.story.omen.f("glas",1.25)
	if sleep: World.e_wake.rpc(id); if kind=="lurk": dmg*=2.0	# wer ihn zuerst entdeckt, ist im Vorteil
	if kind=="ren": hp-=dmg; World.e_anim.rpc(id,"hit"); scare(World.players[by].position if World.players.has(by) else position+dir); if hp<=0: World.e_die.rpc(id)
	if kind=="ren": return
	deaf=8.0; hp-=dmg; tgt=by; seen=10; velocity+=dir*(2.0 if not big else 0.3)
	if hp<=0: World.e_die.rpc(id); return
	if big:
		if state<2: state=2
		if dmg<50: return	# laesst sich nur von schweren Treffern aufhalten
		if state==3 or randf()<0.6: return
	state=4; tm=0.45; ability=maxf(ability,1.0); World.e_anim.rpc(id,"hit")
func ignite(sec:float)->void:
	if dead: return
	if under: World.e_anim.rpc(id,"!up"); dig_t=9.0; state=1; tm=2.0; World.e_anim.rpc(id,"!daze3")	# Feuer treibt den Graeber nach oben
	if boss!="": sec=minf(sec,3.0)
	burn=maxf(burn,sec*(0.7 if big else 1.0)); World.e_burn.rpc(id,burn)
	if not big and not sleep: state=1; hunt=false; tm=2.5; goal=position+Vector3(randf_range(-9,9),0,randf_range(-9,9))
func show_burn(sec:float)->void:
	melt=maxf(melt,sec); if fx: fx.queue_free()
	fx=Build.fire_fx(0.75); fx.position=Vector3(0,0.9 if kind!="wolf" else 0.4,0); add_child(fx); var f:=fx; get_tree().create_timer(sec).timeout.connect(func()->void: if is_instance_valid(f): f.queue_free())
	if big: for p in plates: if is_instance_valid(p) and randf()<0.4: p.visible=false
func freeze(on:bool)->void:
	sleep=on
	if kind=="lurk":
		collision_layer=4; hum.position.y=-1.62 if on else 0.0; hum.rotation.x=-0.35 if on else 0.0
		if on and cage==null:
			cage=Node3D.new(); add_child(cage); var g:=Geo.new(id+3); g.blob("snowroof",Vector3(0,-0.06,0),Vector3(1.5,0.62,1.2),id*0.7); g.blob("snowroof",Vector3(0.5,-0.05,0.3),Vector3(0.9,0.36,0.8),id*1.3); var mi:=MeshInstance3D.new(); mi.mesh=g.mesh(); cage.add_child(mi)
			for k in 3: var m:=MeshInstance3D.new(); var p:=PrismMesh.new(); p.size=Vector3(0.07,0.30+0.08*k,0.06); m.mesh=p; m.material_override=ice(); m.position=Vector3(-0.35+0.13*k,0.26,0.15-0.1*k); m.rotation=Vector3(0.3*k-0.3,k,0.25*k-0.2); cage.add_child(m)
		elif not on and cage:
			cage.queue_free(); cage=null; Sfx.at("snow1",position,4,30,0.6); Sfx.at("scream",position+Vector3(0,1.4,0),-3,45,1.15); hum.position.y=-1.5; create_tween().tween_property(hum,"position:y",0.0,0.35).set_ease(Tween.EASE_OUT)
			for k in 3: World._puff(position+Vector3(0,0.3,0),Vector3(k-1.0,2,0).normalized())
		return
	if on:
		if cage==null:
			cage=Node3D.new(); add_child(cage); var r:=RandomNumberGenerator.new(); r.seed=5
			for i in 9: var m:=MeshInstance3D.new(); var p:=PrismMesh.new(); p.size=Vector3(1.0+r.randf()*0.5,1.8+r.randf()*1.6,0.9); m.mesh=p; m.material_override=cage_mat(); var a:=TAU*i/9; m.position=Vector3(cos(a)*0.55,p.size.y/2-0.2,sin(a)*0.55); m.rotation=Vector3(r.randf_range(-.18,.18),r.randf()*3,r.randf_range(-.18,.18)); cage.add_child(m)
	elif cage: cage.queue_free(); cage=null; Sfx.at("treefall",position,3,60,0.6); World._puff(position+Vector3(0,1.4,0),Vector3.UP)
var cage:Node3D
func die(anim:=true)->void:
	dead=true; state=5; collision_layer=0; hum.play("death",1.25)
	if not anim:
		if hum is Wolf: hum.lie_now()
		else: hum.ap.seek(2.3,true)
	if glow: glow.visible=false
	if mound: mound.queue_free(); mound=null
	if cage: cage.queue_free(); cage=null
	Sfx.at("die",position,0,30); corpse=Act.make(Vector3(1.6,0.7,1.6),Vector3(0,0.3,0),func()->String: return "%s durchsuchen"%def.name if not kind in ["wolf","ren"] else def.name+" zerlegen",func()->void: World.open_box("e%d"%id),0.8); add_child(corpse)
func looted()->void: if corpse: corpse.queue_free(); corpse=null
var one:=0.0
var detour:=0.0
const PITCH:={"husk":1.0,"wolf":1.5,"howler":1.25,"brute":0.55,"singer":0.42,"lurk":1.2,"heim":1.0}
func anim(n:String)->void:
	if n=="!inhale": one=2.2; hum.play("z_idle"); Sfx.at("growl1",position+Vector3(0,1.7,0),2,50,0.6); if glow: create_tween().tween_property(glow,"light_energy",5.0,1.2); create_tween().tween_property(glow,"light_energy",0.35,0.8).set_delay(1.5)
	if n=="!inhale": return
	if n.begins_with("!daze"):
		daze=float(n.trim_prefix("!daze")); hum.play("z_idle"); one=daze; Sfx.at("growl1",position+Vector3(0,2.5,0),4,90,0.4)
		if glow: glow.light_color=Color(1.0,0.6,0.25)
		return
	if n in ["!dig","!up","!paw","!rush","!crash","!flinch"]: _legend_anim(n); return
	if n=="!howl":
		if kind=="wolf": hum.play("howl",1.0,true); one=3.0; Sfx.at("scream",position+Vector3(0,1,0),-3,110,0.55)
		else: Sfx.at("scream",position+Vector3(0,1.7,0),1,70,0.75)
		return
	if kind=="ren": hum.play(n,1.0,true); one=0.35; Sfx.at("hit",position+Vector3(0,1.0,0),-3,25); return
	if kind=="wolf":
		if n=="!scream": Sfx.at("growl2",position+Vector3(0,0.8,0),0,35,1.3); return
		hum.play(n,1.0,true); one=0.7 if n=="z_attack" else 0.35; Sfx.at("growl2" if n=="z_attack" else "hit",position+Vector3(0,0.8,0),0,25,1.4); return
	if n=="!scream": Sfx.at("scream" if runner else "growl1",position+Vector3(0,1.6,0),2,45,randf_range(0.8,1.1)*PITCH[kind]); return
	hum.play(n,(1.9 if not big else 1.4) if n=="z_attack" else 1.0,true); one=1.0 if n=="z_attack" else 0.35
	if n=="z_attack": Sfx.at("growl2",position+Vector3(0,1.6,0),0,25,PITCH[kind])
	else:
		Sfx.at("hit",position+Vector3(0,1.3,0),0,25)
func _legend_anim(n:String)->void:
	match n:
		"!flinch": if glow: glow.light_energy=2.2; create_tween().tween_property(glow,"light_energy",0.8,0.4)
		"!paw": Sfx.at("snow1",position,2,45,0.55); Sfx.at("growl1",position+Vector3(0,1.8,0),0,60,0.7); if glow: glow.light_energy=4.0; create_tween().tween_property(glow,"light_energy",0.8,1.4)
		"!rush": Sfx.at("growl2",position+Vector3(0,1.8,0),3,70,0.55)
		"!crash": Sfx.at("treefall",position,3,90,1.2); for k in 5: World._puff(position-global_basis.z*2.0+Vector3(0,1.2,0),Vector3(sin(k*1.3),1,cos(k*1.3)).normalized())
		"!dig":
			under=true; collision_layer=0; hum.visible=false; Sfx.at("snow1",position,4,45,0.45); for k in 4: World._puff(position+Vector3(0,0.3,0),Vector3(sin(k*1.6),2,cos(k*1.6)).normalized())
			if glow: glow.visible=false
			if mound==null: mound=Node3D.new(); add_child(mound); var g:=Geo.new(id); g.blob("snowroof",Vector3(0,0.0,0),Vector3(1.9,1.0,2.3)); g.blob("snowroof",Vector3(0.2,-0.02,1.3),Vector3(1.4,0.62,1.7),0.6); g.blob("snowroof",Vector3(-0.2,-0.05,2.4),Vector3(1.0,0.4,1.4),1.1); var m:=MeshInstance3D.new(); m.mesh=g.mesh(); mound.add_child(m)
		"!up":
			under=false; collision_layer=4; hum.visible=true; Sfx.at("treefall",position,1,60,1.5); Sfx.at("scream",position+Vector3(0,1.6,0),-3,60,0.7); if glow: glow.visible=true
			if mound: mound.queue_free(); mound=null
			hum.position.y=-1.8; create_tween().tween_property(hum,"position:y",0.0,0.3).set_ease(Tween.EASE_OUT); for k in 7: World._puff(position+Vector3(0,0.4,0),Vector3(sin(k*0.9),2.2,cos(k*0.9)).normalized())
var puff_t:=0.0
var _lp:=Vector3.ZERO
func _process(d:float)->void:
	if dead: return
	if not multiplayer.is_server(): position=position.lerp(net_pos,minf(1,d*9)); rotation.y=lerp_angle(rotation.y,net_yaw,minf(1,d*9))
	if sleep: hum.play("z_idle",0.02); return
	if under:
		var w:=position-_lp; _lp=position; if w.length()>0.005: mound.rotation.y=lerp_angle(mound.rotation.y,atan2(-w.x,-w.z)-rotation.y,minf(1,d*6))
		puff_t-=d; if puff_t<=0: puff_t=0.28; World._puff(position+Vector3(0,0.35,0),Vector3(randf()-0.5,1.4,randf()-0.5).normalized()); Sfx.at("snow%d"%(1+randi()%2),position,-2,38,0.5)
		return
	melt-=d; if daze>0: daze-=d; if daze<=0 and glow: glow.light_color=Color(0.45,0.8,1.0)
	one-=d; vo-=d; if vo<=0 and not kind in ["ren","heim"]: vo=randf_range(5,14); Sfx.at("growl%d"%(randi()%3),position+Vector3(0,1.6,0),-5,26 if not big else 50,randf_range(0.8,1.15)*PITCH[kind])
	var v:=(position-_lp).length()/maxf(d,0.001); _lp=position; spd=lerpf(spd,v,minf(1,d*6))
	if one<=0:
		if spd<0.25: hum.play("z_idle")
		elif spd<(3.1 if not kind in ["wolf","ren"] else 2.4): hum.play("z_walk",clampf(spd/0.95,0.7,2.4))
		else: hum.play("jog",spd/(3.3 if not kind in ["wolf","ren"] else (5.5 if kind=="wolf" else 6.8)))
var spd:=0.0
