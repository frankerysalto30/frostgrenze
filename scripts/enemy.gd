class_name Enemy
extends CharacterBody3D
## "Erfrorener". KI laeuft nur beim Host, alle anderen sehen das geglaettete Abbild.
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
var hum:Human
var vo:=0.0
var hunt:=false
var hit_done:=false
var corpse:Act
var think:=0.0
var steer:=Vector3.ZERO
var home:=Vector3.ZERO
static func make(i:int,p:Vector3)->Enemy: var e:=Enemy.new(); e.id=i; e.position=p; e.net_pos=p; e.home=p; e.goal=p; e.runner=i%3==0; e.vo=randf_range(1,8); return e
func _ready()->void:
	collision_layer=4; collision_mask=1; floor_max_angle=deg_to_rad(55); floor_snap_length=0.4; var cs:=CollisionShape3D.new(); var c:=CapsuleShape3D.new(); c.radius=0.30; c.height=1.8; cs.shape=c; cs.position.y=0.9; add_child(cs)
	hum=Human.new(); hum.husk_look(id); add_child(hum); hum.play("z_idle"); hum.ap.seek(randf()*1.2); hum.scale=Vector3.ONE*(0.96+0.02*(id%5))
func ray(o:Vector3,t:Vector3,mask:=1)->Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o,t,mask,[get_rid()]))
func alert(p:Vector3,r:float)->void: if not dead and state<2 and position.distance_to(p)<r: goal=p; state=1; tm=14; hunt=true
func _physics_process(d:float)->void:
	if not multiplayer.is_server() or dead: return
	tm-=d; think-=d; var pl:Player=World.players.get(tgt)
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
				goal=pl.position; want=goal-position; var dy:=absf(want.y); want.y=0; sp=4.3 if runner else 2.7
				if want.length()<1.45 and dy<1.6: state=3; tm=1.15; hit_done=false; World.e_anim.rpc(id,"z_attack")
				elif stuck>0.7:
					var o:=position+Vector3(0,1.1,0); var r:=ray(o,o+want.normalized()*1.3,16)
					if r and r.collider.has_meta("st"): state=3; tm=1.15; hit_done=false; stuck=0; World.e_anim.rpc(id,"z_attack")
		3:
			if pl: want=pl.position-position; want.y=0
			if tm<0.65 and not hit_done: hit_done=true; _strike(pl)
			if tm<=0: state=2 if pl else 0; tm=1
		4: if tm<=0: state=2 if tgt else 1; tm=10
	if want.length()>0.1:
		var y:=atan2(-want.x,-want.z); rotation.y=lerp_angle(rotation.y,y,minf(1,d*5))
	var dir:=Vector3.ZERO
	if sp>0: dir=_avoid(want.normalized(),d)
	velocity.x=lerpf(velocity.x,dir.x*sp,minf(1,d*6)); velocity.z=lerpf(velocity.z,dir.z*sp,minf(1,d*6)); velocity.y=0.0 if is_on_floor() else velocity.y-14*d
	if test_move(global_transform,dir*0.15) and is_on_floor() and sp>0 and not test_move(global_transform.translated(Vector3(0,0.4,0)),dir*0.3): position.y+=0.4
	move_and_slide(); var mv:=position.distance_to(last_p)/maxf(d,0.001); last_p=position
	if sp>0 and mv<sp*0.3: stuck+=d
	else:
		stuck=maxf(0,stuck-d*2)
	if stuck>1.2: side=-signf(side) if side!=0 else (1.0 if randf()<0.5 else -1.0); stuck=0.4; think=0
	if position.y<World.ter.height(position.x,position.z)-1.0: position.y=World.ter.height(position.x,position.z)+0.1
func _avoid(w:Vector3,_d:float)->Vector3:
	var o:=position+Vector3(0,0.9,0); var best:=w; var bs:=-9.0
	for a in [0.0,0.5,-0.5,1.0,-1.0,1.6,-1.6]:
		var v:=w.rotated(Vector3.UP,a); var r:=ray(o,o+v*2.0); var free:=1.0 if not r else o.distance_to(r.position)/2.0
		if r and r.collider.has_meta("st") and state==2: free=maxf(free,0.45)
		var s:=free*2.0+v.dot(w)+v.dot(steer)*0.35+(side*signf(a)*0.5 if a!=0 else 0.0); if s>bs: bs=s; best=v
	steer=best; return best
func _look_for()->void:
	seen-=0.25; var bd:=1e9; var b:=0
	for p in World.players.values():
		if p.downed: continue
		var v:Vector3=p.position-position; var l:=v.length(); var rng:=30.0*(1.0-0.55*World.wx.storm)*(0.75 if World.wx.dayl<0.3 and not p.torch else 1.0); if hunt: rng*=1.5
		var front:=(-global_basis.z).dot(v.normalized())>0.1; if state==2 and p.pid==tgt: rng*=1.5
		if l<rng and (front or l<7.0 or state==2) and l<bd and not ray(position+Vector3(0,1.6,0),p.position+Vector3(0,1.4,0)): bd=l; b=p.pid
	if b!=0:
		if state<2: World.e_anim.rpc(id,"!scream"); state=2; for e in World.enemies.values(): if e!=self: e.alert(position,18)
		tgt=b; seen=7.0
	elif seen<=0 and state==2:
		state=1; hunt=true; tm=12; tgt=0
func _strike(pl:Player)->void:
	if pl and pl.position.distance_to(position)<2.0 and absf(pl.position.y-position.y)<1.7 and not ray(position+Vector3(0,1.2,0),pl.position+Vector3(0,1.2,0)): World.s_hurt.rpc_id(pl.pid,17.0 if not runner else 13.0,position); return
	var o:=position+Vector3(0,1.1,0); var r:=ray(o,o-global_basis.z*1.6,16); if r and r.collider.has_meta("st"): World.hurt_struct(r.collider.get_meta("st"),24)
func take(dmg:float,dir:Vector3,by:int)->void:
	if dead: return
	hp-=dmg; tgt=by; seen=10; velocity+=dir*2.0
	if hp<=0: World.e_die.rpc(id); return
	state=4; tm=0.45; World.e_anim.rpc(id,"hit")
func die(anim:=true)->void:
	dead=true; state=5; collision_layer=0; hum.play("death",1.25); if not anim: hum.ap.seek(2.3,true)
	Sfx.at("die",position,0,30); corpse=Act.make(Vector3(1.6,0.7,1.6),Vector3(0,0.3,0),func()->String: return "Durchsuchen",func()->void: World.c_corpse.rpc_id(1,id),0.8); add_child(corpse)
func looted()->void: if corpse: corpse.queue_free(); corpse=null
var one:=0.0
func anim(n:String)->void:
	if n=="!scream": Sfx.at("scream" if runner else "growl1",position+Vector3(0,1.6,0),2,45,randf_range(0.8,1.1)); return
	hum.play(n,1.9 if n=="z_attack" else 1.0,true); one=1.0 if n=="z_attack" else 0.35
	if n=="z_attack": Sfx.at("growl2",position+Vector3(0,1.6,0),0,25)
	else:
		Sfx.at("hit",position+Vector3(0,1.3,0),0,25)
var _lp:=Vector3.ZERO
func _process(d:float)->void:
	if dead: return
	if not multiplayer.is_server(): position=position.lerp(net_pos,minf(1,d*9)); rotation.y=lerp_angle(rotation.y,net_yaw,minf(1,d*9))
	one-=d; vo-=d; if vo<=0: vo=randf_range(5,14); Sfx.at("growl%d"%(randi()%3),position+Vector3(0,1.6,0),-5,26,randf_range(0.8,1.15))
	var v:=(position-_lp).length()/maxf(d,0.001); _lp=position; spd=lerpf(spd,v,minf(1,d*6))
	if one<=0:
		if spd<0.25: hum.play("z_idle")
		elif spd<3.1: hum.play("z_walk",clampf(spd/0.95,0.7,2.4))
		else: hum.play("jog",spd/3.3)
var spd:=0.0
