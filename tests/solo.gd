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
	if part in ["all","chest"]: await chests(w)
	if part=="old":
		# Spielstand aus 0.2 (Mengen statt Faecher, Truhen als Mengenliste)
		ok(p.count("rifle")==1 and p.count("axe")==1 and p.in_hand()=="rifle","Waffen nach Umstellung da"); ok(p.count("wood")>0 and p.count("ammo")>0,"Vorräte übernommen: %s"%Bag.totals(p.bag)); ok(p.cloth.body==3,"Parka noch an"); ok(w.structs.values().any(func(x:Structure)->bool: return x.type=="chest" and Bag.count(x.items,"scrap")==4),"Truheninhalt übernommen"); ok(w.looted.has(0) and w.box_empty("l0"),"Geöffnetes Schließfach bleibt leer")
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
	p.put("scrap",3); p.put("cloth",9); w.hud.open_inv(true); await wait(0.3); var bs:=u.right.find_children("*","Button",true,false); var am:int=p.count("ammo"); bs[0].pressed.emit(); await wait(0.2); ok(p.cloth.head==1,"Mütze an der Werkbank genäht"); bs=u.right.find_children("*","Button",true,false); bs[4].pressed.emit(); ok(p.count("ammo")==am+6,"Patronen hergestellt"); w.hud.close()
	for i in 45: p.put("scrap",50)
	await wait(0.4); ok(w.structs.values().any(func(x:Structure)->bool: return x.type=="sack" and Bag.count(x.items,"scrap")>0),"Voller Rucksack: Rest fällt zu Boden"); var all:int=p.count("scrap"); for x in w.structs.values(): if x.type=="sack": all+=Bag.count(x.items,"scrap")
	ok(all>=2250,"Dabei geht nichts verloren (%d)"%all)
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
	# Feuer
	var f:Structure=w._add_struct("campfire",Transform3D(Basis(),o+Vector3(-3,0,0)),{"fuel":10.0}); p.put("wood",3); p.add_fuel(f); await wait(0.1); ok(f.fuel>150 and f.fuel<165,"Ein Holz brennt 2,5 Minuten (%.0f)"%f.fuel)
	# Tod: Beutel mit der Haelfte, Markierung, Spielstand
	var dp:Vector3=w.ter.at(30,60,0.1); p.position=dp; p.bag=Player.start_bag(); p.put("wood",14); p.spawn_grace=0; p.damage(500); await wait(5.0); ok(not p.downed and p.position.distance_to(dp)>20,"Erwacht in der Hütte"); var sk:Array=w.structs.values().filter(func(x:Structure)->bool: return x.type=="sack" and x.label==p.pname)
	ok(sk.size()==1 and Bag.count(sk[0].items,"wood")==10 and p.count("wood")==10,"Hälfte der Vorräte liegt am Todesort"); ok(w.hud.all_marks().any(func(m:Array)->bool: return m[2]=="Deine Vorräte"),"Kompass zeigt die Stelle")
	w.p_mark.rpc(dp,false); await wait(0.2); ok(w.hud.marks.size()==1,"Markierung gesetzt"); w.save_game(); var fa:=FileAccess.open(Game.save_path(),FileAccess.READ); var d:Dictionary=fa.get_var(); ok(d.kept.has(4) and d.structs.any(func(x:Dictionary)->bool: return x.label=="Holz und Stoff"),"Spielstand enthält Namen und Ablage")
	# Spuren
	p.position=w.ter.at(9,40,0.05); for i in 12: p.position=w.ter.at(9+i*0.8,40,0.05); await wait(0.05)
	ok(w.tracks.n>=8,"Fußspuren entstehen (%d)"%w.tracks.n)
