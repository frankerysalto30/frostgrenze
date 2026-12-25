extends Node
## Bilder fuer die Sichtpruefung: --test=shots --shots=a,b
var L:={
"hut":[Vector3(9,1.7,33),Vector3(0,1.6,20),10.5,0.0],"hut_in":[Vector3(2.2,1.75,21.9),Vector3(-1.6,1.0,18.4),10.5,0.0],"forest":[Vector3(14,1.7,2),Vector3(40,2.5,-40),12.0,0.0],"storm":[Vector3(9,1.7,33),Vector3(0,1.6,20),13.0,1.0],
"station":[Vector3(101,1.8,-62),Vector3(113,2.2,-83),11.0,0.0],"st_in":[Vector3(-5.6,1.7,-0.3),Vector3(-7.6,1.6,2.4),11.0,0.0],"st_r":[Vector3(4.4,1.7,4.2),Vector3(7.8,1.5,2),11.0,0.0],"camp2":[Vector3(-74.5,1.7,-93),Vector3(-79.5,0.7,-98),12.7,0.0],"st_s":[Vector3(-2.6,1.7,-1.7),Vector3(-6.9,0.9,-4.6),11.0,0.0],"st_t":[Vector3(1.6,1.7,-1.6),Vector3(6.8,0.6,-5.0),11.0,0.0],"farm2":[Vector3(99.5,1.9,98),Vector3(95.5,1.0,91),13.0,0.0],"camp":[Vector3(-66,1.8,-84),Vector3(-78,1.2,-99),15.7,0.0],"farm":[Vector3(82,1.8,78),Vector3(97,1.8,92),14.0,0.0],"lake":[Vector3(-46,2.2,62),Vector3(-90,0,40),9.2,0.0],"night":[Vector3(5,1.7,27),Vector3(0,1.0,22),21.0,0.0],"mound":[Vector3(80,1.8,77),Vector3(84,0.6,83),14.0,0.0],"menu":[Vector3(9.5,1.5,31.5),Vector3(-4.5,3.3,17),21.5,0.0],"aurora":[Vector3(3,1.7,33),Vector3(-6,16,-20),21.5,0.0],"dawn":[Vector3(14,1.7,2),Vector3(40,2.5,-40),8.3,0.0],"over":[Vector3(-30,42,75),Vector3(20,0,-30),11.0,0.0]}
func _ready()->void: run.call_deferred()
func fr(n:int)->void: for i in n: await get_tree().process_frame
func snap(n:String)->void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/r/s_%s.png"%n); print("SHOT ",n," prims ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func run()->void:
	while not World.running: await get_tree().process_frame
	var w:=World; await fr(3); var c:=Camera3D.new(); c.fov=70; c.near=0.05; c.far=1500; w.add_child(c); w.hud.visible=Game.args.has("hud"); var p:=w.local; w.storm_in=9999
	for n in Game.args.shots.split(","):
		var s=L.get(n)
		if s:
			var a:Vector3=s[0]; var b:Vector3=s[1]
			if n.begins_with("st_"): a+=w.st.position; b+=w.st.position; w.pz.show=true; w.st.refresh()
			elif n in ["hut_in"]: a.y+=w.ter.pad_y.cabin+0.18; b.y+=w.ter.pad_y.cabin+0.18
			else: a.y+=w.ter.height(a.x,a.z); b.y+=w.ter.height(b.x,b.z)
			w.day=4 if n in ["aurora","menu"] else 1; w.wx.hour=s[2]; w.wx.storm=s[3]; w.wx.storm_t=s[3]; p.position=a-Vector3(0,1.5,0); p.set_physics_process(false); c.look_at_from_position(a,b); c.current=true; p.vmr.visible=false
			if n in ["night","menu"]:
				for i in 2: var h:=Human.new(); w.add_child(h); h.position=w.ter.at(1.2-i*2.4,24.0-i*0.6); h.rotation.y=PI+0.4-i*0.6; h.player_look({"head":1+i,"body":2-i*1,"hands":1,"feet":1},Color(0.10,0.13,0.10)); h.play("idle")
				w._add_struct("campfire",Transform3D(Basis(),w.ter.at(0.2,25.2)),{"fuel":300.0})
		elif n.begins_with("ph"):
			# Fotomodus: ph1 mit Hilfe, ph2 Knien mit Unschaerfe warm, ph3 Schwarzweiss, ph4 alter Film; dazu ein echtes Foto
			w.hud.visible=true; w.wx.hour=10.5; w.wx.storm=0; w.wx.storm_t=0; p.set_physics_process(false); p.position=w.ter.at(9,33,0.05); p.yaw=0.5; p.cloth={"head":2,"body":2,"hands":1,"feet":2}; var F:Photo=w.hud.photo; p.cam.current=true; w.hud.mode=""; await fr(3); F.start(); F.pitch=-0.05
			var i:=int(n.substr(2)); F.me.yaw=p.yaw+PI+0.5; F.me.net_yaw=F.me.yaw; F.me.hum.rotation.y=F.me.yaw; F.mood=[0,0,1,3,4][i]; F.set_pose([0,0,1,3,0][i]); F.help=i==1; F.grid=i==1; if i==2: F.set_blur(true); F.cam.fov=40
			F._show(); F._turn(); F.ui.queue_redraw(); if i==3: F.shoot(); await fr(4); print("FOTO ",F.last," ",FileAccess.file_exists(F.last))
			for q in 12: await fr(1)
			await snap(n); w.hud.close(); await fr(2); continue
		elif n.begins_with("hu"):
			# Mitspieler aus der Naehe: hu1 stehend mit Gewehr, hu2 gehend, hu3 Axt, hu4 von hinten, hu5 Gegner
			w.wx.hour=11.0; w.wx.storm=0; w.wx.storm_t=0; p.vmr.visible=false; p.set_physics_process(false); p.set_process(false); w.hud.visible=false
			for x in get_children(): if x.has_meta("tmp"): x.queue_free()
			for k in (0 if n=="hu7" else 2):
				if n=="hu5" or n=="hu6": var e:=w.spawn_enemy(w.ter.at(8.3+k*1.4,36),Vector3.ZERO,["husk","howler"][k] if n=="hu5" else ["lurker","brute"][k]); e.freeze(true); e.rotation.y=PI+0.2-0.4*k; continue
				var q:=Player.new(); q.pid=50+k; q.pname=""; q.set_meta("tmp",true); add_child(q); q.wpn={"hu1":1,"hu2":1,"hu3":2,"hu4":1}[n]; q.better=k==1; q.cloth={"head":k+1,"body":1+k*2,"hands":1,"feet":1}; q.hum.player_look(q.cloth,q.color)
				q.position=w.ter.at(8.3+k*1.4,36); q.net_pos=q.position; q.net_yaw=(PI+0.35-0.7*k) if n!="hu4" else 0.4; q.yaw=q.net_yaw; q.net_speed=1.5 if n=="hu2" else 0.0; for i in 30: q._other(0.05)
			if n=="hu7": var j:=Human.new(); j.set_meta("tmp",true); add_child(j); j.position=w.ter.at(9.0,36); j.rotation.y=PI+0.35; j.player_look({"head":2,"body":2,"hands":2,"feet":2,"beard":true},Color(0.16,0.10,0.05)); j.play("idle"); w.wx.hour=14.5; c.look_at_from_position(w.ter.at(9.2,37.5,1.62),w.ter.at(9.0,36,1.42)); c.current=true; await fr(8); await snap(n); continue
			c.look_at_from_position(w.ter.at(9.0,38.9,1.55),w.ter.at(9.0,36,1.05)); c.current=true
		elif n.begins_with("f_"):
			# Fundstellen: f_camp, f_sled, f_frozen, f_kill, f_balloon, f_cache, f_fire, f_skidoo
			w.wx.hour=11.5; w.wx.storm=0; w.wx.storm_t=0; p.vmr.visible=false; p.set_physics_process(false); w.hud.visible=false; w.orte.state.finds.list=[{"k":n.substr(2).trim_suffix("2"),"x":9.0,"z":38.0,"a":0.3,"s":4 if n.ends_with("2") else 3,"done":false}]; w.orte.finds.refresh(); await fr(6)
			var o:Vector3=w.ter.at(9,38); c.look_at_from_position(w.ter.at(11.6,34.2,1.9),o+Vector3(0,0.5,0)); c.current=true
		elif n=="mates8":
			w.wx.hour=11.5; w.wx.storm=0; w.wx.storm_t=0; p.vmr.visible=false; p.set_physics_process(false); p.set_process(false); w.hud.visible=false
			for k in 3:
				var q:=Player.new(); q.pid=50+k; q.pname=""; q.set_meta("tmp",true); add_child(q); q.wpn=[1,2,1][k]; q.better=k==2; q.cloth={"head":[2,1,2][k],"body":[2,1,3][k],"hands":1,"feet":2}; q.hum.player_look(q.cloth,q.color); q.position=w.ter.at(-6.6+k*1.3,30.5+(k%2)*0.5); q.net_pos=q.position; q.net_yaw=0.35-0.35*k+(0.5 if k==0 else 0.0); q.yaw=q.net_yaw; q.net_speed=0.0; for i in 30: q._other(0.05)
			c.fov=50; c.look_at_from_position(w.ter.at(-5.1,27.0,1.5),w.ter.at(-5.3,30.6,1.0)); c.current=true
		elif n.begins_with("vm_"):
			# vm_<Handlung>_<Zeit in 1/100 s>, davor optional 2 fuer die bessere Waffe: vm_bolt_45, vm_axe_30, vm2_idle_0
			var q:PackedStringArray=n.split("_"); w.wx.hour=11.0; w.wx.storm=0; w.wx.storm_t=0; p.vmr.visible=true; p.position=w.ter.at(9,33,0.1); p.yaw=0.62; p.pitch=-0.02; p.cam.current=true; p.set_physics_process(false); p.set_process(false); var ax:bool=q[1]=="axe"; p.bag=Player.start_bag(); p.wpn=2 if ax else 1
			var better:bool=q.size()>3; p.bag[0]={"id":("axe2" if ax else "rifle2") if better else ("axe" if ax else "rifle"),"n":1}; p.sel=0; p.show_weapon(); p.velocity=Vector3.ZERO; p.aim=1.0 if q[1]=="aim" else 0.0; Input.action_press("aim") if q[1]=="aim" else Input.action_release("aim"); p.kick_p=Vector3.ZERO; p.pose_p=Vector3.ZERO; p.pose_r=Vector3.ZERO
			var tt:=int(q[2])/100.0; p.act_kind={"bolt":"bolt","load":"reload","axe":"swing"}.get(q[1],""); var full:float={"bolt":Arms.BOLT_T,"load":Arms.LOAD_T,"axe":0.72}.get(q[1],0.0); p.arms.ejected=true; p.swing_hit=true
			if q[1]=="axe" and int(q[2])==0: p.act_kind=""
			if q[1]=="item": p.bag[0]={"id":q[2],"n":1}; p.bag_changed(); p.show_weapon()
			w.hud.visible=q[1]=="scope"; if q[1]=="scope": p.aim=1.0; Input.action_press("aim"); w.hud.close()
			for i in 40: p.busy=maxf(full-tt,0.001) if p.act_kind!="" else 0.0; var ak:=p.act_kind; p._view(0.02 if i<39 else 0.0001); p.act_kind=ak
		elif n.begins_with("fp"):
			w.wx.hour=11.0; w.wx.storm=0; p.vmr.visible=true; p.position=w.ter.at(9,33,0.1); p.yaw=0.62; p.pitch=-0.02; p.cam.current=true; p.wpn=2 if n=="fp2" else 1; p.show_weapon(); p.set_physics_process(true)
			if n=="fp3": Input.action_press("aim")
			if n=="fpb": p.set_build(2)
		elif n=="base":
			var o:=Transform3D(Basis(Vector3.UP,0.3),w.ter.at(-9,37)); o.origin.y+=0.5; w.wx.hour=15.6; w.wx.storm=0.0; p.vmr.visible=false
			for x in 2:
				for z in 2:
					w._add_struct("foundation",o*Transform3D(Basis(),Vector3(x*3,0,z*3)))
					if x+z<2: w._add_struct("roof",o*Transform3D(Basis(),Vector3(x*3,3,z*3)))
			for e in [[0,0,2,"wall"],[0,0,3,"window"],[1,0,2,"wall"],[1,0,1,"wall"],[0,1,3,"wall"],[0,1,0,"door"],[1,1,0,"window"],[1,1,1,"wall"]]: w._add_struct(e[3],o*Transform3D(Basis(),Vector3(e[0]*3,0,e[1]*3))*Transform3D(Basis(Vector3.UP,e[2]*PI/2),Basis(Vector3.UP,e[2]*PI/2)*Vector3(0,0,1.5)))
			w._add_struct("chest",o*Transform3D(Basis(),Vector3(0,0,-1))); w._add_struct("stove",o*Transform3D(Basis(),Vector3(2.6,0,-0.9)),{"fuel":300.0}); w._add_struct("lantern",o*Transform3D(Basis(),Vector3(-1,0,5.5))); w._add_struct("bench",o*Transform3D(Basis(Vector3.UP,PI/2),Vector3(-1,0,2.6))); w._add_struct("spikes",o*Transform3D(Basis(Vector3.UP,0.3),Vector3(6,-0.3,6)))
			var a:=o*Vector3(-3.5,1.5,9.5); c.look_at_from_position(a,o*Vector3(1.5,1.2,1.5)); c.current=true
		elif n=="husks":
			w.wx.hour=15.2; w.wx.storm=0.15
			for i in 4: var h:=Human.new(); w.add_child(h); h.husk_look(i+1); h.position=w.ter.at(12+i*1.35,40+(i%2)*0.9); h.play(["z_walk","z_attack","z_idle","jog"][i]); h.ap.seek(0.3+i*0.2)
			for i in 2:
				var q:=Player.new(); q.pid=50+i; q.pname="Test"; w.add_child(q); q.position=w.ter.at(9.2-i*1.3,40.5); q.net_pos=q.position; q.wpn=1+i; q.net_speed=0.0; q.cloth={"head":1+i,"body":2+i,"hands":1,"feet":1}; q.hum.player_look(q.cloth,q.color)
			c.fov=48; c.look_at_from_position(w.ter.at(12,35.8,1.65),w.ter.at(12.3,40.5,1.0)); c.current=true
		elif n.begins_with("o_"):
			await _ort(n,c,p)
		elif n.begins_with("y_"):
			await _story(n,c,p)
		elif n=="hud1": w.hud.visible=true; p.vmr.visible=true; p.cam.current=true; w.wx.hour=13; w.wx.storm=0.9; w.wx.storm_t=1.0; p.position=w.ter.at(8,36,0.1); p.yaw=0.5; p.pitch=0.0; p.body=33.2; p.set_physics_process(true); w.hud.msg("Der Wind dreht. Ein Schneesturm zieht auf, sucht Schutz!",99)
		elif n=="hud2": w.hud.visible=true; p.cam.current=true; w.wx.storm=0; w.wx.storm_t=0; w.wx.hour=11; p.body=36.8; p.put("cloth",12); p.put("wood",40); p.put("body2",1); w.hud.open_inv(true)
		elif n=="hud3": w.hud.visible=true; w.hud.close(); p.cam.current=true; p.vmr.visible=true; w.wx.hour=11; p.position=w.ter.at(12,40,0.1); p.yaw=PI*0.9; p.pitch=-0.35; p.set_physics_process(true); p.put("wood",40); p.set_build(1)
		elif n=="inv": w.hud.visible=true; p.cam.current=true; p.cloth={"head":1,"body":1,"hands":0,"feet":2}; p.put("scrap",23); p.put("ammo",70); p.put("cloth",12); p.put("body2",1); p.put("hands2",1); w.open_box("l3")
		elif n=="chest":
			w.hud.visible=true; p.cam.current=true; p.put("scrap",23); p.put("cloth",12); p.put("body2",1); var q:=w._add_struct("chest",Transform3D(Basis(),p.position+Vector3(2,0,0)),{"items":{"wood":120,"scrap":31,"food":4,"cloth":22},"label":"Baumaterial"}); w.open_box("s%d"%q.id)
		elif n=="mates":
			w.hud.visible=true; w.hud.close(); p.set_build(-1); p.vmr.visible=true; p.cam.current=true; w.wx.hour=11.0; w.wx.storm=0; w.wx.storm_t=0; p.position=w.ter.at(9,34,0.1); p.yaw=0.5; p.pitch=-0.12; p.stamina=60; p.wet=35; p.hp=70
			for i in 2: w.names[50+i]=["Mika","Robin"][i]; var q:=Player.new(); q.pid=50+i; q.pname=["Mika","Robin"][i]; w.add_child(q); w.players[50+i]=q; q.position=w.ter.at(5.5-i*4.5,27.0+i*1.5); q.net_pos=q.position; q.net_yaw=2.6+i; q.wpn=1+i; q.hp=[82,41][i]; q.body=[36.4,34.1][i]
			for k in 34: var a:=w.ter.at(7.5-k*0.16,31.5-k*0.62); w.tracks.last[7]=[w.ter.at(7.5-(k-1)*0.16,31.5-(k-1)*0.62),1.0 if k%2 else -1.0]; var o:=Node3D.new(); w.add_child(o); o.position=a; w.tracks.last[o.get_instance_id()]=[w.ter.at(7.5-(k-1.2)*0.16,31.5-(k-1.2)*0.62),1.0 if k%2 else -1.0]; w.tracks._walk(o)
			w.hud.marks["x"]={"pos":w.ter.at(-6,8,1.0),"color":Color(1.0,0.85,0.4),"text":"Mika","left":99.0}; w.hud.feed("wood",6); w.hud.feed("scrap",3); w.hud.hit_from(p.position+Vector3(9,0,3))
		elif n=="hud4": w.hud.visible=true; p.set_build(-1); w.hud.open_menu()
		await fr(int(Game.args.get("fr","14"))); await snap(n)
	get_tree().quit()

func _cam(c:Camera3D,p:Player,a:Vector3,b:Vector3,h:=11.0)->void:
	World.wx.hour=h; World.wx.storm=0; World.wx.storm_t=0; p.vmr.visible=false; p.set_physics_process(false); p.position=a-Vector3(0,1.5,0); c.look_at_from_position(a,b); c.current=true
func _story(n:String,c:Camera3D,p:Player)->void:
	var w:=World; var S:=w.story; var at:Dictionary=S.at_; var up:=Vector3(0,1.7,0)
	match n:
		"y_raupe0": _cam(c,p,S.raupe.position+Vector3(5,2.0,5),S.raupe.position+Vector3(0,1.1,0))
		"y_raupe1": S.state.inst={"battery":true,"pump":true,"track":true}; S.state.parts=S.state.inst.duplicate(); S.state.fuel=[true,true,true]; S.state.filled=3; S.state.running=true; S.refresh(); _cam(c,p,S.raupe.global_transform*Vector3(-4.2,2.0,-5.6),S.raupe.position+Vector3(0,1.1,0),16.6)
		"y_raupe2": _cam(c,p,S.raupe.global_transform*Vector3(3.6,3.0,5.2),S.raupe.position+Vector3(0,1.2,0))
		"y_radio": _cam(c,p,Vector3(1.2,w.ter.pad_y.cabin+1.75,20.6),Vector3(2.4,w.ter.pad_y.cabin+1.0,20.2))
		"y_camp": var e:=w.spawn_enemy(at.boss,Vector3.ZERO,"brute"); e.freeze(true); _cam(c,p,at.safe+Vector3(-3.5,1.4,7.0),at.safe+Vector3(-2.0,0.5,0))
		"y_safe": S.state.safe=true; S.refresh(); await get_tree().create_timer(0.3).timeout; _cam(c,p,at.safe+Vector3(1.0,0.8,2.4),at.safe+Vector3(0,0,0))
		"y_silo": S.state.braz=[100.0,100.0,0.0]; S.refresh(); _cam(c,p,at.silo+Vector3(-3.5,2.0,8.5),at.silo+Vector3(0,1.2,0),15.8)
		"y_silo2": S.state.silo=true; S.refresh(); _cam(c,p,at.silo+Vector3(-0.6,1.7,1.0),at.silo+Vector3(2,1.0,-1.0))
		"y_shack": _cam(c,p,at.shack+Vector3(-7,2.2,6),at.shack+Vector3(0,1.2,0))
		"y_shack_in": _cam(c,p,at.shack+Vector3(-1.1,1.65,0.5),at.shack+Vector3(1.5,1.35,-0.2))
		"y_sled0","y_sled1","y_sled2": var q:Vector3=at["sled"+n.right(1)]; _cam(c,p,q+Vector3(3.6,2.0,3.6),q+Vector3(0,0.7,0))
		"y_foes":
			var i:=0
			for k in ["wolf","howler","brute","wolf","husk"]: var e:=w.spawn_enemy(w.ter.at(10+i*1.7,40+(i%2)*0.8),Vector3.ZERO,k); e.set_physics_process(false); e.rotation.y=-0.25; i+=1
			_cam(c,p,w.ter.at(13.2,34.0,1.6),w.ter.at(13.4,40,1.1),15.0)
		"y_fire": var t:=w.ter.at(14,42); w.s_throw(901,"molotov",t,Vector3.ZERO); w.s_burst(901,t); w.s_throw(902,"flare",t,Vector3.ZERO); w.s_burst(902,w.ter.at(9.5,41,0.05)); _cam(c,p,w.ter.at(11.5,35,1.7),w.ter.at(12.2,42,0.6),19.5); await get_tree().create_timer(0.8).timeout
		"y_trap": var o:=w.ter.at(8,38); w._add_struct("trap",Transform3D(Basis(),o)); w._add_struct("trap",Transform3D(Basis(),o+Vector3(1.3,0,0)),{"open":true}); w._add_struct("bed",Transform3D(Basis(Vector3.UP,0.5),w.ter.at(10.8,37,0.02))); _cam(c,p,o+Vector3(1.5,1.7,3.2),o+Vector3(1.4,0.1,0))
		"y_journal": w.hud.visible=true; S.state.heard=2; S.state.notes=["jaeger","fischer","funker"]; S.state.locks=["safe"]; w.pz.powered=true; p.cam.current=true; S.journal.open()
		"y_t1","y_t2","y_t3","y_t4","y_t5","y_t6","y_t7","y_t8","y_t9","y_ta":
			S.state.merge({"heard":3,"running":true,"filled":3,"trip":1,"inst":{"battery":true,"pump":true,"track":true}},true); w.s_story(S.state,"",null); var T:Trip=S.trip; var P:Passage=T.pas; w.wx.storm_t=0.0; w.wx.storm=0.0; p.set_physics_process(false)
			var road:=func(z:float,dx:float,y:float)->Vector3: return w.ter.at(Passage.cx(z)+dx,z,y)
			match n:
				"y_t1": T.put(Passage.cx(-30),-30,Passage.dir(-30)); _cam(c,p,road.call(-16.0,4.5,3.0),road.call(-46.0,0.0,1.0))
				"y_t2": T.put(Passage.cx(-176),-176,Passage.dir(-176)); _cam(c,p,road.call(-168.0,-4.0,3.2),road.call(-192.0,1.0,0.5))
				"y_t3": w.wx.storm=0.55; w.wx.storm_t=0.55; T.put(Passage.cx(-462),-462,Passage.dir(-462)); _cam(c,p,road.call(-470.0,-5.0,2.0),road.call(-459.0,2.0,1.6))
				"y_t4": T.put(Passage.cx(-690),-690,Passage.dir(-690)); T.ava_z=-670.0; P.show_ava(-670.0); await get_tree().create_timer(3.0).timeout; T.ava_z=-668.0; _cam(c,p,road.call(-712.0,3.0,3.2),road.call(-685.0,0.0,3.0))
				"y_t5": T.put(Passage.cx(-885),-885,Passage.dir(-885)); _cam(c,p,road.call(-876.0,3.0,4.0),road.call(-906.0,0.0,1.5))
				"y_t6": S.state.trip=2; P.refresh(S.state); T.put(Passage.OX+5,-985,0.3); _cam(c,p,w.ter.at(Passage.OX-20,-958,9.0),Vector3(Passage.OX+4,5,-1035),16.4)
				"y_t7": S.state.trip=2; P.refresh(S.state); _cam(c,p,Vector3(Passage.OX-58,12,-1000),Vector3(Passage.OX,8,-1043),11.0)
				"y_t8": S.state.trip=2; P.refresh(S.state); _cam(c,p,Vector3(Passage.OX+7,4.2,-1019),Vector3(Passage.OX-4,5.5,-1036),13.0)
				"y_t9","y_ta": T.put(Passage.cx(-60),-60,Passage.dir(-60)); S.state.seats={1:0 if n=="y_t9" else 2}; w.hud.visible=true; w.hud.close(); p.cam.current=true; w.wx.hour=11.0
		"y_te": w.hud.visible=true; S.state.merge({"heard":3,"running":true,"trip":3},true); w.s_story(S.state,"end",{"day":7,"kills":63,"downs":2,"t":1130.0,"winter":0}); S.trip.ending=18.95; await get_tree().create_timer(4.0).timeout
		"y_s1","y_s2":
			var H:Heart=S.heart; S.state.winter=2; S.state.heard=2; S.state.h=1 if n=="y_s1" else 0; S.state.ht=60.0
			if n=="y_s2": var e:=w.spawn_enemy(H.at()+Vector3(1.5,0,2.0),Vector3.ZERO,"singer"); e.set_physics_process(false); e.rotation.y=PI+0.3; var f:=w.spawn_enemy(H.at()+Vector3(-2.2,0,3.0)); f.set_physics_process(false); f.rotation.y=PI
			_cam(c,p,H.at()+(Vector3(5.5,2.2,6.0) if n=="y_s1" else Vector3(1.0,1.7,10.5)),H.at()+Vector3(0,1.4,0),14.0 if n=="y_s1" else 16.2)
		"y_b1","y_b2","y_b3","y_b4":
			var k:String={"y_b1":"tower","y_b2":"mill","y_b3":"chapel","y_b4":"plane"}[n]; S.tapes.refresh(); var x:Transform3D=S.tapes.node[k].global_transform; _cam(c,p,x*(Vector3(0.45,0.55,0.85) if n!="y_b3" else Vector3(-0.3,0.75,-0.7)),x.origin+Vector3(0,0.05,0),12.0)
		"y_d1","y_d2","y_d3":
			var D:Drop=S.drop; S.state.heard=1; D.start(Vector2(12,42)); S.state.drop.a=0.8; S.state.drop.t={"y_d1":Drop.OUT_T-0.7,"y_d2":Drop.OUT_T+9.5,"y_d3":Drop.fall_time()+9.0}[n]; D.landed=true; var g:=w.ter.at(12,42); if n=="y_d3": D.crate.queue_free(); D.crate=null; D.refresh()
			_cam(c,p,{"y_d1":w.ter.at(12,2,1.7),"y_d2":w.ter.at(10,20,1.7),"y_d3":w.ter.at(9,35.5,1.7)}[n],{"y_d1":g+Vector3(0,58,0),"y_d2":g+Vector3(0,42,0),"y_d3":g+Vector3(0,1.4,0)}[n],11.5)
		"y_k1": w.hud.visible=true; p.skill.xp={"lauf":60.0,"schuss":120.0,"axt":9.0,"frost":35.0,"hand":330.0,"holz":17.0}; S.journal.skills()
		"y_g1","y_g2":
			var D:Dawn=S.dawn; S.state.winter=3; S.state.heard=2; w.wx.hour=19.0 if n=="y_g1" else 11.0; D.refresh(); D.st().horn=2 if n=="y_g1" else 0; var o:=D.ring()
			if n=="y_g1":
				D.st().st=1; D.st().t=100.0
				for k in 5: var e:=w.spawn_enemy(w.ter.at(o.x-3+k*2.1,o.z-8-(k%2)*2.5),Vector3.ZERO,"heim"); e.set_physics_process(false); e.rotation.y=PI+0.2*k-0.4
				_cam(c,p,w.ter.at(o.x+0.8,o.z-3.6,1.7),w.ter.at(o.x+0.6,o.z-9.5,1.1),19.0)
			else: _cam(c,p,D.start_p()+Vector3(2.4,1.5,3.6),D.start_p()+Vector3(0,0.5,0),11.0)
		"y_z1","y_z2":
			S.state.heard=2; S.state.omen={"opts":["sturm","nord","harz"],"k":""}; S.state.chron.n={"husk":31,"wolf":9,"day":6,"tree":44,"jobdone":4}; S.state.chron.ach={"n1":2,"k25":5,"dog":3}; S.state.chron.log=[[2,"Buran zieht bei uns ein."],[3,"Die Gruft unter der Kapelle steht offen."],[5,"Errungenschaft: Aufgetaut"],[6,"Die Raupe läuft."]]
			if n=="y_z1": S.journal.omen()
			else: S.journal.chron()
		"y_q1","y_q2","y_q3","y_q4","y_q5","y_q6":
			var L:Legend=S.legend; S.state.heard=2; w.wx.hour=11.0; var o:=w.ter.at(11,42)
			if n=="y_q4": S.state.leg.done=["king","stag","digger"]; L.refresh(); w.wx.hour=11.0; var q:=L.wall.position+Vector3(0.72,0,0); _cam(c,p,q+Vector3(0.3,-0.1,2.3),q,11.0)
			elif n=="y_q5": L.start("king"); _cam(c,p,L.at()+Vector3(2.0,1.7,3.6),L.at()+Vector3(0,0.1,0),11.0)
			else:
				var e:=w.spawn_enemy(o,Vector3.ZERO,{"y_q1":"king","y_q2":"stag","y_q3":"digger","y_q6":"digger"}[n]); e.set_physics_process(false); e.rotation.y=0.6
				if n=="y_q6": w.e_anim(e.id,"!dig"); w.e_anim(e.id,"!up")
				if n=="y_q3": w.e_anim(e.id,"!dig")
				_cam(c,p,w.ter.at(o.x+1.2,o.z-4.6,1.5),o+Vector3(0,1.0,0),11.0)
		"y_r1","y_r2":
			w.wx.hour=11.0; p.bag=Player.start_bag(); p.put("rodel",1); var o:=w.ter.at(11,42)
			if n=="y_r1": var m:=Sled.model(); w.add_child(m); m.position=o+Vector3(0,0.02,0); m.rotation.y=0.7; var h:=Human.new(); h.player_look({"head":2,"body":2,"hands":2,"feet":2},Color(0.10,0.13,0.10)); m.add_child(h); h.play("kneel"); h.position.y=0.16; _cam(c,p,w.ter.at(o.x+1.4,o.z-3.0,1.3),o+Vector3(0,0.6,0),11.0)
			else:
				c.current=false; p.cam.current=true; p.position=w.ter.at(4,38,0.1); p.yaw=PI-0.3; p.pitch=-0.25
				p.sled.on=true; p.sled.node=Sled.model(); p.add_child(p.sled.node); p.sled.node.position=Vector3(0,0.02,-0.35); p.set_physics_process(false)
		"y_h1","y_h2":
			w.day=2; S.state.heard=1; S.dog.refresh(); if n=="y_h1": var hp:=S.dog.b.position; S.dog.b.rotation.y=2.2; _cam(c,p,hp+Vector3(2.6,1.1,1.6),hp+Vector3(-0.2,0.35,-0.1),11.0)
			else:
				var i:=0
				for a in ["z_idle","sit","z_walk","jog"]: var f:=Wolf.new(false,true); f.scale=Vector3.ONE*0.74; w.add_child(f); f.position=w.ter.at(9+i*1.3,42); f.rotation.y=-PI/2-0.3; f.play(a); i+=1
				_cam(c,p,w.ter.at(11,38.6,1.0),w.ter.at(11,42,0.35),11.0)
		"y_j1","y_j2":
			w.wx.hour=11.0 if n=="y_j1" else 15.5; S.state.heard=1; S.state.coins=14; S.state.jobs=8; seed(4); S.jobs.arrive(); var jx:=S.jobs.who.global_transform; if n=="y_j2": w.hud.visible=true; S.jobs.window()
			_cam(c,p,jx*Vector3(-1.2,1.75,-4.2),jx*Vector3(0.8,0.9,0),11.0)
		"y_n1":
			w.day=4; w.wx.hour=17.4; S.state.night={"day":4,"k":"fog"}; w.wx.fog_n=1.0; for i in 3: var e:=w.spawn_enemy(w.ter.at(8+i*3,46+i*2)); e.set_physics_process(false); e.rotation.y=PI
			_cam(c,p,w.ter.at(11,36,1.7),w.ter.at(11,46,1.0),17.4); _torch(p)
		"y_l1","y_l2":
			var e:=w.spawn_enemy(w.ter.at(12,42),Vector3.ZERO,"lurk"); e.set_physics_process(false); e.rotation.y=0.4; if n=="y_l2": var h:=w.spawn_enemy(w.ter.at(13.4,42.4),Vector3.ZERO,"lurk"); h.set_physics_process(false); h.rotation.y=PI+0.9; var u:=w.spawn_enemy(w.ter.at(10.4,42.4)); u.set_physics_process(false); u.rotation.y=0.2
			if n=="y_l1": w.e_sleep.rpc(e.id)
			_cam(c,p,w.ter.at(11.6,39.4,1.3),w.ter.at(12,42,1.0),12.0)
		"y_b5":
			var t:=w.ter.at(12,42); w.s_throw(901,"lure",t,Vector3.ZERO); w.s_burst(901,w.ter.at(12,42,0.05)); var i:=0
			for k in ["husk","howler","brute","husk","husk"]: var a:=TAU*i/5.0+0.6; var e:=w.spawn_enemy(w.ter.at(12+sin(a)*3.0,42+cos(a)*3.0),Vector3.ZERO,k); e.set_physics_process(false); e.rotation.y=a; i+=1
			_cam(c,p,w.ter.at(9.5,36.5,1.7),w.ter.at(12.2,42,0.8),17.0)
		"y_r1","y_r2":
			S.trip._next_winter(); w.pz.powered=true; S.state.heard=2; w.s_story(S.state,"",null); var q:Vector3=S.state.npos[0]; w.hud.root.visible=true; w.hud.visible=true
			if n=="y_r1": _cam(c,p,q+Vector3(3.6,2.2,4.2),q+Vector3(0,0.5,0))
			else: S.state.npc=[2,2,2]; S.refresh(); _cam(c,p,Vector3(1.9,w.ter.pad_y.cabin+1.9,18.2),Vector3(-1.2,w.ter.pad_y.cabin+1.0,21.6)); p.yaw=0.4; S.state.npc=[2,0,2]; S.rescue.ch=1
		"y_code": w.hud.visible=true; p.cam.current=true; S.journal.code("Tresor")
		"y_hud": w.hud.close(); w.hud.visible=true; S.state.heard=1; p.cam.current=true; p.vmr.visible=true; w.wx.hour=11; p.position=w.ter.at(9,33,0.1); p.yaw=0.62; p.pitch=0; p.bag[2]={"id":"molotov","n":3}; p.sel=2; p.bag_changed(); S.journal.say(S._radio(0))

## Licht der Spielerlampe an die Kamera haengen
func _torch(p:Player)->void: p.position=get_viewport().get_camera_3d().global_position; p.show_weapon(); p.cam.global_transform=get_viewport().get_camera_3d().global_transform; p.torch=true; p.light.visible=true; p.light.top_level=true; p.light.global_transform=get_viewport().get_camera_3d().global_transform*Transform3D(Basis(),Vector3(0.2,-0.2,0))
func _ort(n:String,c:Camera3D,p:Player)->void:
	var w:=World; var O:=w.orte; var q:=O.pos
	match n:
		"o_hut": _cam(c,p,Vector3(0.6,w.ter.pad_y.cabin+1.85,21.6),Vector3(2.4,w.ter.pad_y.cabin+0.9,19.6))
		"o_hut2": _cam(c,p,Vector3(0.6,w.ter.pad_y.cabin+1.85,20.4),Vector3(0.6,w.ter.pad_y.cabin+1.4,17.6))
		"o_tower": _cam(c,p,q.tower+Vector3(11,2.2,13),q.tower+Vector3(0,4.4,0))
		"o_tower2": _cam(c,p,q.tower+Vector3(0.6,Orte.TOP+1.7,1.2),q.tower+Vector3(-3.5,Orte.TOP+0.9,-6))
		"o_mill": _cam(c,p,q.mill+Vector3(7,2.6,12.5),q.mill+Vector3(-0.5,1.6,0))
		"o_mill2": _cam(c,p,q.mill+Vector3(-3.0,1.9,3.0),q.mill+Vector3(1.2,1.0,-1.2))
		"o_plane": _cam(c,p,q.plane+Vector3(9,3.2,9.5),q.plane+Vector3(-0.5,1.0,-0.5))
		"o_plane2": _cam(c,p,q.plane+Vector3(3.2,1.9,3.4),q.plane+Vector3(-0.6,0.8,-0.8))
		"o_chapel": _cam(c,p,q.chapel+Basis(Vector3.UP,2.4)*Vector3(-7,2.4,13),q.chapel+Vector3(0,3.0,0))
		"o_chapel2": _cam(c,p,q.chapel+Basis(Vector3.UP,2.4)*Vector3(0.4,1.75,3.4),q.chapel+Basis(Vector3.UP,2.4)*Vector3(0,1.0,-3)); O.state.candles=0b011011; O.refresh()
		"o_crypt": O.state.crypt=true; O.state.candles=63; O.refresh(); _cam(c,p,q.chapel+Basis(Vector3.UP,2.4)*Vector3(-0.8,1.75,-0.6),q.chapel+Basis(Vector3.UP,2.4)*Vector3(0.2,0.5,-3))
		"o_ren":
			for i in 3: var e:=w.spawn_enemy(w.ter.at(30+i*2.2,-60+i*1.6),Vector3.ZERO,"ren"); e.set_physics_process(false); e.rotation.y=[1.2,2.4,0.3][i]; if i==1: e.hum.play("z_walk"); e.set_process(false)
			_cam(c,p,w.ter.at(33.5,-54.5,1.6),w.ter.at(32,-58.5,1.0))
		"o_far": _cam(c,p,q.tower+Vector3(0.0,Orte.TOP+1.9,-1.3),q.tower+Vector3(8,Orte.TOP+7,-60))
		"o_far2": _cam(c,p,w.ter.at(-70,45,1.7),w.ter.at(-160,30,22),14.6)
		"o_far3": _cam(c,p,w.ter.at(9,36,1.7),w.ter.at(40,100,26),12.5)
		"o_dawn": _cam(c,p,q.tower+Vector3(0.0,Orte.TOP+1.9,1.0),q.tower+Vector3(-50,-3,40),8.3)
		"o_p1": _cam(c,p,q.post+Vector3(-11,2.6,6),q.post+Vector3(0,3.4,0))
		"o_p2","o_p3","o_p4","o_p5","o_p6":
			var M:Post=O.post; O.state.post.sd=5; O.state.post.k=[3,4,2]; O.state.post.goal=[5,3,0]; O.state.post.step={"o_p2":0,"o_p6":2}.get(n,1); O.state.post.round=1; O.state.post.br=0b1010; if n=="o_p2": M.sleeper(Vector3(-3.2,0,-11)); M.sleeper(Vector3(3.4,0,-10.6))
			O.refresh(); _cam(c,p,M.at({"o_p2":Vector3(0.4,1.7,-5.4),"o_p3":Vector3(-7.2,1.7,-8.0),"o_p4":Vector3(7.4,1.7,-10.0),"o_p5":Vector3(9.8,1.6,-9.2),"o_p6":Vector3(0.2,1.7,-13.6)}[n]),M.at({"o_p2":Vector3(-0.6,1.3,-12),"o_p3":Vector3(-11.6,1.4,-9.8),"o_p4":Vector3(12,1.3,-8.6),"o_p5":Vector3(9.1,1.2,-6),"o_p6":Vector3(0,1.1,-20)}[n])); if n=="o_p2": _torch(p)
		"o_mine": _cam(c,p,q.mine+Vector3(8,2.8,-12),q.mine+Vector3(0,4.0,0))
		"o_mine2": _cam(c,p,q.mine+Vector3(0.6,1.75,-5.2),q.mine+Vector3(0,0.8,1.0))
		"o_m1": _cam(c,p,O.mine.at(Vector3(0.6,1.7,0.9)),O.mine.at(Vector3(0,1.3,-12))); _torch(p)
		"o_m2": _cam(c,p,O.mine.at(Vector3(-9.2,1.7,-8.6)),O.mine.at(Vector3(-13,0.8,-10.4)))
		"o_m3": _cam(c,p,O.mine.at(Vector3(9.9,1.7,-18.4)),O.mine.at(Vector3(14.5,0.8,-18.2))); _torch(p)
		"o_m4": _cam(c,p,O.mine.at(Vector3(0.3,1.7,-21.0)),O.mine.at(Vector3(0,1.1,-27))); _torch(p)
		"o_m5": O.state.mine.step=3; O.refresh(); O.mine.foe(Vector3(0,0,-42),"brute"); _cam(c,p,O.mine.at(Vector3(0.6,1.8,-29.5)),O.mine.at(Vector3(0,1.6,-42))); _torch(p)
		"o_bus": _cam(c,p,q.bus+Vector3(-7.5,2.4,6.5),q.bus+Vector3(0,1.2,0))
		"o_bus2": _cam(c,p,q.bus+Basis(Vector3.UP,0.75)*Vector3(-0.1,2.2,3.9),q.bus+Basis(Vector3.UP,0.75)*Vector3(0,1.2,-3))
		"o_stand": _cam(c,p,q.stand+Vector3(5,1.9,7),q.stand+Vector3(0,3.0,0))
		"o_ring": _cam(c,p,q.ring+Vector3(7.5,2.6,7.0),q.ring+Vector3(0,1.0,0),14.5)
		"o_ring2": w.day=4; _cam(c,p,q.ring+Vector3(7.5,2.6,7.0),q.ring+Vector3(0,1.6,0),23.0)
		"o_sign": _cam(c,p,w.ter.at(3.4,35.4,1.7),w.ter.at(2.6,31.5,1.7))
		"o_new": w._add_struct("baro",Transform3D(Basis(),w.ter.at(8,38))); w._add_struct("sign",Transform3D(Basis(),w.ter.at(9.4,38)),{"label":"Zum See"}); _cam(c,p,w.ter.at(8.9,40.6,1.6),w.ter.at(8.8,38,1.1))
		"o_fire": w._add_struct("campfire",Transform3D(Basis(),w.ter.at(8,38)),{"fuel":300.0}); _cam(c,p,w.ter.at(9.6,40.6,1.1),w.ter.at(7.6,37,0.8),17.6)
		"o_far": w._add_struct("campfire",Transform3D(Basis(),w.ter.at(6,40)),{"fuel":300.0}); _cam(c,p,w.ter.at(24,62,3.0),w.ter.at(2,28,2.4),15.5)
		"o_parts": w.hud.visible=true; p.cam.current=true; p.position=w.ter.at(9,40,0.1); p.put("wood",9); w.hud.parts.toggle()
		"o_menu": w.hud.visible=true; p.cam.current=true; w.hud.open_menu()
		"o_inv": w.hud.visible=true; p.cam.current=true; p.put("wood",49); p.put("scrap",23); p.put("cloth",12); p.fixed={12:true,13:true}; w.hud.open_inv(true)
		"o_peek": w.hud.visible=true; w.hud.close(); p.cam.current=true; p.vmr.visible=true; w.wx.hour=11; p.position=w.ter.at(9,40,0.1); w._add_struct("chest",Transform3D(Basis(),w.ter.at(9,38.4)),{"items":{"wood":120,"scrap":31,"food":4,"cloth":22},"label":"Baumaterial"}); p.yaw=0.0; p.pitch=-0.75; p.set_physics_process(true); w.hud.tip(Tips.T.chest); w.hud.chat_line("Mika","Ich bin am Bergwerk, bring Holz mit"); await get_tree().create_timer(1.0).timeout
		"o_ice": _cam(c,p,O.holes[0]+Vector3(2.4,1.7,2.2),O.holes[0]+Vector3(0.2,0.2,0))
		"o_map": O.state.seen=Orte.NAMES.keys(); w.hud.visible=true; w.wx.hour=11; p.position=w.ter.at(30,-20,0.1); p.yaw=0.8; w.p_way(w.ter.at(-60,-30),true); w.hud.karte.toggle()
		"o_build":
			w.hud.close(); w.hud.visible=false; var o:=Transform3D(Basis(Vector3.UP,0.3),w.ter.at(-9,37)); o.origin.y+=0.6
			for x in 2:
				for z in 2: w._add_struct("foundation",o*Transform3D(Basis(),Vector3(x*3,0,z*3))); w._add_struct("slope",o*Transform3D(Basis(Vector3.UP,PI if z==0 else 0.0),Vector3(x*3,3,z*3)))
			for e in [[0,0,2,"wall"],[0,0,3,"window"],[1,0,2,"wall"],[1,0,1,"wall"],[0,1,3,"wall"],[0,1,0,"door"],[1,1,0,"window"],[1,1,1,"wall"]]: w._add_struct(e[3],o*Transform3D(Basis(),Vector3(e[0]*3,0,e[1]*3))*Transform3D(Basis(Vector3.UP,e[2]*PI/2),Basis(Vector3.UP,e[2]*PI/2)*Vector3(0,0,1.5)))
			w._add_struct("foundation",o*Transform3D(Basis(),Vector3(-3,0,3))); w._add_struct("stairs",o*Transform3D(Basis(),Vector3(-3,0,3)))
			for k in 4: var u:=o*Transform3D(Basis(),Vector3(-6+k*3.0,0,8.5)); u.origin.y=w.ter.height(u.origin.x,u.origin.z); w._add_struct("gate" if k==1 else "palisade",u)
			for k in 2: var u:=o*Vector3(-4.8+k*3.6,0,9.3); w._add_struct("torch",Transform3D(Basis(),w.ter.at(u.x,u.z)),{"fuel":600.0})
			w.slopes(); w._add_struct("table",Transform3D(Basis(Vector3.UP,0.8),w.ter.at((o*Vector3(4.5,0,10.5)).x,(o*Vector3(4.5,0,10.5)).z))); _cam(c,p,o*Vector3(-6.5,2.8,14.5),o*Vector3(0.5,1.4,3.5),15.4)
