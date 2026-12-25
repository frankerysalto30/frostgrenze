extends Node3D
## Spielwelt und saemtliche Netzwerk-Nachrichten.
## Regel: c_* = Bitte an den Host, s_* = Entscheidung des Hosts an alle, p_* = Spieler an alle.
const SAVE_V:=1
const NEAR:=20.0	## so weit reichen nahe Truhen beim Bauen, Herstellen und Einlagern
const FUEL_MAX:=1200.0
const WOOD_BURN:={"campfire":150.0,"stove":240.0,"torch":600.0}	## Sekunden pro Holz
var running:=false
var players:={}
var enemies:={}
var structs:={}
var local:Player
var ter:Terrain
var forest:Forest
var st:Station
var wx:Weather
var hud:Hud
var names:={}
var order:=[]
var looted:={}
var boxes:={}	## Inhalt geoeffneter Fundkisten ("l"+Nummer) und Gegner ("e"+Nummer); Truhen und Beutel ("s"+Nummer) liegen in structs
var loot_acts:=[]
var kept:={}	## Fundkisten, in die jemand selbst etwas gelegt hat: werden nicht neu gefuellt
var tracks:Tracks
var pz:={"gate":0.0,"gate_open":false,"cr":[false,false],"pattern":0,"brk":0,"show":false,"powered":false,"alarm":0.0}
var day:=1
## Schwierigkeit der Welt. dmg: Schaden an Spielern, hp: Leben der Gegner, num: Groesse der Wellen, cold: Tempo des Auskuehlens, loss: Anteil der Vorraete, der nach dem Tod liegen bleibt
const LV:=[{"name":"Leicht","dmg":0.6,"hp":0.85,"num":0.7,"cold":0.7,"day":1.0,"storm":1.0,"loot":1.0,"loss":0.0,"info":"Weniger Gegner, sie treffen schwächer. Du kühlst langsamer aus und verlierst nichts, wenn du fällst."},
	{"name":"Normal","dmg":1.0,"hp":1.0,"num":1.0,"cold":1.0,"day":1.0,"storm":1.0,"loot":1.0,"loss":0.5,"info":"So ist das Spiel gedacht. Wer fällt, lässt die Hälfte seiner Vorräte liegen."},
	{"name":"Schwer","dmg":1.35,"hp":1.2,"num":1.35,"cold":1.25,"day":1.0,"storm":1.0,"loot":1.0,"loss":1.0,"info":"Mehr und zähere Gegner, bittere Kälte. Wer fällt, lässt alle Vorräte liegen."},
	{"name":"Eigene Regeln","dmg":1.0,"hp":1.0,"num":1.0,"cold":1.0,"day":1.0,"storm":1.0,"loot":1.0,"loss":0.5,"info":"Von dir eingestellt."}]
var lvl:=1
var rules:={}:			## nur bei "Eigene Regeln", siehe Settings.RULES
	set(v): rules=v; _own=LV[3].duplicate(); _own.merge(v,true)
var _own:Dictionary=LV[3]
func lv()->Dictionary: return LV[lvl] if lvl!=3 else _own
# nur Host
var saved_players:={}
var next_id:=1
var next_e:=1
var tree_hp:={}
var storm_in:=540.0
var storm_left:=0.0
var tick:=0.0
var etick:=0.0
var save_t:=60.0
var bak_t:=600.0	## alle zehn Minuten eine Sicherung
var solo_cr:=[0.0,0.0]
var solo_show:=0.0
var spawn_t:=5.0
var fuel_t:=0.0
var night_wave:=false
var warned:=false
var building:Node3D
var story:Story
var orte:Orte
var thrown:={}		## fliegende und brennende Wurfgegenstaende
var next_t:=1

func is_host()->bool: return running and multiplayer.is_server()
func sid()->int:
	var s:=multiplayer.get_remote_sender_id()
	return s if s>0 else multiplayer.get_unique_id()
func pidx(id:int)->int: return maxi(0,order.find(id))
func spawn_pos()->Vector3: return story.trip.beside() if story and story.trip.away() and story.trip.pas else Vector3(randf_range(-0.8,0.8),ter.pad_y["cabin"]+0.25,20.6+randf_range(-0.4,0.4))

# ---------- Aufbau ----------
func _build_world()->void:
	building=Node3D.new(); add_child(building); building.name="Map"
	ter=Terrain.new(); building.add_child(ter); ter.generate()
	forest=Forest.new(); building.add_child(forest); forest.generate(ter,Game.cfg.quality==0)
	Places.build_all(building,ter)
	st=Station.new(); building.add_child(st); st.setup(ter)
	wx=Weather.new(); building.add_child(wx); tracks=Tracks.new(); building.add_child(tracks)
	loot_acts.clear(); var spots:=Places.loot_spots(ter)
	for s in [[Vector3(-6.5,0.35,-3.0),0.0,"boxi","mil"],[Vector3(-6.5,0.35,-4.6),0.0,"boxi","cloth"],[Vector3(-3.4,0.02,-6.2),0.0,"vault","parka"],[Vector3(5.2,0.44,4.2),PI,"boxi","scrap"]]: spots.append([st.position+s[0],s[1],s[2],s[3]])
	_loot(spots)
	story=Story.new(); building.add_child(story); story.setup(ter)
	orte=Orte.new(); building.add_child(orte); orte.setup(ter); story.tapes.place(); var more:=[]
	for s in orte.spots: orte.loot_ids[loot_acts.size()+more.size()]=s[0]; more.append(s[1])
	_loot(more)
	hud=Hud.new(); add_child(hud); story.journal=Journal.new(hud); hud.add_child(story.journal)
func _loot(spots:Array)->void:
	var from:=loot_acts.size()
	for k in spots.size():
		var i:=from+k; var g:=Places.loot_node(spots[k][2]); var b:=g.body(); b.position=spots[k][0]; b.rotation.y=spots[k][1]; b.set_meta("tab",spots[k][3]); b.set_meta("kind",spots[k][2])
		b.add_child(Act.make(Vector3(0.95,1.9 if spots[k][2]=="locker" else 0.7,0.65),Vector3(0,0.95 if spots[k][2]=="locker" else 0.3,0),func()->String: return "" if orte.locked(i) else ("Öffnen (leer)" if box_empty("l%d"%i) else "Öffnen") if looted.has(i) else "Durchsuchen",func()->void: open_box("l%d"%i),0.9)); building.add_child(b); loot_acts.append(b)
func stop()->void:
	running=false; local=null; ter=null; forest=null; st=null; wx=null; hud=null; story=null; orte=null; thrown.clear()
	for c in get_children(): remove_child(c); c.queue_free()
	players.clear(); enemies.clear(); structs.clear(); names.clear(); order.clear(); looted.clear(); boxes.clear(); kept.clear(); saved_players.clear(); tree_hp.clear(); next_id=1; next_e=1; day=1; notes.clear(); lvl=1; get_tree().paused=false; storm_in=540; storm_left=0; night_wave=false; warned=false; spawn_t=5.0; solo_show=0; solo_cr=[0.0,0.0]
	pz={"gate":0.0,"gate_open":false,"cr":[false,false],"pattern":0,"brk":0,"show":false,"powered":false,"alarm":0.0}
func start_host(d:Dictionary,level:=1)->void:
	stop(); lvl=level; rules=Settings.clean_rules(Game.cfg.rules) if level==3 else {}; _build_world(); running=true; new_pattern(); story.new_game(); orte.new_game()
	if d: _load(d)
	else: _add_struct("stove",Transform3D(Basis(Vector3.UP,0),Vector3(-0.6,ter.pad_y["cabin"]+0.18,18.0)),{"fuel":600.0})
	_add_player(1,Game.cfg.name,saved_players.get(Game.cfg.name,{})); multiplayer.multiplayer_peer.refuse_new_connections=false
	hud.msg("Bleibt warm. Inventar: Tab. Bauen: B. Karte: M.",7)
func _add_player(id:int,n:String,d:Dictionary)->void:
	if players.has(id): return
	if not order.has(id): order.append(id)
	names[id]=n; var p=Player.new(); p.pid=id; p.pname=n; p.name="P%d"%id; p.mine=id==multiplayer.get_unique_id(); p.position=spawn_pos(); if p.mine: p.load_data(d); if (p.position.x>1000.0)!=story.trip.away(): p.position=spawn_pos()
	add_child(p); players[id]=p
	if p.mine: local=p; Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	elif running:
		hud.msg("%s ist dabei"%n,4)
func _add_struct(ty:String,xf:Transform3D,o:={})->Structure:
	var id:int=o.get("id",next_id); next_id=maxi(next_id,id+1); var s:=Structure.make(id,ty,xf); s.fuel=o.get("fuel",0.0); s.open=o.get("open",false); s.label=o.get("label",""); s.items=_slots(o.get("items",[]),ty); s.hp=o.get("hp",s.hp); add_child(s); s.by=o.get("by",0); structs[id]=s; return s
func _struct_data()->Array:
	var a:=[]
	for s in structs.values(): a.append({"id":s.id,"type":s.type,"xf":s.transform,"hp":s.hp,"fuel":s.fuel,"open":s.open,"items":s.items,"label":s.label})
	return a

# ---------- Verbinden ----------
@rpc("any_peer","call_local","reliable") func c_hello(n:String,ver:String)->void:
	if not is_host(): return
	get_tree().paused=false; var id:=sid()
	if ver!=ProjectSettings.get_setting("application/config/version"): s_refuse.rpc_id(id,"Unterschiedliche Spielversionen. Host: %s, du: %s. Startet das Spiel neu, dann aktualisiert es sich."%[ProjectSettings.get_setting("application/config/version"),ver]); return
	n=n.strip_edges().left(20); if n=="": n="Spieler"
	while names.values().has(n): n+="*"
	var en:=[]
	for e in enemies.values(): en.append([e.id,e.position,e.rotation.y,e.dead,e.corpse==null,e.boss if e.boss!="" else e.kind,e.sleep])
	story.snap_state(); order.append(id); s_full.rpc_id(id,{"hour":wx.hour,"storm":wx.storm_t,"temp":wx.temp,"day":day,"structs":_struct_data(),"trees":forest.gone.keys(),"looted":looted.keys(),"boxes":boxes,"pz":pz,"names":names,"order":order,"enemies":en,"me":saved_players.get(n,{}),"myname":n,"story":story.state,"orte":orte.state,"lv":lvl,"rules":rules,"notes":notes})
	s_join.rpc(id,n,order)
@rpc("authority","reliable") func s_refuse(t:String)->void: Game.fail(t)
@rpc("authority","reliable") func s_full(d:Dictionary)->void:
	stop(); _build_world(); order=d.order; pz=d.pz; lvl=d.lv; rules=d.get("rules",{}); notes=d.notes; day=d.day; wx.hour=d.hour; wx.storm_t=d.storm; wx.storm=d.storm; wx.temp=d.temp
	for s in d.structs: _add_struct(s.type,s.xf,s)
	slopes()
	for t in d.trees: forest.fell(t,Vector3.FORWARD,false)
	for l in d.looted: _mark_looted(l,true)
	boxes=d.boxes; story.set_state(d.story); orte.set_state(d.orte)
	for e in d.enemies:
		var x:=_mk_enemy(e[0],e[1],e[5]); x.rotation.y=e[2]; if e[6]: x.freeze(true)
		if e[3]: x.die(false); if e[4]: x.looted()
	running=true; for id in d.names: _add_player(id,d.names[id],{})
	_add_player(multiplayer.get_unique_id(),d.myname,d.me); st.refresh(); get_tree().call_group("menu","queue_free"); hud.msg("Verbunden. Bleibt warm. Inventar: Tab. Bauen: B. Karte: M.",6)
@rpc("authority","call_local","reliable") func s_join(id:int,n:String,ord:Array)->void:
	if not running or id==multiplayer.get_unique_id(): return
	order=ord; _add_player(id,n,{})
func drop_player(id:int)->void: s_leave.rpc(id)
@rpc("authority","call_local","reliable") func s_leave(id:int)->void:
	if not players.has(id): return
	hud.msg("%s hat das Spiel verlassen"%names[id],5); players[id].queue_free(); players.erase(id); names.erase(id)
	if is_host():
		for i in 2: if crank_by[i]==id: pz.cr[i]=false
		if test_by==id: pz.show=false; _pz()
		story.trip.left(id)

# ---------- Spieler ----------
@rpc("any_peer","call_remote","unreliable_ordered") func p_state(p:Vector3,y:float,pi:float,sp:float,w:int,l:bool,dn:bool,c:Dictionary)->void:
	if running and players.has(sid()) and sid()!=multiplayer.get_unique_id(): players[sid()].net(p,y,pi,sp,w,l,dn,c)
@rpc("any_peer","call_remote","unreliable") func p_anim(n:String)->void: if running and players.has(sid()): players[sid()].anim(n)
@rpc("any_peer","call_local","unreliable") func p_shot(a:Vector3,b:Vector3,n:Vector3,imp:bool)->void:
	if not running: return
	if sid()==multiplayer.get_unique_id(): Sfx.ui("shot",-4)
	else:
		Sfx.at("shot",a,10,120)
	if is_host(): for e in enemies.values(): e.alert(a,75.0*(1.0-0.5*wx.storm))
	var m:=MeshInstance3D.new(); var bx:=BoxMesh.new(); var L:=a.distance_to(b); if L>1.0: bx.size=Vector3(0.012,0.012,minf(L,14)); m.mesh=bx; var mt:=StandardMaterial3D.new(); mt.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color=Color(1,0.85,0.55,0.55); mt.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.material_override=mt; add_child(m); var dr:=(b-a).normalized(); m.look_at_from_position(a+dr*minf(L,14)/2,b,Vector3.UP if absf(dr.y)<0.95 else Vector3.RIGHT); var tw:=create_tween(); tw.set_parallel(); tw.tween_property(m,"global_position",b-dr*minf(L,14)/2,0.06); tw.tween_property(mt,"albedo_color:a",0.0,0.08); tw.chain().tween_callback(m.queue_free)
	if imp: _puff(b,n)
@rpc("any_peer","call_local","unreliable") func p_impact(p:Vector3,n:Vector3,s:String)->void: if running: _puff(p,n); Sfx.at(s,p,-5,22)
func _puff(p:Vector3,n:Vector3)->void:
	var g:=GPUParticles3D.new(); g.one_shot=true; g.amount=16; g.lifetime=0.7; g.explosiveness=1.0; var pm:=ParticleProcessMaterial.new(); pm.direction=n; pm.spread=38; pm.initial_velocity_min=0.8; pm.initial_velocity_max=2.8; pm.gravity=Vector3(0,-5,0); pm.scale_min=0.5; pm.scale_max=1.6; pm.color=Color(0.85,0.88,0.92,0.7); var q:=QuadMesh.new(); q.size=Vector2(0.11,0.11); var m:=StandardMaterial3D.new(); m.albedo_texture=load("res://assets/tex/puff.png"); m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo=true; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; q.material=m; g.process_material=pm; g.draw_pass_1=q; add_child(g); g.global_position=p+n*0.03; g.emitting=true; g.finished.connect(g.queue_free)
@rpc("any_peer","call_local","reliable") func c_revive(id:int)->void: if is_host() and players.has(id): s_revive.rpc_id(id)
@rpc("authority","call_local","reliable") func s_revive()->void: if local: local.revive()
@rpc("authority","call_local","reliable") func s_hurt(a:float,from:Vector3)->void: if local: local.hurt(a*lv().dmg*story.omen.f("glas",1.25),from)
@rpc("authority","call_local","reliable") func s_give(it:Dictionary)->void: if local: local.give(it)
@rpc("authority","call_local","reliable") func s_msg(t:String,sec:float)->void: if running: hud.msg(t,sec)
@rpc("any_peer","call_local","reliable") func c_save_me(d:Dictionary)->void: if is_host() and names.has(sid()): saved_players[names[sid()]]=d

# ---------- Baeume, Beute ----------
@rpc("any_peer","call_local","reliable") func c_chop(i:int,dir:Vector3)->void:
	if not is_host() or forest.gone.has(i) or i<0 or i>=forest.trees.size(): return
	tree_hp[i]=tree_hp.get(i,4 if forest.trees[i][2]<1.0 else 5)-1
	if tree_hp[i]<=0: story.jobs.hit("tree"); s_fell.rpc(i,dir); s_give.rpc_id(sid(),{"wood":randi_range(5,7) if forest.trees[i][3]<4 else 4})
@rpc("authority","call_local","reliable") func s_fell(i:int,dir:Vector3)->void: if running: forest.fell(i,dir)
func roll(tab:String)->Dictionary:
	match tab:
		"start": return {"ammo":8,"bandage":1,"cloth":4}
		"food": return {"food":randi_range(1,3),"cloth":randi_range(0,2)}
		"cloth": return {"cloth":randi_range(3,6),"bandage":randi_range(0,1)}
		"mil": return {"ammo":randi_range(5,10),"bandage":randi_range(0,2),"cloth":randi_range(0,2),"scrap":randi_range(1,3)}
		"wood": return {"wood":randi_range(14,24),"scrap":randi_range(0,2)}
		"air": return {"ammo":randi_range(4,9),"flare":randi_range(1,3),"steel":1 if randf()<0.5 else 0,"scrap":randi_range(1,3)}
		"crypt": return {"steel":5,"ammo":30,"thermos":maxi(1,players.size()),"meal":2,"flare":3}
		"mine": return {"lamp":maxi(1,players.size()),"steel":6,"ammo":24,"molotov":3,"bandage":3}
		"post": return {"steel":8,"ammo":36,"flare":4,"meal":3,"bandage":4,"thermos":1}
		"parka": return {"body3":maxi(2,players.size()),"ammo":40,"scrap":16,"bandage":4}
	return {"scrap":randi_range(4,8),"ammo":randi_range(0,3)}
## Mehr Spieler finden mehr Stoff, Schrott, Patronen und Essen: 50 % je weiterem Spieler
func share(d:Dictionary)->Dictionary:
	for k in ["cloth","scrap","ammo","food"]: if d.has(k): d[k]=roundi(d[k]*(1.0+0.5*(players.size()-1)))
	return d
## Zeichen des Winters: vollere oder leerere Kisten
func more(d:Dictionary,by:float)->Dictionary:
	if by!=1.0: for k in d: d[k]=ceili(d[k]*by) if by>1.0 else roundi(d[k]*by)
	return d
func clean(d:Dictionary)->Dictionary:
	for k in d.keys(): if d[k]<=0: d.erase(k)
	return d
@rpc("authority","call_local","reliable") func s_looted(i:int,on:bool)->void: if running: _mark_looted(i,on)
func _mark_looted(i:int,on:bool)->void:
	if on: looted[i]=true
	else:
		looted.erase(i); boxes.erase("l%d"%i); kept.erase(i); if hud: hud.box_changed("l%d"%i)
	for a in loot_acts[i].find_children("*","Act",true,false): a.hold=0.0 if on else 0.9

# ---------- Behaelter ----------
## Schluessel: l=Fundkiste, e=toter Gegner, s=gebaute Truhe oder abgelegter Beutel. Der Host fuehrt den Inhalt,
## den Rucksack fuehrt jeder Spieler selbst. Wer etwas hineinlegt, hat es vorher aus dem Rucksack genommen.
func box(k:String)->Array:
	if k.begins_with("s"): var s:Structure=structs.get(int(k.substr(1))); return s.items if s else []
	return boxes.get(k,[])
func box_empty(k:String)->bool: return Bag.is_empty(box(k))
func box_there(k:String)->bool:
	var i:=int(k.substr(1))
	match k.left(1):
		"s": return structs.has(i) and structs[i].items.size()>0
		"l": return i>=0 and i<loot_acts.size()
		"e": return enemies.has(i) and enemies[i].dead
	return false
func _slots(a:Variant,ty:String)->Array:
	if not ty in ["chest","sack"]: return []
	return Bag.from_dict(a,Bag.BOX) if a is Dictionary else Bag.clean(a,Bag.BOX)	# Dictionary: Truhen aus 0.2
## Regel "Funde in Kisten"
func rich(d:Dictionary)->Dictionary:
	if lv().loot!=1.0: for k in d: if d[k] is int and d[k]>0: d[k]=maxi(1,roundi(d[k]*float(lv().loot)))
	return d
func open_box(k:String)->void: c_open.rpc_id(1,k)
@rpc("any_peer","call_local","reliable") func c_open(k:String)->void:
	if not is_host() or not box_there(k): return
	var i:=int(k.substr(1)); var by:=sid(); if k.begins_with("l") and orte.locked(i): return
	if k.begins_with("l"):
		if not looted.has(i): boxes[k]=Bag.from_dict(clean(roll(loot_acts[i].get_meta("tab")) if loot_acts[i].get_meta("tab") in ["start","parka","crypt","mine","post"] else share(more(rich(roll(loot_acts[i].get_meta("tab"))),story.omen.boxes()))),Bag.BOX); s_looted.rpc(i,true)
		elif not boxes.has(k): boxes[k]=Bag.empty(Bag.BOX)
	elif k.begins_with("e") and not boxes.has(k):
		boxes[k]=Bag.from_dict(clean(more({"singer":{"steel":12,"ammo":40,"scrap":20,"bandage":4},"ren":{"meat":randi_range(3,5),"cloth":randi_range(2,4)},"wolf":{"meat":randi_range(1,3),"cloth":randi_range(1,2)},"howler":{"cloth":randi_range(1,3),"scrap":randi_range(1,3),"ammo":randi_range(2,5)},"brute":{"steel":randi_range(3,4),"scrap":randi_range(4,8),"ammo":randi_range(6,12)}}.get(enemies[i].kind,{"cloth":randi_range(1,3),"ammo":randi_range(0,3),"scrap":randi_range(0,1),"food":1 if randf()<0.2 else 0}),story.omen.f("wolf",2.0) if enemies[i].kind=="wolf" else 1.0)),Bag.BOX)
	s_box.rpc(k,box(k)); s_open.rpc_id(by,k)
@rpc("authority","call_local","reliable") func s_open(k:String)->void: if running and not local.downed: hud.open_box(k)
@rpc("authority","call_local","reliable") func s_box(k:String,a:Array)->void:
	if not running: return
	var i:=int(k.substr(1))
	if k.begins_with("s"):
		if structs.has(i): structs[i].items=a
	else:
		boxes[k]=a; if k.begins_with("e") and Bag.is_empty(a) and enemies.has(i): enemies[i].looted()
	hud.box_changed(k)
func _box_done(k:String)->void:
	s_box.rpc(k,box(k)); var i:=int(k.substr(1)); if k.begins_with("l") and box_empty(k): kept.erase(i)
	if k.begins_with("s") and structs.has(i) and structs[i].type=="sack" and box_empty(k): s_remove.rpc(i)
## Hineinlegen in Fach to. Liegt dort etwas anderes, kommt es im Tausch ins Rucksackfach back.
@rpc("any_peer","call_local","reliable") func c_put(k:String,to:int,id:String,n:int,back:int)->void:
	if not is_host() or not Game.INFO.has(id) or n<1: return
	var by:=sid(); var a:=box(k) if not k.begins_with("e") else []	# Tote verschwinden, dort nichts lagern
	if a.is_empty(): s_back.rpc_id(by,id,n,back); return
	if to>=0 and to<a.size() and a[to] and a[to].id!=id and back>=0: var o:Dictionary=a[to]; a[to]={}; s_back.rpc_id(by,o.id,o.n,back)
	var r:=Bag.add(a,id,n,to); if r>0: s_back.rpc_id(by,id,r,back)
	if k.begins_with("l"): kept[int(k.substr(1))]=true
	_box_done(k)
@rpc("any_peer","call_local","reliable") func c_take(k:String,from:int,id:String,n:int,to:int)->void:
	if not is_host(): return
	var by:=sid(); var a:=box(k); if from<0 or from>=a.size() or a[from].get("id","")!=id: return
	var g:=Bag.take_at(a,from,n); if g>0: s_back.rpc_id(by,id,g,to); _box_done(k)
@rpc("any_peer","call_local","reliable") func c_shift(k:String,f:int,t:int,id:String,n:int)->void:
	if not is_host(): return
	var a:=box(k); if f>=0 and f<a.size() and a[f].get("id","")==id: Bag.move(a,f,t,n); s_box.rpc(k,a)
@rpc("authority","call_local","reliable") func s_back(id:String,n:int,to:int)->void: if local: local.put(id,n,to); Sfx.ui("pickup",-10)
@rpc("any_peer","call_local","reliable") func c_drop(id:String,n:int,p:Vector3)->void:
	if not is_host() or not Game.INFO.has(id) or n<1 or not p.is_finite(): return
	for s in structs.values():
		if n>0 and s.type=="sack" and s.position.distance_to(p)<1.6: n=Bag.add(s.items,id,n); s_box.rpc("s%d"%s.id,s.items)
	if n>0: var a:=Bag.empty(Bag.BOX); Bag.add(a,id,n); _sack(a,p)
func _sack(a:Array,p:Vector3,own:="")->void: s_build.rpc({"id":next_id,"type":"sack","xf":Transform3D(Basis(Vector3.UP,randf()*TAU),p),"items":a,"label":own})
## Vorraete, die nach dem Tod am Ort liegen bleiben
@rpc("any_peer","call_local","reliable") func c_lost(d:Dictionary,p:Vector3)->void:
	if not is_host() or not p.is_finite(): return
	if not Orte.deep(p): p.y=maxf(p.y,ter.height(p.x,p.z))
	var a:=Bag.empty(Bag.BOX); for k in d: if d[k] is int: Bag.add(a,k,clampi(d[k],0,2000))
	if not Bag.is_empty(a): _sack(a,p,names.get(sid(),"?"))
@rpc("any_peer","call_local","reliable") func c_sort(k:String)->void:
	if not is_host() or not box_there(k): return
	var a:=box(k); if a.is_empty(): return
	var b:=Bag.sorted(a); for i in a.size(): a[i]=b[i]
	s_box.rpc(k,a)
@rpc("any_peer","call_local","reliable") func c_label(id:int,t:String)->void: if is_host() and structs.has(id) and structs[id].type in ["chest","sign"]: s_label.rpc(id,t.strip_edges().left(24))
@rpc("authority","call_local","reliable") func s_label(id:int,t:String)->void: if structs.has(id): structs[id].set_label(t)
# Nahe Truhen: naechste zuerst
## Die Ladeflaeche der Raupe zaehlt erst unterwegs mit, damit zu Hause niemand den Reisevorrat verheizt
func _near(s:Structure)->bool: return s.type=="chest" and (s.id!=story.state.get("cargo",0) or story.trip.away())
func near_chests(p:Vector3,r:=NEAR)->Array:
	var a:=[]; for s in structs.values(): if _near(s) and s.position.distance_to(p)<r: a.append(s)
	a.sort_custom(func(x:Structure,y:Structure)->bool: return x.position.distance_squared_to(p)<y.position.distance_squared_to(p)); return a
func near_count(p:Vector3,id:String)->int:
	var n:=0; for s in structs.values(): if _near(s) and s.position.distance_to(p)<NEAR: n+=Bag.count(s.items,id)
	return n
## Nimmt aus nahen Truhen, liefert die geaenderten
func near_take(p:Vector3,c:Dictionary,r:=NEAR)->Array:
	var o:=[]
	for s in near_chests(p,r):
		for k in c: if c[k]>0: var g:=Bag.take(s.items,k,c[k]); c[k]-=g; if g>0 and not o.has(s): o.append(s)
	return o
@rpc("any_peer","call_local","reliable") func c_use(c:Dictionary,p:Vector3)->void:
	if is_host(): for s in near_take(p,c.duplicate(),NEAR+3.0): s_box.rpc("s%d"%s.id,s.items)
@rpc("any_peer","call_local","reliable") func c_stash(d:Dictionary,p:Vector3)->void:
	if not is_host(): return
	var by:=sid(); var ch:=near_chests(p,NEAR+3.0); var t:=PackedStringArray(); var used:={}
	for id in d:
		if not Game.INFO.has(id) or int(d[id])<1: continue
		var n:int=d[id]; var had:=ch.filter(func(s:Structure)->bool: return Bag.count(s.items,id)>0)
		for s in had:
			var r:=Bag.add(s.items,id,n); if r<n: used[s]=true
			n=r
		if n<d[id]: t.append("%d %s"%[d[id]-n,Bag.title(id)])
		if n>0: s_back.rpc_id(by,id,n,-1)
	for s in used: s_box.rpc("s%d"%s.id,s.items)
	s_toast.rpc_id(by,"Eingelagert: "+", ".join(t) if t.size() else "Die Truhen sind voll.")
## Gegenstueck: Fehlendes aus nahen Truhen in den Rucksack
@rpc("any_peer","call_local","reliable") func c_fill(d:Dictionary,p:Vector3)->void:
	if not is_host(): return
	var by:=sid(); var want:={}; for id in d: if Game.INFO.has(id) and d[id] is int and d[id]>0: want[id]=mini(d[id],200)
	var rest:=want.duplicate(); for s in near_take(p,rest,NEAR+3.0): s_box.rpc("s%d"%s.id,s.items)
	var t:=PackedStringArray(); for id in want: var g:int=want[id]-rest[id]; if g>0: s_back.rpc_id(by,id,g,-1); t.append("%d %s"%[g,Bag.title(id)])
	s_toast.rpc_id(by,"Aufgefüllt: "+", ".join(t) if t.size() else "In den nahen Truhen ist nichts davon.")
@rpc("authority","call_local","reliable") func s_toast(t:String)->void: if running: hud.toast(t)

# ---------- Bauen ----------
## Rasterlogik fuer Vorschau und Host-Pruefung: liefert [Transform, Fehlertext]
func snap(ty:String,p:Vector3,yaw:float,hit:Dictionary)->Array:
	var err:=""; var xf:=Transform3D(Basis(Vector3.UP,yaw),p); var bases:=[]
	for s in structs.values(): if s.type in ["foundation","roof"] and s.position.distance_to(p)<8.0: bases.append(s)
	match ty:
		"foundation":
			var best:Structure=null; var bd:=4.6
			for s in bases: if s.type=="foundation": var l:Vector3=s.transform.affine_inverse()*p; var dd:=Vector2(l.x,l.z).length(); if dd<bd and absf(l.y)<2.5: bd=dd; best=s
			if best:
				var l:Vector3=best.transform.affine_inverse()*p; var c:=Vector3(roundf(l.x/3.0),0,roundf(l.z/3.0)); if c==Vector3.ZERO: c=Vector3(signf(l.x),0,0) if absf(l.x)>absf(l.z) else Vector3(0,0,signf(l.z))
				xf=best.transform*Transform3D(Basis(),c*3.0)
			else:
				var m:=-1e9; for x in [-1.5,0.0,1.5]: for z in [-1.5,0.0,1.5]: var q:=xf*Vector3(x,0,z); m=maxf(m,ter.height(q.x,q.z))
				xf.origin.y=m+0.12
			var lo:=1e9; var hi2:=-1e9
			for x in [-1.5,1.5]: for z in [-1.5,1.5]: var q:=xf*Vector3(x,0,z); var h:=ter.height(q.x,q.z); lo=minf(lo,h); hi2=maxf(hi2,h)
			if xf.origin.y-lo>2.1: err="Gelände zu steil"
			elif hi2>xf.origin.y+0.25:
				err="Boden steht zu hoch"
			for k in Terrain.PADS: if k in ["cabin","station"] and Vector2(xf.origin.x,xf.origin.z).distance_to(Terrain.PADS[k][0])<(6.5 if k=="cabin" else 13.5): err="Zu nah am Gebäude"
			for i in forest.bodies: var t:Vector3=xf.affine_inverse()*forest.trees[i][0]; if absf(t.x)<1.75 and absf(t.z)<1.75 and absf(t.y)<4: err="Hier steht ein Baum"; break
		"wall","window","door":
			var bd:=2.6; var found:=false
			for s in bases:
				for k in 4:
					var e:Transform3D=s.transform*Transform3D(Basis(Vector3.UP,k*PI/2),Basis(Vector3.UP,k*PI/2)*Vector3(0,0,1.5)); var dd:=e.origin.distance_to(p)+(0.0 if absf(e.origin.y-p.y)<1.5 else 1.5)
					if dd<bd: bd=dd; xf=e; found=true
			if not found: err="Braucht ein Fundament oder eine Decke"
		"roof","slope":
			var bd:=4.5; var found:=false
			for s in bases:
				for c in [Vector3.ZERO,Vector3(3,0,0),Vector3(-3,0,0),Vector3(0,0,3),Vector3(0,0,-3)]:
					var e:Transform3D=s.transform*Transform3D(Basis(),c+Vector3(0,3.0,0)); var dd:=Vector2(e.origin.x-p.x,e.origin.z-p.z).length()+absf(e.origin.y-1.5-p.y)*0.35
					if dd<bd and _wall_under(e): bd=dd; xf=e; found=true
			if not found: err="Braucht mindestens eine Wand darunter"
			elif ty=="slope": xf=_quarter(xf,yaw)
		"stairs":
			var bd:=2.4; var found:=false
			for s in bases:
				var dd:float=s.position.distance_to(p); if dd<bd: bd=dd; xf=_quarter(s.transform,yaw); found=true
			if not found: err="Braucht ein Fundament oder eine Decke"
		"palisade","gate":
			if absf(p.y-ter.height(p.x,p.z))>1.2: err="Nur auf dem Erdboden"
			var bd:=1.5
			for s in structs.values():
				if _cls(s.type)!="fence" or s.position.distance_to(p)>5.0: continue
				for e in [-1.5,1.5]:
					var q:Vector3=s.transform*Vector3(e,0,0); var c:=q+(xf.basis.x*1.5 if xf.basis.x.dot(p-q)>0 else xf.basis.x*-1.5); var dd:=Vector2(c.x-p.x,c.z-p.z).length()
					if dd<bd: bd=dd; xf.origin=Vector3(c.x,0,c.z)
			var a:=xf*Vector3(-1.2,0,0); var b:=xf*Vector3(1.2,0,0); var ha:=ter.height(a.x,a.z); var hb:=ter.height(b.x,b.z); xf.origin.y=(ha+hb)/2.0
			if absf(ha-hb)>1.5 or ter.is_ice(xf.origin.x,xf.origin.z): err="Gelände zu steil" if absf(ha-hb)>1.5 else "Auf dem Eis hält das nicht"
			for i in forest.bodies: var t:Vector3=xf.affine_inverse()*forest.trees[i][0]; if absf(t.x)<1.6 and absf(t.z)<0.4 and absf(t.y)<4: err="Hier steht ein Baum"; break
		_:
			if hit.is_empty() or hit.normal.y<0.75: err="Braucht ebenen Boden"
			for s in structs.values(): if not _cls(s.type) in ["foundation","roof","wall","fence","sack"] and s.position.distance_to(p)<(0.9 if ty in ["lantern","torch","baro","sign"] or s.type in ["torch","baro","sign"] else 1.05): err="Kein Platz"
	for s in structs.values(): if s.position.distance_to(xf.origin)<0.35 and _cls(s.type)==_cls(ty): err="Hier steht schon etwas"
	return [xf,err]
func _cls(t:String)->String: return {"window":"wall","door":"wall","slope":"roof","palisade":"fence","gate":"fence"}.get(t,t)
## auf 90 Grad gerundete Drehung im Raster des Bauteils darunter
func _quarter(b:Transform3D,yaw:float)->Transform3D: return b*Transform3D(Basis(Vector3.UP,roundf((yaw-b.basis.get_euler().y)/(PI/2))*PI/2),Vector3.ZERO)
func _wall_under(e:Transform3D)->bool:
	for s in structs.values():
		if _cls(s.type)=="wall": var l:Vector3=e.affine_inverse()*s.position; if absf(l.y+3.0)<0.3 and maxf(absf(l.x),absf(l.z))<1.7: return true
	return false
@rpc("any_peer","call_local","reliable") func c_build(ty:String,xf:Transform3D)->void:
	if not is_host() or not Build.ORDER.has(ty): return
	for s in structs.values(): if s.position.distance_to(xf.origin)<0.35 and _cls(s.type)==_cls(ty): s_give.rpc_id(sid(),Build.DEFS[ty].cost); return
	if structs.size()>1500: s_give.rpc_id(sid(),Build.DEFS[ty].cost); s_msg.rpc_id(sid(),"Baulimit erreicht",3); return
	s_build.rpc({"id":next_id,"by":sid(),"type":ty,"xf":xf,"fuel":{"campfire":300.0,"torch":600.0}.get(ty,0.0)})
@rpc("authority","call_local","reliable") func s_build(d:Dictionary)->void: if running: _add_struct(d.type,d.xf,d); if d.type=="slope": slopes(); Sfx.at("pickup" if d.type=="sack" else "build",d.xf.origin,-5,24)
@rpc("any_peer","call_local","reliable") func c_demolish(id:int)->void: if is_host(): _demolish(id,sid())
func _demolish(id:int,by:int)->void:
	if not structs.has(id): return
	var s:Structure=structs[id]; var b:={}; var part:=1.0 if s.fresh() else 0.5; for k in Build.DEFS[s.type].cost: b[k]=int(ceil(Build.DEFS[s.type].cost[k]*part))
	var c:=Bag.totals(s.items); for k in c: b[k]=b.get(k,0)+c[k]
	s_give.rpc_id(by,clean(b)); s_remove.rpc(id)
## Das zuletzt selbst gebaute Teil zuruecknehmen, solange es frisch ist
@rpc("any_peer","call_local","reliable") func c_undo()->void:
	if not is_host(): return
	var best:=0; for s in structs.values(): if s.by==sid() and s.fresh() and s.id>best: best=s.id
	if best>0: _demolish(best,sid())
	else: s_toast.rpc_id(sid(),"Nichts Frisches zum Zurücknehmen.")
@rpc("authority","call_local","reliable") func s_remove(id:int)->void:
	if structs.has(id): if structs[id].type!="sack": Sfx.at("chop1",structs[id].position,-3,24,0.7)
	if structs.has(id): var sl:bool=structs[id].type=="slope"; structs[id].queue_free(); structs.erase(id); hud.box_changed("s%d"%id); if sl: slopes()
func hurt_struct(id:int,a:float)->void:
	if not structs.has(id): return
	structs[id].hp-=a; p_impact.rpc(structs[id].position+Vector3(0,1.2,0),Vector3.UP,"chop%d"%(randi()%3)); s_hp.rpc(id,structs[id].hp); if structs[id].hp<=0: var it:Array=structs[id].items; var at:Vector3=structs[id].position; s_remove.rpc(id); if not Bag.is_empty(it): _sack(it,at)
@rpc("authority","call_local","reliable") func s_hp(id:int,h:float)->void: if structs.has(id): structs[id].hp=h
## Ausbessern: 1 Holz fuer 40 % des Zustands
@rpc("any_peer","call_local","reliable") func c_repair(id:int)->void:
	if not is_host() or not structs.has(id): return
	var s:Structure=structs[id]; var full:float=Build.DEFS[s.type].hp; s_hp.rpc(id,minf(full,s.hp+full*0.4)); p_impact.rpc(s.position+Vector3(0,1.0,0),Vector3.UP,"build")
## Alles Beschaedigte im Umkreis, soweit das bezahlte Holz reicht
@rpc("any_peer","call_local","reliable") func c_repair_all(p:Vector3,wood:int)->void:
	if not is_host(): return
	for s in damaged(p): if wood>0: var n:=mini(wood,Build.repair_cost(s)); wood-=n; var full:float=Build.DEFS[s.type].hp; s_hp.rpc(s.id,minf(full,s.hp+full*0.4*n)); p_impact.rpc(s.position+Vector3(0,1.0,0),Vector3.UP,"build")
	if wood>0: s_give.rpc_id(sid(),{"wood":wood})
func damaged(p:Vector3)->Array: return structs.values().filter(func(s:Structure)->bool: return s.type!="sack" and s.position.distance_to(p)<9.0 and s.hp<Build.DEFS[s.type].hp-0.5)
## Giebeldreiecke nur dort zeigen, wo keine Dachschraege anschliesst
func slopes()->void:
	var a:=structs.values().filter(func(s:Structure)->bool: return s.type=="slope")
	for s in a: for k in s.sides.size(): var q:Vector3=s.transform*Vector3(3.0 if k else -3.0,0,0); s.sides[k].visible=not a.any(func(o:Structure)->bool: return o.position.distance_to(q)<0.4 and o.basis.z.dot(s.basis.z)>0.9)
@rpc("any_peer","call_local","reliable") func c_door(id:int)->void: if is_host() and structs.has(id): s_door.rpc(id,not structs[id].open)
@rpc("authority","call_local","reliable") func s_door(id:int,o:bool)->void: if structs.has(id): structs[id].set_open(o)
@rpc("any_peer","call_local","reliable") func c_fuel(id:int)->void: if is_host() and structs.has(id): s_fuel.rpc(id,minf(FUEL_MAX,structs[id].fuel+WOOD_BURN.get(structs[id].type,0.0)))
@rpc("authority","call_local","reliable") func s_fuel(id:int,f:float)->void: if structs.has(id): structs[id].set_fuel(f)

# ---------- Gegner ----------
func _mk_enemy(id:int,p:Vector3,k:="husk")->Enemy: var e:=Enemy.make(id,p,k); e.hp*=(1.0+0.15*story.state.get("winter",0))*(lv().hp*story.omen.f("reich",1.25) if not k in ["ren","heim"] else 1.0); add_child(e); enemies[id]=e; next_e=maxi(next_e,id+1); return e
@rpc("authority","call_local","reliable") func s_espawn(id:int,p:Vector3,k:String)->void: if running and not enemies.has(id): _mk_enemy(id,p,k)
@rpc("authority","call_remote","unreliable_ordered") func s_epos(a:PackedFloat32Array)->void:
	if not running: return
	for i in a.size()/5: var e:Enemy=enemies.get(int(a[i*5])); if e: e.net_pos=Vector3(a[i*5+1],a[i*5+2],a[i*5+3]); e.net_yaw=a[i*5+4]
@rpc("authority","call_local","reliable") func e_anim(id:int,n:String)->void: if enemies.has(id) and not enemies[id].dead: enemies[id].anim(n)
@rpc("authority","call_local","reliable") func e_die(id:int)->void:
	if not enemies.has(id) or enemies[id].dead: return
	enemies[id].die(); if is_host(): story.state.kills+=1; story.jobs.hit(enemies[id].kind); story.legend.fell(enemies[id]); if enemies[id].kind=="heim": story.dawn.hurt_one()
	if is_host(): get_tree().create_timer(90).timeout.connect(func()->void: if is_host() and enemies.has(id): s_egone.rpc(id))
@rpc("authority","call_local","reliable") func s_egone(id:int)->void: if enemies.has(id): enemies[id].queue_free(); enemies.erase(id); boxes.erase("e%d"%id); hud.box_changed("e%d"%id)
@rpc("any_peer","call_local","reliable") func c_hit(id:int,dmg:float,dir:Vector3)->void: if is_host() and enemies.has(id): enemies[id].take(clampf(dmg,0,250),dir,sid())
@rpc("authority","call_remote","unreliable_ordered") func s_npc(a:PackedVector3Array)->void: if running: story.rescue.got(a)
@rpc("authority","call_local","unreliable_ordered") func s_dog(p:Vector3,k:int)->void: if running: story.dog.got(p,k)
## Fahrt der Raupe, vom Fahrer an alle
@rpc("any_peer","call_remote","unreliable_ordered") func p_raupe(x:float,z:float,ry:float,v:float)->void: if running: story.trip.net(sid(),x,z,ry,v)
func alive()->int:
	var n:=0
	for e in enemies.values():
		n+=0 if e.dead or Orte.deep(e.position) or e.sleep or e.kind in ["ren","heim"] else 1
	return n
func spawn_enemy(p:Vector3,hunt_p:=Vector3.ZERO,k:="husk")->Enemy:
	p.y=ter.height(p.x,p.z)+0.15; var id:=next_e; s_espawn.rpc(id,p,k); if hunt_p!=Vector3.ZERO: enemies[id].alert(hunt_p,999)
	return enemies[id]
## mix: Arten der Reihe nach. dir>=0: alle aus einer Richtung (Bogenmass)
func spawn_near(target_p:Vector3,n:int,hunt:bool,rmin:=42.0,rmax:=62.0,mix:=[],dir:=-1.0)->void:
	for i in n:
		for tr in 12:
			var a:=randf()*TAU if dir<0 else dir+randf_range(-0.35,0.35)*(1.0+tr*0.25); var p:=target_p+Vector3(cos(a),0,sin(a))*randf_range(rmin,rmax); if Vector2(p.x,p.z).length()>185 or not forest.free_spot(Vector2(p.x,p.z),-3.0) or ter.normal(p.x,p.z).y<0.8: continue
			var ok:=true; for q in players.values(): if q.position.distance_to(p)<30: ok=false
			for s in structs.values(): if s.type!="sack" and s.position.distance_to(p)<14: ok=false; break
			if ok: spawn_enemy(p,target_p if hunt else Vector3.ZERO,mix[i%mix.size()] if mix.size() else "husk"); break
func _spawner(d:float)->void:
	spawn_t-=d; if spawn_t>0: return
	spawn_t=20.0; var night:=wx.dayl<0.3; var cap:=(9 if not night else 14)+players.size()*2
	if day==1 and wx.hour<10.0: cap=5
	if alive()<cap:
		var c:=[Vector2(-78,-98),Vector2(96,92),Vector2(112,-70),Vector2(-60,70),Vector2(40,-110),Vector2(-130,-20),Vector2(20,130)]; var q:Vector2=c[randi()%c.size()]; _roam(Vector3(q.x,0,q.y))
	_herd()
	if night and not night_wave: night_wave=true; story.nights.wave(2+players.size()+mini(day,5))
	if not night: night_wave=false
## Hoechstens eine Herde im Tal, nie in Sichtweite auftauchen lassen
func _herd()->void:
	if enemies.values().any(func(e:Enemy)->bool: return e.kind=="ren" and not e.dead) or randf()<0.65: return
	for tr in 10:
		var a:=randf()*TAU; var c:=Vector2(cos(a),sin(a))*randf_range(45,135); if ter.is_ice(c.x,c.y) or not forest.free_spot(c,2.0) or players.values().any(func(q:Player)->bool: return q.position.distance_to(ter.at(c.x,c.y))<65.0): continue
		spawn_near(ter.at(c.x,c.y),3+randi()%2,false,1.0,9.0,["ren"]); return
func _wave(t:String,n:int,mix:=[])->void:
	n+=story.state.get("winter",0); if story.heart.quiet() or story.dawn.freed(): n=ceili(n*0.5)
	if lv().num<=0.0: return
	n=maxi(1,roundi(n*lv().num))
	var ps:=players.values(); if ps.is_empty(): return
	# Alle kommen aus einer Richtung, die man vorher hoert
	ps=ps.filter(func(q:Player)->bool: return not Orte.deep(q.position)); if ps.is_empty(): return	# unter Tage findet sie niemand
	var at:Vector3=ps[randi()%ps.size()].position; var a:float=orte.post.take_dir(); var from:=at+Vector3(cos(a),0,sin(a))*50.0
	s_msg.rpc("%s Aus %s."%[t,["Osten","Südosten","Süden","Südwesten","Westen","Nordwesten","Norden","Nordosten"][int(round(a/(TAU/8)))%8]],7); s_far.rpc(from)
	await get_tree().create_timer(6.0).timeout
	if is_host(): spawn_near(at,n,true,42.0,62.0,mix if mix.size() else _mix(),a)
@rpc("authority","call_local","reliable") func s_far(p:Vector3)->void: if running: Sfx.at("growl1",p+Vector3(0,3,0),6,150,0.6)
## Welche Arten nachts kommen, haengt vom Tag ab
func _mix()->Array:
	if day<=1: return ["husk"]
	if day==2: return ["husk","wolf","wolf","husk"]
	if day<=4: return ["husk","howler","husk","wolf","wolf"]
	return ["brute","husk","wolf","howler","wolf","husk","husk","husk"]
func _roam(p:Vector3)->void:
	var x:=randf()
	if day>=2 and x<0.28: spawn_near(p,2+randi()%2,false,2,24,["wolf"])
	elif day>=2 and x<0.42: spawn_near(p,2,false,2,24,["howler","husk"])
	else: spawn_near(p,2,false,2,24)
## Naechstes Feuer im Umkreis r, sonst Vector3.ZERO
func fire_near(p:Vector3,r:float)->Vector3:
	var b:=Vector3.ZERO
	for s in structs.values(): if s.fuel>0 and s.type in ["campfire","torch"] and s.position.distance_to(p)<r: r=s.position.distance_to(p); b=s.position
	for t in thrown.values(): if t.lit and t.position.distance_to(p)<r: r=t.position.distance_to(p); b=t.position
	var q=story.fire_near(p,r); return q if q!=Vector3.ZERO else b
func warm(p:Vector3)->float:
	var h=maxf(story.heat(p),orte.heat(p))
	for t in thrown.values(): h=maxf(h,t.heat(p))
	return h
func e_scream(e:Enemy)->void:
	e_anim.rpc(e.id,"!howl"); if e.kind=="singer": story.heart.call_up(e.position)
	for q in players.values(): if not q.downed and q.position.distance_to(e.position)<Enemy.SCREAM_R and not e.ray(e.position+Vector3(0,1.6,0),q.position+Vector3(0,1.4,0)): s_chill.rpc_id(q.pid)
	for o in enemies.values(): if o!=e and o.kind!="ren": o.alert(players[e.tgt].position if players.has(e.tgt) else e.position,60.0,e.position)
@rpc("authority","call_local","reliable") func s_chill()->void: if local: local.chill()
@rpc("authority","call_local","reliable") func e_burn(id:int,t:float)->void: if running and enemies.has(id): enemies[id].show_burn(t)
@rpc("authority","call_local","reliable") func e_sleep(id:int)->void: if running and enemies.has(id): enemies[id].freeze(true)
@rpc("authority","call_local","reliable") func e_wake(id:int)->void: if running and enemies.has(id): enemies[id].freeze(false)

# ---------- Wurfgegenstaende und Fallen ----------
@rpc("any_peer","call_local","reliable") func c_throw(k:String,p:Vector3,v:Vector3)->void:
	if is_host() and k in Thrown.KINDS and p.is_finite() and v.is_finite(): s_throw.rpc(next_t,k,p,v.limit_length(22),sid()); next_t+=1
@rpc("authority","call_local","reliable") func s_throw(id:int,k:String,p:Vector3,v:Vector3,by:=0)->void:
	if running: next_t=maxi(next_t,id+1); var t:=Thrown.new(); t.id=id; t.kind=k; t.by=by; t.vel=v; t.position=p; add_child(t); thrown[id]=t
@rpc("authority","call_local","reliable") func s_snowed(who:int,by:int)->void:
	if not running: return
	if is_host(): story.chron.hit("snow")
	if local.pid==who: local.recoil=0.06; hud.toast("Schneeball von %s!"%names.get(by,"irgendwem"))
	elif local.pid==by: hud.toast("Treffer! %s hat Schnee im Kragen."%names.get(who,"Jemand"))
@rpc("authority","call_local","reliable") func s_burst(id:int,p:Vector3)->void: if thrown.has(id): thrown[id].burst(p)
var trap_t:=0.0
func _traps(d:float)->void:
	trap_t-=d; if trap_t>0: return
	trap_t=0.15
	for s in structs.values():
		if s.type!="trap" or s.open: continue
		for e in enemies.values():
			if e.dead or e.sleep or Vector2(e.position.x-s.position.x,e.position.z-s.position.z).length()>0.7 or absf(e.position.y-s.position.y)>1.0: continue
			s_door.rpc(s.id,true); e.root_t=3.5; e.take(75.0,Vector3.ZERO,e.tgt); break

# ---------- Schlafen ----------
var sleepers:={}
@rpc("any_peer","call_local","reliable") func c_sleep(on:bool)->void:
	if not is_host(): return
	if on: sleepers[sid()]=true
	else: sleepers.erase(sid())
	if not on: return
	var need:=0; var got:=0
	for q in players.values(): need+=1; got+=1 if sleepers.has(q.pid) else 0
	if got<need: s_msg.rpc("%d von %d schlafen. Die Nacht vergeht, wenn alle liegen."%[got,need],5); return
	sleepers.clear(); var h:=fposmod(7.6-wx.hour,24.0); if wx.hour+h>=24.0: day+=1; _new_day()
	wx.hour=7.6; night_wave=false; storm_in=maxf(90.0,storm_in-h*40.0); if storm_left>0: storm_left=1.0
	for s in structs.values(): if s.fuel>0: s_fuel.rpc(s.id,maxf(0.0,s.fuel-h*22.0))
	s_time.rpc(wx.hour,wx.storm_t,wx.temp,day); s_awake.rpc()
@rpc("authority","call_local","reliable") func s_awake()->void: if local: local.wake_up()
# ---------- Raetsel ----------
var crank_by:=[0,0]
var test_by:=0
func new_pattern()->void:
	var o:int=pz.pattern
	while pz.pattern==o or pz.pattern in [0,63]: pz.pattern=randi_range(1,62)
func _pz()->void: s_pz.rpc(pz)
@rpc("authority","call_local","reliable") func s_pz(d:Dictionary)->void:
	if not running: return
	if not multiplayer.is_server():
		if d.powered and not pz.powered: Sfx.at("power",st.position+Vector3(3,1,-6),6,40)
		if d.alarm>0 and pz.alarm<=0: Sfx.at("alarm",st.position+Vector3(0,3,2),6,60)
		pz=d
	st.refresh()
@rpc("any_peer","call_local","reliable") func c_crank(i:int,on:bool)->void:
	if not is_host() or pz.gate_open or i<0 or i>1: return
	if on:
		crank_by[i]=sid(); pz.cr[i]=true
		if players.size()==1:
			solo_cr[i]=16.0
	elif crank_by[i]==sid() and players.size()>1:
		pz.cr[i]=false
	_pz()
@rpc("any_peer","call_local","reliable") func c_test(on:bool)->void:
	if not is_host() or pz.powered: return
	if on:
		test_by=sid(); pz.show=true
		if players.size()==1:
			solo_show=12.0
	elif players.size()>1:
		pz.show=false
	s_sound.rpc("breaker",st.position+Vector3(-7,1,2)); _pz()
@rpc("authority","call_local","unreliable") func s_sound(n:String,p:Vector3)->void: if running: Sfx.at(n,p,2,25)
@rpc("any_peer","call_local","reliable") func c_breaker(i:int)->void:
	if not is_host() or pz.powered or i<0 or i>5: return
	pz.brk^=1<<i; s_sound.rpc("breaker",st.position+Vector3(7,1.6,1+i*0.4)); _pz()
## Bitte an die Story (siehe story.gd) und ihr neuer Stand fuer alle
@rpc("any_peer","call_local","reliable") func c_story(w:String,v:Variant=null)->void: if is_host(): story.ask(w,v,sid())
@rpc("authority","call_local","reliable") func s_story(d:Dictionary,ev:String,v:Variant)->void: if running: story.apply(d,ev,v)
## Bitte an die Orte (siehe orte.gd)
@rpc("any_peer","call_local","reliable") func c_orte(w:String,v:Variant=null)->void: if is_host(): orte.ask(w,v,sid())
@rpc("authority","call_local","reliable") func s_orte(d:Dictionary,ev:String,v:Variant)->void: if running: orte.apply(d,ev,v)
@rpc("any_peer","call_local","reliable") func c_main()->void:
	if not is_host() or pz.powered: return
	if pz.brk==pz.pattern: pz.powered=true; pz.show=false; Sfx.at("power",st.position+Vector3(3,1,-6),6,40); s_msg.rpc("Strom ist da. Das Lager ist offen.",6)
	else:
		pz.alarm=14.0; new_pattern(); Sfx.at("alarm",st.position+Vector3(0,3,2),6,60); s_msg.rpc("Falsche Folge! Alarm! Die Schaltfolge hat sich geändert.",6); spawn_near(st.position+Vector3(0,0,14),2,true,24,42)
	_pz()
func _puzzle(d:float)->void:
	if pz.alarm>0: pz.alarm-=d; if pz.alarm<=0: _pz()
	if players.size()==1:
		for i in 2: if solo_cr[i]>0: solo_cr[i]-=d; if solo_cr[i]<=0: pz.cr[i]=false; _pz()
		if solo_show>0: solo_show-=d; if solo_show<=0: pz.show=false; _pz()
	if not pz.gate_open:
		var o:float=pz.gate; pz.gate=clampf(pz.gate+(d/7.0 if pz.cr[0] and pz.cr[1] else -d/5.0),0,1)
		if pz.gate>=1.0: pz.gate_open=true; pz.cr=[false,false]; s_msg.rpc("Das Tor ist offen.",4); _pz()
		elif o!=pz.gate and fmod(Time.get_ticks_msec()/1000.0,0.2)<d:
			s_gate.rpc(pz.gate)
@rpc("authority","call_remote","unreliable_ordered") func s_gate(g:float)->void: pz.gate=g

# ---------- Takt ----------
@rpc("authority","call_remote","unreliable_ordered") func s_time(h:float,stm:float,t:float,dy:int)->void: if running: wx.hour=h; wx.storm_t=stm; wx.temp=t; day=dy
func _process(d:float)->void:
	if not running: return
	if local:
		save_t-=d
		if save_t<=0:
			bak_t-=15.0; if bak_t<=0 and is_host(): bak_t=600.0; Game.backup()
			save_t=15.0; c_save_me.rpc_id(1,local.data()); if is_host(): save_game()
	wx.hour+=d*(1.0/60.0/float(lv().day) if wx.dayl>0.05 else 1.0/36.0)
	if not is_host(): return
	if wx.hour>=24: wx.hour-=24; day+=1; _new_day()
	if story.trip.away(): story.trip.climate(d)
	else: _weather(d)
	_step(d)
func _weather(d:float)->void:
	if storm_left>0:
		storm_left-=d
		if storm_left<=0:
			wx.storm_t=0.0; storm_in=randf_range(420,780)*float(lv().storm); warned=false; s_msg.rpc("Der Sturm lässt nach.",4)
			if story.omen.is_("sturm"): story.state.dday=-9	# der naechste Abwurf kommt sofort
	elif story.omen.is_("klar"): storm_in=1000.0; wx.storm_t=0.0
	else:
		storm_in-=d*story.omen.f("sturm",2.0)
		if storm_in<35 and not warned: warned=true; wx.storm_t=0.25; s_msg.rpc("Der Wind dreht. Ein Schneesturm zieht auf, sucht Schutz!",7)
		if storm_in<=0: storm_left=randf_range(150,240); wx.storm_t=1.0; if randf()<0.6: _wave("Im Sturm bewegt sich etwas …",1+players.size())
	wx.temp=lerpf(-23.0,-12.0,wx.dayl)-8.0*wx.storm-minf(day-1,6)*1.0-2.0*story.state.get("winter",0)+story.nights.cold()+story.omen.temp()
	tick-=d; if tick<=0: tick=1.0; s_time.rpc(wx.hour,wx.storm_t,wx.temp,day)
func _step(d:float)->void:
	# Feuer
	fuel_t-=d
	for s in structs.values(): if s.fuel>0: s.fuel-=d*(0.75 if story.jobs.up("kohle") else 1.0)*story.omen.f("harz",0.667)*(1.0+(0.4*wx.storm if s.type=="campfire" else 0.0)); if s.fuel<=0: s_fuel.rpc(s.id,0.0)
	if fuel_t<=0: fuel_t=5.0; for s in structs.values(): if s.fuel>0: s_fuel.rpc(s.id,s.fuel)
	story.tick(d); _traps(d)
	if not story.trip.away(): _puzzle(d); if not Game.args.has("nospawn"): _spawner(d)
	etick-=d
	if etick<=0:
		etick=0.1; var a:=PackedFloat32Array(); for e in enemies.values(): if not e.dead: a.append_array([e.id,e.position.x,e.position.y,e.position.z,e.rotation.y])
		if a.size() and players.size()>1: s_epos.rpc(a)

## Neuer Tag: Fundkisten fuellen sich, ausser jemand lagert dort etwas. Weit weg von Basen wachsen Baeume nach.
func _new_day()->void:
	story.rescue.daily(); story.chron.hit("day"); orte.finds.daily()
	for i in looted.keys(): if loot_acts[i].get_meta("tab") not in ["parka","crypt","mine","post"] and not kept.has(i) and randf()<0.6: s_looted.rpc(i,false)
	var g:=[]
	for i in forest.gone:
		var p:Vector3=forest.trees[i][0]; if randf()>0.15 or story.cleared.has(i): continue
		if structs.values().any(func(s:Structure)->bool: return s.type!="sack" and s.position.distance_to(p)<12.0) or players.values().any(func(q:Player)->bool: return q.position.distance_to(p)<25.0): continue
		g.append(i); tree_hp.erase(i)
	if g: s_grow.rpc(g)
@rpc("authority","call_local","reliable") func s_grow(a:Array)->void: if running: for i in a: forest.grow(i)
# ---------- Mitspieler-Status und Markierungen ----------
@rpc("any_peer","call_remote","unreliable_ordered") func p_vitals(h:float,b:float)->void: if running and players.has(sid()) and sid()!=multiplayer.get_unique_id(): players[sid()].hp=h; players[sid()].body=b
@rpc("any_peer","call_local","reliable") func p_mark(p:Vector3,foe:bool)->void:
	if not running or not p.is_finite() or not names.has(sid()): return
	hud.marks["ping%d"%sid()]={"pos":p+Vector3(0,0.4,0),"color":Color(1.0,0.35,0.25) if foe else Color(1.0,0.85,0.4),"text":("Gegner! " if foe else "")+names[sid()],"left":14.0}; Sfx.ui("empty",-14,1.3)

## Wegpunkt aus der Karte: bleibt, bis er versetzt oder weggenommen wird
@rpc("any_peer","call_local","reliable") func p_way(p:Vector3,on:bool)->void:
	if not running or not p.is_finite() or not names.has(sid()): return
	var k:="way%d"%sid(); if on: hud.marks[k]={"pos":p,"color":Color(1.0,0.72,0.30),"text":"Wegpunkt" if players.size()<2 else "Wegpunkt "+names[sid()]}
	else: hud.marks.erase(k)
	Sfx.ui("empty",-14,1.2)

# ---------- Notizen auf der Karte, Schwierigkeit, Schreiben ----------
var notes:=[]	## [{"p":Vector2,"t":String}], fuer alle, im Spielstand
@rpc("any_peer","call_local","reliable") func c_note(p:Vector2,t:String)->void:
	if not is_host() or not p.is_finite(): return
	t=t.strip_edges().left(28); if t!="": notes.append({"p":p,"t":t}); notes=notes.slice(-40)
	else:
		var bd:=9.0; var bi:=-1; for i in notes.size(): if notes[i].p.distance_to(p)<bd: bd=notes[i].p.distance_to(p); bi=i
		if bi>=0: notes.remove_at(bi)
	s_notes.rpc(notes)
@rpc("authority","call_local","reliable") func s_notes(a:Array)->void: if running: notes=a
## Wetterstation: naechster Sturm und Nachttemperatur
@rpc("any_peer","call_local","reliable") func c_forecast()->void:
	if not is_host(): return
	var t:="Der Sturm tobt noch etwa %d min."%ceili(storm_left/60.0) if storm_left>0 else ("Kein Sturm in Sicht." if storm_in>900 else "Sturm in etwa %d min."%maxi(1,roundi(storm_in/60.0)))
	s_msg.rpc_id(sid(),"%s Heute Nacht um die %d °C."%[t,roundi(-23.0-minf(day-1,6)-2.0*story.state.get("winter",0))],6)
func set_level(i:int,ru:={})->void: if is_host(): s_level.rpc(clampi(i,0,LV.size()-1),Settings.clean_rules(ru))
@rpc("authority","call_local","reliable") func s_level(i:int,ru:={})->void: if running and (i!=lvl or ru!=rules): lvl=i; rules=ru; hud.msg("Schwierigkeit: %s"%lv().name,4)
@rpc("any_peer","call_local","reliable") func p_chat(t:String)->void: if running and names.has(sid()): hud.chat_line(names[sid()],t.strip_edges().left(160))

# ---------- Speichern ----------
func save_game()->void:
	if not is_host(): return
	if local: saved_players[local.pname]=local.data()
	var p:=pz.duplicate(true); p.cr=[false,false]; p.show=false; p.alarm=0.0; var keep:={}; for k in boxes: if k.begins_with("l"): keep[k]=boxes[k]
	var f:=FileAccess.open(Game.save_path()+".neu",FileAccess.WRITE); if f==null: return
	f.store_var({"v":SAVE_V,"hour":wx.hour,"day":day,"structs":_struct_data(),"trees":forest.gone.keys(),"looted":looted.keys(),"boxes":keep,"kept":kept.keys(),"pz":p,"players":saved_players,"storm_in":storm_in,"story":story.snap_state(),"orte":orte.state,"lv":lvl,"rules":rules,"notes":notes}); f.close()
	DirAccess.rename_absolute(Game.save_path()+".neu",Game.save_path())
func _load(d:Dictionary)->void:
	lvl=clampi(d.get("lv",1),0,LV.size()-1); rules=Settings.clean_rules(d.get("rules",{})); notes=d.get("notes",[]); wx.hour=d.hour; day=d.day; pz=d.pz; storm_in=maxf(120,d.storm_in); saved_players=d.players
	for s in d.structs: _add_struct(s.type,s.xf,s)
	slopes()
	for t in d.trees: forest.fell(t,Vector3.FORWARD,false)
	for l in d.looted: _mark_looted(l,true)
	var bx:Dictionary=d.get("boxes",{}); for k in bx: boxes[k]=Bag.clean(bx[k],Bag.BOX)
	for i in d.get("kept",[]): kept[i]=true
	story.set_state(d.get("story",{})); orte.set_state(d.get("orte",{})); st.refresh()
