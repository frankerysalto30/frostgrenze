extends Node
## Ein Spieler: Laufwege, Bedienbarkeit, Kaelte, Kampf, Solo-Raetsel
var fails:=0
var p:Player
func _ready()->void: run.call_deferred()
func ok(c:bool,t:String)->void: print(("OK   " if c else "FAIL ")+t); if not c: fails+=1
func wait(t:float)->void: await get_tree().create_timer(t).timeout
func walk(to:Vector3,tmax:=60.0,near:=0.7)->bool:
	var t=0.0; Input.action_press("fwd"); Input.action_press("sprint")
	while t<tmax:
		var v=to-p.position; v.y=0; if v.length()<near: break
		p.yaw=atan2(-v.x,-v.z); p.stamina=100; p.hp=100; p.body=37; if v.length()<4: Input.action_release("sprint")
		await get_tree().physics_frame; t+=get_physics_process_delta_time()
	Input.action_release("fwd"); Input.action_release("sprint"); var d:=Vector2(to.x-p.position.x,to.z-p.position.z).length(); return d<near+0.3
func run()->void:
	while not World.running: await get_tree().process_frame
	var w:=World; p=w.local; w.storm_in=9999; Engine.time_scale=5.0; Engine.physics_ticks_per_second=240; Engine.max_physics_steps_per_frame=40; await wait(1.5); var part:String=Game.args.get("part","all")
	if part in ["all","walk"]:
		ok(await walk(Vector3(0,0,24.5)),"Aus der Hütte hinaus"); ok(await walk(Vector3(0,0,20.5)),"Wieder hinein (Schwelle)"); await walk(Vector3(0,0,26))
		for path in Terrain.PATHS:
			p.position=w.ter.at(path[0].x,path[0].y,0.3); p.velocity=Vector3.ZERO; await wait(0.3)
			var all:=true
			for q in path: if not await walk(Vector3(q.x,0,q.y),40): all=false; print("   haengt bei ",p.position," Ziel ",q); break
			ok(all,"Weg begehbar bis %s"%path[-1])
			for k in range(path.size()-1,-1,-1): if not await walk(Vector3(path[k].x,0,path[k].y),40): print("   Rueckweg haengt ",p.position); break
		p.position=w.ter.at(112,-68,0.3); await wait(0.5); var S:Vector3=w.st.position
		w.c_crank(0,true); await wait(1.0); w.c_crank(1,true); await wait(9); ok(w.pz.gate_open,"Solo: Kurbeln nacheinander öffnen das Tor"); await wait(2)
		ok(await walk(S+Vector3(0,0,7)),"Bis vors Tor"); ok(await walk(S+Vector3(0,0,3.6)),"Durchs Tor"); ok(await walk(S+Vector3(-3.5,0,3.6)),"In den Prüfstand"); ok(await walk(S+Vector3(-6.2,0,2)),"Zur Prüftafel"); await walk(S+Vector3(-3.5,0,3.6)); await walk(S+Vector3(0,0,3.6)); await walk(S+Vector3(0,0,0.6)); ok(await walk(S+Vector3(3.5,0,0.6)),"In den Schaltraum"); ok(await walk(S+Vector3(6.4,0,2.2)),"Zu den Schaltern")
		w.pz.brk=w.pz.pattern; w.c_main(); await wait(4); await walk(S+Vector3(3.5,0,0.6)); await walk(S+Vector3(0,0,0.6)); ok(await walk(S+Vector3(0,0,-3)),"Ins Lager"); ok(await walk(S+Vector3(-3.4,0,-5.0)),"Zur Parka-Kiste")
	if part in ["all","reach"]:
		w.new_pattern(); w.pz.powered=false; w.pz.gate_open=false; w._add_struct("chest",Transform3D(Basis(),w.ter.at(6,30))); w._add_struct("bench",Transform3D(Basis(),w.ter.at(9,30))); w._add_struct("campfire",Transform3D(Basis(),w.ter.at(12,30))); w._add_struct("door",Transform3D(Basis(),w.ter.at(15,30))); await wait(0.5); p.set_physics_process(false); p.position=Vector3(0,80,0); await get_tree().physics_frame; await get_tree().physics_frame
		var n:=0; var sp=w.get_world_3d().direct_space_state; var cap:=CapsuleShape3D.new(); cap.radius=0.3; cap.height=1.6
		for a in w.find_children("*","Act",true,false):
			var hit:=false; var c:Vector3=a.global_position
			for k in 24:
				for dist in [1.1,1.5,1.9]:
					var an=TAU*k/24; var e=c+Vector3(cos(an),0,sin(an))*dist; var g=p.ray(Vector3(e.x,c.y+1.0,e.z),Vector3.DOWN,3.5,1); if g.is_empty(): continue
					e.y=g.position.y+1.68; var qq=PhysicsShapeQueryParameters3D.new(); qq.shape=cap; qq.transform.origin=g.position+Vector3(0,1.0,0); qq.collision_mask=1; if sp.intersect_shape(qq,1).size(): continue
					if p.find_target(e,(c-e).normalized())==a: hit=true; break
				if hit: break
			n+=1; if not hit: ok(false,"Nicht erreichbar: %s bei %s"%[a.label.call(),c])
		ok(n>20,"%d bedienbare Dinge geprüft"%n); p.set_physics_process(true)
	if part in ["all","cold"]:
		p.position=w.ter.at(9,40,0.2); await wait(0.5); w.hud.visible=true
		for sc in [["Tag, Startkleidung",11.0,0.0,{"head":0,"body":0,"hands":0,"feet":0}],["Nacht, Startkleidung",22.0,0.0,{"head":0,"body":0,"hands":0,"feet":0}],["Sturm, Startkleidung",11.0,1.0,{"head":0,"body":0,"hands":0,"feet":0}],["Sturm, beste Kleidung",11.0,1.0,{"head":2,"body":3,"hands":2,"feet":2}],["Nacht, mittlere Kleidung",22.0,0.0,{"head":1,"body":1,"hands":1,"feet":1}]]:
			w.wx.hour=sc[1]; w.wx.storm=sc[2]; w.wx.storm_t=sc[2]; w.wx.dayl=w.wx.daylight(sc[1]); w.storm_left=999 if sc[2]>0 else 0.0; w.storm_in=9999; p.cloth=sc[3]; p.body=36.9; p.wet=0; await wait(3); var b0=p.body; p.wet=0; await wait(20); var rate=(b0-p.body)/20.0; print("INFO %s: gefuehlt %d, %.1f min bis 32 Grad"%[sc[0],p.feels,(36.9-32)/rate/60.0 if rate>0.0001 else 999.0])
		w._add_struct("campfire",Transform3D(Basis(),p.position+Vector3(1.5,0,0)),{"fuel":300.0}); w.wx.storm=0; w.wx.storm_t=0; w.storm_left=0; p.cloth={"head":0,"body":0,"hands":0,"feet":0}; p.body=34; p.wet=50; await wait(15); ok(p.body>34.4,"Lagerfeuer wärmt (%.1f)"%p.body); ok(p.wet<40,"Lagerfeuer trocknet (%.0f)"%p.wet)
		p.position=Vector3(1.8,w.ter.pad_y.cabin+0.3,18.3); await wait(2); ok(p.shelter>0.8 and p.roofed,"Hütte zählt als Schutz (%.2f)"%p.shelter)
	if part in ["all","fight"]:
		p.hp=100; p.position=w.ter.at(9,40,0.2); p.set_build(-1); await wait(1); w.spawn_enemy(w.ter.at(9,55)); await wait(0.2); var e:Enemy=w.enemies.values()[-1]; e.alert(p.position,99); p.spawn_grace=0; var t=0.0
		while p.hp>80 and t<25: await wait(0.2); t+=0.2
		ok(p.hp<=87,"Gegner findet und trifft Spieler (HP %d nach %.0f s)"%[p.hp,t]); p.hp=100; p.switch(1); p.mag=5; p.busy=0; p.aim=1.0
		for k in 5:
			if e.dead: break
			var o=p.cam.global_position; var v=(e.global_position+Vector3(0,1.25,0))-o; p.yaw=atan2(-v.x,-v.z); p.pitch=atan2(v.y,Vector2(v.x,v.z).length()); await wait(0.05); p.busy=0; p.velocity=Vector3.ZERO; p.recoil=0; p._view(0.0); p.shoot(); await wait(1.0)
		ok(e.dead,"Gewehr tötet Gegner"); await wait(1.5); p.switch(2); ok(p.wpn==2 and p.sel==1,"Axt über Schnellleiste"); w.spawn_enemy(p.position+Vector3(0,0,3)); await wait(0.1); e=w.enemies.values()[-1]
		for k in 6:
			if e.dead: break
			var v=e.global_position-p.position; p.yaw=atan2(-v.x,-v.z); p.pitch=-0.2; p.hp=100; p.position=p.position.lerp(e.global_position-v.normalized()*1.3,1.0); await wait(0.1); p._axe_hit(); await wait(0.4)
		ok(e.dead,"Axt tötet Gegner"); p.hp=100
		# Struktur blockiert, wird angegriffen
		var gy=w.ter.at(-20,60); w._add_struct("wall",Transform3D(Basis(),gy)); w.hurt_struct(w.structs.keys()[-1],9999); await wait(0.1); ok(not w.structs.values().any(func(s:Structure)->bool: return s.type=="wall"),"Wand zerstörbar")
		w.storm_in=1.0; await wait(1.5); ok(w.wx.storm_t==1.0,"Sturm beginnt nach Zeitplan"); w.storm_left=0.5; await wait(1.0); ok(w.wx.storm_t==0.0,"Sturm endet wieder"); w.wx.hour=23.98; var d0=w.day; await wait(4); ok(w.day==d0+1,"Neuer Tag zählt hoch")
	if part in ["all","inv"]: await inventory(w)
	if part in ["all","story"]: await story(w)
	if part in ["all","foes"]: await foes(w)
	if part in ["all","trip"]: await trip(w)
	if part in ["all","rescue"]: await rescue(w)
	if part in ["all","ton"]: await ton(w)
	if part in ["all","see"]: await see(w)
	if part in ["all","chest"]: await chests(w)
	if part in ["all","drop"]: await _drop()
	if part in ["all","skill"]: await _skill()
	if part=="post": await _post()
	if part=="jobs": await _jobs()
	if part=="finds": await _finds()
	if part=="dog": await _dog()
	if part=="dawn": await _dawn()
	if part=="omen": await _omen()
	if part=="leg": await _leg()
	if part=="rodel": await _rodel()
	if part=="ringkampf": await _ringkampf()
	if part=="old":
		# Spielstand aus 0.2 (Mengen statt Faecher, Truhen als Mengenliste)
		ok(p.count("rifle")==1 and p.count("axe")==1 and p.in_hand()=="rifle","Waffen nach Umstellung da"); ok(p.count("wood")>0 and p.count("ammo")>0,"Vorräte übernommen: %s"%Bag.totals(p.bag)); ok(p.cloth.body==3,"Parka noch an"); ok(w.structs.values().any(func(x:Structure)->bool: return x.type=="chest" and Bag.count(x.items,"scrap")==4),"Truheninhalt übernommen"); ok(w.looted.has(0) and w.box_empty("l0"),"Geöffnetes Schließfach bleibt leer")
	if part=="old3":
		# Spielstand aus 0.3, entstanden im Koop-Test
		ok(w.pz.powered and p.cloth.body==3 and w.structs.size()>=6,"Welt aus 0.3 geladen (%d Bauteile)"%w.structs.size()); ok(w.story.state.heard==0 and w.story.goals()[0][0].contains("Funkgerät"),"Geschichte beginnt am Funkgerät"); w.c_story("radio"); w.c_story("radio"); ok(w.story.state.heard==2,"Relaisstation von früher zählt")
		var c:Vector3=w.story.raupe.position; ok(w.structs.values().all(func(x:Structure)->bool: return x.type=="stove" or x.position.distance_to(c)>4.0),"Raupe steht in keinem Bauteil"); w.save_game()
	if part in ["all","orte"]: await _orte()
	if part=="komfort": await _komfort()
	if part=="foto": await _foto()
	if part=="mine": await _mine()
	if part=="bal": await _bal()
	if part=="hafen": await _hafen()
	if part=="pass": await _pass()
	if part=="saenger": await _saenger()
	if part=="eco": _eco()
	print("RESULT ",part," fails=",fails); get_tree().quit(fails)

func ev(pos:Vector2,down:bool,b:=MOUSE_BUTTON_LEFT,shift:=false)->void: var e:=InputEventMouseButton.new(); e.button_index=b; e.pressed=down; e.position=pos; e.shift_pressed=shift; World.hud.inv._input(e)
func mid(src:String,i:int,key:="")->Vector2:
	for s in World.hud.inv.slots: if s.src==src and s.i==i and s.key==key: return s.get_global_rect().get_center()
	ok(false,"Fach fehlt: %s %d"%[src,i]); return Vector2.ZERO
func drag(a:Vector2,b:Vector2,btn:=MOUSE_BUTTON_LEFT)->void: ev(a,true,btn); ev(b,false,btn); await wait(0.3)
func at(i:int)->String: return "%s%d"%[p.bag[i].get("id","-"),p.bag[i].get("n",0)]
func inventory(w:Node)->void:
	get_tree().root.size=Vector2i(1600,900); await wait(0.3); var u:InvUI=w.hud.inv; p.position=w.ter.at(9,40,0.2); p.bag=Player.start_bag(); p.sel=0; p.bag_changed(); await wait(1.0)
	ok(at(0)=="rifle1" and at(1)=="axe1" and p.wpn==1,"Startausrüstung in der Schnellleiste"); p.select(1); await wait(0.6); ok(p.wpn==2,"Fach 2: Axt in der Hand"); p.select(5); await wait(0.6); ok(p.wpn==0,"Leeres Fach: leere Hand"); p.select(3); await wait(0.6); p.body=35; p.attack(); ok(p.count("food")==0 and p.body>35.5,"Konserve aus der Hand gegessen")
	w.hud.open_inv(false); await wait(0.5); ok(p.lock and u.panel.visible,"Tab öffnet das Inventar"); var full:=Rect2(Vector2.ZERO,u.size); ok(full.encloses(u.panel.get_global_rect()) and not u.panel.get_global_rect().intersects(u.hotbar.get_global_rect()),"Fenster passt auf den Bildschirm %s"%u.panel.get_global_rect())
	await drag(mid("bag",10),mid("bag",20)); ok(at(10)=="-0" and at(20)=="wood6","Ziehen verschiebt"); await drag(mid("bag",20),mid("bag",21),MOUSE_BUTTON_RIGHT); ok(at(20)=="wood3" and at(21)=="wood3","Rechts ziehen teilt")
	ev(mid("bag",21),true); ev(mid("bag",21),false); ok(not u.held.is_empty(),"Anklicken nimmt auf"); ev(mid("bag",20),true); ev(mid("bag",20),false); ok(at(20)=="wood6" and at(21)=="-0" and u.held.is_empty(),"Zweiter Klick legt ab und stapelt")
	await drag(mid("bag",20),mid("bag",11)); ok(at(20)=="ammo10" and at(11)=="wood6","Verschiedenes tauscht"); ev(mid("bag",11),true,MOUSE_BUTTON_LEFT,true); ok(at(3)=="wood6","Umschalt-Klick in die Schnellleiste")
	await drag(mid("bag",0),mid("bag",7)); ok(at(7)=="rifle1" and p.bag[0].is_empty(),"Waffe in anderes Schnellfach")
	p.put("body2",1,25); await drag(mid("bag",25),mid("eq",0,"body")); ok(p.cloth.body==2 and at(25)=="-0","Jacke angezogen"); p.put("body1",1,25); ev(mid("bag",25),true,MOUSE_BUTTON_RIGHT); ok(p.cloth.body==1 and at(25)=="body21","Rechtsklick tauscht Jacken"); await drag(mid("eq",0,"body"),mid("bag",30)); ok(p.cloth.body==0 and at(30)=="body11","Ausgezogen")
	await drag(mid("bag",30),Vector2(3,300)); await wait(0.5); var sk:Array=w.structs.values().filter(func(x:Structure)->bool: return x.type=="sack"); ok(sk.size()==1 and at(30)=="-0","Fallen lassen legt einen Beutel ab"); w.hud.close(); ok(not p.lock and not u.open,"Schließen")
	var a:Act=sk[0].find_children("*","Act",true,false)[0]; ok(a.label.call()=="Beutel öffnen","Beutel bedienbar"); a.use.call(); await wait(0.4); ok(u.box=="s%d"%sk[0].id,"Beutel öffnet"); ev(mid("box",0),true,MOUSE_BUTTON_LEFT,true); await wait(0.5); ok(p.count("body1")==1 and not u.open,"Umschalt-Klick nimmt heraus, leerer Beutel schließt")
	w.open_box("l1"); await wait(0.4); ok(u.box=="l1" and not w.box_empty("l1"),"Kiste geöffnet"); ok(full.encloses(u.panel.get_global_rect()),"Kistenfenster passt"); var t0:=Bag.totals(p.bag); var t1:=Bag.totals(w.box("l1")); var i0:int=0; await drag(mid("bag",20),mid("box",0)); ok(w.box("l1")[0].get("id","")=="ammo" and p.bag[20].get("id","") in ["food","cloth"],"Tausch mit Kiste"); await drag(mid("box",0),mid("bag",33)); ok(p.bag[33].get("id","")=="ammo","Zurück ins gewünschte Fach"); u.take_all(); await wait(0.4)
	var t2:=Bag.totals(p.bag); var good:=true; for k in t1: good=good and t2.get(k,0)==t0.get(k,0)+t1[k]
	ok(good and t2.ammo==t0.ammo,"Nichts verloren oder verdoppelt"); ok(u.open and w.box_empty("l1"),"Kiste leer, Fenster bleibt offen"); u._sort(); ok(Bag.totals(p.bag)==t2,"Sortieren erhält alles"); w.hud.close()
	p.put("scrap",3); p.put("cloth",9); w.hud.open_inv(true); await wait(0.3); var bs:=u.right.find_children("*","Button",true,false); var am:int=p.count("ammo"); bs[0].button_down.emit(); await wait(0.2); ok(p.cloth.head==1,"Mütze an der Werkbank genäht"); bs=u.right.find_children("*","Button",true,false); bs[4].button_down.emit(); ok(p.count("ammo")==am+6,"Patronen hergestellt"); w.hud.close()
	for i in 45: p.put("scrap",50)
	await wait(0.4); ok(w.structs.values().any(func(x:Structure)->bool: return x.type=="sack" and Bag.count(x.items,"scrap")>0),"Voller Rucksack: Rest fällt zu Boden"); var all:int=p.count("scrap"); for x in w.structs.values(): if x.type=="sack": all+=Bag.count(x.items,"scrap")
	ok(all>=2250,"Dabei geht nichts verloren (%d)"%all)

func until(f:Callable,t:=10.0)->bool:
	var e:=0.0
	while e<t:
		if f.call(): return true
		await wait(0.1); e+=0.1
	return false
func story(w:Node3D)->void:
	var S:Story=w.story; var at:Dictionary=S.at_; p.set_physics_process(false); p.position=Vector3(0,80,0); w.pz.powered=false; await get_tree().physics_frame; await get_tree().physics_frame
	ok(S.goals().size()==1 and S.goals()[0][0].contains("Funkgerät"),"Erstes Ziel: Funkgerät"); w.c_story("radio"); ok(S.state.heard==1,"Erster Funkspruch"); w.c_story("radio"); ok(S.state.heard==1,"Zweiter erst mit Strom")
	w.c_story("take","battery"); w.c_story("take","pump"); w.c_story("take","track"); ok(S.state.parts.is_empty(),"Teile bleiben hinter Schloss und Riegel"); w.pz.powered=true; w.c_story("radio"); ok(S.state.heard==2 and S.goals().size()>=4,"Funk nach Relaisstation: neue Ziele"); ok(S.marks().size()>=4,"Kompass zeigt die Orte")
	for n in ["jaeger","wache","bauer","fischer","funker","schlitten0","schlitten1","schlitten2"]: w.c_story("note",n)
	ok(S.entries().size()==11,"Tagebuch sammelt Funk, Zettel und Kodetafel (%d)"%S.entries().size())
	for a in S.acts.get_children():
		var l:String=a.label.call(); if l!="": ok(await _near(a),"Erreichbar: %s"%l)
	w.c_story("lock","safe"); ok(S.open_locks()[0].contains("Kennung"),"Schloss steht mit Kennung im Tagebuch"); var perm:=S._perm(); var code:=""; for x in S.code_words(): code+=str(perm[Story.WORDS.find(x)])
	w.c_story("code","0000" if code!="0000" else "1111"); ok(not S.state.safe,"Falscher Code öffnet nicht"); w.c_story("code",code); ok(S.state.safe,"Kennung und Tafel ergeben den Code"); w.c_story("take","pump"); w.c_story("take","battery")
	for i in 3: w.c_story("braz",i)
	ok(S.heat(S.bowls[0][0]+Vector3(0.8,0,0))>30,"Feuerschale wärmt"); await wait(20); ok(not S.state.silo and S.state.thaw>10,"Luke taut (%d s)"%S.state.thaw); ok(await until(func()->bool: return S.state.silo,70),"Luke offen"); w.c_story("take","track")
	for i in 3: w.c_story("take",i)
	for i in 7: w.c_story("install")
	ok(S.state.running and S.state.filled==3,"Raupe komplett, Motor läuft"); w.c_story("radio"); ok(S.state.heard==3,"Dritter Funkspruch")
	w.save_game(); var keep:Dictionary=S.state.duplicate(true); Game.leave(); await wait(1.0); ok(Game.host(true),"Neu geladen"); await wait(1.0); ok(World.story.state.running and World.story.state.seed==keep.seed and World.story.raupe.show_.track.visible,"Geschichte bleibt gespeichert"); p=World.local
	World.story.set_state({}); ok(World.story.state.heard==0 and World.story.state.seed>0,"Alter Spielstand ohne Geschichte beginnt am Funkgerät")
func trip(w:Node3D)->void:
	w.lvl=0; ok(Trip.sized(["brute","husk","husk"]).size()==2 and Trip.sized(["brute","husk","husk"]).has("brute") and Trip.sized(["brute"]).size()==1,"Leicht: weniger Gegner"); w.lvl=2; ok(Trip.sized(["wolf","wolf","husk"]).size()==4,"Schwer: mehr Gegner"); w.lvl=1
	var S:Story=w.story; var T:Trip=S.trip; p=World.local; p.bag=Player.start_bag(); p.cloth={"head":2,"body":3,"hands":2,"feet":2}; w.wx.hour=20.0
	S.state.merge({"heard":3,"running":true,"filled":3,"fuel":[true,true,true],"parts":{"battery":true,"pump":true,"track":true},"inst":{"battery":true,"pump":true,"track":true}},true); w.s_story(S.state,"",null); await wait(0.5)
	var c:Structure=w.structs.get(S.state.cargo); ok(c!=null and c.label=="Ladefläche","Ladefläche an der Raupe"); w.c_put("s%d"%c.id,-1,"wood",20,-1); ok(p.have("wood")==6,"Reisevorrat zählt zu Hause nicht mit")
	var nb:=0; for a in S.raupe.get_children(): if a is Act and a.label.call()!="": nb+=1
	ok(nb==1 and S.raupe_act.label.call().contains("Fahrersitz"),"Einsteigen möglich"); w.c_story("seat"); await wait(0.3); ok(p.seat==0 and p.position.distance_to(S.raupe.position)<2.0,"Am Steuer"); w.c_story("unseat"); await wait(0.3); ok(p.seat<0 and S.raupe.gap(p.position)>0.3,"Ausgestiegen neben der Raupe"); w.c_story("seat"); await wait(0.2)
	w.c_story("depart"); await wait(0.5); ok(T.away() and T.pas!=null and p.position.x>2900 and w.wx.hour<10,"Abfahrt am Morgen"); var hf:=0.0; for i in 40: var q:=Vector3(Passage.cx(-i*24.0)+3.0,0,-i*24.0); var r:=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,140,q.z),Vector3(q.x,-20,q.z),1)); if r and r.collider.name=="Ground": hf=maxf(hf,absf(r.position.y-w.ter.height(q.x,q.z)))
	ok(hf<0.12,"Boden passt zur Höhenrechnung (%.2f)"%hf); ok(p.have("wood")==26,"Unterwegs zählt die Ladefläche mit"); T.auto=true; Engine.time_scale=2.0
	ok(await until(func()->bool: return T.z<Passage.LOG_Z+9.0 and T.v<1.0,90),"Vor der Baumsperre gestoppt (z %.0f)"%T.z); T.auto=false; w.c_story("unseat"); await wait(0.5); for e in w.enemies.values(): if not e.dead: e.take(999,Vector3.ZERO,1)
	ok(await _near(T.pas.logs[0].get_child(1)),"Baumstamm erreichbar"); for i in 3: w.c_story("log",i)
	w.c_story("seat"); T.auto=true; await wait(0.5); ok(await until(func()->bool: return S.state.ice==1,120),"Motor friert auf der Passhöhe ein"); await wait(2.5); ok(T.v==0.0 and w.wx.storm_t>0.75,"Raupe steht im Sturm"); T.auto=false; w.c_story("scrape"); ok(S.state.heat==16,"Freikratzen wirkt"); w._add_struct("campfire",Transform3D(Basis(),S.raupe.position+Vector3(5,0,0)),{"fuel":300.0}); ok(await until(func()->bool: return S.state.ice==2,40),"Feuer taut den Motor auf")
	w.save_game(); var fa:=FileAccess.open(Game.save_path(),FileAccess.READ); var sv:Dictionary=fa.get_var(); ok(sv.story.trip==1 and absf(sv.story.rp[1]-T.z)<1.0,"Spielstand kennt den Ort am Pass")
	T.auto=true; ok(await until(func()->bool: return S.state.ava==1,90),"Lawine löst sich"); ok(await until(func()->bool: return S.state.ava==2,60) and S.state.dig==0,"Lawine abgehängt (z %.0f)"%T.z)
	S.state.ava=1; T.ava_z=T.z+3.0; T.z=minf(T.z,-801.0); w.c_story("gate"); S.state.gate=false; w.s_story(S.state,"",null); ok(await until(func()->bool: return S.state.gate,90),"Tor gerammt"); ok(S.state.hp<100,"Rammen kostet Zustand (%d %%)"%S.state.hp)
	ok(await until(func()->bool: return S.state.trip==2,60),"Hafen erreicht"); T.auto=false; w.c_story("unseat"); await wait(0.5); ok(w.structs.values().any(func(x:Structure)->bool: return x.label.begins_with("Für euch")),"Kiste in der Halle"); p.position=w.ter.at(Passage.OX,-1000,0.2); var h0:float=S.state.hold; await wait(3); ok(S.state.hold<h0-1.5 and S.state.wave==1,"Kessel heizt, erste Welle"); ok(not T.can_line(0),"Leinen erst mit Dampf")
	var dn:Vector3=p.position; p.spawn_grace=0; p.damage(500); p.down_t=0.1; await wait(0.6); ok(p.position.x>2900 and not p.downed,"Erwachen neben der Raupe"); S.state.hold=0.4; ok(await until(func()->bool: return S.state.hold<=0,5),"Dampf ist da")
	for a in T.pas.acts.get_children(): var l:String=a.label.call(); if l.begins_with("Leine"): ok(await _near(a),"Erreichbar: %s"%l)
	w.c_story("line",0); w.c_story("line",1); ok(T.can_board(),"Gangway frei"); w.c_story("board"); await wait(0.5); ok(S.state.trip==3,"Alle an Bord, das Schiff legt ab"); ok(await until(func()->bool: return w.hud.mode=="end",25),"Schlussbild"); Engine.time_scale=1.0
	p.put("steel",3); w.c_story("again"); await wait(1.0); ok(S.state.winter==1 and not T.away() and T.pas==null and p.position.x<100 and w.hud.mode=="","Nächster Winter beginnt in der Hütte"); ok(S.state.heard==0 and not w.pz.powered and S.raupe.show_.track.visible and S.state.filled==0,"Geschichte beginnt neu, die Raupe braucht Diesel"); ok(p.count("steel")>=3 and w.structs.values().any(func(x:Structure)->bool: return x.label=="Dank der NORDSTERN") and w.structs.values().any(func(x:Structure)->bool: return x.label=="Ladefläche" and Bag.count(x.items,"wood")>0),"Sachen bleiben, Dank und Ladefläche liegen vor der Hütte")
	ok(w.spawn_enemy(w.ter.at(9,60)).hp>110,"Gegner sind zäher"); await wait(1.0)
func rescue(w:Node3D)->void:
	var S:Story=w.story; var R:Rescue=S.rescue; p=w.local; S.trip._next_winter(); await wait(0.5); for e in w.enemies.keys(): w.s_egone(e)
	ok(R.who.size()==3 and not R.can_find(),"Drei Verschollene, Peilgerät braucht erst die Antenne"); w.c_story("radio"); w.pz.powered=true; w.c_story("radio"); ok(R.can_find() and S.goals().any(func(g:Array)->bool: return g[0].contains("Notrufe")),"Peilgerät bereit"); p.position=w.ter.at(9,40,0.2); R._next(); ok(R.ch==0,"Erster Notruf gewählt")
	var v:Vector3=S.state.npos[0]-p.position; p.yaw=atan2(-v.x,-v.z); var a:=R.strength(p,0); p.yaw+=0.6; ok(a>0.25 and R.strength(p,0)<a*0.4,"Ausschlag zeigt die Richtung (%.2f)"%a)
	for i in 3: ok(await _near(R.acts[i]),"Erreichbar: Notruf %d"%(i+1))
	p.put("bandage",3); p.put("food",3); var b0:int=p.count("bandage"); for i in 3: R._use(i)
	ok(S.state.npc==[1,1,1] and p.count("bandage")==b0-3,"Alle versorgt"); ok(S.marks().size()>=3,"Begleiter auf dem Kompass"); for e in w.enemies.keys(): w.s_egone(e)
	var q:Vector3=w.ter.at(4,44,0.1); p.position=w.ter.at(6,38,0.2); R.who[0].position=q; R.who[1].position=q+Vector3(2,0,2); R.who[2].position=q+Vector3(-60,0,0); R.who[2].position.y=w.ter.height(q.x-60,q.z)+0.1; await wait(3); ok(R.who[0].position.distance_to(p.position)<4.5,"Folgt (%.1f m)"%R.who[0].position.distance_to(p.position)); ok(R.who[2].position.distance_to(p.position)>45,"Bleibt stehen, wenn man zu weit weg ist")
	R.who[2].position=q; p.position=w.ter.at(3,27,0.2); ok(await until(func()->bool: return R.saved()==3,20),"Alle in der Hütte (%d)"%R.saved()); w._new_day(); ok(w.structs.values().any(func(x:Structure)->bool: return x.label=="Von euren Gästen" and Bag.count(x.items,"meal")==2),"Morgens liegt ein Beutel bereit")
	w.save_game(); Game.leave(); await wait(1.0); ok(Game.host(true),"Neu geladen"); await wait(1.0); ok(World.story.rescue.saved()==3 and World.story.state.winter==1,"Rettung gespeichert"); p=World.local
	var old:Dictionary=World.story.state.duplicate(true); for k in Rescue.FRESH: old.erase(k)
	World.story.set_state(old); await wait(0.3); ok(World.story.state.nspot.size()==3 and World.story.rescue.who.size()==3 and World.story.rescue.saved()==0,"Spielstand aus 0.6 im zweiten Winter bekommt die Notrufe")
func _near(a:Act)->bool:
	var c:=a.global_position; var sp:=World.get_world_3d().direct_space_state; var cap:=CapsuleShape3D.new(); cap.radius=0.3; cap.height=1.6
	for dist in [1.1,1.5,1.9]:
		for k in 24:
			var an:=TAU*k/24; var e:Vector3=c+Vector3(cos(an),0,sin(an))*dist; var g:=p.ray(Vector3(e.x,c.y+0.9,e.z),Vector3.DOWN,3.5,1); if g.is_empty(): continue
			var q:=PhysicsShapeQueryParameters3D.new(); q.shape=cap; q.transform.origin=g.position+Vector3(0,1.0,0); q.collision_mask=1; if sp.intersect_shape(q,1).size(): continue
			e.y=g.position.y+1.68; if p.find_target(e,(c-e).normalized())==a: return true
	return false
## Dritter Winter: Bohrloch, Saenger, Stille
func see(w:Node3D)->void:
	var S:Story=w.story; var H:Heart=S.heart; p=World.local; ok(not H.on() and H._label().contains("Altes Bohrgerät"),"Bohrgerät schweigt im ersten Winter"); S.state.winter=1; S.trip._next_winter(); await wait(0.5); ok(S.state.winter==2 and H.on() and not S.rescue.on() and S.rescue.who.is_empty(),"Dritter Winter, eigenes Kapitel")
	w.c_story("radio"); w.pz.powered=true; w.c_story("radio"); ok(H.ready() and S.goals().any(func(g:Array)->bool: return g[0].contains("Sprengladung")) and S.marks().any(func(m:Array)->bool: return m[2]=="Bohrgerät"),"Ziel und Markierung")
	var a:Act; for c in S.acts.get_children(): if c is Act and c.position.distance_to(H.at()+Vector3(0,1,0))<0.2: a=c
	ok(a!=null and await _near(a),"Bohrgerät erreichbar"); H._use(); ok(S.state.h==0,"Ohne Ladung geht nichts"); p.put("steel",6); p.put("scrap",12); p.put("ammo",20); var am:=p.count("ammo"); H._use(); ok(S.state.h==1 and p.count("ammo")==am-20,"Ladung sitzt, der Bohrer läuft")
	p.position=w.ter.at(-40,20,0.2); await wait(1.0); var t0:float=S.state.ht; await wait(1.5); ok(is_equal_approx(S.state.ht,t0),"Bohrer steht, wenn niemand da ist"); p.position=H.at()+Vector3(0,0.2,9); await wait(1.5); ok(S.state.ht<t0-0.8,"Bohrer läuft mit jemandem am Loch")
	S.state.ht=0.2; ok(await until(func()->bool: return S.state.h==2 and w.enemies.has(H.boss),6),"Der Sänger kommt herauf"); var b:Enemy=w.enemies[H.boss]; p.set_physics_process(false); var o:=p.position; p.spawn_grace=0
	ok(b.armor(1)<0.3 and b.armor(2)<0.6,"Eispanzer hält"); w.c_throw("lure",b.position+Vector3(3,1,0),Vector3(0,-3,0)); ok(await until(func()->bool: return b.daze>0,5) and b.armor(1)==1.0,"Lockboje bringt ihn aus dem Takt"); var q:=b.position; await wait(1.0); ok(b.position.distance_to(q)<0.4,"Er steht still")
	b.daze=0.01; H.bell_t=0.0; await wait(0.3); w.c_orte("bell"); await wait(0.2); ok(b.daze>10,"Glocke wirkt auch"); b.daze=0.01; await wait(0.2); w.c_orte("bell"); await wait(0.2); ok(b.daze<=0,"Glocke wirkt nicht ständig")
	b.position=o+Vector3(0,0,-9); b.ability=0.2; b.seen=9; p.body=37; ok(await until(func()->bool: p.position=o; p.hp=100; return p.body<36.6 and w.alive()>=2,25),"Sein Gesang nimmt Wärme und ruft Erfrorene (%d Gegner)"%w.alive())
	w.save_game(); Game.leave(); await wait(1.0); Game.host(true); await wait(1.5); S=World.story; H=S.heart; p=World.local; w=World; ok(S.state.h==2 and w.enemies.has(H.boss),"Nach dem Laden ist er wieder da"); w.enemies[H.boss].take(99999,Vector3.ZERO,1); ok(await until(func()->bool: return S.state.h==3,4) and H.quiet() and H.done(),"Der Ton schweigt")
	w.open_box("e%d"%H.boss); await wait(0.4); ok(Bag.count(w.box("e%d"%H.boss),"steel")==12,"Beute des Sängers"); w.hud.close(); S.state.running=true; w.c_story("radio"); ok(S.state.heard==3,"NORDSTERN wartet")
## Tonbaender finden, Lockboje bauen und ausprobieren
func ton(w:Node3D)->void:
	var S:Story=w.story; var T:Tapes=S.tapes; p=World.local; T.refresh(); ok(T.goals().is_empty() and not T.all(),"Noch kein Tonband")
	for k in T.node:
		var q:Vector3=T.node[k].global_position; var r:=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3(0,0.3,0),q-Vector3(0,0.6,0),1)); print("INFO %s: Boden %.2f m darunter"%[k,q.y-r.position.y if r else -1.0])
		var a:Act; for c in T.node[k].get_children(): if c is Act: a=c
		if k=="tower": p.position=World.orte.pos.tower+Vector3(0.6,Orte.TOP+0.2,0.2); await wait(0.5)
		ok(k=="tower" or await _near(a),"Erreichbar: "+Tapes.TAPES[k][0]); T._use(k)
	ok(T.all() and S.entries().size()>=4 and S.goals(true).any(func(g:Array)->bool: return g[0].contains("4 von 4") and g[1]),"Alle vier im Tagebuch"); p.position=w.ter.at(9,40,0.2); await wait(0.5)
	p.put("steel",2); p.put("scrap",9); p.put("cloth",9); w.hud.open_inv(true); await wait(0.3); ok(w.hud.inv.right.find_children("*","Label",true,false).any(func(l:Label)->bool: return l.text.contains("Lockboje")),"Rezept Lockboje freigeschaltet"); w.hud.close()
	for e in w.enemies.keys(): w.s_egone(e)
	p.spawn_grace=0; p.hp=100; var o:=p.position; var h:Enemy=w.spawn_enemy(w.ter.at(9,66),Vector3.ZERO,"husk"); var b:Enemy=w.spawn_enemy(w.ter.at(14,64),Vector3.ZERO,"brute"); var f:Enemy=w.spawn_enemy(w.ter.at(4,66),Vector3.ZERO,"wolf"); for e in [h,b,f]: e.alert(o,99)
	await wait(3.0); p.put("lure",1,0); p.select(0); w.c_throw("lure",w.ter.at(34,62,1.0),Vector3(0,-3,0)); await wait(0.6); var l:Thrown=w.thrown.values()[-1]; ok(l.lit and l.kind=="lure","Lockboje läuft"); for i in 140: await wait(0.1); p.position=o; p.hp=100
	ok(h.position.distance_to(l.position)<7 and b.position.distance_to(l.position)<7,"Erfrorener und Koloss hören zu (%.1f und %.1f m)"%[h.position.distance_to(l.position),b.position.distance_to(l.position)]); ok(f.position.distance_to(o)<16,"Der Wolf hört nicht hin (%.1f m)"%f.position.distance_to(o)); f.take(999,Vector3.ZERO,1)
	h.take(10,Vector3.ZERO,1); await wait(3.0); ok(h.position.distance_to(l.position)>4.5 or h.state==2,"Ein Treffer reißt ihn heraus"); var li:=l.id; l.left=0.05; await wait(0.3); ok(not w.thrown.has(li),"Boje verstummt")
	for e in w.enemies.keys(): w.s_egone(e)
	w.save_game(); Game.leave(); await wait(1.0); Game.host(true); await wait(1.0); ok(World.story.tapes.all(),"Tonbänder gespeichert"); p=World.local
func foes(w:Node3D)->void:
	p=World.local; p.set_physics_process(true); p.set_build(-1); w.wx.hour=12.0; var o:Vector3=w.ter.at(9,40,0.2); p.position=o; p.hp=100; p.spawn_grace=0; await wait(1)
	# Wolf: kreist, beisst, meidet Feuer
	var e:Enemy=World.spawn_enemy(w.ter.at(9,62),Vector3.ZERO,"wolf"); e.alert(o,99); var near:=99.0; var t:=0.0
	while t<25 and p.hp>90: await wait(0.1); t+=0.1; near=minf(near,e.position.distance_to(p.position)); p.position=o; p.velocity=Vector3.ZERO
	ok(p.hp<=90,"Wolf greift an (HP %d nach %.0f s)"%[p.hp,t]); w._add_struct("campfire",Transform3D(Basis(),w.ter.at(10,41)),{"fuel":300.0}); await wait(6); p.hp=100; near=99.0
	for i in 100: await wait(0.1); near=minf(near,e.position.distance_to(o)); p.position=o
	ok(near>4.0,"Feuer hält den Wolf fern (%.1f m)"%near); e.take(999,Vector3.ZERO,p.pid); ok(e.dead,"Wolf tot"); w.open_box("e%d"%e.id); await wait(0.4); ok(Bag.count(w.box("e%d"%e.id),"meat")>0,"Wolf gibt Fleisch"); w.hud.close()
	p.put("meat",1,5); p.select(5); await wait(0.7); var cf:Structure; for s in w.structs.values(): if s.type=="campfire": cf=s
	p.select(5); p.add_fuel(cf); ok(p.count("meal")==1,"Fleisch gebraten"); p.body=35.0; p.eat_meat(true); ok(p.body>36 and p.full_t>200,"Warme Mahlzeit wirkt"); w.s_remove(cf.id)
	# Heuler
	p.body=37; e=w.spawn_enemy(w.ter.at(9,54),Vector3.ZERO,"howler"); e.alert(o,99); t=0.0
	while t<30 and p.body>36.4: await wait(0.1); t+=0.1; p.position=o; p.hp=100
	ok(p.body<=36.4,"Schrei nimmt Wärme (nach %.0f s, Abstand %.0f m)"%[t,e.position.distance_to(o)]); w.enemies[e.id].take(999,Vector3.ZERO,p.pid); await wait(0.5)
	# Koloss
	for x in w.enemies.values(): if not x.dead: x.take(999,Vector3.ZERO,p.pid)
	e=w.spawn_enemy(w.ter.at(9,52),Vector3.ZERO,"brute"); e.freeze(true); await wait(2); ok(e.position.distance_to(o)>9 and p.hp>=99,"Koloss bleibt im Eis"); ok(e.armor(1)<0.5 and e.armor(2)==1.0,"Panzer hält am Körper, nicht am Kopf"); w.c_throw("molotov",e.position+Vector3(0,3,0),Vector3(0,-6,0)); await wait(2.0)
	ok(not e.sleep and e.burn>0 and e.armor(1)==1.0,"Brandflasche weckt ihn und taut den Panzer"); ok(await until(func()->bool: p.position=o; return p.hp<70,30),"Koloss schlägt hart zu (HP %d)"%p.hp); p.hp=100; p.position=Vector3(0,80,0); p.set_physics_process(false); w.hurt_struct(-1,0); e.take(9999,Vector3.ZERO,p.pid); ok(e.dead,"Koloss besiegt"); w.open_box("e%d"%e.id); await wait(0.4); ok(Bag.count(w.box("e%d"%e.id),"steel")>=3,"Koloss lässt Stahl fallen"); w.hud.close()
	# Fangeisen
	p.set_physics_process(true); p.position=o; w._add_struct("trap",Transform3D(Basis(),w.ter.at(9,46))); var tp:Structure=w.structs.values()[-1]; e=w.spawn_enemy(w.ter.at(9,46)); await wait(0.6); ok(tp.open and e.hp<=25,"Fangeisen schnappt zu (HP %d)"%e.hp); w.c_door(tp.id); e.take(999,Vector3.ZERO,p.pid)
	# Herstellen und Bett
	p.put("steel",8); p.put("scrap",20); p.put("wood",20); p.put("rifle",1); p.put("axe",1); w.hud.open_inv(true); await wait(0.3); ok(w.hud.inv.right.find_children("*","Button",true,false).size()>=9,"Neue Rezepte an der Werkbank"); w.hud.close(); p.put("rifle2",1,0); for i in 10: if p.bag[i].get("id","")=="rifle2": p.sel=i
	p.bag_changed(); await wait(0.6); ok(p.wpn!=1 or p.mag_size()==8,"Jagdgewehr hat 8 Schuss")
	for x in w.enemies.values(): if not x.dead: x.take(999,Vector3.ZERO,p.pid)
	p.position=Vector3(1.8,w.ter.pad_y.cabin+0.3,18.3); w._add_struct("bed",Transform3D(Basis(),Vector3(1.2,w.ter.pad_y.cabin+0.18,18.6))); await wait(2); var b:Structure=w.structs.values()[-1]; w.wx.hour=23.0; await wait(0.5); var dy:int=w.day; p.lie_down(b); await wait(0.5); ok(w.day==dy+1 and w.wx.hour>7.5 and w.wx.hour<8.5,"Schlafen bis zum Morgen (Tag %d, %.1f Uhr)"%[w.day,w.wx.hour]); p.damage(500); p.down_t=0.1; await wait(1.0); ok(p.position.distance_to(b.position)<2.0,"Aufwachen im eigenen Bett")
func mk(w:Node,at_p:Vector3,it:Dictionary)->Structure: return w._add_struct("chest",Transform3D(Basis(),at_p),{"items":it})
func chests(w:Node)->void:
	get_tree().root.size=Vector2i(1600,900); var o:Vector3=w.ter.at(9,40,0.2); p.position=o; p.bag=Player.start_bag(); p.bag_changed(); await wait(0.5)
	var a:=mk(w,o+Vector3(3,0,0),{"wood":10,"scrap":4,"ammo":5}); var b:=mk(w,o+Vector3(0,0,6),{"wood":30,"cloth":8}); var far:=mk(w,o+Vector3(0,0,40),{"scrap":50})
	ok(p.have("wood")==46 and p.have("scrap")==4,"Nahe Truhen zählen mit, ferne nicht (%d Holz, %d Schrott)"%[p.have("wood"),p.have("scrap")])
	ok(p.has({"wood":20}) and not p.has({"scrap":5}),"Bauen mit Material aus Truhen möglich"); p.pay({"wood":20}); await wait(0.2); ok(p.count("wood")==0 and p.have("wood")==26 and Bag.count(a.items,"wood")==0,"Erst Rucksack, dann nächste Truhe (%d übrig)"%p.have("wood"))
	p.put("cloth",12,15); p.put("scrap",7,16); p.put("bandage",3,17); p.put("ammo",9,18); p.stash(); await wait(0.3); ok(Bag.count(b.items,"cloth")==20 and Bag.count(a.items,"scrap")==11 and p.count("cloth")==0,"Einlagern verteilt in die passenden Truhen"); ok(p.count("bandage")==4 and p.count("ammo")==19,"Rest und Patronen bleiben im Rucksack")
	for i in b.items.size(): b.items[i]={}
	b.items[7]={"id":"cloth","n":5}; b.items[2]={"id":"cloth","n":9}; b.items[12]={"id":"wood","n":3}; w.open_box("s%d"%b.id); await wait(0.3); w.c_sort.rpc_id(1,"s%d"%b.id); await wait(0.1); ok(b.items[0]=={"id":"wood","n":3} and b.items[1]=={"id":"cloth","n":14} and b.items[2].is_empty(),"Truhe sortieren")
	var u:InvUI=w.hud.inv; ok(Rect2(Vector2.ZERO,u.size).encloses(u.panel.get_global_rect()),"Truhenfenster passt %s"%u.panel.get_global_rect()); var e:LineEdit=u.right.find_child("Name",true,false); e.grab_focus(); e.text="Holz und Stoff"; var ke:=InputEventKey.new(); ke.physical_keycode=KEY_R; ke.pressed=true; u._input(ke); ok(not w.box_empty("s%d"%b.id),"Tippen im Namensfeld löst keine Tasten aus"); e.text_submitted.emit(e.text); await wait(0.2)
	ok(b.label=="Holz und Stoff" and b.tag.text==b.label and w._struct_data().any(func(d:Dictionary)->bool: return d.label==b.label),"Truhe beschriftet und im Spielstand"); w.hud.close()
	# Fundkisten: Reste blockieren nicht, eigene Ablage bleibt
	w.open_box("l3"); w.open_box("l4"); await wait(0.3); w.hud.close(); w.c_put.rpc_id(1,"l4",-1,"wood",2,-1); await wait(0.1); ok(w.kept.has(4) and not w.kept.has(3),"Eigene Ablage gemerkt"); for i in 25: w._new_day()
	ok(not w.looted.has(3) and w.looted.has(4),"Kiste mit Resten füllt sich neu, eigene Ablage bleibt")
	# Baeume wachsen nach
	var t:int=-1; for i in w.forest.trees.size(): if w.forest.trees[i][0].distance_to(p.position)>80: t=i; break
	w.forest.fell(t,Vector3.RIGHT,false); w.forest.fell(0,Vector3.RIGHT,false); var near:=-1; for i in w.forest.trees.size(): if w.forest.trees[i][0].distance_to(p.position)<15: near=i; break
	w.forest.fell(near,Vector3.RIGHT,false); for i in 60: w._new_day()
	ok(not w.forest.gone.has(t) and w.forest.bodies.has(t),"Ferner Baum nachgewachsen"); ok(w.forest.gone.has(near),"Neben der Basis wächst nichts nach")
	ok(w.story.cleared.size()>0 and w.story.cleared.keys().all(func(i:int)->bool: return w.forest.gone.has(i)),"An den Orten der Geschichte wächst nichts nach (%d)"%w.story.cleared.size())
	# Feuer
	var f:Structure=w._add_struct("campfire",Transform3D(Basis(),o+Vector3(-3,0,0)),{"fuel":10.0}); p.put("wood",3); p.add_fuel(f); await wait(0.1); ok(f.fuel>150 and f.fuel<165,"Ein Holz brennt 2,5 Minuten (%.0f)"%f.fuel)
	# Tod: Beutel mit der Haelfte, Markierung, Spielstand
	var dp:Vector3=w.ter.at(30,60,0.1); p.position=dp; p.bag=Player.start_bag(); p.put("wood",14); p.spawn_grace=0; p.damage(500); await wait(5.0); ok(not p.downed and p.position.distance_to(dp)>20,"Erwacht in der Hütte"); var sk:Array=w.structs.values().filter(func(x:Structure)->bool: return x.type=="sack" and x.label==p.pname)
	ok(sk.size()==1 and Bag.count(sk[0].items,"wood")==10 and p.count("wood")==10,"Hälfte der Vorräte liegt am Todesort"); ok(w.hud.all_marks().any(func(m:Array)->bool: return m[2]=="Deine Vorräte"),"Kompass zeigt die Stelle")
	w.p_mark.rpc(dp,false); await wait(0.2); ok(w.hud.marks.size()==1,"Markierung gesetzt"); w.save_game(); var fa:=FileAccess.open(Game.save_path(),FileAccess.READ); var d:Dictionary=fa.get_var(); ok(d.kept.has(4) and d.structs.any(func(x:Dictionary)->bool: return x.label=="Holz und Stoff"),"Spielstand enthält Namen und Ablage")
	# Spuren
	p.position=w.ter.at(9,40,0.05); for i in 12: p.position=w.ter.at(9+i*0.8,40,0.05); await wait(0.05)
	ok(w.tracks.n>=8,"Fußspuren entstehen (%d)"%w.tracks.n)
## Messung statt Pruefung: ein mittelguter Schuetze gegen die Nachtwelle von Tag --day, drei Naechte
## Komfort: Welten, Sicherungen, Tasten, Auffuellen, Ruecknahme, Notizen, Schwierigkeit
func _komfort()->void:
	var w:=World; var P:=w.ter.at(9,40,0.1); p.position=P; await wait(0.4)
	# Spielstaende
	for n in Game.WORLDS+1: for i in Game.BACKUPS+1: if n>0: DirAccess.remove_absolute(Game.save_path(n) if i==0 else Game.backup_path(n,i))
	ok(Game.save_path(1).ends_with("weltso%s.sav"%Game.args.part) and Game.save_path(3).ends_with("_3.sav"),"Dateinamen der Welten"); w.save_game(); var pk:=Game.peek(Game.save_path()); ok(pk.get("day")==w.day and pk.lv==1,"Welt wird beschrieben: %s"%pk)
	for i in 7: w.day=10+i; w.save_game(); Game.backup()
	ok(Game.peek(Game.backup_path(0,1)).day==16 and Game.peek(Game.backup_path(0,5)).day==12 and not FileAccess.file_exists(Game.backup_path(0,6)),"Fünf Sicherungen, jüngste zuerst"); w.day=1
	var raw:=FileAccess.get_file_as_bytes(Game.save_path()); var f:=FileAccess.open(Game.save_path(),FileAccess.WRITE); f.store_buffer(raw.slice(0,raw.size()/2)); f.close(); ok(Game.peek(Game.save_path()).has("bad"),"Halb geschriebener Stand wird erkannt"); ok(not Game.host(true) and Game.status!="","Kaputter Stand wird nicht geladen"); Game.backup(); ok(FileAccess.get_file_as_bytes(Game.save_path()).size()==raw.size()/2 and Game.peek(Game.backup_path(0,1)).day==16,"Und verdrängt keine Sicherung"); Game.status=""; w.save_game()
	# Tasten
	var j:=Game.code("jump"); var u:=Game.code("use"); Game.rebind("use",KEY_F6); ok(Game.txt("Drück {use} oder [E]")=="Drück F6 oder [F6]","Texte folgen der Belegung: "+Game.txt("Drück {use} oder [E]")); Game.rebind("jump",KEY_F6); ok(Game.code("use")==j and Game.code("jump")==KEY_F6,"Doppelte Taste wird getauscht"); Game.rebind("use",-3); ok(InputMap.action_get_events("use")[0] is InputEventMouseButton,"Maustaste belegbar"); Game.reset_keys(); ok(Game.code("use")==u and Game.code("jump")==j,"Zurückgesetzt")
	var seen:={}
	for k in Game.KEYS:
		if seen.has(k[1]) and not (k[0] in ["rotate","last"]): ok(false,"Taste doppelt: %s und %s"%[k[0],seen[k[1]]])
		seen[k[1]]=k[0]
	# Auffuellen und gesperrte Faecher
	w._add_struct("chest",Transform3D(Basis(),w.ter.at(11,41))); var ch:Structure=w.structs.values()[-1]; Bag.add(ch.items,"ammo",60); Bag.add(ch.items,"bandage",5); Bag.add(ch.items,"wood",50); Bag.add(ch.items,"cloth",10)
	p.bag=Player.start_bag(); p.fixed={}; p.put("wood",5); p.bag_changed(); var wi:=-1; for i in range(Bag.HOT,Bag.SIZE): if p.bag[i].get("id","")=="wood": wi=i
	if wi>=0: p.fixed[wi]=true
	var a0:=p.count("ammo"); p.fill(); await wait(0.4); ok(p.count("ammo")>=40 and p.count("bandage")>=3,"Aufgefüllt: Patronen %d auf %d, Verbände %d"%[a0,p.count("ammo"),p.count("bandage")]); ok(wi<0 or p.bag[wi].n==Bag.top("wood"),"Gesperrter Stapel wird voll"); var sum:=p.count("ammo")+Bag.count(ch.items,"ammo"); ok(sum==a0+60,"Nichts verdoppelt (%d)"%sum)
	var wd:=p.count("wood"); p.put("cloth",4); p.stash(); await wait(0.3); ok(p.count("wood")==wd,"Gesperrtes Fach bleibt beim Einlagern"); ok(p.count("cloth")==0,"Rest eingelagert")
	# Bauen, zuruecknehmen, abreissen
	p.put("wood",40); var w0:=p.count("wood")+Bag.count(ch.items,"wood"); p.set_build(Build.ORDER.find("foundation")); var fx:Array=w.snap("foundation",w.ter.at(16,44),0.0,{}); ok(fx[1]=="","Platz fürs Fundament: "+fx[1]); w.c_build("foundation",fx[0]); await wait(0.2); var fd:Structure=w.structs.values()[-1]; ok(fd.type=="foundation" and fd.fresh(),"Frisch gebaut"); var g0:=p.count("wood"); w.c_undo(); await wait(0.3); ok(not is_instance_valid(fd) or not w.structs.has(fd.id),"Zurückgenommen"); ok(p.count("wood")==g0+4,"Volle Rückgabe (%d)"%(p.count("wood")-g0))
	w.c_build("foundation",fx[0]); await wait(0.2); fd=w.structs.values()[-1]; fd.born-=400000; g0=p.count("wood"); w.c_undo(); await wait(0.2); ok(w.structs.has(fd.id),"Altes bleibt bei Rücknahme"); w.c_demolish(fd.id); await wait(0.2); ok(p.count("wood")==g0+2,"Altes gibt die Hälfte"); p.set_build(-1)
	# Alles ausbessern
	for i in 3: w._add_struct("spikes",Transform3D(Basis(),w.ter.at(6.0+i*2,37)))
	for q in w.structs.values(): if q.type=="spikes": w.hurt_struct(q.id,40)
	ok(w.damaged(P).size()>=3,"Beschädigte gefunden"); p.repair_all(); await wait(0.4); ok(w.damaged(p.position).is_empty(),"Alles im Umkreis ausgebessert (%d offen)"%w.damaged(p.position).size())
	# Notizen, Vorhersage, Schild, Chat
	w.c_note(Vector2(12,30),"Gutes Holz"); await wait(0.1); ok(w.notes.size()==1,"Kartennotiz"); w._add_struct("sign",Transform3D(Basis(),w.ter.at(4,42))); var sg:Structure=w.structs.values()[-1]; w.c_label(sg.id,"Zum See"); await wait(0.1); ok(sg.label=="Zum See","Schild beschriftet"); w.c_forecast(); await wait(0.1); w.p_chat.rpc("Hallo")
	w.hud.karte.toggle(); await wait(0.2); w.hud.karte.toggle(); w.hud.parts.toggle(); await wait(0.2); ok(w.hud.mode!="","Baumenü offen"); w.hud.parts.toggle(); ok(w.hud.mode=="","Baumenü zu"); w.hud.open_menu(); await wait(0.2); w.hud.close(); p.sel=0
	# Schwierigkeit
	var cold:=[]; for l in 3: w.set_level(l); await wait(0.1); ok(w.lvl==l,"Stufe "+w.lv().name); p.hp=100; p.spawn_grace=0; w.s_hurt(20.0,P+Vector3(0,0,3)); cold.append(100-p.hp); p.hp=100
	ok(cold[0]<cold[1] and cold[1]<cold[2],"Treffer je Stufe %s"%[cold]); w.save_game(); var sv:=Game.read_save(Game.save_path()); ok(sv.lv==2 and sv.notes.size()==1,"Stufe und Notizen gespeichert"); w.set_level(1)
	# Pause, wenn allein
	w.hud.auto_pause=true; w.hud.open_menu(); await get_tree().process_frame; await get_tree().process_frame; ok(get_tree().paused,"Menü hält das Spiel allein an"); w.hud.close(); await get_tree().process_frame; await get_tree().process_frame; ok(not get_tree().paused,"Und lässt es weiterlaufen"); w.hud.auto_pause=false
## Bergwerk: hinein, Ladung holen, sprengen, Erz, wieder hinaus. Dazu die uebrigen neuen Orte ablaufen
func _mine()->void:
	var w:=World; var O:=w.orte; var M:Mine=O.mine; p.hp=100; p.spawn_grace=9999
	for n in Orte.WANT2: ok(O.pos.has(n),"Ort steht: "+n)
	p.position=O.pos.mine+Vector3(0,0.3,0); await wait(0.6); ok(p.is_on_floor(),"Schachthaus hat Boden"); M.enter(true); await wait(0.6); ok(Orte.deep(p.position) and p.is_on_floor(),"Unter Tage (%.1f)"%p.position.y); ok(w.alive()==0 and w.enemies.size()>0,"Bewohner zählen nicht als Nachtwelle (%d)"%w.enemies.size()); for e in w.enemies.values(): w.s_egone(e.id)
	var go:=func(q:Vector3,t:String)->void: ok(await walk(M.at(q),30.0,0.6),t+" (%s)"%[(p.position-M.base).snappedf(0.1)])
	await go.call(Vector3(0,0,-9.6),"Hauptstollen"); await go.call(Vector3(-7.5,0,-9.6),"Seitenstollen"); await go.call(Vector3(-10.2,0,-8.0),"Aufenthaltsraum"); await go.call(Vector3(-7.5,0,-9.6),"zurück"); await go.call(Vector3(-0.8,0,-9.6),"Hauptstollen"); await go.call(Vector3(-0.8,0,-18.2),"weiter"); await go.call(Vector3(8.0,0,-18.2),"Erzstrecke"); await go.call(Vector3(11.4,0,-17.4),"Erzkammer")
	w.c_orte("mine","put"); ok(M.st().step==0,"Ohne Ladung nichts anzubringen"); w.c_orte("mine","take"); ok(M.st().step==1,"Ladung genommen")
	var s0:=p.count("steel"); w.c_orte("mine",["ore",0]); await wait(0.2); ok(p.count("steel")==s0+1,"Stahl aus der Ader"); w.c_orte("mine",["ore",0]); w.c_orte("mine",["ore",4]); await wait(0.2); ok(p.count("steel")==s0+1,"Leere und verschüttete Ader geben nichts"); w.day+=2; ok(M.ripe(0),"Nach zwei Tagen wieder da")
	await go.call(Vector3(8.0,0,-18.2),"Zurück durch die Strecke"); await go.call(Vector3(-0.9,0,-18.2),"Hauptstollen"); await go.call(Vector3(-0.9,0,-25.2),"Bis zum Schutt"); ok(not await walk(M.at(Vector3(0,0,-30)),4.0),"Schutt versperrt den Weg"); w.c_orte("mine","put"); ok(M.st().step==2 and M.charge.visible,"Ladung sitzt"); await walk(M.at(Vector3(-0.9,0,-25))); await walk(M.at(Vector3(-0.9,0,-13)))
	w.c_orte("mine","blow"); await wait(5.0); ok(M.st().step==3 and not M.rubble.visible,"Gesprengt"); ok(w.enemies.values().any(func(e:Enemy)->bool: return e.kind=="brute"),"Koloss in der Kaverne")
	for i in 40:
		if w.enemies.values().any(func(e:Enemy)->bool: return e.position.distance_to(p.position)<4.0): break
		await wait(0.5)
	ok(w.enemies.values().any(func(e:Enemy)->bool: return e.position.distance_to(p.position)<4.0),"Die Bewohner kommen durch den Stollen"); for e in w.enemies.values(): w.s_egone(e.id)
	p.hp=100; await go.call(Vector3(-0.9,0,-25.2),"Zum Durchbruch"); await go.call(Vector3(0,0,-31),"In die Kaverne"); await go.call(Vector3(-0.8,0,-45.2),"Zum Tresor")
	for a in M.find_children("*","Act",true,false): if a.label.call()!="": ok(_near(a),"Erreichbar: "+a.label.call())
	w.save_game(); ok(Game.read_save(Game.save_path()).orte.mine.step==3,"Bergwerk im Spielstand"); w.c_orte("mine",["ore",4]); await wait(0.1)
	M.enter(false); await wait(0.6); ok(p.position.distance_to(O.pos.mine)<4.0 and p.is_on_floor(),"Wieder oben")
	p.position=O.pos.mine+Vector3(0,0.1,0); await wait(0.3); var out:Vector3=(w.ter.at(O.pos.mine.x,O.pos.mine.z-7)); ok(await walk(out,15.0),"Aus dem Schachthaus"); ok(await walk(O.pos.mine+Vector3(0,0,-1),15.0),"Und wieder hinein")
	for n in ["bus","stand","ring"]:
		for a in w.find_children("*","Act",true,false): if a.global_position.distance_to(O.pos[n])<9.0 and a.label.call()!="": ok(_near(a),"%s erreichbar: %s"%[n,a.label.call()])
	p.position=O.pos.ring+Vector3(0,0.3,0); w.day=4; w.wx.hour=23.5; w.wx.storm=0; await wait(1.0); ok(O.heat(p.position)>0,"Steinkreis wärmt bei Nordlicht (%.0f, Nordlicht %.1f)"%[O.heat(p.position),w.wx.aurora()]); w.wx.hour=12.0; await wait(0.5); ok(O.heat(p.position)==0,"Am Tag nicht")
func _bal()->void:
	var w:=World; var dy:=int(Game.args.get("day","1")); var res:=[]; var skill:=float(Game.args.get("skill","0.72")); var sight:=float(Game.args.get("sight","70")); var melee:=Game.args.has("melee"); Engine.time_scale=4.0
	for run_i in int(Game.args.get("runs","2")):
		w.day=dy; w.wx.hour=20.0; w.storm_in=9999; p.position=w.ter.at(9,38,0.2); p.hp=100; p.body=37; p.downed=false; p.bag=Player.start_bag(); p.put("ammo",80); p.select(0); p.mag=5; p.torch=true; p.spawn_grace=0; seed(dy*100+run_i)
		for e in w.enemies.values(): w.s_egone(e.id)
		await wait(0.5); w.spawn_near(p.position,maxi(1,roundi((2+1+mini(dy,5))*w.lv().num)),true,42.0,62.0,w._mix(),randf()*TAU); var kinds:={}; for e in w.enemies.values(): kinds[e.kind]=kinds.get(e.kind,0)+1
		var a0:=p.count("ammo")+p.mag; var t:=0.0; var lost:=0.0; var lh:=p.hp; var low:=100.0
		while t<110 and not p.downed:
			await get_tree().physics_frame; var dt:=get_physics_process_delta_time(); t+=dt; p.body=37; p.wet=0; if p.hp<lh: lost+=lh-p.hp
			lh=p.hp; low=minf(low,p.hp); if w.enemies.values().all(func(e:Enemy)->bool: return e.dead): break
			_aim_bot(w,dt,sight,skill,melee); lh=p.hp
		Input.action_release("back"); var left:=0; for e in w.enemies.values(): left+=0 if e.dead else 1; if not e.dead: print("INFO    uebrig: %s Zustand %d Abstand %.1f Hoehe %.1f stuck %.1f hunt %s ziel %.0f"%[e.kind,e.state,e.position.distance_to(p.position),e.position.y-p.position.y,e.stuck,e.hunt,e.goal.distance_to(p.position)])
		res.append([kinds,left,roundi(t),roundi(lost),roundi(low),a0-p.count("ammo")-p.mag,p.downed]); print("INFO Tag %d Nacht %d: %s, uebrig %d, %d s, Schaden %d, tiefste HP %d, Schuss %d%s"%([dy,run_i+1]+res[-1].slice(0,6)+["  AM BODEN" if p.downed else ""]))
## Ein Bild lang zielen, ausweichen, schiessen
func _aim_bot(w:Node3D,dt:float,sight:float,skill:float,melee:bool)->void:
	var best:Enemy=null; var bd:=sight
	for e in w.enemies.values(): if not e.dead and e.kind!="heim" and e.position.distance_to(p.position)<bd: bd=e.position.distance_to(p.position); best=e
	if best==null: return
	var o:=p.cam.global_position; var tp:=best.global_position+Vector3(0,1.2 if best.kind!="wolf" else 0.6,0); var v:=tp-o; p.yaw=lerp_angle(p.yaw,atan2(-v.x,-v.z),minf(1,dt*7)); p.pitch=lerpf(p.pitch,atan2(v.y,Vector2(v.x,v.z).length()),minf(1,dt*7))
	if p.hp<45 and p.count("bandage")>0 and bd>6: p.heal()
	if bd<4.5 and not melee: Input.action_press("back")
	else: Input.action_release("back")
	if p.busy>0: return
	var want:=1 if melee or bd<2.3 or p.count("ammo")+p.mag==0 else 0
	if p.sel!=want: p.select(want); return
	var f:=-p.cam.global_basis.z; if f.dot(v.normalized())<0.985: return
	if want==1: p.attack(); return
	if p.mag==0: p.attack(); return
	if bd>48.0 or p.ray(o,v.normalized(),bd-0.8,1).size(): return
	p.busy=0.0; var off:=Vector3.ZERO; if randf()>skill: off=Vector3(0.9,0.5,0)*(1 if randf()<0.5 else -1)
	elif randf()<(0.2 if best.kind!="brute" else 0.65): off=Vector3(0,{"husk":0.5,"brute":1.15,"howler":0.55}.get(best.kind,0.0),0)
	var q:=tp+off-o; p.yaw=atan2(-q.x,-q.z); p.pitch=atan2(q.y,Vector2(q.x,q.z).length()); p.aim=1.0; p.recoil=0; p.velocity.x=0; p.velocity.z=0; p._view(0.0); p.shoot(); p.busy=1.15
## Messung: Bohrloch halten und den Saenger besiegen (braucht --story, --lures=N Lockbojen)
func _saenger()->void:
	World.lvl=int(Game.args.get("lvl","1")); var w:=World; var S:Story=w.story; var H:Heart=S.heart; var skill:=float(Game.args.get("skill","0.5")); seed(int(Game.args.get("day","1"))); S.state.winter=2; S.state.heard=2; S.state.boss=2; w.pz.powered=true; w.s_story(S.state,"",null)
	p.bag=Player.start_bag(); p.cloth={"head":2,"body":3,"hands":2,"feet":2}; p.put("ammo",120); p.put("bandage",5); p.put("steel",6); p.put("scrap",12); var o:=H.at()+Vector3(0,0.2,8); p.position=o; p.select(0); p.mag=5; p.torch=true; p.spawn_grace=0; H._use(); w.wx.hour=12.0
	Engine.time_scale=4.0; var t:=0.0; var tb:=0.0; var downs:=0; var lost:=0.0; var lh:=p.hp; var a0:=p.count("ammo"); var was:=false; var lures:=int(Game.args.get("lures","3")); var next:=6.0; var most:=0; var d1:=0
	while S.state.h!=3 and t<330:
		await get_tree().physics_frame; var dt:=get_physics_process_delta_time(); t+=dt; p.body=37; p.wet=0; if p.hp<lh: lost+=lh-p.hp
		lh=p.hp; most=maxi(most,w.alive()); if p.downed and not was: downs+=1
		if S.state.h==1: d1=downs
		was=p.downed; if p.downed: Input.action_release("back"); continue
		if S.state.h==2 and w.enemies.has(H.boss):
			tb+=dt; next-=dt; if next<=0 and lures>0 and w.enemies[H.boss].position.distance_to(p.position)<20: next=22.0; lures-=1; w.c_throw("lure",w.enemies[H.boss].position+Vector3(2,1,0),Vector3(0,-3,0))
		if p.position.distance_to(o)>17: Input.action_release("back"); p.position=p.position.move_toward(o,dt*3.5) if p.position.distance_to(o)<40 else o
		_aim_bot(w,dt,float(Game.args.get("sight","26")),skill,false); lh=p.hp
	Input.action_release("back"); print("INFO Bohrloch: %d s, davon Sänger %d s, besiegt %s, am Boden %d (davor %d), Schaden %d, Schuss %d, höchstens %d Gegner, Rest HP %d"%[t,tb,S.state.h==3,downs,d1,lost,a0-p.count("ammo"),most,w.enemies[H.boss].hp if w.enemies.has(H.boss) else -1.0])
## Messung: die drei Ueberfaelle am Pass, jeweils neben der stehenden Raupe (braucht --story)
func _pass()->void:
	World.lvl=int(Game.args.get("lvl","1")); var w:=World; var S:Story=w.story; var T:Trip=S.trip; var skill:=float(Game.args.get("skill","0.5")); seed(int(Game.args.get("day","1")))
	S.state.merge({"heard":3,"running":true,"filled":3,"trip":1,"winter":int(Game.args.get("winter","0")),"parts":{"battery":true,"pump":true,"track":true},"inst":{"battery":true,"pump":true,"track":true}},true); w.s_story(S.state,"",null); Engine.time_scale=4.0
	for e in [["Baumsperre",Passage.LOG_Z+10.0],["Passhöhe",Passage.ICE_Z-1.0],["Hafentor",Passage.GATE_Z+14.0]]:
		S.state.ava=0 if e[1]>Passage.AVA_Z else 2; if e[0]=="Hafentor": S.state.ice=2
		T.put(Passage.cx(e[1]),e[1],Passage.dir(e[1])); p.bag=Player.start_bag(); p.cloth={"head":2,"body":3,"hands":2,"feet":2}; p.put("ammo",60); p.put("bandage",3); p.hp=100; p.downed=false; p.torch=true; p.select(0); p.mag=5; p.spawn_grace=0; var o:Vector3=w.ter.at(Passage.cx(e[1])+3.2,e[1],0.2); p.position=o
		var t:=0.0; var downs:=0; var lost:=0.0; var lh:=p.hp; var a0:=p.count("ammo"); var was:=false; var k0:int=S.state.kills; var h0:float=S.state.hp; var most:=0
		while t<90 and (t<14 or w.alive()>0):
			await get_tree().physics_frame; var dt:=get_physics_process_delta_time(); t+=dt; p.body=37; p.wet=0; if p.hp<lh: lost+=lh-p.hp
			lh=p.hp; most=maxi(most,w.alive()); if p.downed and not was: downs+=1
			was=p.downed; if p.downed: Input.action_release("back"); continue
			_aim_bot(w,dt,float(Game.args.get("sight","20")),skill,false); lh=p.hp
			if Vector2(p.position.x-o.x,p.position.z-o.z).length()>14.0: Input.action_release("back"); p.position=p.position.move_toward(o,dt*3.5)
		Input.action_release("back"); print("INFO %s, Winter %d: %d s, höchstens %d Gegner, besiegt %d, übrig %d, am Boden %d, Schaden %d, Raupe -%d, Schuss %d"%[e[0],S.state.winter,t,most,S.state.kills-k0,w.alive(),downs,lost,h0-S.state.hp,a0-p.count("ammo")])
		for x in w.enemies.keys(): w.s_egone(x)
## Messung: allein den Kai halten, bis der Kessel laeuft (--day=N ist der Startwert des Zufalls, --winter=1 der zweite Winter, braucht --story)
func _hafen()->void:
	World.lvl=int(Game.args.get("lvl","1")); var w:=World; var S:Story=w.story; var T:Trip=S.trip; var skill:=float(Game.args.get("skill","0.6")); seed(int(Game.args.get("day","1")))
	var host:=multiplayer.is_server(); if Game.args.has("zwei"): Engine.time_scale=1.0; await until(func()->bool: return w.players.size()==2,60.0)
	if host: S.state.merge({"heard":3,"running":true,"filled":3,"trip":1,"gate":true,"ava":2,"ice":2,"log":[true,true,true],"winter":int(Game.args.get("winter","0")),"parts":{"battery":true,"pump":true,"track":true},"inst":{"battery":true,"pump":true,"track":true}},true); S.state.ev={"log":true,"gate":true}; w.s_story.rpc(S.state,"",null); T.put(Passage.OX,Passage.PORT_Z-6.0,0.0)
	else: await until(func()->bool: return S.state.get("trip",0)==2,60.0)
	p.bag=Player.start_bag(); p.cloth={"head":2,"body":3,"hands":2,"feet":2}; p.put("ammo",80); p.put("bandage",4); p.position=w.ter.at(Passage.OX+(0.0 if host else 5.0),-1000,0.2); p.select(0); p.mag=5; p.torch=true; p.spawn_grace=0; var help:=0.0
	await wait(0.5); Engine.time_scale=4.0; var t:=0.0; var downs:=0; var lost:=0.0; var lh:=p.hp; var a0:=p.count("ammo"); var was:=false; var most:=0
	while S.state.hold>0 and t<400:
		await get_tree().physics_frame; var dt:=get_physics_process_delta_time(); t+=dt; p.body=37; p.wet=0; if p.hp<lh: lost+=lh-p.hp
		lh=p.hp; most=maxi(most,w.alive()); if p.downed and not was: downs+=1; print("INFO    am Boden nach %d s, Welle %d, %d Gegner"%[t,S.state.wave,w.alive()])
		var o:Player=null; for q in w.players.values(): if q!=p and q.downed and not p.downed: o=q
		help=help+dt if o else 0.0; if help>8.0: help=0.0; w.c_revive.rpc_id(1,o.pid)
		was=p.downed; if p.downed: Input.action_release("back"); continue
		if p.position.z>-985.0 and p.seat<0 and downs>0 and lh==70: p.position=w.ter.at(Passage.OX,-1000,0.2)
		_aim_bot(w,dt,float(Game.args.get("sight","20")),skill,false); lh=p.hp
		if Vector2(p.position.x-Passage.OX,p.position.z+1000.0).length()>24.0: Input.action_release("back"); p.position=p.position.move_toward(w.ter.at(Passage.OX,-1000,0.1),dt*3.5)	# bleibt am Kai
	Input.action_release("back"); print("INFO Hafen, Winter %d, %d Spieler: %d s, Wellen %d, am Boden %d, Schaden %d, Schuss %d, besiegt %d, hoechstens %d zugleich, uebrig %d"%[S.state.winter,w.players.size(),t,S.state.wave,downs,lost,a0-p.count("ammo"),S.state.kills,most,w.alive()])
	for e in w.enemies.values(): if not e.dead: print("INFO    uebrig: %s Zustand %d bei (%.0f, %.1f, %.0f), Spieler (%.0f, %.1f, %.0f), Abstand %.1f, stuck %.1f hunt %s Ziel %.0f"%[e.kind,e.state,e.position.x-3000,e.position.y,e.position.z,p.position.x-3000,p.position.y,p.position.z,e.position.distance_to(p.position),e.stuck,e.hunt,e.goal.distance_to(p.position)])
## Beute hochrechnen: 400 Durchlaeufe ueber alle Fundkisten
func _eco()->void:
	var w:=World; var need:={"cloth":0,"scrap":0}
	for s in Game.CRAFT_CLOTH: for c in Game.CRAFT_CLOTH[s]: for k in c: need[k]+=c[k]
	print("INFO Kleidung komplett je Spieler: %s"%need)
	for n in [1,2,4]:
		var tot:={}; for i in n: w.players[1000+i]=p
		w.players.erase(1)
		for r in 400:
			for a in w.loot_acts:
				var tab:String=a.get_meta("tab"); var d:=w.roll(tab) if tab in ["start","parka","crypt","mine"] else w.share(w.roll(tab))
				for k in d: tot[k]=tot.get(k,0)+d[k]
		var o:=[]; for k in tot: o.append("%s %.0f"%[k,tot[k]/400.0/n])
		for i in n: w.players.erase(1000+i)
		w.players[1]=p; print("INFO %d Spieler, einmal alles geleert, je Spieler: %s"%[n,", ".join(o)])

func _orte()->void:
	var w:=World; var O:=w.orte; Engine.time_scale=3.0
	ok(O.pos.size()==15 and O.loot_ids.size()==19,"Orte und Fundkisten angelegt (%d Kisten)"%w.loot_acts.size())
	for k in Orte.WANT.keys()+Orte.WANT2.keys()+Orte.WANT3.keys():
		var q:Vector3=O.pos[k]; var worst:=0.0; for a in 8: var u:=Vector3(q.x+cos(a*PI/4)*4,0,q.z+sin(a*PI/4)*4); worst=maxf(worst,absf(w.ter.height(u.x,u.z)-w.ter.height(q.x,q.z)))
		print("INFO %s bei (%.0f, %.0f), Gelände schwankt %.1f m"%[k,q.x,q.z,worst])
	# Turm
	var T:Vector3=O.pos.tower; p.position=w.ter.at(T.x,T.z+3.5,0.1); await wait(0.6); p.climb(T+Vector3(0,Orte.TOP+0.12,0.75)); await wait(3.5); ok(p.position.y>T.y+Orte.TOP-0.2 and p.is_on_floor(),"Leiter führt auf den Turm (%.1f m)"%(p.position.y-T.y))
	ok(O.state.seen.has("tower"),"Turm entdeckt"); ok(not O.state.seen.has("chapel"),"Kapelle noch unbekannt"); w.c_orte("look"); await wait(0.2); ok(O.state.seen.size()==15,"Vom Turm aus alle Orte auf der Karte"); await walk(T+Vector3(0.9,0,-0.6),4.0); await walk(T+Vector3(0,0,0.9),4.0); p.climb(w.ter.at(T.x,T.z+3.5,0.1)); await wait(3.5); ok(p.position.y<T.y+1.5 and p.hp>99,"Und heil wieder hinunter")
	# Kapelle
	var x:=Transform3D(Basis(Vector3.UP,2.4),O.pos.chapel); p.position=w.ter.at((x*Vector3(0,0,7)).x,(x*Vector3(0,0,7)).z,0.2); await wait(0.5); ok(await walk(x*Vector3(0,0,3),12.0),"In die Kapelle hinein (%s)"%(x.affine_inverse()*p.position)); ok(await walk(x*Vector3(0,0,-1.0)),"Bis vor die Kerzen")
	var li:=-1; for i in O.loot_ids: if w.loot_acts[i].get_meta("tab")=="crypt": li=i
	w.c_open("l%d"%li); ok(not w.looted.has(li),"Gruft ist verschlossen")
	var sol:=-1
	for m in 64:
		var t:int=O.state.candles; for i in 6: if (m>>i)&1: t=Orte.press(t,i)
		if t==63: sol=m; break
	ok(sol>0,"Kerzenrätsel lösbar")
	for st in [0b010110,0b100101,0b001001,0b110010]:
		var can:=false
		for m in 64:
			var t:int=st; for i in 6: if (m>>i)&1: t=Orte.press(t,i)
			if t==63: can=true
		ok(can,"Startstellung %d lösbar"%st)
	for i in 6: if (sol>>i)&1: w.c_orte("candle",i); await wait(0.05)
	ok(O.state.crypt,"Alle Kerzen brennen, Altar offen"); w.c_open("l%d"%li); await wait(0.2); ok(w.looted.has(li) and Bag.count(w.box("l%d"%li),"steel")==5,"Gruft enthält Stahl"); w.hud.close()
	# Saege
	var wd:=p.count("wood"); w.c_orte("saw"); await wait(0.2); ok(p.count("wood")==wd+24,"Säge gibt 24 Holz"); w.c_orte("saw"); await wait(0.2); ok(p.count("wood")==wd+24,"Nur einmal am Tag"); for e in w.enemies.values(): w.s_egone(e.id)
	# Angeln
	p.position=O.holes[0]+Vector3(1.2,0.1,0.8); await wait(0.5); O._fish(0); O.fish.t=0.1; await wait(0.3); ok(O.fish.get("win",0)>0,"Fisch beißt an"); var it:=p.count("fish")+p.count("scrap"); O._fish(0); await wait(0.1); ok(p.count("fish")+p.count("scrap")>it,"Fang gelandet")
	# Kochen und Tee
	var cf:=w._add_struct("campfire",Transform3D(Basis(),p.position+Vector3(2,0,0)),{"fuel":300.0}); p.put("fish",1,3); p.bag[4]={"id":"thermos0","n":1}; p.select(4); p.add_fuel(cf); ok(p.in_hand()=="thermos","Tee gekocht"); p.body=35.0; p.drink(); ok(p.body>36.0 and p.in_hand()=="thermos0" and p.full_t>200,"Tee wärmt")
	# Bauteile: Haus mit Schraegen, Treppe, Zaun
	p.position=w.ter.at(9,40,0.1); var o:=Transform3D(Basis(Vector3.UP,0.3),w.ter.at(-9,37)); o.origin.y+=0.5; for q in [[0,0],[0,1],[1,0],[1,1]]: w.c_build("foundation",o*Transform3D(Basis(),Vector3(q[0]*3,0,q[1]*3)))
	var r:=w.snap("slope",o*Vector3(0,3,0),0.3,{}); ok(r[1]!="","Dachschräge braucht Wand"); w.c_build("wall",o*Transform3D(Basis(Vector3.UP,PI/2),Vector3(-1.5,0,0))); r=w.snap("slope",o*Vector3(0,3,0),0.3+PI*0.9,{}); ok(r[1]=="" and absf((r[0].origin-o*Vector3(0,3,0)).length())<0.1,"Dachschräge rastet ein: "+r[1]); w.c_build("slope",r[0]); r=w.snap("slope",o*Vector3(0,3,0.4),0.3,{}); ok(r[1]!="","Nicht doppelt")
	r=w.snap("stairs",o*Vector3(3.2,0,0.2),0.35,{}); ok(r[1]=="" and r[0].origin.distance_to(o*Vector3(3,0,0))<0.1,"Treppe rastet ein: "+r[1]); w.c_build("stairs",r[0]); await wait(0.3)
	p.position=o*Vector3(3,0.2,2.2); await wait(0.4); await walk(o*Vector3(3,0,-1.3),8.0,0.35); ok(p.position.y>o.origin.y+2.2,"Treppe begehbar (%.1f m)"%(p.position.y-o.origin.y))
	var z:=w.ter.at(20,44); r=w.snap("palisade",z,0.0,{"normal":Vector3.UP}); ok(r[1]=="","Palisade steht: "+r[1]); w.c_build("palisade",r[0]); r=w.snap("gate",z+Vector3(2.4,0,0.3),0.0,{"normal":Vector3.UP}); ok(r[1]=="" and absf(r[0].origin.x-z.x-3.0)<0.1,"Tor rastet an der Palisade ein (%s)"%r[1]); w.c_build("gate",r[0])
	var g:Structure=w.structs.values()[-1]; w.hurt_struct(g.id,200); ok(g.hp<200,"Tor beschädigt"); w.c_repair(g.id); ok(g.hp>285,"Ausgebessert (%d)"%g.hp); w.c_door(g.id); await wait(1.0); p.position=g.position+Vector3(0,0.2,2); await wait(0.3); ok(await walk(g.position+Vector3(0,0,-2)),"Durchs offene Tor")
	w._add_struct("torch",Transform3D(Basis(),w.ter.at(9,46)),{"fuel":600.0}); ok(w.fire_near(w.ter.at(9,44),6.0)!=Vector3.ZERO,"Fackel verjagt Wölfe")
	# Rentier: flieht, laesst sich erlegen
	p.position=w.ter.at(9,40,0.1); var e:=w.spawn_enemy(w.ter.at(9,55),Vector3.ZERO,"ren"); await wait(0.3); var d0:=e.position.distance_to(p.position); ok(w.alive()==0,"Rentier zählt nicht als Gegner"); w.p_shot.rpc(p.position,p.position+Vector3(0,9,0),Vector3.UP,false); await wait(3.0); ok(e.position.distance_to(p.position)>d0+8,"Rentier flieht vor dem Schuss (%.0f auf %.0f m)"%[d0,e.position.distance_to(p.position)]); e.take(200,Vector3.ZERO,1); await wait(0.2); w.c_open("e%d"%e.id); await wait(0.2); ok(e.dead and Bag.count(w.box("e%d"%e.id),"meat")>2,"Rentier gibt Fleisch"); w.hud.close()
	# Karte und Spielstand
	w.hud.karte.toggle(); ok(w.hud.mode=="map" and p.lock,"Karte geht auf"); w.p_way.rpc(Vector3(5,0,5),true); await wait(0.2); ok(w.hud.marks.has("way1"),"Wegpunkt gesetzt"); w.hud.karte.toggle(); ok(w.hud.mode=="","Karte geht zu"); w.save_game(); var fa:=FileAccess.open(Game.save_path(),FileAccess.READ); var sv:Dictionary=fa.get_var(); ok(sv.orte.crypt and sv.orte.seen.size()==15,"Orte im Spielstand")
	O.set_state({}); ok(O.state.seen==["cabin"] and O.state.off.is_empty(),"Alter Spielstand ohne Orte lädt"); w._add_struct("campfire",Transform3D(Basis(),O.pos.mill+Vector3(2,0,2))); O.set_state({}); ok(O.state.off==["mill"],"Wo jemand gebaut hat, bleibt der Ort weg")

## Versorgungsabwurf und Lauerer
func _drop()->void:
	var w:Node3D=World; var S:Story=w.story; var D:Drop=S.drop; var p:Player=w.players[1]
	S.state.heard=1; S.state.erase("drop"); S.state.erase("dday"); S.set_state(S.state); ok(S.state.has("drop") and not D.on(),"Alter Stand ohne Abwurf lädt")
	var far:=0; for i in 25: var c:=D.find(); if c!=Vector2.INF and w.forest.free_spot(c): far+=1
	ok(far==25,"Freier Platz wird gefunden (%d von 25)"%far)
	D.start(D.find()); await wait(0.3); ok(D.on() and D.plane!=null and not D.crate.visible,"Flugzeug kommt, Kiste noch an Bord"); ok(D.goals().size()==1 and D.marks().is_empty(),"Ziel im Notizbuch")
	w.c_story("dropopen"); await wait(0.2); ok(D.on(),"In der Luft nicht zu öffnen")
	S.state.drop.t=Drop.OUT_T+3.0; await wait(0.4); ok(D.crate.visible and D.chute.visible and D.crate.position.y>D.ground().y+30 and D.marks().size()==1,"Kiste hängt am Schirm")
	w.save_game(); S.state.drop.t=Drop.fall_time()-0.2; await wait(0.8); ok(D.down() and not D.chute.visible and absf(D.crate.position.y-D.ground().y)<0.1,"Kiste gelandet"); ok(D.smoke.emitting,"Roter Rauch")
	p.position=D.ground()+Vector3(0,0.3,1.9); await wait(0.4); ok(_near(D.act),"Kiste erreichbar")
	var n:int=w.structs.size(); w.c_story("dropopen"); await wait(0.4); ok(not D.on() and D.crate==null and w.structs.size()==n+1,"Aufgebrochen, Vorräte liegen da")
	var sk:Structure=w.structs.values()[-1]; ok(Bag.count(sk.items,"ammo")>=16 and Bag.count(sk.items,"steel")>=2,"Inhalt: %s"%Bag.totals(sk.items))
	w.c_story("dropopen"); await wait(0.2); ok(w.structs.size()==n+1,"Nur einmal zu holen")
	D.start(D.find()); S.state.drop.t=Drop.fall_time()+5; w.day+=1; w.wx.hour=7.0; await wait(0.5); ok(not D.on(),"Am nächsten Morgen ist sie weg")
	# Lauerer
	for e in w.enemies.keys(): w.enemies[e].queue_free(); w.enemies.erase(e)
	p.hp=100; var g:Vector3=w.ter.at(20,42); p.position=g+Vector3(0,0.2,14); await wait(0.3)
	var e:Enemy=w.spawn_enemy(g,Vector3.ZERO,"lurk"); w.e_sleep.rpc(e.id); await wait(1.0); ok(e.sleep and e.cage!=null and e.hum.position.y<-1.0,"Lauerer liegt unter dem Schnee"); ok(w.alive()==0,"Zählt vergraben nicht mit")
	p.position=g+Vector3(0,0.2,3.6); p.velocity=Vector3.ZERO; await wait(0.8); ok(e.sleep,"Wer still steht, bleibt auf 3,6 m unbemerkt")
	p.position=g+Vector3(0,0.2,2.2); await wait(0.8); ok(not e.sleep and e.cage==null and e.tgt==p.pid,"Springt aus der Nähe hervor")
	p.position=g+Vector3(0,0.2,12); var f:Enemy=w.spawn_enemy(g+Vector3(6,0,0),Vector3.ZERO,"lurk"); w.e_sleep.rpc(f.id); await wait(0.2); var h0:float=f.hp; f.take(20.0,Vector3.FORWARD,p.pid); await wait(0.3); ok(not f.sleep and absf(h0-f.hp-40.0)<1.0,"Entdeckt und getroffen: doppelter Schaden (%.0f)"%(h0-f.hp))

## Fertigkeiten
func _skill()->void:
	var w:Node3D=World; var p:Player=w.players[1]; var k:=p.skill; k.load_from({}); ok(k.lvl("lauf")==0 and Skills.level(Skills.need(10))==10,"Fängt bei 0 an, endet bei 10")
	k.up("axt",7.9); ok(k.lvl("axt")==0 and k.part("axt")>0.9,"Kurz vor Stufe 1"); k.up("axt",0.2); ok(k.lvl("axt")==1,"Stufe 1"); k.up("axt",9999); ok(k.lvl("axt")==10 and k.part("axt")==1.0,"Höchstens Stufe 10")
	var d:Dictionary=p.data().duplicate(true); k.load_from({}); p.load_data(d); ok(p.skill.lvl("axt")==10,"Bleibt im Spielstand"); d.erase("skill"); p.load_data(d); ok(p.skill.lvl("axt")==0,"Alter Stand ohne Fertigkeiten lädt")
	# Schaden mit der Axt vorher und nachher
	p.bag=Player.start_bag(); p.position=w.ter.at(12,42,0.2); p.yaw=0; p.pitch=0; await wait(0.3); var hit:=[]
	for x in [0.0,9999.0]:
		k.load_from({"axt":x}); var e:Enemy=w.spawn_enemy(w.ter.at(12,40.4)); e.set_physics_process(false); await wait(0.1); p.cam.global_transform=Transform3D(Basis(),p.position+Vector3(0,1.6,0)); var h0:=e.hp; p._axe_hit(); await wait(0.1); hit.append(h0-e.hp); w.s_egone(e.id); await wait(0.1)
	ok(hit[0]>30 and absf(hit[1]/hit[0]-1.4)<0.02,"Axt: %.0f, auf Stufe 10 %.0f"%hit)
	k.load_from({}); p.hp=20; p.put("bandage",3); p.heal(); ok(absf(p.hp-65)<0.5 and k.xp.heil==5.0,"Verband ohne Übung"); k.load_from({"heil":9999}); p.hp=20; p.heal(); ok(p.hp>95,"Geübt heilt er mehr (%.0f)"%p.hp)
	seed(3); k.load_from({"hand":9999}); p.bag=Player.start_bag(); w.hud.inv.show_inv() if w.hud.inv.has_method("show_inv") else null; p.put("cloth",40); var I=w.hud.inv; I.recipes=[["bandage",1,{"cloth":2},false,func()->void: p.put("bandage",1)]]; var b0:=p.count("bandage"); I.craft(0,20); ok(p.count("bandage")-b0>22 and p.count("cloth")<=1,"Handwerk: 20 bestellt, %d bekommen"%(p.count("bandage")-b0))
	w.story.journal.skills(); await wait(0.1); ok(w.hud.mode=="journal" and w.story.journal.box.get_child_count()==Skills.DEFS.size()+3,"Seite im Tagebuch"); w.story.journal.open(); await wait(0.1); w.hud.close(); ok(w.hud.mode=="","Zurück ins Spiel")

## Horchposten: hinein, Sicherungen, drei Signale, Archiv, Vorhersage
func _post()->void:
	var w:=World; var O:=w.orte; var M:Post=O.post; p.hp=100; p.spawn_grace=9999; var bad:=0
	for i in 400: var l:=Post.loads(i+1); if Post.total(l[0],l[2])!=l[1] or l[1]>300: bad+=1
	ok(bad==0,"400 Schaltpläne sind lösbar")
	var out:Vector3=w.ter.at(O.pos.post.x-6,O.pos.post.z); p.position=out+Vector3(0,0.2,0); await wait(0.4); ok(await walk(O.pos.post+Vector3(-0.8,0,0),15.0),"Hinein in den Betonbau")
	for a in O.acts.post.get_children(): if a.label.call()!="": ok(_near(a),"Erreichbar: "+a.label.call())
	M.enter(true); await wait(0.6); ok(Post.spot(p.position) and p.is_on_floor() and not O.mine.here(p.position),"Im Bunker (%.1f)"%p.position.y); ok(M.st().sd>0 and M.plan.text.contains("Funk"),"Plan beschriftet")
	var go:=func(q:Vector3,t:String)->void: ok(await walk(M.at(q),30.0,0.6),t+" (%s)"%[(p.position-M.base).snappedf(0.1)])
	await go.call(Vector3(0,0,-8.2),"Halle"); ok(not await walk(M.at(Vector3(0,0,-15)),3.0),"Archiv ist zu"); await go.call(Vector3(0,0,-9),"zurück"); await go.call(Vector3(-9.6,0,-9.8),"Horchraum")
	for q in [Vector3(-9,1.5,-11.9)]: for a in M.get_children(): if a is Act and a.position.distance_to(M.at(q))<0.3: ok(_near(a),"Plan lesbar")
	await go.call(Vector3(-6.6,0,-9),"Tür"); await go.call(Vector3(6.6,0,-9),"Hinüber"); await go.call(Vector3(10.4,0,-8.8),"Maschinenraum"); var n:=0
	for a in M.get_children(): if a is Act and a.position.x>M.base.x+6 and a.label.call()!="": n+=1; ok(_near(a),"Erreichbar: "+a.label.call())
	ok(n==10,"Sechs Sicherungen, Hauptschalter, drei Knöpfe (%d)"%n)
	M.sleeper(Vector3(8,0,-11)); M.sleeper(Vector3(-3.2,0,-11)); await wait(0.2); ok(w.alive()==0,"Eingefrorene zählen nicht")
	var l:=Post.loads(M.st().sd); w.c_orte("post",["br",3]); w.c_orte("post","main"); await wait(0.3); ok(M.st().step==0 and M.st().br==0,"Falsche Summe: Sicherungen fliegen"); ok(w.enemies.values().filter(func(e:Enemy)->bool: return not e.sleep).size()==1,"Und einer wacht auf")
	for i in 6: if (l[2]>>i)&1: w.c_orte("post",["br",i])
	w.c_orte("post","main"); await wait(0.3); ok(M.st().step==1 and M.scope.get_shader_parameter("power")==1.0,"Strom ist da")
	var g0:Array=M.st().goal.duplicate(); M.drift=0.05; await wait(0.3); ok(M.st().goal!=g0,"Signal wandert")
	for r in 3:
		for i in 3:
			for k in 9: if M.st().k[i]!=M.st().goal[i]: w.c_orte("post",["knob",i])
		ok(M.match_(),"Kurve getroffen"); await wait(2.9); ok(M.st().round==r+1,"Signal %d erfasst"%(r+1))
	ok(M.st().step==2,"Archiv offen"); ok(w.enemies.values().all(func(e:Enemy)->bool: return not e.sleep),"Vor dem letzten Signal wachen alle auf"); for e in w.enemies.values(): w.s_egone(e.id)
	await go.call(Vector3(6.6,0,-9),"Zurück"); await go.call(Vector3(0,0,-9),"Halle"); await go.call(Vector3(0,0,-18.6),"Ins Archiv")
	for a in M.get_children(): if a is Act and a.position.z<M.base.z-13 and a.label.call()!="": ok(_near(a),"Erreichbar: "+a.label.call())
	for i in O.loot_ids: if O.loot_ids[i]=="post": for a in w.loot_acts[i].find_children("*","Act",true,false): ok(_near(a),"Kiste erreichbar")
	w.wx.hour=14.0; await wait(0.3); ok(M.ang>=0,"Vorhersage am Nachmittag"); var a0:=M.ang; ok(M.take_dir()==a0 and M.ang<0,"Die Nacht hält sich daran")
	w.save_game(); ok(Game.read_save(Game.save_path()).orte.post.step==2,"Im Spielstand"); M.enter(false); await wait(0.6); ok(p.position.distance_to(O.pos.post)<3.0 and p.is_on_floor(),"Wieder oben"); ok(await walk(out,15.0),"Ins Freie")

## Auftraege, Juri, besondere Naechte
func _jobs()->void:
	var w:Node3D=World; var S:Story=w.story; var J:Jobs=S.jobs; var P:Player=w.players[1]; var s:=S.state
	for k in Jobs.FRESH.keys()+["night"]: s.erase(k)
	S.set_state(s); s=S.state; ok(s.coins==0 and s.trade.on==false and s.night.k=="","Alter Stand ohne Aufträge lädt")
	w.c_story("radio"); s.job={}; var got:=0
	for id in Jobs.DEFS: J.offer(id); got+=1 if S.state.job.size() and J.text().length()>8 and not J.text().contains("%") else 0; S.state.job={}
	ok(got==Jobs.DEFS.size(),"Alle %d Aufträge lassen sich vergeben"%got)
	J.offer("husk"); for i in 5: var e:Enemy=w.spawn_enemy(w.ter.at(40+i*2,60)); w.e_die.rpc(e.id)
	await wait(0.2); ok(s.job.is_empty() and s.coins==3 and s.jobs==1,"Fünf Erfrorene, 3 Marken")
	J.offer("probe"); await wait(0.2); ok(J.probe!=null and J.marks().size()==1,"Messsonde liegt im Tal"); P.position=J.probe.position+Vector3(0,0.3,1.8); await wait(0.4); for a in J.probe.find_children("*","Act",true,false): ok(_near(a),"Sonde erreichbar")
	w.c_story("probe"); await wait(0.2); ok(s.coins==7 and J.probe==null,"Geborgen, 4 Marken"); w.c_story("probe"); await wait(0.1); ok(s.coins==7,"Nur einmal bezahlt")
	J.offer("fire"); var fp:Vector3=w.orte.pos[s.job.place]; w._add_struct("campfire",Transform3D(Basis(),w.ter.at(fp.x+9,fp.z)),{"fuel":300.0}); await wait(1.6); ok(s.coins==10,"Rauchzeichen gesehen"); ok(J.rank()==1,"Rang Späher nach drei Aufträgen")
	J.offer("night"); w.wx.hour=22.0; w.c_story("downed"); await wait(0.1); ok(s.job.is_empty() and s.coins==10,"Zu Boden gegangen: Auftrag weg"); w.wx.hour=11.0
	J.offer("wolf"); w.day+=2; await wait(0.2); ok(s.job.is_empty(),"Nach zwei Tagen verfallen")
	# Juri
	J.arrive(); await wait(0.3); ok(s.trade.on and J.who!=null,"Juri ist da"); var jp:Vector3=J.who.position; ok(Vector2(jp.x,jp.z-20).length()<31,"Nahe der Hütte"); P.position=jp+Vector3(0,0.5,0)+J.who.basis*Vector3(0,0,-1.6); await wait(0.4)
	for a in J.who.find_children("*","Act",true,false): ok(_near(a),"Juri ansprechbar")
	P.bag=Player.start_bag(); w.c_story("buy","ammo"); await wait(0.1); ok(s.coins==8 and P.count("ammo")>=12,"Patronen gekauft"); w.c_story("buy","rifle2"); await wait(0.1); ok(s.coins==8,"Jagdgewehr erst mit höherem Rang"); w.c_story("buy","schuhe"); await wait(0.1); ok(s.coins==0 and J.up("schuhe"),"Schneeschuhe für alle"); w.c_story("buy","bandage"); await wait(0.1); ok(s.coins==0 and P.count("bandage")<=3,"Ohne Marken nichts")
	P.put("cloth",200); for i in 10: Bag.take(P.bag,"cloth",8); w.c_story("sell","cloth")
	await wait(0.1); ok(s.coins==8 and P.count("cloth")==136,"Höchstens acht Tausche am Tag, Rest kommt zurück (%d)"%P.count("cloth"))
	J.window(); await wait(0.2); ok(w.hud.mode=="journal" and S.journal.panel.size.y<1000 and S.journal.panel.size.x<1700,"Handelsfenster passt (%s)"%S.journal.panel.size); w.hud.close(); w.wx.hour=16.5; await wait(0.2); ok(not s.trade.on and J.who==null,"Am Nachmittag fährt er weiter")
	# Naechte
	var N:Nights=S.nights; var seen:={}; for i in 200: N.pick(); seen[s.night.k]=seen.get(s.night.k,0)+1
	ok(seen.size()==Nights.DEFS.size(),"Alle Nächte kommen vor: %s"%seen); for e in w.enemies.keys(): w.s_egone(e)
	w.wx.hour=17.0; N.pick("wolf"); ok(N.kind()=="wolf","Wolfsnacht"); N.wave(4); await wait(6.6); ok(w.enemies.size()>=3 and w.enemies.values().all(func(e:Enemy)->bool: return e.kind=="wolf"),"Nur Wölfe (%d)"%w.enemies.size()); for e in w.enemies.keys(): w.s_egone(e)
	N.pick("frost"); ok(N.cold()<-10,"Eisnacht ist kälter"); N.wave(4); await wait(6.4); ok(w.enemies.is_empty(),"Und niemand kommt"); N.pick("hunt"); N.wave(4); await wait(6.6); ok(w.enemies.size()>=5 and N.bonus,"Große Jagd (%d)"%w.enemies.size()); for e in w.enemies.keys(): w.s_egone(e)
	var c0:int=s.coins; w.day+=1; w.wx.hour=8.0; s.jday=w.day; await wait(0.2); ok(s.coins==c0+3+3 and N.kind()=="","Am Morgen drei Marken, dazu die Errungenschaft"); N.pick("fog"); w.wx.hour=20.0; w.wx.fog_n=1.0; await wait(0.3); ok(w.wx.env.fog_density>0.07,"Dichter Nebel")
	w.save_game(); ok(Game.read_save(Game.save_path()).story.ups==["schuhe"],"Im Spielstand")
	var win:int=S.state.winter; S.trip._next_winter(); await wait(0.3); ok(S.state.winter==win+1 and S.state.coins>=c0+3 and J.up("schuhe"),"Marken und Ausrüstung überstehen den Winter")

## Buran
func _dog()->void:
	var w:Node3D=World; var S:Story=w.story; var D:Dog=S.dog; var P:Player=w.players[1]; w.wx.hour=11.0
	S.state.erase("dog"); S.set_state(S.state); await wait(0.2); ok(D.b==null,"Am ersten Tag ist er noch nicht da"); w.day=2; await wait(0.4); ok(D.b!=null and D.b.position.distance_to(S.at_.sled0)<4.0 and D.fig.cur=="sit","Wartet am Schlitten")
	P.bag=Player.start_bag(); for k in Dog.FOOD: Bag.take(P.bag,k,99)
	P.position=D.b.position+Vector3(0,0.3,2.0); await wait(0.5); ok(_near(D.act),"Erreichbar"); ok(D._label().contains("Hunger"),"Ohne Futter nur ein Hinweis"); D._use(); await wait(0.2); ok(not D.mine(),"Kommt nicht umsonst mit")
	D.st().dug=w.day; P.put("meat",3); D._use(); await wait(0.3); ok(D.mine() and D.st().who==P.pid and P.count("meat")==2,"Gefüttert, kommt mit (%s, %d Fleisch)"%[D.st(),P.count("meat")])
	D.st().dug=2; var to:Vector3=w.ter.at(D.b.position.x+14,D.b.position.z+10); P.position=to+Vector3(0,0.3,0); await wait(5.0); ok(D.b.position.distance_to(P.position)<4.0,"Folgt (%.1f m)"%D.b.position.distance_to(P.position))
	P.position=w.ter.at(9,38,0.3); await wait(0.6); ok(D.b.position.distance_to(P.position)<14.0,"Holt über weite Strecken auf"); await wait(2.5); ok(D.heat(P.position)>=0.0,"Wärmt aus der Nähe")
	w.c_story("dogcall"); await wait(0.2); P.position=w.ter.at(-6,44,0.3); await wait(1.5); ok(D.b.position.distance_to(P.position)>8.0,"Bleibt sitzen"); w.c_story("dogcall"); await wait(4.0); ok(D.b.position.distance_to(P.position)<4.5,"Kommt wieder")
	w.hud.marks.erase("dog"); var l:Enemy=w.spawn_enemy(w.ter.at(D.b.position.x+10,D.b.position.z),Vector3.ZERO,"lurk"); w.e_sleep.rpc(l.id); D.warn_t=0.1; await wait(0.6); ok(w.hud.marks.has("dog"),"Spürt den Lauerer auf"); w.s_egone(l.id)
	var e:Enemy=w.spawn_enemy(w.ter.at(P.position.x+4,P.position.z),Vector3.ZERO,"husk"); P.spawn_grace=99; var h0:=e.hp; await wait(3.5); ok(e.hp<h0-20,"Beißt mit (%.0f von %.0f)"%[e.hp,h0]); w.s_egone(e.id)
	P.spawn_grace=0; P.hp=1; P.damage(5); await wait(0.2); ok(P.downed,"Am Boden"); await wait(3.0); ok(not P.downed and P.hp>=30 and P.position.distance_to(w.ter.at(-6,44))<8.0,"Buran holt einen hoch"); P.hp=1; P.damage(5); await wait(3.2); ok(P.downed,"Nur einmal am Tag"); await wait(1.5)
	D.st().dug=0; w.wx.hour=9.0; w.day=3; P.position=D.b.position+Vector3(0,0.3,2); await wait(0.5); ok(D.st().dug==3,"Buddelt morgens etwas aus")
	w.save_game(); ok(Game.read_save(Game.save_path()).story.dog.st==1,"Im Spielstand"); S.trip._next_winter(); await wait(0.4); ok(D.mine() and D.b!=null,"Bleibt im nächsten Winter dabei")

## Vierter Winter: Trichter tragen, Tonfolge, Gegenton halten
func _dawn()->void:
	var w:Node3D=World; var S:Story=w.story; var D:Dawn=S.dawn; var P:Player=w.players[1]; ok(not D.on() and D.done(),"Im ersten Winter nicht")
	S.state.winter=2; S.trip._next_winter(); await wait(0.4); ok(D.on() and not S.heart.on() and not S.rescue.on(),"Vierter Winter"); S.state.erase("dn"); S.set_state(S.state); ok(D.st().st==0,"Alter Stand ohne Kapitel lädt"); w.c_story("radio"); w.pz.powered=true; w.c_story("radio"); await wait(0.3); ok(D.horn!=null and D.goals().size()==1 and D.marks().size()==1,"Schalltrichter liegt am Wrack")
	P.spawn_grace=9999; P.position=D.horn.position+Vector3(0,0.4,2.2); await wait(0.5); ok(_near(D.act),"Trichter erreichbar"); w.c_story("altar"); ok(D.st().horn==0,"Ohne Trichter kein Aufstellen"); w.c_story("horn"); await wait(0.6); ok(D.carries(1) and D.horn.position.distance_to(P.position)<1.6,"Wird getragen")
	P.attack(); await wait(0.3); ok(D.st().horn==0 and D.horn.position.distance_to(P.position)<1.2,"Lässt sich absetzen"); w.c_story("horn"); await wait(0.1)
	var o:=D.ring(); P.position=o+Vector3(0,0.3,2.2); await wait(0.4); var n:=0
	for a in S.acts.get_children(): if a is Act and a.position.distance_to(o)<6.0 and a.label.call()!="": n+=1; ok(_near(a),"Erreichbar: "+a.label.call())
	w.c_story("altar"); await wait(0.3); ok(D.st().horn==2,"Aufgestellt"); for a in S.acts.get_children(): if a is Act and a.position.distance_to(o)<6.0 and a.label.call().contains("Stein"): n+=1; ok(_near(a),"Erreichbar: "+a.label.call())
	ok(n==7,"Altar und fünf Klangsteine (%d)"%n); w.c_story("altar"); await wait(0.1); print("INFO Folge ",D.seq); ok(D.seq.size()==4 and D.play_q.size()==4,"Vier Töne"); w.c_story("stone",(D.seq[0]+1)%5); ok(D.seq.is_empty(),"Falscher Ton bricht ab")
	for r in 2: w.c_story("altar"); for k in D.seq.duplicate(): w.c_story("stone",k)
	ok(D.st().seq==2,"Beide Folgen nachgespielt")
	w.wx.hour=19.0; w.c_story("altar"); await wait(3.6); ok(D.sings() and w.enemies.values().any(func(e:Enemy)->bool: return e.kind=="heim"),"Der erste Heimkehrer kommt"); ok(w.alive()==0,"Zählt nicht als Gegner"); var e:Enemy=w.enemies.values()[0]; var d0:=e.position.distance_to(o); await wait(3.0); ok(e.position.distance_to(o)<d0-3.0,"Geht auf den Kreis zu (%.1f, %.1f)"%[d0,e.position.distance_to(o)])
	var ei:=e.id; e.position=w.ter.at(o.x+6.2,o.z+1); await wait(1.5); ok(D.st().free==1 and not w.enemies.has(ei),"Im Kreis ist er frei"); D.home_t=0; await wait(0.3); e=w.enemies.values()[-1]; ok(e.kind=="heim","Der Nächste"); e.take(999,Vector3.ZERO,1); await wait(0.2); ok(D.st().lost==1,"Schüsse auf Heimkehrer zählen")
	var f:Enemy=w.spawn_enemy(w.ter.at(o.x+3,o.z+2),Vector3.ZERO,"brute"); f.set_physics_process(false); D.st().pow=5.0; await wait(1.4); ok(D.st().st==0,"Gegner im Kreis brechen den Ton ab"); w.s_egone(f.id); w.c_story("altar"); await wait(0.2); ok(D.sings() and D.st().free==0,"Neuer Versuch"); D.home_t=0; await wait(0.3)
	var c0:int=S.state.coins; D.st().t=0.1; await wait(0.4); ok(D.freed() and S.state.coins>=c0+3 and D.done(),"Geschafft, %d frei"%D.st().free); ok(not w.enemies.values().any(func(x:Enemy)->bool: return x.kind=="heim" and not x.dead),"Alle sind heimgegangen")
	S.state.running=true; w.c_story("radio"); ok(S.state.heard==3,"NORDSTERN weiß Bescheid"); S.trip._next_winter(); await wait(0.3); ok(S.rescue.on() and not D.on(),"Danach beginnt der Kreis von vorn")
## Messung: Gegenton halten (--part=ringkampf --story --skill= --lvl= --day=seed)
func _ringkampf()->void:
	World.lvl=int(Game.args.get("lvl","1")); var w:=World; var S:Story=w.story; var D:Dawn=S.dawn; var skill:=float(Game.args.get("skill","0.5")); seed(int(Game.args.get("day","1"))); S.state.winter=3; S.state.heard=2; w.pz.powered=true; w.day=20; w.wx.hour=19.0; w.storm_in=9999; S.push("",null); D.st().horn=2; D.st().seq=2
	var o:=D.ring(); p=w.local; p.bag=Player.start_bag(); p.put("ammo",120); p.select(0); p.mag=5; p.hp=100; p.position=o+Vector3(0,0.4,2.0); w.c_story("altar"); var t:=0.0; var downs:=0; var low:=100.0
	while t<200 and D.sings():
		await get_tree().physics_frame; var dt:=get_physics_process_delta_time(); t+=dt; p.body=37; p.wet=0; low=minf(low,D.st().pow)
		if p.downed: downs+=1; p.downed=false; p.hp=70; p.spawn_grace=4; p.position=o+Vector3(0,0.4,2.0)
		w.wx.hour=19.0; _aim_bot(w,dt,45.0,skill,false)
	Input.action_release("back"); print("INFO Gegenton Stufe %d: %s nach %d s, frei %d, getroffen %d, Kraft mindestens %d, am Boden %d, Schuss %d"%[w.lvl,"geschafft" if D.freed() else "abgebrochen",t,D.st().free,D.st().lost,low,downs,120-p.count("ammo")])

## Zeichen des Winters, Chronik, Errungenschaften
func _omen()->void:
	var w:Node3D=World; var S:Story=w.story; var O:Omen=S.omen; var C:Chron=S.chron; var P:Player=w.players[1]; S.state.heard=2; S.push("",null)
	O.draw(); await wait(0.2); ok(O.open() and O.st().opts.size()==3 and O.goals().size()==1,"Drei Zeichen zur Wahl"); w.c_story("omen","quatsch"); ok(O.open(),"Unbekanntes gilt nicht")
	S.journal.omen(); await wait(0.2); w.c_story("omen",O.st().opts[1]); await wait(0.2); ok(not O.open() and S.state.omenlast==O.st().k and S.journal.page=="omen","Gewählt: "+O.st().k); var k0:String=O.st().k; w.c_story("omen",O.st().opts[0]); ok(O.st().k==k0,"Gilt endgültig"); w.hud.close()
	var put:=func(k:String)->void: S.state.omen={"opts":[k],"k":k}
	put.call("reich"); var a:Enemy=w.spawn_enemy(Vector3(90,0,90),Vector3.ZERO,"husk"); put.call("glas"); var b:Enemy=w.spawn_enemy(Vector3(92,0,90),Vector3.ZERO,"husk"); ok(is_equal_approx(a.hp,b.hp*1.25),"Volle Speicher: zähere Gegner"); a.hp=100; a.take(40,Vector3.ZERO,1); ok(is_equal_approx(a.hp,50.0),"Dünnes Eis: stärkere Treffer")
	P.hp=100; P.spawn_grace=0; w.s_hurt(8.0,Vector3.ZERO); var h1:=100.0-P.hp; put.call(""); P.hp=100; P.spawn_grace=0; w.s_hurt(8.0,Vector3.ZERO); ok(h1>(100.0-P.hp)*1.2,"… und auch die der Gegner (%.1f, %.1f)"%[h1,100.0-P.hp]); P.spawn_grace=9999
	ok(w.more({"a":3},1.5).a==5 and w.more({"a":4},0.75).a==3 and w.more({"a":2},1.0).a==2,"Kisten voller oder leerer"); put.call("mild"); ok(O.temp()==6.0,"Milder"); put.call("klar"); w.storm_in=1.0; await wait(0.2); ok(w.storm_in>900 and O.temp()==-5.0,"Keine Stürme"); w.storm_in=500
	put.call("still"); w.day=5; w.next_e=50; var n0:int=w.enemies.size(); S.nights.wave(3); await wait(6.6); ok(w.enemies.size()==n0,"Stille Nacht"); ok(S.nights.quiet(),"Ungerade Tage"); w.day=6; ok(not S.nights.quiet(),"Gerade Tage laut")
	put.call("nord"); S.nights.pick(); ok(S.state.night.k!="","Nordlichtjahr: immer besonders"); w.day=7; w.wx.hour=8.0; var c0:int=S.state.coins; await wait(0.3); ok(S.state.coins==c0+2,"… und bezahlt"); await wait(0.3); ok(S.state.coins==c0+2,"Nur einmal"); put.call("sturm"); w.storm_left=0.05; await wait(0.3); ok(S.state.dday==-9,"Abwurf nach dem Sturm"); w.storm_in=500; put.call("marken"); S.jobs.offer("tree"); ok(S.state.job.pay>=4,"Gute Preise")
	c0=S.state.coins; for i in 5: S.jobs.hit("brute"); await wait(0.3)
	ok(C.has("b5") and S.state.coins>=c0+5,"Errungenschaft mit Marken"); S.jobs.hit("brute"); await wait(0.1); ok(C.n("brute")==6 and C.st().log.any(func(x:Array)->bool: return "Eisbrecher" in x[1]),"Steht in der Chronik"); for i in 90: C._line("x")
	ok(C.st().log.size()==Chron.LOG_MAX,"Chronik bleibt begrenzt"); S.journal.chron(); await wait(0.3); ok(w.hud.mode=="journal" and S.journal.panel.size.y<1080.0,"Chronikseite passt (%s)"%S.journal.panel.size); S.journal.open(); await wait(0.2); w.hud.close()
	w.orte.push("crypt",null); await wait(0.2); ok(C.has("crypt"),"Orte zählen mit"); w.orte.state.post.step=2; C.checked=false; await wait(0.2); ok(C.has("post"),"Schon geöffneter Horchposten zählt nach")
	var used:={}; for id in Chron.DEFS: used[Chron.DEFS[id][2]]=true
	ok(used.size()>=20,"Zähler"); var d:Dictionary=S.state.duplicate(true); d.erase("chron"); d.erase("omen"); d.jobs=6; S.set_state(d); C.checked=false; await wait(0.3); ok(C.has("j5") and O.st().k=="","Alter Stand: Erreichtes zählt nach"); S.trip._next_winter(); await wait(0.4); ok(C.has("j5") and S.state.omen.k=="","Chronik bleibt, Zeichen ist neu zu wählen")

## Jagd auf Legenden: Spur, drei Tiere, Trophaeen
func _leg()->void:
	var w:Node3D=World; var S:Story=w.story; var L:Legend=S.legend; var P:Player=w.players[1]; S.state.heard=2; w.day=5; w.wx.hour=10.0; P.spawn_grace=9999; S.push("",null); L.start("king"); await wait(0.3)
	ok(L.on() and L.act!=null and L.goals().size()==1 and L.marks().size()==1,"Spur gefunden")
	for i in 3: P.position=L.at()+Vector3(0,0.4,2.2); await wait(0.5); ok(_near(L.act),"Spur %d erreichbar"%(i+1)); w.c_story("trace"); await wait(0.2); ok(L.st().step==i+1 and Vector2(L.st().x-L.st().ox,L.st().z-L.st().oz).length()<70.0,"Führt nach "+L.where())
	ok(L.act==null,"Ende der Spur"); P.position=L.at()+Vector3(18,1.0,0); P.position.y=w.ter.height(P.position.x,P.position.z)+0.4; await wait(0.5); var e:Enemy=w.enemies.get(L.beast); ok(e!=null and e.boss=="king" and e.kind=="wolf" and e._pack(),"Leitwolf mit Rudel")
	var h0:=e.hp; e.take(100,Vector3.ZERO,1); ok(is_equal_approx(e.hp,h0-45.0),"Rudel schützt ihn"); for x in w.enemies.values(): if x!=e: w.s_egone(x.id)
	e.hp=e.full*0.6; await wait(0.4); ok(e.called==1 and e._pack(),"Ruft sein Rudel"); var c0:int=S.state.coins; for x in w.enemies.values(): if x!=e: w.s_egone(x.id)
	e.take(250,Vector3.ZERO,1); e.take(250,Vector3.ZERO,1); await wait(0.4); ok(L.has("king") and not L.on() and S.state.coins>=c0+6 and L.wall.get_child_count()==1,"Erlegt, Trophäe hängt"); ok(w.structs.values().any(func(x:Structure)->bool: return x.type=="sack" and x.position.distance_to(e.position)<2.0),"Beute liegt da")
	# Eishirsch
	var tr:=-1; var bd:=1e9; for i in w.forest.trees.size(): var q:Vector3=w.forest.trees[i][0]; if not w.forest.gone.has(i) and w.ter.normal(q.x,q.z).y>0.97 and q.length()>45.0 and q.length()<bd and w.forest.trees[i][2]>=1.0: bd=q.length(); tr=i
	var b:Vector3=w.forest.trees[tr][0]; L.start("stag"); L.st().step=3; var far:=Vector3(200,0,200); e=w.spawn_enemy(w.ter.at(b.x+9.0,b.z,0.2),Vector3.ZERO,"stag"); L.beast=e.id; e.full=e.hp; P.position=w.ter.at(b.x-6.0,b.z,0.3); await wait(0.1); ok(e.armor(1)<0.5,"Hält viel aus"); e.state=10; e.tm=0.6; await wait(2.2); ok(e.daze>0 and e.armor(1)==1.0,"Rennt in den Baum und ist benommen (%.1f)"%e.daze)
	e.daze=0; e.state=0; e.tm=9; P.position=w.ter.at(b.x-14.0,b.z+14,0.3); P.hp=100; e.position=P.position+Vector3(-9,0.4,3); P.spawn_grace=0; e.state=10; e.tm=0.6; await wait(2.0); ok(P.hp<100,"Trifft, wer stehen bleibt (%d)"%P.hp); P.spawn_grace=9999; var dash:=0; for i in 24: await wait(0.5); if e.state==11: dash+=1
	ok(dash>0 and w.enemies.has(e.id) and e.position.distance_to(P.position)<70.0,"Greift immer wieder an (%d)"%dash); w.e_die(e.id); await wait(0.3); ok(L.has("stag") and L.wall.get_child_count()==2,"Zweite Trophäe")
	# Graeber
	L.start("digger"); L.st().step=3; var o:=Vector3(0,0,0); o=P.position; e=w.spawn_enemy(w.ter.at(o.x+14,o.z,0.2),Vector3.ZERO,"digger"); L.beast=e.id; e.full=e.hp; w.e_anim(e.id,"!dig"); e.dig_t=30.0; await wait(0.2); var h1:=e.hp; e.take(100,Vector3.ZERO,1); ok(e.under and e.hp==h1 and e.armor(1)==0.0,"Unter dem Schnee unverwundbar")
	await wait(2.0); ok(e.tgt==0,"Wer steht, bleibt unbemerkt"); Input.action_press("fwd"); Input.action_press("sprint"); var up:=false; for i in 40: await wait(0.25); P.yaw+=PI if i%4==3 else 0.0; if not e.under: up=true; break
	Input.action_release("fwd"); Input.action_release("sprint"); ok(up,"Schritte locken ihn hervor"); ok(e.position.distance_to(P.position)<6.0,"Er bricht in der Nähe heraus (%.1f)"%e.position.distance_to(P.position)); e.take(100,Vector3.ZERO,1); ok(e.hp<h1,"Oben verwundbar"); w.e_anim(e.id,"!dig"); e.dig_t=20; e.ignite(4.0); await wait(0.2); ok(not e.under and e.daze>0,"Feuer treibt ihn nach oben")
	w.e_die(e.id); await wait(0.4); ok(L.st().done.size()==3 and S.chron.has("leg3"),"Alle drei Legenden"); var l:Enemy=w.spawn_enemy(P.position+Vector3(20,0,0),Vector3.ZERO,"lurk"); w.e_sleep(l.id); await wait(0.2); ok(L.marks().size()==1,"Klaue zeigt Lauerer"); w.s_egone(l.id)
	S.trip._next_winter(); await wait(0.3); ok(L.st().done.size()==3 and not L.on(),"Trophäen bleiben im nächsten Winter"); w.wx.hour=9.0; L.start("king"); w.day+=2; await wait(0.3); ok(not L.on() or Game.args.has("nospawn"),"Alte Spur verweht")

## Rodel und Schneeball
func _rodel()->void:
	var w:Node3D=World; var P:Player=w.players[1]; var C:Chron=w.story.chron; P.spawn_grace=9999; P.bag=Bag.empty(Bag.SIZE); P.put("rodel",1,0); P.select(0); var bs:=0.0; var at:=Vector2.ZERO; var dir:=0.0
	# steilster freier Hang
	for i in 4000:
		var c:=Vector2(randf_range(-150,150),randf_range(-150,150)); if c.length()>150 or not w.forest.free_spot(c,2.0): continue
		var n:Vector3=w.ter.normal(c.x,c.y); if n.y<0.82 or 1.0-n.y<bs: continue
		var g:=Vector2(n.x,n.z).normalized(); var fr:=true; for q in 8: if w.ter.height(c.x+g.x*(q+1)*3,c.y+g.y*(q+1)*3)>w.ter.height(c.x+g.x*q*3,c.y+g.y*q*3): fr=false
		for tr in w.forest.trees.size(): var tp:Vector3=w.forest.trees[tr][0]; var rel:=Vector2(tp.x,tp.z)-c; var al:=rel.dot(g); if fr and al>-2 and al<26 and absf(rel.cross(g))<2.0: fr=false
		if fr: bs=1.0-n.y; at=c; dir=atan2(-g.x,-g.y)
	ok(bs>0.01,"Freier Hang (%.2f)"%bs); P.position=w.ter.at(at.x,at.y,0.3); P.yaw=dir; await wait(1.2); P.attack(); await wait(0.1); ok(P.sled.on,"Aufgestiegen"); var vm:=0.0; for i in 8: await wait(0.25); vm=maxf(vm,P.sled.v)
	ok(vm>5.0,"Bergab von selbst schnell (%.1f m/s)"%vm); ok(not P.sled.on or P.position.distance_to(w.ter.at(at.x,at.y))>5.0,"Kommt voran"); P.sled.stop(); ok(P.sled.node==null and is_equal_approx(P.floor_snap_length,0.35),"Abgestiegen")
	# Kegeln und Aufprall
	var f:Vector3=w.ter.at(11,46,0.3); P.position=f; P.yaw=PI; await wait(0.5); P.sled.start(); P.sled.v=9.0; var e:Enemy=w.spawn_enemy(w.ter.at(11,48.6,0.1),Vector3.ZERO,"husk"); e.set_physics_process(false); var h:=e.hp; await wait(0.5); ok(e.hp<h-20 and C.n("sledhit")==1,"Umgefahren (%.0f)"%(h-e.hp)); P.sled.stop(); w.s_egone(e.id)
	var tr:Vector3=Vector3.ZERO; for i in w.forest.trees.size(): var q:Vector3=w.forest.trees[i][0]; if w.forest.trees[i][2]>=1.0 and not w.forest.gone.has(i) and w.ter.normal(q.x,q.z).y>0.975 and absf(w.ter.height(q.x,q.z+4)-q.y)<0.6: tr=q; break
	P.hp=100; P.spawn_grace=-1; P.position=w.ter.at(tr.x,tr.z+4.0,0.3); P.yaw=0.0; await wait(0.4); P.sled.start(); P.sled.v=13.0; await wait(0.8); ok(not P.sled.on and P.hp<95,"Aufprall wirft ab (%d)"%P.hp); P.spawn_grace=9999
	P.position=f; P.yaw=0; await wait(0.4); P.sled.start(); await wait(2.0); ok(P.sled.v<2.5,"In der Ebene wird er langsam (%.1f)"%P.sled.v); Input.action_press("fwd"); await wait(1.0); ok(P.sled.v>2.0,"Anschieben"); Input.action_release("fwd"); Input.action_press("jump"); await wait(0.1); Input.action_release("jump"); ok(not P.sled.on,"Leertaste steigt ab")
	# Schneeball
	P.select(5); ok(P.in_hand()=="","Leere Hand"); await wait(0.6); P.position=f; P.yaw=PI; P.pitch=0.0; e=w.spawn_enemy(w.ter.at(11,75,0.1),Vector3.ZERO,"husk"); P.attack(); await wait(0.1); ok(w.thrown.size()==1,"Schneeball fliegt"); await wait(2.5); ok(w.thrown.is_empty(),"und zerplatzt"); w.s_egone(e.id); e=w.spawn_enemy(w.ter.at(60,-20,0.1),Vector3.ZERO,"husk"); e.tm=60; var c0:Vector3=e.goal; w.s_throw(900,"snow",e.position+Vector3(6,3,0),Vector3(0,-2,0),1); await wait(1.2); ok(e.goal!=c0,"Lärm lockt Erfrorene"); w.s_snowed(1,1); ok(C.n("snow")==1,"Zählt für die Chronik")

## Fundstellen und eigene Weltregeln
func _finds()->void:
	var w:Node3D=World; var O:Orte=w.orte; var F:Finds=O.finds; var P:Player=w.players[1]
	O.state.erase("finds"); O.set_state(O.state); ok(O.state.finds.list.is_empty(),"Alter Stand ohne Fundstellen lädt")
	Game.args["finds"]="1"; F.daily(); await wait(0.3); var l:Array=O.state.finds.list; ok(l.size()==3,"Drei Fundstellen am Morgen (%d)"%l.size()); ok(F.birds.size()>0 or l.any(func(e:Dictionary)->bool: return e.k=="fire"),"Krähen oder Rauch verraten sie")
	for e in l: var c:=Vector2(e.x,e.z); ok(O.pos.values().all(func(o:Vector3)->bool: return Vector2(o.x,o.z).distance_to(c)>=16.0) and not w.ter.is_ice(c.x,c.y),"%s liegt frei"%Finds.NAMES[e.k])
	for k in Finds.KINDS:
		for sd in ([3,4] if k=="frozen" else [3]):
			O.state.finds.list=[{"k":k,"x":l[0].x,"z":l[0].z,"a":1.0+sd,"s":sd,"done":false}]; O.finds.refresh(); await wait(0.3); var at:Vector3=F.ground(O.state.finds.list[0]); var a:Act=F.nodes[0].find_children("*","Act",true,false)[0]
			ok(a.label.call()!="" and _near(a),"%s ist erreichbar"%Finds.NAMES[k]); P.position=at+Basis(Vector3.UP,1.0+sd)*Vector3(0,0.3,2.6); var n:int=O.state.finds.n; var ks:Array=w.structs.keys(); w.c_orte("find",0); await wait(0.3)
			var sack:Array=w.structs.keys().filter(func(i:int)->bool: return not ks.has(i)); ok(O.state.finds.n==n+1 and sack.size()==1 and not Bag.is_empty(w.structs[sack[0]].items),"%s gibt etwas her"%Finds.NAMES[k]); ok(a.label.call()=="","Nur einmal")
			w.c_orte("find",0); await wait(0.1); ok(O.state.finds.n==n+1,"Zweites Durchsuchen gibt nichts"); w.hud.close(); for i in sack: w.s_remove(i)
	O.state.finds.list=[{"k":"fire","x":l[0].x,"z":l[0].z,"a":0.0,"s":1,"done":false}]; F.refresh(); ok(O.heat(F.ground(O.state.finds.list[0])+Vector3(1.5,0,0))>10.0,"Fremdes Feuer wärmt")
	# Regeln
	w.set_level(3,{"num":0.0,"day":2.0,"loot":1.5,"cold":99.0,"quatsch":1.0}); await wait(0.1); ok(w.lvl==3 and w.lv().num==0.0 and w.lv().day==2.0 and w.lv().hp==1.0,"Eigene Regeln gelten"); ok(w.lv().cold==1.8 and not w.rules.has("quatsch"),"Unsinnige Werte werden begrenzt")
	var n0:int=w.enemies.size(); w._wave("Test",5); await wait(7.0); ok(w.enemies.size()==n0,"Keine Nachtangriffe, wenn abgeschaltet"); ok(w.rich({"scrap":10,"food":0}).scrap==15 and w.rich({"food":0}).food==0,"Reichliche Funde")
	w.wx.hour=12.0; w.wx.dayl=1.0; await wait(6.0); var slow:float=float(w.wx.hour)-12.0; w.set_level(1); await wait(0.1); ok(w.lv().day==1.0 and w.rules.is_empty(),"Zurück auf Normal"); w.wx.hour=12.0; await wait(6.0); ok(absf((w.wx.hour-12.0)/slow-2.0)<0.4,"Lange Tage dauern doppelt so lang (%.2f)"%((w.wx.hour-12.0)/slow))
	w.set_level(3,{"dmg":0.5}); await wait(0.1); w.save_game(); var d:Dictionary=Game.read_save(Game.save_path()); ok(d.lv==3 and d.rules=={"dmg":0.5},"Regeln stehen im Spielstand"); w.set_level(1)
	for s in ["subs","compass","goals","marks","hits"]: Game.cfg[s]=not Game.cfg[s]
	Game.cfg.cross=1; Sfx.at("growl1",P.position+Vector3(12,0,0)); ok(w.hud.subs.size()==1 and w.hud.subs[0][0]=="Knurren","Geräusch als Text"); await wait(0.3); ok(not w.hud.compass.visible,"Kompass abschaltbar"); var box:=VBoxContainer.new(); w.hud.root.add_child(box); Settings.add(box); Settings.rules(box,{}); await wait(0.2); box.queue_free(); w.hud.open_menu(); await wait(0.1); w.hud.close()
func _foto()->void:
	var w:=World; p.position=w.ter.at(9,40,0.1); await wait(0.5); var F:Photo=w.hud.photo; p.set_build(0); F.start(); await wait(0.2)
	ok(F.on() and w.hud.mode=="photo" and p.lock and p.build_i<0,"Fotomodus an, Spieler steht"); ok(get_viewport().get_camera_3d()==F.cam and not w.hud.root.visible and not p.vmr.visible,"Freie Kamera ohne Anzeigen")
	ok(not w.players.has(-7) and F.me.collision_layer==0,"Doppelgänger zählt nicht als Spieler")
	for i in 80: F.move(Vector2(0,1),0.0,0.5)
	ok(F.cam.position.distance_to(p.position)<=Photo.REACH+2.0,"Leine: %.1f m"%F.cam.position.distance_to(p.position))
	for i in 80: F.move(Vector2.ZERO,-1.0,0.5)
	ok(F.cam.position.y>w.ter.height(F.cam.position.x,F.cam.position.z),"Kamera bleibt über dem Schnee")
	for i in Photo.POSES.size(): F.set_pose(i); await wait(0.08); ok(F.me.visible==(i<Photo.POSES.size()-1),"Haltung "+Photo.POSES[i][0])
	F.set_pose(0); F.set_blur(true); await wait(0.2); ok(F.cam.attributes!=null,"Unschärfe"); F.set_blur(false); var k:=InputEventKey.new(); k.pressed=true; k.physical_keycode=KEY_F; F.input(k); ok(F.mood==1,"Farben"); ok(F.info.text.contains("Warm"),"Hilfe zeigt Stand")
	w.hud.close(); await wait(0.2); ok(not F.on() and get_viewport().get_camera_3d()==p.cam and p.vmr.visible and not p.lock and w.hud.root.visible,"Zurück im Spiel")
	F.start(); await wait(0.1); p.spawn_grace=0; p.hp-=10; await wait(0.2); ok(not F.on() and w.hud.mode=="","Treffer beendet den Fotomodus")
	p.downed=true; F.start(); ok(not F.on(),"Am Boden kein Fotomodus"); p.downed=false
	# Automatische Aufloesung
	ok(Game.dyn_next(1.0,30.0,30.0,45.0)<1.0,"Grafikkarte zu langsam: gröber"); ok(Game.dyn_next(1.0,5.0,30.0,45.0)==1.0,"Prozessor bremst: bleibt scharf"); ok(Game.dyn_next(0.7,5.0,60.0,45.0)>0.7,"Luft nach oben: schärfer"); ok(Game.dyn_next(0.7,16.0,58.0,45.0)==0.7,"Passt: kein Hin und Her")
	var s:=1.0; for i in 40: s=Game.dyn_next(s,40.0*s*s,minf(60,1000.0/(40.0*s*s)),45.0)
	var s2:=Game.dyn_next(s,40.0*s*s,minf(60,1000.0/(40.0*s*s)),45.0); ok(s==s2 and s>0.5,"Pendelt sich ein bei %.2f"%s)
