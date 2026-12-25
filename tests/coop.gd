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
	host=Game.args.has("host"); var w:=World; ok(await until(func()->bool: return w.running and w.local!=null,40),"Welt geladen")
	if Game.args.get("part","")=="trip": await trip(w); return
	ok(await until(func()->bool: return w.players.size()==2,40),"Beide Spieler da")
	var p:=w.local; w.storm_in=9999; await wait(1.0); var other:Player; for q in w.players.values(): if q!=p: other=q
	ok(p.is_on_floor(),"Steht auf dem Boden"); ok(w.structs.size()==1 and w.structs.values()[0].type=="stove","Ofen vorhanden")
	# Bewegung
	p.spawn_grace=0
	if host: p.position=w.ter.at(20,34,0.2)
	else: p.position=w.ter.at(23,34,0.2)
	p.yaw=1.0; ok(await until(func()->bool: return other.position.distance_to(w.ter.at(23 if host else 20,34))<0.8),"Position des Mitspielers kommt an"); ok(await until(func()->bool: return absf(other.yaw-1.0)<0.1),"Blickrichtung kommt an")
	# Baum faellen
	var t0:=0; var wood:int=p.count("wood")
	if host: for i in 6: w.c_chop.rpc_id(1,t0,Vector3.RIGHT); await wait(0.05)
	ok(await until(func()->bool: return w.forest.gone.has(t0)),"Gefällter Baum bei beiden weg"); if host: ok(p.count("wood")>wood,"Holz erhalten")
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
	var ck:="s%d"%chest.id; var a_scrap:=func()->int: return Bag.count(chest.items,"scrap")
	if host: p.put("scrap",9,12); p.put("cloth",60); w.open_box(ck); ok(await until(func()->bool: return w.hud.inv.open and w.hud.inv.box==ck),"Truhe öffnet als Fenster"); w.hud.inv._to_box(12,9,3)
	ok(await until(func()->bool: return a_scrap.call()==9 and chest.items[3].get("n",0)==9),"Truhe synchron, im richtigen Fach")
	if not host:
		var s0:int=p.count("scrap"); w.c_take.rpc_id(1,ck,3,"scrap",5,20); ok(await until(func()->bool: return p.count("scrap")==s0+5 and p.bag[20].get("n",0)==5),"Mitspieler nimmt einen Teil ins gewünschte Fach")
		p.put("cloth",7,21); var g:=Bag.take_at(p.bag,21,7); w.c_put.rpc_id(1,ck,3,"cloth",g,21); ok(await until(func()->bool: return p.bag[21].get("id","")=="scrap" and p.bag[21].n==4),"Tausch: Fremdes kommt ins Rucksackfach zurück")
		w.c_put.rpc_id(1,ck,3,"quatsch",5,21); w.c_take.rpc_id(1,ck,99,"cloth",5,21)
	ok(await until(func()->bool: return a_scrap.call()==0 and chest.items[3].get("id","")=="cloth" and chest.items[3].n==7),"Truhe nach Tausch gleich")
	if host: w.hud.close()
	# Nahe Truhe: Mitspieler baut mit Material des Hosts, Name, Status, Markierung
	if not host:
		p.position=chest.position+Vector3(2,0.3,0); await wait(0.4); var c1:int=p.count("cloth"); var h1:int=p.have("cloth"); p.pay({"cloth":c1+3}); ok(p.have("cloth")==h1-c1-3 and h1==c1+7,"Zahlen aus der Truhe wirkt sofort"); w.c_label.rpc_id(1,chest.id,"  Lager Nord "); p.hp=61; w.p_mark.rpc(chest.position,false)
	ok(await until(func()->bool: return Bag.count(chest.items,"cloth")==4),"Truhe nach Bauen bei beiden gleich"); ok(await until(func()->bool: return chest.label=="Lager Nord"),"Truhenname bei beiden"); ok(await until(func()->bool: return w.hud.marks.size()==1),"Markierung bei beiden")
	if host: ok(await until(func()->bool: return absf(other.hp-61)<4),"Leben des Mitspielers sichtbar (%.0f)"%other.hp)
	else: p.put("cloth",5,22); p.stash(); await wait(0.3); ok(p.count("cloth")==0,"Einlagern vom Mitspieler"); await wait(1.7); p.hp=100	# der Status geht nur alle 0,5 s hinaus, der Host muss die 61 sehen koennen
	ok(await until(func()->bool: return Bag.count(chest.items,"cloth")==9),"Eingelagertes bei beiden")
	# Beutel am Boden
	await wait(0.6)
	if not host: var c0:int=p.count("wood"); var g:=Bag.take(p.bag,"wood",3); w.c_drop.rpc_id(1,"wood",g,p.drop_pos()); ok(c0==p.count("wood")+3,"Holz weggelegt")
	ok(await until(func()->bool: return w.structs.values().any(func(x:Structure)->bool: return x.type=="sack")),"Beutel liegt bei beiden"); await wait(0.6)
	if host: var h0:int=p.count("wood"); var sk2:Structure=w.structs.values().filter(func(x:Structure)->bool: return x.type=="sack")[0]; w.c_take.rpc_id(1,"s%d"%sk2.id,0,"wood",50,-1); ok(await until(func()->bool: return p.count("wood")==h0+3),"Anderer Spieler hebt ihn auf")
	ok(await until(func()->bool: return not w.structs.values().any(func(x:Structure)->bool: return x.type=="sack")),"Leerer Beutel verschwindet")
	# Beute
	if not host: var a0:int=p.count("ammo"); w.open_box("l0"); ok(await until(func()->bool: return w.hud.inv.box=="l0" and not w.box_empty("l0")),"Schließfach öffnet mit Inhalt"); ok(p.count("ammo")==a0,"Nichts wird ungefragt eingesteckt"); w.hud.inv.take_all(); ok(await until(func()->bool: return p.count("ammo")==a0+8 and w.box_empty("l0")),"Alles nehmen"); w.hud.close()
	ok(await until(func()->bool: return w.looted.has(0) and w.box_empty("l0")),"Schließfach bei beiden leer")
	# Gegner
	if host: w.spawn_enemy(w.ter.at(27,40)); await wait(0.1)
	ok(await until(func()->bool: return w.enemies.size()>=1),"Gegner bei beiden")
	var e:Enemy=w.enemies.values()[0]; var hp0:=p.hp; var he:=e.position
	ok(await until(func()->bool: return e.position.distance_to(he)>1.5 or (e.hp<100),15),"Gegner bewegt sich"); await until(func()->bool: return p.hp<hp0-5 or other==null,8); print("INFO ",("[H]" if host else "[C]")," HP ",p.hp)
	if not host: for i in 3: w.c_hit.rpc_id(1,e.id,58.0,Vector3.FORWARD); await wait(0.1)
	ok(await until(func()->bool: return e.dead),"Gegner bei beiden tot"); await wait(0.3)
	if host: w.open_box("e%d"%e.id); await until(func()->bool: return w.hud.inv.open); w.hud.inv.take_all(); await wait(0.3); w.hud.close()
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
	if host: for i in w.loot_acts.size(): if w.loot_acts[i].get_meta("tab")=="parka": w.open_box("l%d"%i)
	var pk:=func()->String:
		for k in w.boxes: if k.begins_with("l") and Bag.count(w.boxes[k],"body3")>0: return k
		return ""
	await until(func()->bool: return pk.call()!=""); await wait(0.2 if host else 0.8); var bk:String=pk.call(); ok(bk!="","Parka-Kiste hat für jeden eine")
	for i in w.box(bk).size(): if w.box(bk)[i].get("id","")=="body3": w.hud.inv.want_wear="body3"; w.c_take.rpc_id(1,bk,i,"body3",1,-1); break
	ok(await until(func()->bool: return p.cloth.body==3),"Polar-Parka für beide")
	ok(await until(func()->bool: return other.cloth.body==3),"Kleidung des Mitspielers sichtbar"); w.hud.close()
	# Geschichte: Stand gilt fuer beide, Gegnerarten und Wurfgegenstaende kommen an
	ok(w.story.state.seed>0,"Geschichte übertragen"); if not host: w.c_story.rpc_id(1,"radio"); await wait(0.3); w.c_story.rpc_id(1,"radio"); w.c_story.rpc_id(1,"note","fischer"); w.c_story.rpc_id(1,"take","battery")
	ok(await until(func()->bool: return w.story.state.heard==2 and w.story.state.notes.has("fischer") and w.story.state.parts.has("battery")),"Funk, Zettel und Batterie zählen für beide")
	if host: w.c_story.rpc_id(1,"code",w.story.code()); w.spawn_enemy(w.ter.at(60,60),Vector3.ZERO,"wolf"); w.spawn_enemy(w.ter.at(64,60),Vector3.ZERO,"brute"); w.e_sleep.rpc(w.next_e-1)
	else: w.c_throw.rpc_id(1,"flare",w.ter.at(62,64,2.0),Vector3(0,1,2))
	ok(await until(func()->bool: return w.story.state.safe),"Tresor bei beiden offen"); ok(await until(func()->bool: return w.enemies.values().any(func(x:Enemy)->bool: return x.kind=="wolf") and w.enemies.values().any(func(x:Enemy)->bool: return x.kind=="brute" and x.sleep)),"Wolf und schlafender Koloss bei beiden"); ok(await until(func()->bool: return w.thrown.values().any(func(x:Thrown)->bool: return x.lit)),"Leuchtfackel brennt bei beiden"); await wait(0.5)
	# Komfort: Stufe, Chat, Notiz, Ruecknahme und Auffuellen vom Mitspieler, keine Pause zu zweit
	if host: w.set_level(2)
	else: w.p_chat.rpc("Hallo Host"); w.c_note.rpc_id(1,Vector2(5,6),"Treffpunkt")
	ok(await until(func()->bool: return w.lvl==2),"Schwierigkeit bei beiden"); ok(await until(func()->bool: return w.notes.size()==1),"Notiz bei beiden"); ok(await until(func()->bool: return w.hud.chat_v.get_child_count()>0),"Chat kommt an")
	w.hud.auto_pause=true; w.hud.open_menu(); await get_tree().process_frame; ok(not get_tree().paused,"Zu zweit keine Pause"); w.hud.close(); w.hud.auto_pause=false
	var n0:=w.structs.size(); await wait(0.6)
	if not host: p.put("wood",10); var w0:int=p.count("wood"); w.c_build.rpc_id(1,"spikes",Transform3D(Basis(),w.ter.at(34,46))); ok(await until(func()->bool: return w.structs.size()==n0+1),"Barrikade steht"); await wait(0.8); w.c_undo.rpc_id(1); ok(await until(func()->bool: return w.structs.size()==n0),"Mitspieler nimmt sein Teil zurück"); await wait(0.3); ok(p.count("wood")==w0+Build.DEFS.spikes.cost.wood,"Mit voller Rückgabe an ihn")
	else: await until(func()->bool: return w.structs.size()==n0+1); await until(func()->bool: return w.structs.size()==n0); var wh:int=p.count("wood"); await wait(0.3); ok(p.count("wood")==wh,"Host bekommt davon nichts")
	if host: w.c_orte.rpc_id(1,"mine","take")
	ok(await until(func()->bool: return w.orte.state.mine.step==1),"Bergwerk-Stand bei beiden")
	if host: w.set_level(1)
	# Orte, Karte, Bauzustand
	if not host: w.c_orte.rpc_id(1,"see","mill"); w.c_orte.rpc_id(1,"candle",0); w.p_way.rpc(Vector3(10,0,10),true); w.c_build.rpc_id(1,"torch",Transform3D(Basis(),w.ter.at(30,40)))
	ok(await until(func()->bool: return w.orte.state.seen.has("mill")),"Entdeckter Ort bei beiden"); ok(await until(func()->bool: return w.orte.state.candles!=w.orte._start()),"Kerzen schalten bei beiden"); ok(await until(func()->bool: return w.hud.marks.keys().any(func(k:String)->bool: return k.begins_with("way"))),"Wegpunkt bei beiden")
	var tc:=func()->Structure:
		for q in w.structs.values(): if q.type=="torch": return q
		return null
	ok(await until(func()->bool: return tc.call()!=null and tc.call().fuel>0),"Fackel brennt bei beiden")
	if host: w.hurt_struct(tc.call().id,30)
	ok(await until(func()->bool: return tc.call().hp<25),"Schaden bei beiden sichtbar"); await wait(0.4); if not host: w.c_repair.rpc_id(1,tc.call().id)
	ok(await until(func()->bool: return tc.call().hp>35),"Ausbessern zählt für beide")
	if host: w.spawn_enemy(w.ter.at(60,70),Vector3.ZERO,"ren")
	ok(await until(func()->bool: return w.enemies.values().any(func(x:Enemy)->bool: return x.kind=="ren")),"Rentier bei beiden")
	# Sturm
	if host: w.wx.storm_t=1.0
	ok(await until(func()->bool: return w.wx.storm>0.2,10),"Sturm bei beiden"); await wait(1.0); w.c_save_me.rpc_id(1,p.data()); await wait(0.6)
	if host: ok(await until(func()->bool: return w.saved_players.has("Ben")),"Mitspieler-Stand beim Host gespeichert"); w.save_game()
	print("RESULT ","[H]" if host else "[C]"," fails=",fails); await wait(0.5)
	if not host: get_tree().quit(fails); return
	ok(await until(func()->bool: return w.players.size()==1,15),"Mitspieler abgemeldet"); var ns:=w.structs.size(); Game.leave(); await wait(0.5); ok(not w.running,"Spiel beendet"); ok(Game.host(true),"Spielstand geladen"); await wait(0.5); ok(w.structs.size()==ns and w.pz.powered and w.forest.gone.has(0) and w.local.cloth.body==3,"Spielstand vollständig (%d Bauteile)"%w.structs.size())
	print("RESULT [H2] fails=",fails); get_tree().quit(fails)

## Finale zu zweit: Der Mitspieler kommt erst unterwegs dazu und lenkt
func trip(w:Node)->void:
	var S:Story=w.story; var T:Trip=S.trip; var s:Dictionary=S.state
	if host: s.heard=3; s.running=true; s.filled=3; s.inst={"battery":true,"pump":true,"track":true}; T.depart(); T.put(Passage.cx(-60),-60.0,Passage.dir(-60)); w.local.position=T.beside(1.0)
	ok(await until(func()->bool: return w.players.size()==2,60),"Beide Spieler da"); var p:Player=w.local; var other:Player; for q in w.players.values(): if q!=p: other=q
	ok(T.away() and T.pas!=null and p.position.x>2900,"Beide am Pass"); ok(await until(func()->bool: return absf(T.z+60.0)<2.0),"Raupe steht bei beiden gleich (z %.1f)"%T.z)
	if not host: w.c_story.rpc_id(1,"seat")
	ok(await until(func()->bool: return S.state.seats.size()>=1),"Mitspieler sitzt am Steuer"); await wait(0.5); if host: w.c_story.rpc_id(1,"seat")
	ok(await until(func()->bool: return p.seat==(1 if host else 0) and other.seat==(0 if host else 1)),"Sitze verteilt"); T.auto=not host
	ok(await until(func()->bool: return T.z<-110.0,30),"Raupe fährt bei beiden (z %.0f)"%T.z); ok(p.position.distance_to(S.raupe.position)<2.0 and other.position.distance_to(S.raupe.position)<2.0,"Beide fahren mit"); if host: S.push("",null); await wait(0.3)
	if host: for i in 3: w.c_story.rpc_id(1,"log",i); await wait(0.1)
	ok(await until(func()->bool: return not S.state.log.has(false)),"Bäume bei beiden weg"); if host: S.state.ice=2; S.state.ava=2; S.push("",null)
	await until(func()->bool: return S.state.ice==2); await wait(0.5); if not host: T.put(Passage.cx(-870),-870.0,Passage.dir(-870))
	ok(await until(func()->bool: return S.state.gate,30),"Tor gerammt"); ok(await until(func()->bool: return S.state.trip==2,30),"Hafen bei beiden"); T.auto=false; w.c_story.rpc_id(1,"unseat"); await wait(0.6); ok(p.seat<0 and p.position.x>2900,"Ausgestiegen"); p.position=w.ter.at(Passage.OX+(2 if host else -2),-1010,0.2)
	if host: await wait(1.0); S.state.hold=0.5
	ok(await until(func()->bool: return S.state.hold<=0,15),"Dampf ist da"); w.c_story.rpc_id(1,"line",0 if host else 1); ok(await until(func()->bool: return T.can_board()),"Beide Leinen los"); if not host: await wait(0.8)
	w.c_story.rpc_id(1,"board"); ok(await until(func()->bool: return S.state.aboard.size()==2,10),"Beide an Bord"); ok(await until(func()->bool: return w.hud.mode=="end",30),"Schlussbild bei beiden"); if host: await wait(4.0); w.c_story.rpc_id(1,"again")
	ok(await until(func()->bool: return S.state.winter==1 and T.pas==null and w.hud.mode=="" and p.position.x<100,10),"Beide im nächsten Winter"); await wait(0.5)
	# Zweiter Winter: Mitspieler findet jemanden und fuehrt zur Huette
	var R:Rescue=S.rescue; ok(R.who.size()==3 and R.who[0].position.distance_to(S.state.npos[0])<1.0,"Verschollene bei beiden am selben Ort")
	if not host: p.put("bandage",1); p.put("food",1); R._use(0)
	ok(await until(func()->bool: return S.state.npc[0]==1),"Versorgt, bei beiden sichtbar"); if host: R.who[0].position=w.ter.at(6,46,0.1)
	else: p.position=w.ter.at(4,36,0.2)
	if not host: ok(await until(func()->bool: return R.who[0].position.distance_to(p.position)<4.0,20),"Folgt dem Mitspieler"); p.position=w.ter.at(3,27,0.2)
	ok(await until(func()->bool: return R.saved()==1,30),"Gerettet bei beiden"); await wait(0.6)
	# Dritter Winter: Bohrer, Saenger und Stille bei beiden gleich
	var H:Heart=S.heart; if host: S.state.winter=2; S.state.heard=2; w.pz.powered=true; S.push("",null)
	ok(await until(func()->bool: return H.on() and not S.rescue.on()),"Dritter Winter bei beiden"); p.position=H.at()+Vector3(-3 if host else 3,0.2,8)
	if not host: p.put("steel",6); p.put("scrap",12); p.put("ammo",20); H._use()
	ok(await until(func()->bool: return S.state.h==1),"Mitspieler startet den Bohrer"); if host: await wait(0.6); S.state.ht=0.1
	ok(await until(func()->bool: return S.state.h==2 and w.enemies.values().any(func(e:Enemy)->bool: return e.kind=="singer"),8),"Der Sänger bei beiden")
	var b:Enemy; for e in w.enemies.values(): if e.kind=="singer": b=e
	await wait(0.5)
	if not host: w.c_throw.rpc_id(1,"lure",b.position+Vector3(2,1.5,0),Vector3(0,-3,0))
	ok(await until(func()->bool: return b.daze>0,6) and b.armor(1)==1.0,"Aus dem Takt, bei beiden ohne Panzer"); await wait(0.8)
	if host: b.take(99999,Vector3.ZERO,1)
	ok(await until(func()->bool: return S.state.h==3 and H.quiet(),6),"Der Ton schweigt bei beiden"); await wait(0.4)
	# Abwurf und Lauerer
	var D:Drop=S.drop; if host: D.start(Vector2(12,42)); await wait(0.4); S.state.drop.t=Drop.fall_time()-1.0; S.push("",null)
	ok(await until(func()->bool: return D.down() and D.crate!=null and not D.chute.visible,8),"Abwurf landet bei beiden"); p.position=w.ter.at(9 if host else 13,42,0.2)
	if not host: await wait(0.4); w.c_story.rpc_id(1,"dropopen",null)
	ok(await until(func()->bool: return not D.on() and D.crate==null and w.structs.values().any(func(x:Structure)->bool: return x.type=="sack" and x.position.distance_to(w.ter.at(12,42))<3.0),8),"Mitspieler bricht die Kiste auf")
	if host: await wait(0.6); var l:Enemy=w.spawn_enemy(w.ter.at(40,60),Vector3.ZERO,"lurk"); w.e_sleep.rpc(l.id)
	ok(await until(func()->bool: return w.enemies.values().any(func(e:Enemy)->bool: return e.kind=="lurk" and e.sleep and e.cage!=null)),"Lauerer bei beiden vergraben"); await wait(0.6); if not host: p.position=w.ter.at(40,57.8,0.2)
	ok(await until(func()->bool: return w.enemies.values().any(func(e:Enemy)->bool: return e.kind=="lurk" and not e.sleep)),"Lauerer springt den Mitspieler an"); await wait(0.4)
	# Horchposten: der Host liest und sagt an, der Mitspieler schaltet
	if host: for e in w.enemies.values(): w.s_egone(e.id)
	var M:Post=w.orte.post; p.spawn_grace=999; M.enter(true); ok(await until(func()->bool: return M.st().sd>0 and M.plan.text!=""),"Schaltplan bei beiden"); await wait(0.5)
	if not host: var lo:=Post.loads(M.st().sd); for i in 6: if (lo[2]>>i)&1: w.c_orte.rpc_id(1,"post",["br",i])
	if not host: w.c_orte.rpc_id(1,"post","main")
	ok(await until(func()->bool: return M.st().step==1),"Mitspieler bringt den Strom zurück")
	for r in 3:
		ok(await until(func()->bool: return M.st().round==r or M.st().step==2),"Runde %d bei beiden"%(r+1)); await wait(0.3)
		if not host: for i in 3: var c:int=M.st().k[i]; var n:int=[8,5,3][i]; for k in posmod(M.st().goal[i]-c,n): w.c_orte.rpc_id(1,"post",["knob",i])
		ok(await until(func()->bool: return M.st().round==r+1,8),"Signal %d erfasst"%(r+1))
	ok(M.st().step==2 and absf(M.door.position.y-M.base.y-2.35)<0.01,"Archiv bei beiden offen"); await wait(0.4)
	# Auftrag, Juri und Buran
	var J:Jobs=S.jobs; p.position=w.ter.at(4 if host else 6,38,0.3); if host: w.wx.hour=11.0; w.day=maxi(3,w.day); S.state.coins=5; J.offer("probe")
	ok(await until(func()->bool: return S.state.job.size()>0 and J.probe!=null and S.state.coins==5),"Auftrag bei beiden"); await wait(0.3); if not host: w.c_story.rpc_id(1,"probe",null)
	ok(await until(func()->bool: return S.state.coins>=9 and S.state.job.is_empty()),"Mitspieler erledigt ihn, Marken für beide"); if host: await wait(0.3); J.arrive()
	ok(await until(func()->bool: return J.who!=null),"Juri steht bei beiden"); await wait(0.3); var a0:=p.count("ammo"); if not host: w.c_story.rpc_id(1,"buy","ammo")
	if host: print("INFO Marken ",S.state.coins," ",S.chron.st().ach)
	ok(await until(func()->bool: return S.state.coins<=7+int(S.state.jobs>3) and (host or p.count("ammo")==a0+12)),"Einkauf kommt beim Käufer an")
	var G:Dog=S.dog; ok(await until(func()->bool: return G.b!=null),"Hund bei beiden da"); if not host: w.c_story.rpc_id(1,"dogfeed",null)
	ok(await until(func()->bool: return G.mine() and G.st().who!=1),"Folgt dem Mitspieler"); ok(await until(func()->bool: return G.b.position.distance_to(w.ter.at(6,38))<5.0,15),"Und ist bei ihm"); await wait(0.6)
	if not host: p.spawn_grace=0; p.damage(999); ok(p.downed,"Mitspieler am Boden"); ok(await until(func()->bool: return not p.downed,6),"Buran holt ihn hoch")
	# Zeichen des Winters und die Heimkehrer
	await wait(0.5); if host: S.omen.draw()
	ok(await until(func()->bool: return S.omen.open()),"Drei Zeichen bei beiden"); var pick:String=S.omen.st().opts[2]; if not host: w.c_story.rpc_id(1,"omen",pick)
	ok(await until(func()->bool: return S.omen.is_(pick) and S.chron.st().log.size()>0),"Mitspieler wählt für beide"); await wait(0.4)
	var DW:Dawn=S.dawn; if host: S.state.winter=3; S.state.heard=2; S.push("",null)
	ok(await until(func()->bool: return DW.on() and DW.horn!=null),"Schalltrichter bei beiden"); if not host: p.position=DW.horn.position+Vector3(0,0.4,2.0); await wait(0.6); w.c_story.rpc_id(1,"horn",null)
	ok(await until(func()->bool: return DW.carries(2 if host else p.pid) or DW.st().horn==1),"Mitspieler trägt ihn"); if not host: p.position=DW.ring()+Vector3(0,0.3,2.2)
	await wait(0.8); ok(DW.horn.position.distance_to(DW.ring())<6.0,"Er kommt am Steinkreis mit"); if not host: w.c_story.rpc_id(1,"altar",null)
	ok(await until(func()->bool: return DW.st().horn==2),"Aufgestellt"); if host: DW.st().seq=2; await wait(0.3); w.c_story("altar"); DW.home_t=0
	ok(await until(func()->bool: return DW.sings() and w.enemies.values().any(func(e:Enemy)->bool: return e.kind=="heim")),"Ton und Heimkehrer bei beiden"); await wait(0.5); if host: DW.st().t=0.1
	ok(await until(func()->bool: return DW.freed() and S.chron.has("dawn")),"Geschafft, Errungenschaft bei beiden")
	# Legende, Rodel und Schneeball
	var LG:Legend=S.legend; if host: for id in w.enemies.keys(): w.s_egone.rpc(id)
	if host: S.state.leg.done=[]; LG.start("digger")
	ok(await until(func()->bool: return LG.on() and LG.act!=null),"Spur bei beiden"); await wait(0.3)
	for r in 3:
		if not host: w.c_story.rpc_id(1,"trace",null)
		ok(await until(func()->bool: return LG.st().step==r+1),"Spur %d gelesen"%(r+1)); await wait(0.2)
	if host: LG.rise()
	ok(await until(func()->bool: return w.enemies.values().any(func(e:Enemy)->bool: return e.boss=="digger" and e.under and e.mound!=null)),"Der Gräber ist bei beiden unter dem Schnee"); await wait(0.4)
	if host: for e in w.enemies.values(): if e.boss!="": w.e_die.rpc(e.id)
	ok(await until(func()->bool: return LG.has("digger") and LG.wall.get_child_count()==1),"Trophäe bei beiden"); await wait(0.4)
	p.position=w.ter.at(11 if host else 14,42,0.3); p.velocity=Vector3.ZERO; var them:Player=w.players.values().filter(func(q:Player)->bool: return q!=p)[0]; await wait(1.0)
	if not host: p.bag=Bag.empty(Bag.SIZE); p.put("rodel",1,0); p.select(0); p.sled.start(); p.sled.v=0.0
	if host: ok(await until(func()->bool: return them.riding and them.sled3!=null),"Sieht den Mitspieler rodeln")
	else: await wait(1.5); p.sled.stop()
	if host: ok(await until(func()->bool: return not them.riding and them.sled3==null),"und absteigen"); var c0:int=S.chron.n("snow"); w.s_throw.rpc(990,"snow",them.position+Vector3(0,2.6,0),Vector3(0,-3,0),1); ok(await until(func()->bool: return S.chron.n("snow")>c0),"Schneeball trifft")
	await wait(1.0); print("RESULT ","[H]" if host else "[C]"," fails=",fails); await wait(0.5 if not host else 5.0); get_tree().quit(fails)
