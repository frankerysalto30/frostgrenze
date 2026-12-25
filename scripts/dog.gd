class_name Dog
extends Node3D
## Buran, der Schlittenhund. Wartet ab Tag 2 am ersten Schlitten. Wer ihm Fleisch gibt, hat einen Begleiter:
## Er warnt vor Gegnern, spuert Lauerer auf, beisst mit, waermt am Lager und holt einmal am Tag jemanden vom Boden hoch.
## Stand: Story.state.dog beim Host. st: 0 wartet am Schlitten, 1 gehoert dazu. who: wem er folgt, 0 = bleibt sitzen
const FRESH:={"dog":{"st":0,"who":0,"x":0.0,"z":0.0,"fed":0,"saved":0,"dug":0}}
const NAME:="Buran"
const FOOD:=["meat","fish","meal","food"]
var S:Story
var b:CharacterBody3D
var fig:Wolf
var act:Act
var net:=Vector3.ZERO
var send_t:=0.0
var warn_t:=0.0
var bite_t:=0.0
var known:={}		## Gegner, vor denen er schon gewarnt hat -> Sekunden
var prey:Enemy
func st()->Dictionary: return S.state.get("dog",{})
func mine()->bool: return not st().is_empty() and st().st==1
func here()->bool: return not S.state.is_empty() and not S.trip.away() and (mine() or World.day>=2)
func home()->Vector3: var p:Vector3=S.at_.sled0; return S.ter.at(p.x+1.7,p.z+1.5)
func refresh()->void:
	if S.ter==null or not S.at_.has("sled0") or st().is_empty(): return
	if not here(): if b: b.queue_free(); b=null
	if not here() or b!=null: return
	b=CharacterBody3D.new(); b.collision_layer=0; b.collision_mask=1; b.floor_max_angle=deg_to_rad(55); var cs:=CollisionShape3D.new(); var sp:=SphereShape3D.new(); sp.radius=0.28; cs.shape=sp; cs.position.y=0.30; b.add_child(cs); add_child(b)
	fig=Wolf.new(false,true); fig.scale=Vector3.ONE*0.74; b.add_child(fig)
	if mine(): b.position=S.ter.at(st().x,st().z,0.2)
	else: b.position=home()+Vector3(0,0.1,0); b.rotation.y=2.2
	net=b.position; act=Act.make(Vector3(0.8,0.9,1.1),Vector3(0,0.45,0),_label,_use); b.add_child(act)
func _food()->String:
	var p:=World.local; if p.in_hand() in FOOD: return p.in_hand()
	if st().st==0: for k in FOOD: if p.count(k)>0: return k
	return ""
func _label()->String:
	if st().st==0: return "Dem Hund etwas zu fressen geben" if _food()!="" else "Ein magerer Schlittenhund. Er hat Hunger (Fleisch, Fisch oder Konserve)"
	if _food()!="" and st().fed!=World.day: return "%s füttern"%NAME
	return "%s: Bleib hier"%NAME if st().who==World.local.pid else "%s: Komm mit"%NAME
func _use()->void:
	var p:=World.local; var f:=_food()
	if f!="" and (st().st==0 or st().fed!=World.day): Bag.take(p.bag,f,1); p.bag_changed(); World.c_story.rpc_id(1,"dogfeed",null)
	elif st().st==1: World.c_story.rpc_id(1,"dogcall",null)
# ---------- Host ----------
func ask(w:String,_v:Variant,by:int)->bool:
	var s:=st()
	match w:
		"dogfeed":
			if s.st==0: s.st=1; s.who=by; s.fed=World.day; S.push("dogjoin",null)
			else: s.fed=World.day; S.push("dogfed",null)
		"dogcall": s.who=0 if s.who==by else by; S.push("dogcall",null)
		"downed":
			var p:Player=World.players.get(by)
			if mine() and b and p and not S.trip.away() and s.saved!=World.day and p.position.distance_to(b.position)<40.0:
				s.saved=World.day; S.push("dogsave",by); _save(by)
			return false	# trip.gd zaehlt mit
		_: return false
	return true
func _save(pid:int)->void:
	await get_tree().create_timer(2.6).timeout
	if World.is_host() and World.players.has(pid): World.s_revive.rpc_id(pid)
func tick(d:float)->void:
	if b==null: if here(): refresh()
	if b==null: return
	var s:=st(); if s.st==0: return
	var p:Player=World.players.get(s.who); var v:=Vector3.ZERO; bite_t-=d; warn_t-=d
	var o:=p.position if p and not Orte.deep(p.position) else b.position
	# Beute: was nah am Rudelfuehrer ist, ausser den Riesen
	if prey==null or not is_instance_valid(prey) or prey.dead or prey.sleep or prey.position.distance_to(o)>14.0:
		prey=null; var bd:=9.0
		for e:Enemy in World.enemies.values(): if not e.dead and not e.sleep and not e.big and not e.kind in ["ren","heim"] and e.position.distance_to(b.position)<bd: bd=e.position.distance_to(b.position); prey=e
	if prey:
		v=prey.position-b.position; v.y=0; var l:=v.length(); v=v.normalized()*6.4 if l>1.5 else Vector3.ZERO
		if l<2.0 and bite_t<=0: bite_t=1.3; prey.take(26.0 if s.fed==World.day else 15.0,(prey.position-b.position).normalized(),int(s.who) if p else 1); World.s_dog.rpc(b.position,1)
	elif p and not Orte.deep(p.position):
		v=p.position-b.position; v.y=0; var l:=v.length()
		if l>55.0: b.position=p.position-Vector3(0,0,8).rotated(Vector3.UP,p.yaw)*-1.0; b.position.y=S.ter.height(b.position.x,b.position.z)+0.3; v=Vector3.ZERO
		else: v=Vector3.ZERO if l<2.6 else v.normalized()*(6.6 if l>7.0 else 3.0)
	if v!=Vector3.ZERO: v=_avoid(v)
	b.velocity=Vector3(v.x,(b.velocity.y-13.0*d) if not b.is_on_floor() else 0.0,v.z)
	if v!=Vector3.ZERO and b.is_on_floor() and b.test_move(b.global_transform,v*0.05) and not b.test_move(b.global_transform.translated(Vector3(0,0.45,0)),v*0.08): b.position.y+=0.45
	b.move_and_slide(); if b.position.y<S.ter.height(b.position.x,b.position.z)-0.8: b.position.y=S.ter.height(b.position.x,b.position.z)+0.1
	s.x=b.position.x; s.z=b.position.z; send_t-=d; if send_t<=0: send_t=0.1; World.s_dog.rpc(b.position,0)
	for k in known.keys(): known[k]-=d; if known[k]<=0: known.erase(k)
	if warn_t<=0: warn_t=1.0; _warn()
	if s.dug!=World.day and World.wx.hour>8.5 and World.wx.hour<12.0 and p and World.day>1: _dig()
func _warn()->void:
	for e:Enemy in World.enemies.values():
		if e.dead or e.kind in ["ren","heim"] or known.has(e.id) or Orte.deep(e.position): continue
		var l:=e.position.distance_to(b.position); if l>(15.0 if e.sleep else 36.0) or (e.sleep and e.kind!="lurk"): continue
		for x:Enemy in World.enemies.values(): if x.position.distance_to(e.position)<14.0: known[x.id]=45.0
		warn_t=9.0; var q:=e.position-b.position; S.push("dogwarn",[e.position,int(round(atan2(q.z,q.x)/(TAU/8)))]); return
## Morgens buddelt er etwas aus
func _dig()->void:
	st().dug=World.day; var k:Array=[["cloth",3],["scrap",5],["ammo",5],["meat",2],["steel",1],["bandage",1]][randi()%6]; World.s_give.rpc_id(int(st().who),{k[0]:k[1]}); S.push("dogdug","%d %s"%[k[1],Bag.title(k[0])])
func _avoid(v:Vector3)->Vector3:
	var o:=b.position+Vector3(0,0.4,0); var sp:=get_world_3d().direct_space_state
	for a in [0.0,0.6,-0.6,1.2,-1.2,1.9,-1.9]: var w:=v.rotated(Vector3.UP,a); if sp.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+w.normalized()*1.5,1,[b.get_rid()])).is_empty(): return w
	return v
# ---------- Alle ----------
func event(ev:String,v:Variant)->void:
	if b==null and ev.begins_with("dog"): refresh()
	if b==null: return
	var hud:=World.hud
	match ev:
		"dogjoin": Sfx.at("bark",b.position,-6,40); hud.msg("Auf dem Halsband steht „%s“. Er kommt mit."%NAME,6)
		"dogfed": Sfx.at("bark",b.position,-9,30,1.1); hud.toast("%s ist satt und beißt heute doppelt so fest."%NAME)
		"dogcall": Sfx.at("bark",b.position,-10,30,1.1)
		"dogwarn": Sfx.at("bark",b.position,-3,60); hud.toast("%s bellt nach %s."%[NAME,Post.WHERE[posmod(int(v[1]),8)]]); hud.marks["dog"]={"pos":v[0]+Vector3(0,1.4,0),"color":Color(1.0,0.45,0.30),"text":NAME+" wittert etwas","left":7.0}
		"dogdug": hud.toast("%s hat etwas ausgegraben: %s"%[NAME,v]); Sfx.at("bark",b.position,-10,30,1.1)
		"dogsave": Sfx.at("whine",b.position,-4,40); hud.msg("%s zerrt an deinem Ärmel. Steh auf!"%NAME if World.local.pid==v else "%s holt %s hoch."%[NAME,World.names.get(v,"jemanden")],4)
func got(p:Vector3,k:int)->void:
	net=p; if k==1 and fig: fig.play("z_attack",1.0,true); Sfx.at("growl2",p,-8,25,1.3)
func heat(p:Vector3)->float: return 10.0 if b and mine() and b.position.distance_to(p)<1.9 else 0.0
func _process(d:float)->void:
	if b==null: return
	if not multiplayer.is_server(): b.position=b.position.lerp(net,minf(1,d*9))
	var last:Vector3=b.get_meta("l",b.position); var v:=b.position-last; v.y=0; b.set_meta("l",b.position); var sp:float=lerpf(b.get_meta("s",0.0),v.length()/maxf(d,0.001),minf(1,d*7)); b.set_meta("s",sp)
	if v.length()>0.002: b.rotation.y=lerp_angle(b.rotation.y,atan2(-v.x,-v.z),minf(1,d*8))
	if fig.cur=="z_attack" and fig.t<0.6: return
	if sp<0.25: b.set_meta("i",b.get_meta("i",0.0)+d); fig.play("sit" if b.get_meta("i")>2.5 or st().st==0 else "z_idle")
	else:
		b.set_meta("i",0.0)
		if sp<3.4: fig.play("z_walk",clampf(sp/1.3,0.7,2.4))
		else: fig.play("jog",sp/5.0)
