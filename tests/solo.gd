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
		ok(p.hp<=87,"Gegner findet und trifft Spieler (HP %d nach %.0f s)"%[p.hp,t]); p.hp=100; p.wpn=1; p.mag=5; p.busy=0; p.aim=1.0
		for k in 5:
			if e.dead: break
			var o=p.cam.global_position; var v=(e.global_position+Vector3(0,1.25,0))-o; p.yaw=atan2(-v.x,-v.z); p.pitch=atan2(v.y,Vector2(v.x,v.z).length()); await wait(0.05); p.busy=0; p.velocity=Vector3.ZERO; p.recoil=0; p._view(0.0); p.shoot(); await wait(1.0)
		ok(e.dead,"Gewehr tötet Gegner"); w.spawn_enemy(p.position+Vector3(0,0,3)); await wait(0.1); e=w.enemies.values()[-1]
		for k in 6:
			if e.dead: break
			var v=e.global_position-p.position; p.yaw=atan2(-v.x,-v.z); p.pitch=-0.2; p.hp=100; p.position=p.position.lerp(e.global_position-v.normalized()*1.3,1.0); await wait(0.1); p._axe_hit(); await wait(0.4)
		ok(e.dead,"Axt tötet Gegner"); p.hp=100
		# Struktur blockiert, wird angegriffen
		var gy=w.ter.at(-20,60); w._add_struct("wall",Transform3D(Basis(),gy)); w.hurt_struct(w.structs.keys()[-1],9999); await wait(0.1); ok(not w.structs.values().any(func(s:Structure)->bool: return s.type=="wall"),"Wand zerstörbar")
		w.storm_in=1.0; await wait(1.5); ok(w.wx.storm_t==1.0,"Sturm beginnt nach Zeitplan"); w.storm_left=0.5; await wait(1.0); ok(w.wx.storm_t==0.0,"Sturm endet wieder"); w.wx.hour=23.98; var d0=w.day; await wait(4); ok(w.day==d0+1,"Neuer Tag zählt hoch")
	print("RESULT ",part," fails=",fails); get_tree().quit(fails)
