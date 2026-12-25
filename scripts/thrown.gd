class_name Thrown
extends Node3D
## Brandflasche oder Leuchtfackel. Die Flugbahn rechnet jeder selbst, wo es aufschlaegt, entscheidet der Host.
const KINDS:=["molotov","flare","lure","snow"]
const LURE:=50.0
const LURE_R:=60.0		## so weit hoeren die Erfrorenen den Ton
const BURN:=11.0
const FLARE:=75.0
var id:=0
var by:=0		## wer geworfen hat
var kind:="molotov"
var vel:=Vector3.ZERO
var lit:=false
var left:=0.0
var body:Node3D
var fires:=[]
var hit_t:=0.0
var stopped:=false
static func model(k:String)->Node3D:
	var g:=Geo.new(4)
	if k=="snow": g.blob("snowroof",Vector3.ZERO,Vector3(0.11,0.11,0.11))
	elif k=="molotov": g.cyl("bottle",Vector3(0,0,0),0.036,0.038,0.16); g.cyl("bottle",Vector3(0,0.105,0),0.013,0.034,0.05); g.cyl("bottle",Vector3(0,0.15,0),0.013,0.013,0.05); g.cyl("cloth",Vector3(0.005,0.195,0),0.012,0.016,0.06,Vector3(0,0,0.3))
	elif k=="lure": g.cyl("rust_in",Vector3.ZERO,0.055,0.055,0.15,Vector3.ZERO,false,18); g.cyl("darksteel",Vector3(0,0.08,0),0.058,0.058,0.02,Vector3.ZERO,false,18); g.cyl("black",Vector3(0,0.094,0),0.042,0.03,0.012,Vector3.ZERO,false,18); g.cyl("darksteel",Vector3(0.045,0.17,0),0.003,0.004,0.18); g.box("lamp_warm",Vector3(0,0.03,0.055),Vector3(0.018,0.018,0.01),Vector3.ZERO,false)
	else: g.cyl("redpaint",Vector3.ZERO,0.016,0.016,0.22); g.cyl("darksteel",Vector3(0,-0.115,0),0.018,0.018,0.03); g.cyl("paper",Vector3(0,0.0,0),0.0168,0.0168,0.07)
	var m:=MeshInstance3D.new(); m.mesh=g.mesh(); m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
func _ready()->void:
	body=model(kind); add_child(body); if kind=="snow": return
	var l:=OmniLight3D.new(); l.name="L"; l.light_color=Color(1.0,0.55,0.25) if kind=="molotov" else Color(1.0,0.16,0.10); l.omni_range=5.0 if kind=="molotov" else 13.0; l.light_energy=0.8 if kind=="molotov" else 2.2; add_child(l)
	if kind=="lure": var q:=get_node("L") as OmniLight3D; q.light_color=Color(1.0,0.72,0.35); q.omni_range=5.0; q.light_energy=0.5
	if kind=="flare": var f:=Build.fire_fx(0.32); f.get_node("L").queue_free(); f.get_node("Smoke").position.y=0.2; add_child(f)
func _process(d:float)->void:
	if lit:
		left-=d
		if left<=0: World.thrown.erase(id); queue_free(); return
		if kind=="flare": (get_node("L") as OmniLight3D).light_energy=(2.0+0.5*sin(Time.get_ticks_msec()*0.031)+0.3*sin(Time.get_ticks_msec()*0.071))*minf(1.0,left/6.0)
		elif kind=="lure": (get_node("L") as OmniLight3D).light_energy=0.25+0.9*pow(0.5+0.5*sin(left*3.0),4.0)
		elif left<2.5: for f in fires: f.scale=Vector3.ONE*maxf(0.05,left/2.5)
		if World.is_host() and kind=="molotov":
			hit_t-=d
			if hit_t<=0:
				hit_t=0.4
				for e in World.enemies.values():
					if e.dead or e.position.distance_to(position)>2.6: continue
					if e.sleep: World.e_wake.rpc(e.id)
					e.ignite(5.0)
		return
	if stopped: return
	vel.y-=11.0*d; var to:=position+vel*d; body.rotation.x+=d*9.0
	var q:=PhysicsRayQueryParameters3D.create(position,to,1|4 if kind!="snow" else 1|2|4); if kind=="snow" and World.players.has(by): q.exclude=[World.players[by].get_rid()]
	var r:=get_world_3d().direct_space_state.intersect_ray(q)
	if r: position=r.position+r.normal*0.05; stopped=true
	elif position.y<World.ter.height(position.x,position.z)-1.0: position.y=World.ter.height(position.x,position.z); stopped=true
	else: position=to
	if stopped and World.is_host(): World.s_burst.rpc(id,position)
## Schneeball: Laerm am Aufschlag lockt an, wer im Gesicht getroffen wird, lacht
func _splat(p:Vector3)->void:
	for k in 3: World._puff(p,Vector3(sin(k*2.1),1.0,cos(k*2.1)).normalized())
	Sfx.at("snow1",p,-4,28,1.2)
	if World.is_host():
		for e:Enemy in World.enemies.values():
			if e.under and e.position.distance_to(p)<45.0: e.goal=p; e.think=1.2; e.tgt=0
			elif not e.dead and e.position.distance_to(p)<16.0: e.alert(p,16.0)
		for q:Player in World.players.values(): if q.pid!=by and (q.position+Vector3(0,1.1,0)).distance_to(p)<1.1: World.s_snowed.rpc(q.pid,by)
	World.thrown.erase(id); queue_free()
func burst(p:Vector3)->void:
	if kind=="snow": _splat(p); return
	stopped=true; lit=true; position=p
	if kind=="lure":
		left=LURE; body.rotation=Vector3(0.12,0,0.08); body.position.y=0.05; var a:=AudioStreamPlayer3D.new(); a.stream=Sfx.loop("lure"); a.unit_size=6; a.max_db=-6; a.volume_db=-6; a.max_distance=70; a.bus="Effekte"; add_child(a); a.play(); return
	if kind=="flare": left=FLARE; body.rotation=Vector3(0.5,0,0.3); return
	left=BURN; body.visible=false; Sfx.at("breaker",p,0,30,1.4); var l:=get_node("L") as OmniLight3D; l.omni_range=12.0; l.light_energy=3.0; l.position.y=0.8
	for i in 6:
		var f:=Build.fire_fx(randf_range(0.8,1.15)); f.get_node("L").queue_free(); if i>1: f.get_node("Smoke").queue_free()
		if i>0: f.get_child(f.get_child_count()-1).queue_free()
		var a:=TAU*i/5.0; var o:=Vector3(cos(a),0,sin(a))*(1.25 if i>0 else 0.0); add_child(f); f.position=o; f.global_position.y=maxf(p.y-0.6,World.ter.height(p.x+o.x,p.z+o.z)) if absf(World.ter.height(p.x,p.z)-p.y)<0.6 else p.y; fires.append(f)
func heat(p:Vector3)->float:
	if not lit or kind=="lure": return 0.0
	return (40.0 if kind=="molotov" else 14.0)*clampf(1.2-position.distance_to(p)/(5.0 if kind=="molotov" else 3.0),0.0,1.0)
