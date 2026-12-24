extends Node
## Zwei echte Prozesse ueber ENet. Host: --test=coop --host, Mitspieler: --test=coop --join=127.0.0.1
var fails:=0
var host:=false
func _ready()->void: run.call_deferred()
func ok(c:bool,t:String)->void:
	print(("OK   " if c else "FAIL ")+("[H] " if host else "[C] ")+t); if not c: fails+=1
func until(f:Callable,t:=12.0)->bool:
	var e:=Time.get_ticks_msec()+int(t*1000)
	while Time.get_ticks_msec()<e:
		if not World.running and World.local==null and f.get_argument_count()==0 and Game.args.has("xx"): return false
		if f.call(): return true
		await get_tree().process_frame
	return false
func wait(t:float)->void: await get_tree().create_timer(t).timeout
func sp(a:Vector3)->Vector3: return World.st.position+a
func run()->void:
	host=Game.args.has("host"); var w:=World; ok(await until(func()->bool: return w.running and w.local!=null,40),"Welt geladen"); ok(await until(func()->bool: return w.players.size()==2,40),"Beide Spieler da")
	var p:=w.local; w.storm_in=9999; await wait(1.0); var other:Player; for q in w.players.values(): if q!=p: other=q
	ok(p.is_on_floor(),"Steht auf dem Boden"); ok(w.structs.size()==1 and w.structs.values()[0].type=="stove","Ofen vorhanden")
	# Bewegung
	p.spawn_grace=0
	if host: p.position=w.ter.at(20,34,0.2)
	else: p.position=w.ter.at(23,34,0.2)
	p.yaw=1.0; ok(await until(func()->bool: return other.position.distance_to(w.ter.at(23 if host else 20,34))<0.8),"Position des Mitspielers kommt an"); ok(await until(func()->bool: return absf(other.yaw-1.0)<0.1),"Blickrichtung kommt an")
	# Baum faellen
	var t0:=0; var wood:int=p.inv.wood
	if host: for i in 6: w.c_chop.rpc_id(1,t0,Vector3.RIGHT); await wait(0.05)
	ok(await until(func()->bool: return w.forest.gone.has(t0)),"Gefällter Baum bei beiden weg"); if host: ok(p.inv.wood>wood,"Holz erhalten")
	# Bauen (Mitspieler baut, Host prueft)
	var B:=Vector3(24,0,44); var fx:Array=w.snap("foundation",w.ter.at(B.x,B.z),0.0,{})
	if not host:
		if fx[1]!="": for dx in [4,-6,10,-12,16]: fx=w.snap("foundation",w.ter.at(B.x+dx,B.z+dx*0.5),0.0,{}); if fx[1]=="": break
		ok(fx[1]=="","Fundament setzbar: "+fx[1]); w.c_build.rpc_id(1,"foundation",fx[0]); ok(await until(func()->bool: return w.structs.size()==2),"Fundament gebaut")
		var f:Structure=w.structs.values()[1]; var fp:=f.position; ok(w.snap("roof",fp,0,{})[1]!="","Dach ohne Wand abgelehnt"); ok(w.snap("wall",Vector3(-60,0,-60),0,{})[1]!="","Wand ohne Fundament abgelehnt")
		var wl:Array=w.snap("wall",fp+Vector3(0,0.3,1.4),0,{}); ok(wl[1]=="","Wand rastet ein"); w.c_build.rpc_id(1,"wall",wl[0]); await until(func()->bool: return w.structs.size()==3)
		ok(w.snap("wall",fp+Vector3(0,0.3,1.4),0,{})[1]!="","Doppelte Wand abgelehnt"); var rf:Array=w.snap("roof",fp+Vector3(0,1,0),0,{}); ok(rf[1]=="","Dach auf Wand möglich"); w.c_build.rpc_id(1,"roof",rf[0]); await until(func()->bool: return w.structs.size()==4)
		var dr:Array=w.snap("door",fp+Vector3(1.4,0.3,0),0,{}); w.c_build.rpc_id(1,"door",dr[0]); await until(func()->bool: return w.structs.size()==5)
		var n2:Array=w.snap("foundation",fp+Vector3(2.6,0,0),0,{}); ok(absf(n2[0].origin.distance_to(fp)-3.0)<0.01,"Zweites Fundament rastet im 3-m-Raster ein")
		w.c_build.rpc_id(1,"chest",Transform3D(Basis(),fp+Vector3(0.8,0,0.5)))
	ok(await until(func()->bool: return w.structs.size()==6),"Alle Bauteile bei beiden (%d)"%w.structs.size())
	var door:Structure; var chest:Structure; for s in w.structs.values(): if s.type=="door": door=s
	for s in w.structs.values(): if s.type=="chest": chest=s
	if host: w.c_door.rpc_id(1,door.id)
	ok(await until(func()->bool: return door.open),"Tür bei beiden offen")
	# Truhe
	if host: p.inv.scrap=9; w.hud._open("chest","x"); w.hud.chest_id=chest.id; w.hud._put("scrap",9); w.hud.close()
	ok(await until(func()->bool: return chest.items.get("scrap",0)>=9),"Truhe synchron")
	if not host: var s0:int=p.inv.scrap; w.c_chest.rpc_id(1,chest.id,"scrap",-5); ok(await until(func()->bool: return p.inv.scrap==s0+5),"Mitspieler nimmt aus der Truhe")
	ok(await until(func()->bool: return chest.items.get("scrap",0)==4),"Rest in der Truhe stimmt")
	# Beute
	if not host: var a0:int=p.inv.ammo; w.c_loot.rpc_id(1,0); ok(await until(func()->bool: return p.inv.ammo==a0+8),"Schließfach gibt Beute")
	ok(await until(func()->bool: return w.looted.has(0)),"Schließfach bei beiden leer")
	# Gegner
	if host: w.spawn_enemy(w.ter.at(27,40)); await wait(0.1)
	ok(await until(func()->bool: return w.enemies.size()>=1),"Gegner bei beiden")
	var e:Enemy=w.enemies.values()[0]; var hp0:=p.hp; var he:=e.position
	ok(await until(func()->bool: return e.position.distance_to(he)>1.5 or (e.hp<100),15),"Gegner bewegt sich"); await until(func()->bool: return p.hp<hp0-5 or other==null,8); print("INFO ",("[H]" if host else "[C]")," HP ",p.hp)
	if not host: for i in 3: w.c_hit.rpc_id(1,e.id,58.0,Vector3.FORWARD); await wait(0.1)
	ok(await until(func()->bool: return e.dead),"Gegner bei beiden tot"); await wait(0.3)
	if host: w.c_corpse.rpc_id(1,e.id)
	ok(await until(func()->bool: return e.corpse==null),"Leiche geplündert"); p.hp=100
	# Aufhelfen
	if not host: p.spawn_grace=0; p.damage(200); ok(p.downed,"Zu Boden gegangen")
	else:
		ok(await until(func()->bool: return other.downed),"Host sieht Mitspieler am Boden"); await wait(0.3); w.c_revive.rpc_id(1,other.pid)
	if not host: ok(await until(func()->bool: return not p.downed,8) and p.hp>30 and p.hp<60,"Aufgeholfen (HP %d)"%p.hp)
	# Raetsel
	if host: w.c_crank.rpc_id(1,0,true); await wait(1.5); ok(w.pz.gate<0.05,"Eine Kurbel reicht nicht (%.2f)"%w.pz.gate)
	if not host: await until(func()->bool: return w.pz.cr[0]); await wait(2.0)
	if not host: w.c_crank.rpc_id(1,1,true)
	ok(await until(func()->bool: return w.pz.gate_open,14),"Tor offen mit zwei Kurbeln"); await wait(1.5); ok(w.st.gate.position.y<-2.0,"Tor ist versenkt")
	if host: w.c_test.rpc_id(1,true)
	else:
		ok(await until(func()->bool: return w.pz.show),"Prüftafel leuchtet beim Mitspieler"); var old:int=w.pz.pattern; w.c_breaker.rpc_id(1,0); await wait(0.3); if w.pz.brk==old: w.c_breaker.rpc_id(1,1); await wait(0.3)
		w.c_main.rpc_id(1); ok(await until(func()->bool: return w.pz.pattern!=old),"Falsche Folge löst Alarm und neue Folge aus"); await wait(0.5); var pt:int=w.pz.pattern
		for i in 6: if ((pt^w.pz.brk)>>i)&1: w.c_breaker.rpc_id(1,i); await wait(0.25)
		w.c_main.rpc_id(1)
	ok(await until(func()->bool: return w.pz.powered,12),"Strom an"); await wait(2.5); ok(w.st.vault.position.y<-1.5,"Lager offen")
	if host: for i in w.loot_acts.size(): if w.loot_acts[i].get_meta("tab")=="parka": w.c_loot.rpc_id(1,i)
	ok(await until(func()->bool: return p.cloth.body==3),"Polar-Parka für beide")
	ok(await until(func()->bool: return other.cloth.body==3),"Kleidung des Mitspielers sichtbar")
	# Sturm
	if host: w.wx.storm_t=1.0
	ok(await until(func()->bool: return w.wx.storm>0.2,10),"Sturm bei beiden"); await wait(1.0); w.c_save_me.rpc_id(1,p.data()); await wait(0.6)
	if host: ok(await until(func()->bool: return w.saved_players.has("Ben")),"Mitspieler-Stand beim Host gespeichert"); w.save_game()
	print("RESULT ","[H]" if host else "[C]"," fails=",fails); await wait(0.5)
	if not host: get_tree().quit(fails); return
	ok(await until(func()->bool: return w.players.size()==1,15),"Mitspieler abgemeldet"); var ns:=w.structs.size(); Game.leave(); await wait(0.5); ok(not w.running,"Spiel beendet"); ok(Game.host(true),"Spielstand geladen"); await wait(0.5); ok(w.structs.size()==ns and w.pz.powered and w.forest.gone.has(0) and w.local.cloth.body==3,"Spielstand vollständig (%d Bauteile)"%w.structs.size())
	print("RESULT [H2] fails=",fails); get_tree().quit(fails)
