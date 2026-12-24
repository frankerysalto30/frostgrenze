class_name Structure
extends StaticBody3D
## Ein gebautes Teil. Zustand kommt immer vom Host.
var id:=0
var type:=""
var hp:=100.0
var fuel:=0.0
var open:=false
var items:=[]
var label:=""	## Name einer Truhe, bei Beuteln nach dem Tod der Besitzer
var tag:Label3D
var fire:Node3D
var leaf:Node3D
var jaws:=[]
var sides:=[]	## Giebeldreiecke einer Dachschraege: links, rechts
var t:=0.0
var by:=0			## wer es in dieser Runde gebaut hat
var born:=Time.get_ticks_msec()
## Frisch und unbeschaedigt gebaut: volle Rueckgabe beim Abreissen
func fresh()->bool: return by!=0 and Time.get_ticks_msec()-born<(180000 if not World.WOOD_BURN.has(type) else 20000) and hp>=Build.DEFS[type].hp-0.5
static func make(i:int,ty:String,xf:Transform3D)->Structure:
	var s:=Structure.new(); s.id=i; s.type=ty; s.transform=xf; s.hp=Build.DEFS[ty]["hp"]; s.collision_layer=1|16; s.collision_mask=0
	var g:=Build.get_geo(ty); var mi:=MeshInstance3D.new(); mi.mesh=g[0]; s.add_child(mi)
	for q in g[1]: var cs:=CollisionShape3D.new(); var bs:=BoxShape3D.new(); bs.size=q[0]; cs.shape=bs; cs.transform=q[1]; s.add_child(cs)
	s.set_meta("st",i); return s
func act(size:Vector3,pos:Vector3,l:Callable,u:Callable,h:=0.0)->Act: var a:=Act.make(size,pos,l,u,h); add_child(a); return a
func _ready()->void:
	match type:
		"door","gate":
			var gt:=type=="gate"; leaf=Node3D.new(); leaf.position=Vector3(-0.51 if not gt else -1.23,0,0); add_child(leaf); var g:=Build.get_geo("doorleaf" if not gt else "gateleaf"); var b:=AnimatableBody3D.new(); b.sync_to_physics=false; b.collision_layer=1|16; b.collision_mask=0; b.set_meta("st",id); var mi:=MeshInstance3D.new(); mi.mesh=g[0]; b.add_child(mi)
			for q in g[1]: var cs:=CollisionShape3D.new(); var bs:=BoxShape3D.new(); bs.size=q[0]; cs.shape=bs; cs.transform=q[1]; b.add_child(cs)
			leaf.add_child(b); var a:=Act.make(Vector3(1.0,2.0,0.2) if not gt else Vector3(2.4,2.4,0.35),Vector3(0.51,1.0,0) if not gt else Vector3(1.23,1.3,0),func()->String: return ("Tor" if gt else "Tür")+(" schließen" if open else " öffnen"),func()->void: World.c_door.rpc_id(1,id)); leaf.add_child(a); set_open(open,false)
		"slope":
			for x in [-1.47,1.47]: var b:=StaticBody3D.new(); b.collision_layer=0; var mi:=MeshInstance3D.new(); mi.mesh=Build.get_mesh("slopeside"); b.add_child(mi); b.position.x=x; add_child(b); sides.append(b)
		"torch": act(Vector3(0.5,1.9,0.5),Vector3(0,0.95,0),func()->String: return "Holz nachlegen (brennt, noch %d min)"%ceili(fuel/60.0) if fuel>0 else "Fackel anzünden (1 Holz)",func()->void: World.local.add_fuel(self)).rep=true; set_fuel(fuel)
		"table": var l:=OmniLight3D.new(); l.light_color=Color(1,0.66,0.34); l.light_energy=0.6; l.omni_range=4.5; l.position=Vector3(0.05,1.02,-0.12); l.distance_fade_enabled=true; l.distance_fade_begin=40; add_child(l)
		"campfire","stove":
			act(Vector3(0.9,0.6,0.9) if type=="campfire" else Vector3(0.72,0.95,0.62),Vector3(0,0.3 if type=="campfire" else 0.5,0),func()->String: return {"meat":"Fleisch braten","fish":"Fisch braten","thermos0":"Tee kochen"}[World.local.in_hand()] if fuel>0 and World.local.in_hand() in ["meat","fish","thermos0"] else "Holz nachlegen (%s, noch %d min)"%["brennt",ceili(fuel/60.0)] if fuel>0 else "Feuer entfachen (1 Holz)",func()->void: World.local.add_fuel(self),0.0 if fuel>0 else 0.4).rep=true; set_fuel(fuel)
		"chest": act(Vector3(1.1,0.7,0.62),Vector3(0,0.32,0),func()->String: return "Truhe öffnen" if label=="" else "„%s“ öffnen"%label,func()->void: World.open_box("s%d"%id)); set_label(label)
		"sack": collision_layer=0; act(Vector3(0.7,0.6,0.7),Vector3(0,0.25,0),func()->String: return "Beutel öffnen" if label=="" else "Vorräte von %s"%label,func()->void: World.open_box("s%d"%id))
		"baro": act(Vector3(0.6,1.7,0.6),Vector3(0,0.85,0),func()->String: return "Wetter ablesen",func()->void: World.c_forecast.rpc_id(1))
		"sign": act(Vector3(1.0,1.6,0.4),Vector3(0,0.9,0),func()->String: return "Schild beschriften",func()->void: World.hud.write_sign(self)); set_label(label)
		"bench": act(Vector3(1.75,1.0,0.75),Vector3(0,0.5,0),func()->String: return "Werkbank benutzen",func()->void: World.hud.open_inv(true))
		"bed": act(Vector3(1.0,0.6,2.0),Vector3(0,0.35,0),func()->String: return "Hinlegen" if World.wx.dayl<0.3 else "Als Schlafplatz wählen",func()->void: World.local.lie_down(self))
		"trap":
			collision_layer=16
			for k in 2: var j:=Node3D.new(); j.position=Vector3(0,0.05,0); add_child(j); var mi:=MeshInstance3D.new(); mi.mesh=Build.get_mesh("trapjaw"); mi.rotation.y=PI*k; j.add_child(mi); jaws.append(j)
			act(Vector3(0.95,0.5,0.95),Vector3(0,0.2,0),func()->String: return "Fangeisen spannen" if open else "",func()->void: if open: World.c_door.rpc_id(1,id),0.8); set_open(open,false)
		"lantern":
			var l:=OmniLight3D.new(); l.light_color=Color(1,0.68,0.36); l.light_energy=1.3; l.omni_range=8; l.position=Vector3(0.24,1.23,0); l.shadow_enabled=true; l.distance_fade_enabled=true; l.distance_fade_begin=60; l.distance_fade_shadow=18; add_child(l)
func set_label(t:String)->void:
	label=t; if not type in ["chest","sign"]: return
	if tag==null: tag=Label3D.new(); tag.font=Ui.head; tag.pixel_size=0.0011; tag.font_size=88; tag.outline_size=14; tag.outline_modulate=Color(0.05,0.04,0.03,0.7); tag.modulate=Color(0.93,0.90,0.82); tag.position=Vector3(0,0.30,0.312); tag.width=860; tag.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; tag.shaded=true; tag.visibility_range_end=14.0 if type=="chest" else 40.0; add_child(tag)
	if type=="sign": tag.position=Vector3(0,1.42,0.085); tag.pixel_size=0.0018; tag.width=520; tag.modulate=Color(1.0,0.97,0.9); tag.outline_size=22
	tag.text=t
func set_open(o:bool,snd:=true)->void:
	open=o
	for k in jaws.size(): var tj:=create_tween(); tj.tween_property(jaws[k],"rotation:z",(1.25 if o else 0.0)*(1 if k==0 else -1),0.07 if o and snd else 0.35)
	if jaws.size() and snd: Sfx.at("bolt" if not o else "hit",global_position,2,30,0.6)
	if leaf:
		var tw:=create_tween(); tw.tween_property(leaf,"rotation:y",(1.75 if type=="door" else 1.5) if o else 0.0,0.45 if snd else 0.01).set_trans(Tween.TRANS_SINE)
		if snd: Sfx.at("wood0",global_position,2.0,20.0,0.7)
func set_fuel(f:float)->void:
	fuel=f
	if fuel>0 and fire==null:
		fire=Build.fire_fx({"campfire":1.0,"torch":0.42}.get(type,0.8)); fire.position={"campfire":Vector3(0,0.08,0),"torch":Vector3(-0.03,1.62,0.02)}.get(type,Vector3(0,0.42,0.02))
		if type=="torch": var l:=fire.get_node("L") as OmniLight3D; l.omni_range=9.0; l.position.y=0.35; fire.get_node("Smoke").visible=false; fire.get_child(3).visible=false
		if type=="stove": fire.get_child(1).visible=false; fire.get_node("Sparks").visible=false; fire.get_node("Smoke").position=Vector3(0,3.0,-0.16); fire.get_node("L").position=Vector3(0,0.35,0.75)
		add_child(fire)
	elif fuel<=0 and fire:
		fire.queue_free(); fire=null
func _process(d:float)->void:
	if fire: t+=d; (fire.get_node("L") as OmniLight3D).light_energy=(2.5 if type!="torch" else 1.5)*(1.0+0.16*sin(t*11.0)+0.12*sin(t*23.7+1.0)+0.07*sin(t*41.0))
func heat(p:Vector3)->float:
	if fuel<=0: return 0.0
	if type=="torch": return 14.0*clampf(1.2-(global_position+Vector3(0,1.2,0)).distance_to(p)/2.6,0.0,1.0)
	var r:=7.0 if type=="campfire" else 8.5; return (48.0 if type=="campfire" else 60.0)*clampf(1.15-global_position.distance_to(p)/r,0.0,1.0)
