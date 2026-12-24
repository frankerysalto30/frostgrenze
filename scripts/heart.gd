class_name Heart
extends Node3D
## Dritter Winter "Was im See singt": Linds Bohrloch sprengen, waehrend der Bohrer laeuft den Platz halten, dann den Saenger besiegen.
## Danach schweigt der Ton: Die Nachtwellen sind in diesem Winter nur noch halb so gross.
## Stand (h, ht) liegt in Story.state beim Host. h: 0 nichts, 1 Bohrer laeuft, 2 der Saenger ist oben, 3 still
const FRESH:={"h":0,"ht":0.0}
const COST:={"steel":6,"scrap":12,"ammo":20}
const DRILL:=120.0
const WAVE:=30.0
const HOLE:=Vector2(-98,38)
const RADIO:=[
	["(Rauschen) … NORDSTERN ruft das Tal. Der Ton ist jetzt auch bei uns an Bord.","Drei Leute sind heute Nacht vom Schiff gegangen. Barfuß, hinaus aufs Eis.","Er kommt aus eurem See. Schaltet Relaisstation 7 wieder ein, dann reden wir."],
	["NORDSTERN an Relais 7: Mitten auf dem See steht noch das Bohrgerät von Dr. Lind.","Setzt eine Sprengladung ein und lasst sie hinunter: Stahl, Schrott und Patronen.","Zwei Minuten braucht der Bohrer. Bleibt dabei, sonst steht er. Und sie werden euch hören.","Was da unten singt, kommt vielleicht herauf. Linds Lockboje bringt es durcheinander, die Glocke der Kapelle auch.","Und die Raupe braucht wieder Diesel. An den Schlitten ist welcher."],
	["NORDSTERN: Es ist still. Zum ersten Mal seit Monaten ist es still.","Wir hören hier nur noch den Wind. Das habt ihr gemacht.","Kommt über den Pass. Diesmal warten wir, so lange es dauert."]]
const RISE:=["(Rauschen) … Lind, ohne Nummer. Es ist kein Tier. Es ist auch kein Ort.","Es ist der Erste, der hinausging."]
const END:=["Leinen los. Langsam voraus.","Niemand steht mehr am Ufer. Niemand geht mehr hinaus.","Unter dem Eis ist es still, und im Tal läutet jemand die Glocke. Nur so.","Das Funkgerät lasst ihr an. Man weiß ja nie."]
var S:Story
var boss:=0
var wave:=0
var push_t:=0.0
var bell_t:=0.0
var rod:Node3D
var lamp:OmniLight3D
var hum:AudioStreamPlayer3D
var used:={}		## Lockbojen, die schon gewirkt haben

func on()->bool: var w:int=S.state.get("winter",0); return w>0 and w%2==0
func done()->bool: return not on() or S.state.h==3
func quiet()->bool: return on() and S.state.h==3
func ready()->bool: return on() and S.state.heard>1 and not S.trip.away()
func at()->Vector3: return Vector3(HOLE.x,S.ter.lake_y,HOLE.y)
func setup()->void:
	var o:=at(); var g:=Geo.new(23); g.cyl("black",o+Vector3(0,0.012,0),0.42,0.42,0.012,Vector3.ZERO,false,24)
	for k in 11: var a:=TAU*k/11; g.blob("snowroof",o+Vector3(cos(a)*0.6,0.0,sin(a)*0.6),Vector3(0.4,0.22,0.34),a)
	# Dreibein ueber dem Loch, Motor, Kiste
	for k in 3:
		var a:=TAU*k/3+0.5; var f:=o+Vector3(cos(a)*1.35,-0.05,sin(a)*1.35); var t:=o+Vector3(cos(a)*0.12,3.3,sin(a)*0.12); var d:=t-f; g.box("rust",(f+t)/2,Vector3(0.09,0.09,d.length()),Basis.looking_at(d.normalized(),Vector3.UP).get_euler())
	g.cyl("darksteel",o+Vector3(0,3.3,0),0.2,0.2,0.14); g.box("green",o+Vector3(1.9,0.42,0.5),Vector3(0.9,0.75,0.6),Vector3(0,0.4,0)); g.cyl("darksteel",o+Vector3(2.1,1.0,0.45),0.04,0.04,0.5); g.box("darksteel",o+Vector3(1.55,0.60,0.86),Vector3(0.3,0.25,0.05),Vector3(0,0.4,0),false)
	g.box("planks_in",o+Vector3(-1.9,0.28,-0.7),Vector3(0.9,0.55,0.6),Vector3(0,-0.5,0)); g.cyl("darksteel",o+Vector3(-0.9,0.06,1.9),0.05,0.05,2.6,Vector3(0,0.4,PI/2)); g.cyl("darksteel",o+Vector3(-0.8,0.06,2.1),0.05,0.05,2.6,Vector3(0,0.35,PI/2)); add_child(g.body())
	var r:=Geo.new(); r.cyl("steel",Vector3(0,1.6,0),0.045,0.045,3.4); for i in 14: r.box("darksteel",Vector3(0,0.1+i*0.11,0),Vector3(0.26,0.02,0.09),Vector3(0.35,i*0.7,0),false)
	var m:=MeshInstance3D.new(); m.mesh=r.mesh(); rod=Node3D.new(); rod.add_child(m); rod.position=o; add_child(rod)
	lamp=OmniLight3D.new(); lamp.light_color=Color(0.45,0.8,1.0); lamp.omni_range=9.0; lamp.light_energy=0.0; lamp.position=o+Vector3(0,0.5,0); add_child(lamp)
	hum=AudioStreamPlayer3D.new(); hum.stream=Sfx.loop("engine"); hum.unit_size=5; hum.max_db=-6; hum.volume_db=-10; hum.max_distance=60; hum.bus="Effekte"; hum.pitch_scale=1.25; hum.position=o+Vector3(1.9,0.5,0.5); add_child(hum)
	S.at_.hole=o; S.act(Vector3(2.4,2.0,2.4),o+Vector3(0,1.0,0),_label,_use,2.0)
func _label()->String:
	if quiet(): return "Es ist still."
	if not ready(): return "Altes Bohrgerät. Von unten kommt ein tiefer Ton."
	return ["Sprengladung einsetzen (%s)"%Build.cost_have(COST,World.local),"Der Bohrer läuft",""][S.state.h]
func _use()->void:
	if not ready() or S.state.h!=0: return
	var p:=World.local; if not p.has(COST): World.hud.msg("Für die Ladung braucht ihr 6 Stahl, 12 Schrott und 20 Patronen.",4); return
	p.pay(COST); World.c_story.rpc_id(1,"charge",null)

# ---------- Host ----------
func ask(w:String,_v:Variant)->bool:
	if w!="charge": return false
	if ready() and S.state.h==0: S.state.h=1; S.state.ht=DRILL; wave=0; S.push("drill",null)
	return true
func tick(d:float)->void:
	if not on(): return
	var s:=S.state; bell_t-=d
	if s.h==1:
		if World.players.values().any(func(p:Player)->bool: return not p.downed and p.position.distance_to(at())<26.0): s.ht-=d
		push_t-=d; if push_t<=0: push_t=3.0; S.push("",null)
		if int((DRILL-s.ht)/WAVE)>=wave and s.ht>10.0: wave+=1; _come([["husk","husk"],["wolf","wolf","husk"],["howler","husk","husk"],["wolf","husk","husk","howler"]][mini(wave-1,3)])
		if s.ht<=0: s.ht=0.0; s.h=2; boss=0; S.push("rise",null)
	elif s.h==2:
		if not World.enemies.has(boss):
			var e:=World.spawn_enemy(at()+Vector3(2.0,0,2.0),Vector3.ZERO,"singer"); boss=e.id; e.hp=(750.0+500.0*(World.players.size()-1))*float(World.lv().hp if World.has_method("lv") else 1.0); e.alert(at()+Vector3(0,0,8),99)
			return
		var b:Enemy=World.enemies[boss]
		if b.dead: s.h=3; S.push("quiet",null); return
		for t:Thrown in World.thrown.values(): if t.kind=="lure" and t.lit and not used.has(t.id) and t.position.distance_to(b.position)<22.0: used[t.id]=true; daze(10.0)
func _come(k:Array)->void:
	for i in World.players.size()-1: k.append("husk")
	if Game.args.has("nospawn") and not Game.args.has("story"): return
	var a:=randf()*TAU; World.s_far.rpc(at()+Vector3(cos(a),0,sin(a))*45.0); World.s_msg.rpc("Sie kommen über das Eis.",5); await get_tree().create_timer(4.0).timeout
	if not World.is_host() or not S.state.h in [1,2] or not on(): return
	for t in k:
		if World.alive()>16: return
		var c:=a+randf_range(-0.4,0.4); var e:=World.spawn_enemy(at()+Vector3(cos(c),0,sin(c))*randf_range(34,42),Vector3.ZERO,t); e.alert(at(),999)
## Glocke der Kapelle: wirkt weit, aber nicht staendig
func bell()->void:
	if S.state.get("h",0)==2 and bell_t<=0: bell_t=35.0; daze(14.0)
func daze(sec:float)->void:
	if World.enemies.has(boss) and not World.enemies[boss].dead: World.e_anim.rpc(boss,"!daze%d"%int(sec)); World.s_msg.rpc("Der Sänger verliert den Ton. Jetzt!",4)
## Sein Gesang ruft Erfrorene aus dem See
func call_up(p:Vector3)->void:
	for i in 1+World.players.size():
		if World.alive()>9+World.players.size(): return
		var a:=randf()*TAU; var e:=World.spawn_enemy(p+Vector3(cos(a),0,sin(a))*randf_range(7,11)); e.alert(p,99); World.s_sound.rpc("treefall",e.position)

# ---------- Alle ----------
func goals()->Array:
	var s:=S.state; if not on() or s.heard<2: return []
	match s.h:
		0: return [["Bohrgerät auf dem See: Sprengladung einsetzen (6 Stahl, 12 Schrott, 20 Patronen)",false]]
		1: return [["Beim Bohrgerät bleiben: %d:%02d"%[int(s.ht)/60,int(s.ht)%60],false]]
		2: return [["Den Sänger besiegen. Lockboje oder Glocke bringen ihn aus dem Takt",false]]
	return [["Den Ton im See zum Schweigen gebracht",true]]
func event(ev:String,_v:Variant)->void:
	match ev:
		"drill": World.hud.msg("Der Bohrer läuft. Bleibt in der Nähe.",5); Sfx.at("power",at(),0,60,0.8)
		"rise":
			World.hud.msg("Das Eis bricht auf.",6); Sfx.at("treefall",at(),4,140,0.45); Sfx.at("rumble",at(),2,140); S.journal.say(RISE)
			for i in 6: World._puff(at()+Vector3(randf_range(-1.5,1.5),0.4,randf_range(-1.5,1.5)),Vector3.UP)
		"quiet": World.hud.msg("Der Ton ist weg.",7); World.hud.toast("Die Nächte werden ruhiger: Es kommen nur noch halb so viele."); Sfx.at("horn",at()+Vector3(0,3,-200),-6,300,0.8)
func _process(d:float)->void:
	if S.state.is_empty() or rod==null: return
	var h:int=S.state.get("h",0); if h==1 and not multiplayer.is_server(): S.state.ht=maxf(0.0,S.state.ht-d)
	if h==1: rod.rotation.y+=d*7.0; rod.position.y=lerpf(rod.position.y,at().y-1.4*(1.0-S.state.ht/DRILL),minf(1,d*2))
	else: rod.position.y=at().y if h==0 else at().y-1.4
	if h==1 and not hum.playing: hum.play()
	elif h!=1 and hum.playing: hum.stop()
	var e:=0.0 if quiet() else (0.35+0.25*sin(Time.get_ticks_msec()*0.0017) if h!=2 else 2.2); lamp.light_energy=lerpf(lamp.light_energy,e,minf(1,d*2))
