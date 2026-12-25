class_name Sled
extends RefCounted
## Rodeln: der Rodel (Gegenstand "rodel") liegt vorn unter dem Spieler, das Gefaelle treibt ihn an. Gerechnet beim eigenen Spieler, Player ruft step().
const PUSH:=3.4			## so schnell schiebt man sich selbst an
const DOG:=7.6			## mit Buran davor
const VMAX:=19.0
var p:Player
var on:=false
var v:=0.0
var air:=0.0
var node:Node3D
var snd:AudioStreamPlayer
var hit:={}
var fast:=false
func _init(o:Player)->void: p=o
static func model()->Node3D:
	var g:=Geo.new(6)
	for s in [-0.24,0.24]:
		g.box("beam",Vector3(s,0.05,0.05),Vector3(0.035,0.05,1.15),Vector3.ZERO,false); g.box("darksteel",Vector3(s,0.02,0.05),Vector3(0.03,0.012,1.15),Vector3.ZERO,false)
		g.box("beam",Vector3(s,0.13,-0.60),Vector3(0.035,0.05,0.26),Vector3(0.75,0,0),false); g.box("beam",Vector3(s,0.24,-0.72),Vector3(0.035,0.05,0.14),Vector3(1.25,0,0),false)
		for z in [-0.32,0.12,0.50]: g.box("beam",Vector3(s,0.14,z),Vector3(0.03,0.16,0.04),Vector3.ZERO,false)
	for x in [-0.20,-0.10,0.0,0.10,0.20]: g.box("planks",Vector3(x,0.235,0.08),Vector3(0.085,0.022,1.0),Vector3.ZERO,false)
	for z in [-0.32,0.50]: g.box("beam",Vector3(0,0.21,z),Vector3(0.52,0.03,0.05),Vector3.ZERO,false)
	g.cyl("cloth",Vector3(0,0.28,-0.72),0.012,0.012,0.52,Vector3(0,0,PI/2),false,7)
	var m:=MeshInstance3D.new(); m.mesh=g.mesh(); return m
func start()->void:
	if on or not p.is_on_floor() or p.downed or p.seat>=0: return
	if p.roofed or Orte.deep(p.position): World.hud.msg("Der Rodel braucht Schnee und freien Himmel.",3); return
	on=true; v=maxf(1.5,Vector2(p.velocity.x,p.velocity.z).length()); air=0.0; hit={}; fast=false; p.floor_snap_length=0.5; node=model(); p.add_child(node); World.hud.msg("Bergab geht es von selbst. A und D lenken, S bremst, Leertaste steigt ab.",4)
	snd=AudioStreamPlayer.new(); snd.stream=Sfx.loop("slide"); snd.bus="Effekte"; snd.volume_db=-40; p.add_child(snd); snd.play()
func stop()->void:
	if not on: return
	on=false; p.floor_snap_length=0.35; node.queue_free(); snd.queue_free(); node=null; snd=null
func pulled()->bool: var D:=World.story.dog; return D.mine() and D.st().who==p.pid and D.b!=null and D.b.position.distance_to(p.position)<16.0
func step(d:float)->void:
	if p.downed or p.seat>=0 or p.count("rodel")<1 or Orte.deep(p.position): stop(); return
	var free:=not p.lock; if free and Input.is_action_just_pressed("jump"): stop(); p.velocity.y=2.5; return
	var turn:=Input.get_axis("right","left") if free else 0.0; var fw:=Input.get_axis("back","fwd") if free else 0.0; p.yaw+=turn*d*lerpf(2.1,1.1,clampf(v/VMAX,0,1))*clampf(v/2.0,0.25,1.0)
	var dir:=Vector3(-sin(p.yaw),0,-cos(p.yaw)); var ground:=p.is_on_floor()
	if ground:
		var n:=p.get_floor_normal(); v+=9.8*(n.x*dir.x+n.z*dir.z)*n.y*d; var drag:=0.55+0.011*v*v+absf(turn)*0.8; if World.ter.is_ice(p.position.x,p.position.z): drag*=0.35
		v-=signf(v)*minf(absf(v),drag*d); var top:=DOG if pulled() else PUSH
		if fw>0.1 and v<top: v=minf(top,v+(5.0+(3.0 if top==DOG else 0.0))*d)
		if fw<-0.1: v=maxf(0.0 if v>=0 else v,v-8.0*d)
		v=clampf(v,-2.0,VMAX); p.floor_snap_length=0.5 if v<9.0 else 0.12
		if air>0.55: Sfx.ui("snow1",-6,0.6); p.recoil=0.05
		air=0.0; p.velocity.y=minf(p.velocity.y,0.0)-1.0
	else: air+=d; p.velocity.y-=13.5*d
	p.velocity.x=dir.x*v; p.velocity.z=dir.z*v; var old:=p.position; var was:=v; if v<4.0: p._step_up(d)
	p.move_and_slide()
	for i in p.get_slide_collision_count():
		var c:=p.get_slide_collision(i); var n:=c.get_normal(); if n.y>0.6: continue
		var hard:=-was*(n.x*dir.x+n.z*dir.z)
		if hard>6.0:
			Sfx.at("chop1",p.position,0,35,0.7); World.p_impact.rpc(c.get_position(),n,"hit"); p.recoil=0.12; var a:=(hard-5.0)*4.0; stop(); p.velocity=Vector3(n.x*3.0,2.5,n.z*3.0); p.hurt(a,Vector3.ZERO); World.hud.msg("Autsch. Bremsen mit S.",2); return
		if hard>1.0: v*=0.4
	if ground and Vector2(p.position.x-old.x,p.position.z-old.z).length()<absf(was)*d*0.3: v*=0.8
	if p.position.y<World.ter.height(p.position.x,p.position.z)-1.5: p.position.y=World.ter.height(p.position.x,p.position.z)+0.2
	_bowl(dir)
	if v>13.9 and not fast: fast=true; World.c_story.rpc_id(1,"rodel","fast")
	node.rotation.x=lerpf(node.rotation.x,-asin(clampf(-(p.get_floor_normal().x*dir.x+p.get_floor_normal().z*dir.z),-0.7,0.7)) if ground else 0.15,minf(1,d*8)); node.rotation.z=lerpf(node.rotation.z,turn*0.12*clampf(v/8.0,0,1),minf(1,d*6)); node.position=Vector3(0,0.02,-0.35)
	snd.volume_db=lerpf(-34.0,-13.0,clampf(absf(v)/11.0,0,1)) if ground else -40.0; snd.pitch_scale=lerpf(0.75,1.2,clampf(v/VMAX,0,1))
## Wer im Weg steht, wird umgefahren
func _bowl(dir:Vector3)->void:
	if v<5.0: return
	for e:Enemy in World.enemies.values():
		if e.dead or e.under or hit.has(e.id) or e.kind=="heim" or absf(e.position.y-p.position.y)>1.6: continue
		var w:=e.position-p.position; w.y=0; if w.length()>1.55 or w.dot(dir)<0: continue
		hit[e.id]=true; World.c_hit.rpc_id(1,e.id,v*8.0*e.armor(1),dir*3.0); Sfx.at("hit",e.position,0,30,0.8); World.hud.hitmark(false); p.recoil=0.05; v*=0.45 if e.big else 0.75; World.c_story.rpc_id(1,"rodel","hit")
