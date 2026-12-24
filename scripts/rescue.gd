class_name Rescue
extends Node3D
## Zweiter Winter: drei Notrufe anpeilen (Taste T), versorgen, zur Jagdhuette fuehren.
## Wer gerettet ist, legt jeden Morgen etwas bereit. Stand (npc, nspot, nfol, npos) liegt in Story.state beim Host.
const FRESH:={"npc":[0,0,0],"nspot":[],"nfol":[0,0,0],"npos":[]}
const CAND:=[Vector2(62,34),Vector2(-128,-70),Vector2(140,60),Vector2(-60,98),Vector2(60,124),Vector2(-2,-92),Vector2(146,-40)]
const PEOPLE:=[
	{"name":"Marta","col":Color(0.20,0.08,0.07),"gift":{"meal":2,"food":1},
		"hi":["Marta: Ihr seid keine Einbildung? Ich habe seit Tagen mit dem Funkgerät geredet.","Marta: Wenn ihr eine Küche habt, koche ich. Geht vor, ich bleibe dicht hinter euch."],"home":["Marta: Das ist seine Hütte. Der Zettel liegt ja noch auf dem Tisch.","Marta: Morgen früh gibt es etwas Warmes. Das ist ein Versprechen."]},
	{"name":"Karl","col":Color(0.08,0.10,0.15),"gift":{"scrap":8,"steel":1},
		"hi":["Karl: Ich habe das Licht über dem Pass gesehen. Ein Schiff, habe ich gesagt. Keiner hat mir geglaubt.","Karl: Mein Bein ist steif, aber es geht. Lauft nicht zu schnell."],"home":["Karl: Ist das eure Raupe da draußen? Die klingt, als hätte sie jemand mit der Axt gebaut.","Karl: Ich suche euch jeden Morgen brauchbares Metall zusammen."]},
	{"name":"Ilse","col":Color(0.12,0.13,0.09),"gift":{"bandage":2,"ammo":8},
		"hi":["Ilse: Sanitätsdienst, Relais 7. Ich war die Letzte in der Station.","Ilse: Danke für den Verband. Den nächsten lege ich euch an."],"home":["Ilse: Warm. Ich hatte vergessen, wie sich das anfühlt.","Ilse: Ich mache Verbände aus allem, was ihr übrig habt. Schaut morgens in den Beutel."]}]
var S:Story
var who:=[]				## Figuren
var acts:=[]
var tents:Node3D
var built:=[]
var net:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var ch:=-1				## gewaehlter Notruf am Peilgeraet, -1: aus
var beep:=0.0
var send_t:=0.0
var panel:Control
var level:=0.0

## Jeder zweite Winter: im Wechsel mit heart.gd
func on()->bool: return S.state.get("winter",0)%2==1
func can_find()->bool: return on() and S.state.heard>1 and not S.trip.away()
func saved()->int: return S.state.npc.count(2)
func done()->bool: return not on() or saved()==3
## Host: Orte fuer diesen Winter auslosen, weit weg von allem Gebauten
func choose()->void:
	var r:=RandomNumberGenerator.new(); r.seed=int(S.state.seed)+5; var l:=range(CAND.size()); var o:=[]
	while o.size()<3 and l.size():
		var k:int=l.pop_at(r.randi_range(0,l.size()-1)); if l.size()+o.size()<3 or not World.structs.values().any(func(s:Structure)->bool: return Vector2(s.position.x,s.position.z).distance_to(CAND[k])<18.0): o.append(k)
	S.state.nspot=o; S.state.npos=[]; for k in o: var c:=S.flat(CAND[k],8.0,2.0); S.state.npos.append(S.ter.at(c.x,c.y))
func refresh()->void:
	var s:=S.state
	if not on() or s.nspot.size()<3: _clear(); return
	if built!=s.nspot: _clear(); _build()
	for i in 3: var h:Human=who[i].get_child(1); if s.npc[i]==2: h.play("idle")
	for i in 3: acts[i].label=_label.bind(i)
	if s.npc.has(2): for i in 3: if s.npc[i]==2: who[i].position=Vector3([-1.7,1.6,-1.9][i],S.ter.pad_y["cabin"]+0.2,[21.4,22.0,18.9][i]); net[i]=who[i].position; who[i].rotation.y=[-1.2,0.5,-2.4][i]
func _clear()->void:
	for c in get_children(): c.queue_free()
	who.clear(); acts.clear(); built=[]; ch=-1; panel=null
func _build()->void:
	built=S.state.nspot.duplicate(); var g:=Geo.new(17)
	for i in 3:
		var c:=S.flat(CAND[built[i]],8.0,2.0); S.clear_trees(c,4.5); var p:=S.ter.at(c.x,c.y); Places.tent(g,p+Vector3(-1.9,0,0),0.4)
		for k in 7: var a:=TAU*k/7; g.blob("rock",p+Vector3(cos(a)*0.45+1.0,0.03,sin(a)*0.45+1.2),Vector3(0.22,0.16,0.2),a)
		g.box("darksteel",p+Vector3(0.9,0.14,-0.8),Vector3(0.3,0.26,0.2)); g.cyl("darksteel",p+Vector3(1.0,0.75,-0.8),0.006,0.01,1.2,Vector3.ZERO,false,5); g.box("lamp_red",p+Vector3(1.0,1.36,-0.8),Vector3(0.05,0.05,0.05),Vector3.ZERO,false)
		var b:=CharacterBody3D.new(); b.collision_layer=0; b.collision_mask=1; b.floor_max_angle=deg_to_rad(55); var cs:=CollisionShape3D.new(); var cp:=CapsuleShape3D.new(); cp.radius=0.28; cp.height=1.7; cs.shape=cp; cs.position.y=0.86; b.add_child(cs)
		var h:=Human.new(); h.player_look({"head":1,"body":1,"hands":1,"feet":1},PEOPLE[i].col); b.add_child(h); add_child(b); b.position=S.state.npos[i]+Vector3(0,0.05,0); net[i]=b.position; who.append(b)
		var act:=Act.make(Vector3(0.9,1.8,0.9),Vector3(0,0.9,0),_label.bind(i),_use.bind(i),0.0); b.add_child(act); acts.append(act)
		if S.state.npc[i]==0: h.play("death"); h.ap.seek(2.3,true)
	tents=g.body(); add_child(tents)
func _label(i:int)->String:
	match S.state.npc[i]:
		0: return "Versorgen (1 Verband, 1 Essen)"
		1: return "%s: Warte hier"%PEOPLE[i].name if S.state.nfol[i]>0 else "%s: Komm mit"%PEOPLE[i].name
	return "Mit %s reden"%PEOPLE[i].name
func _use(i:int)->void:
	var p:=World.local
	if S.state.npc[i]==0:
		var f:="food" if p.count("food")>0 else "meal"; if p.count("bandage")<1 or p.count(f)<1: World.hud.msg("Unterkühlt und verletzt. Du brauchst einen Verband und eine Konserve oder warmes Essen.",4); return
		Bag.take(p.bag,"bandage",1); Bag.take(p.bag,f,1); p.bag_changed(); World.c_story.rpc_id(1,"npc",i)
	elif S.state.npc[i]==1: World.c_story.rpc_id(1,"npc",i)
	else: S.journal.say([PEOPLE[i].home[randi()%2]])
# ---------- Host ----------
func ask(w:String,v:Variant,by:int)->bool:
	if w!="npc": return false
	var s:=S.state; if not v is int or v<0 or v>2 or not on(): return true
	if s.npc[v]==0: s.npc[v]=1; s.nfol[v]=by; S.push("npc",v); World._wave("Eure Stimmen haben etwas geweckt.",1+World.players.size())
	elif s.npc[v]==1: s.nfol[v]=0 if s.nfol[v]>0 else by; S.push("",null)
	return true
func tick(d:float)->void:
	if who.size()<3 or not on(): return
	var s:=S.state; send_t-=d; var a:=PackedVector3Array()
	for i in 3:
		var b:CharacterBody3D=who[i]; s.npos[i]=b.position; a.append(b.position)
		if s.npc[i]!=1: continue
		var p:Player=World.players.get(s.nfol[i]); var v:=Vector3.ZERO
		if p and not p.downed:
			v=p.position-b.position; v.y=0; var l:=v.length(); if l<2.4 or l>34.0: v=Vector3.ZERO
			if World.enemies.values().any(func(e:Enemy)->bool: return not e.dead and not e.sleep and e.kind!="ren" and e.position.distance_to(b.position)<6.0): v=Vector3.ZERO	# duckt sich weg
			v=v.normalized()*(4.4 if l>7.0 else 3.2)
		if v!=Vector3.ZERO: v=_avoid(b,v)
		b.velocity=Vector3(v.x,(b.velocity.y-13.0*d) if not b.is_on_floor() else 0.0,v.z)
		if v!=Vector3.ZERO and b.is_on_floor() and b.test_move(b.global_transform,v*0.05) and not b.test_move(b.global_transform.translated(Vector3(0,0.45,0)),v*0.08): b.position.y+=0.45
		b.move_and_slide(); if b.position.y<S.ter.height(b.position.x,b.position.z)-0.8: b.position.y=S.ter.height(b.position.x,b.position.z)+0.1
		if Vector2(b.position.x,b.position.z-20.0).length()<11.5: s.npc[i]=2; s.nfol[i]=0; S.push("npchome",i)
	if send_t<=0: send_t=0.12; World.s_npc.rpc(a)
func _avoid(b:CharacterBody3D,v:Vector3)->Vector3:
	var o:=b.position+Vector3(0,0.9,0); var sp:=get_world_3d().direct_space_state
	for a in [0.0,0.6,-0.6,1.2,-1.2,1.9,-1.9]: var w:=v.rotated(Vector3.UP,a); if sp.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+w.normalized()*1.6,1,[b.get_rid()])).is_empty(): return w
	return v
## Jeden Morgen legen die Geretteten etwas in einen Beutel in der Huette
func daily()->void:
	if not on() or saved()==0 or S.trip.away(): return
	var o:={}; for i in 3: if S.state.npc[i]==2: for k in PEOPLE[i].gift: o[k]=o.get(k,0)+PEOPLE[i].gift[k]
	for s in World.structs.values(): if s.type=="sack" and s.label=="Von euren Gästen": for k in o: Bag.add(s.items,k,o[k])
	for s in World.structs.values(): if s.type=="sack" and s.label=="Von euren Gästen": World.s_box.rpc("s%d"%s.id,s.items); return
	var a:=Bag.empty(Bag.BOX); for k in o: Bag.add(a,k,o[k])
	World._sack(a,Vector3(0.9,S.ter.pad_y["cabin"]+0.2,21.6),"Von euren Gästen")
# ---------- Alle ----------
func event(ev:String,v:Variant)->void:
	if ev=="npc": S.journal.say(PEOPLE[v].hi); Sfx.at("pickup",who[v].position,0,20)
	if ev=="npchome": S.journal.say(PEOPLE[v].home); World.hud.toast("%s ist in Sicherheit (%d von 3)"%[PEOPLE[v].name,saved()])
func got(a:PackedVector3Array)->void: for i in mini(3,a.size()): net[i]=a[i]
func _process(d:float)->void:
	if who.size()<3 or World.local==null: return
	for i in 3:
		var b:CharacterBody3D=who[i]; if S.state.npc[i]!=1: continue
		var h:Human=b.get_child(1); if not multiplayer.is_server(): b.position=b.position.lerp(net[i],minf(1,d*9))
		var last:Vector3=b.get_meta("l",b.position); var v:=b.position-last; v.y=0; b.set_meta("l",b.position); var sp:float=lerpf(b.get_meta("s",0.0),v.length()/maxf(d,0.001),minf(1,d*7)); b.set_meta("s",sp)
		if v.length()>0.002: b.rotation.y=lerp_angle(b.rotation.y,atan2(-v.x,-v.z),minf(1,d*8))
		if sp<0.35: h.play("idle")
		elif sp<2.4: h.play("walk",maxf(0.7,sp/1.5))
		else: h.play("jog",sp/3.6)
	_finder(d)
func _unhandled_input(e:InputEvent)->void:
	if e.is_action_pressed("finder") and World.local and not World.local.lock:
		if not can_find(): if on(): World.hud.msg("Das Peilgerät braucht die Antenne von Relaisstation 7 und einen Funkspruch.",4)
		else: _next()
func _next()->void:
	for k in range(ch+1,3): if S.state.npc[k]==0: ch=k; Sfx.ui("empty",-14); return
	ch=-1; Sfx.ui("empty",-18)
## Ausschlag von 0 bis 1: am staerksten genau in Richtung des Senders
func strength(p:Player,i:int)->float:
	var v:Vector3=S.state.npos[i]-p.position; v.y=0; var f:=Vector3(0,0,-1).rotated(Vector3.UP,p.yaw); return pow(maxf(0.0,f.dot(v.normalized())),7.0)*clampf(1.05-v.length()/420.0,0.3,1.0)
func _finder(d:float)->void:
	if ch>=0 and (not can_find() or S.state.npc[ch]!=0): ch=-1
	if panel==null:
		var cl:=CanvasLayer.new(); cl.layer=3; add_child(cl); panel=Control.new(); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; cl.add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); panel.draw.connect(_draw)
	panel.visible=ch>=0 and World.hud.mode==""; if ch<0: return
	var s:=strength(World.local,ch)*(1.0-0.4*World.wx.storm)+randf_range(-0.03,0.03)*(1.0+2.0*World.wx.storm); level=lerpf(level,clampf(s,0,1),minf(1,d*7)); panel.queue_redraw()
	beep-=d; if beep<=0: beep=lerpf(1.7,0.28,level); Sfx.ui("empty",lerpf(-30.0,-17.0,level),lerpf(0.6,0.95,level))
func _draw()->void:
	var v:=panel.size; var o:=Vector2(v.x/2-150,v.y-235); panel.draw_style_box(Ui.window(8),Rect2(o,Vector2(300,84))); var l:float=S.state.npos[ch].distance_to(World.local.position); var deg:=roundi(fposmod(-rad_to_deg(World.local.yaw),360.0))%360
	panel.draw_string(Ui.head,o+Vector2(14,26),"Notruf %d"%(ch+1),HORIZONTAL_ALIGNMENT_LEFT,-1,19,Ui.ACC); panel.draw_string(Ui.head,o+Vector2(14,26),"%d°"%deg,HORIZONTAL_ALIGNMENT_RIGHT,272,19,Color(0.9,0.9,0.86))
	for i in 20: var on_:=level*20.0>i; panel.draw_rect(Rect2(o+Vector2(14+i*13.7,36),Vector2(10,20)),(Color(0.95,0.74,0.42) if i<16 else Color(1.0,0.45,0.3)) if on_ else Color(1,1,1,0.10))
	panel.draw_string(Ui.font,o+Vector2(14,75),("ganz nah" if l<45 else ("nah" if l<110 else "weit weg"))+Game.txt("     {finder}: nächster Notruf oder aus"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.75,0.78,0.78))
