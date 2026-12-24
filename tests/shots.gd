extends Node
## Bilder fuer die Sichtpruefung: --test=shots --shots=a,b
var L:={
"hut":[Vector3(9,1.7,33),Vector3(0,1.6,20),10.5,0.0],"hut_in":[Vector3(2.2,1.75,21.9),Vector3(-1.6,1.0,18.4),10.5,0.0],"forest":[Vector3(14,1.7,2),Vector3(40,2.5,-40),12.0,0.0],"storm":[Vector3(9,1.7,33),Vector3(0,1.6,20),13.0,1.0],
"station":[Vector3(101,1.8,-62),Vector3(113,2.2,-83),11.0,0.0],"st_in":[Vector3(-5.6,1.7,-0.3),Vector3(-7.6,1.6,2.4),11.0,0.0],"st_r":[Vector3(4.4,1.7,4.2),Vector3(7.8,1.5,2),11.0,0.0],"camp":[Vector3(-66,1.8,-84),Vector3(-78,1.2,-99),15.7,0.0],"farm":[Vector3(82,1.8,78),Vector3(97,1.8,92),14.0,0.0],"lake":[Vector3(-46,2.2,62),Vector3(-90,0,40),9.2,0.0],"night":[Vector3(5,1.7,27),Vector3(0,1.0,22),21.0,0.0],"mound":[Vector3(80,1.8,77),Vector3(84,0.6,83),14.0,0.0],"menu":[Vector3(9.5,1.5,31.5),Vector3(-4.5,3.3,17),21.5,0.0],"aurora":[Vector3(3,1.7,33),Vector3(-6,16,-20),21.5,0.0],"dawn":[Vector3(14,1.7,2),Vector3(40,2.5,-40),8.3,0.0],"over":[Vector3(-30,42,75),Vector3(20,0,-30),11.0,0.0]}
func _ready()->void: run.call_deferred()
func fr(n:int)->void: for i in n: await get_tree().process_frame
func snap(n:String)->void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/r/s_%s.png"%n); print("SHOT ",n," prims ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func run()->void:
	while not World.running: await get_tree().process_frame
	var w:=World; await fr(3); var c:=Camera3D.new(); c.fov=70; c.near=0.05; c.far=700; w.add_child(c); w.hud.visible=Game.args.has("hud"); var p:=w.local; w.storm_in=9999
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
