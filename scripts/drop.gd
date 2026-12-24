class_name Drop
extends Node3D
## Versorgungsabwurf: Ab Tag 2 fliegt alle zwei Tage das Bordflugzeug der NORDSTERN ueber das Tal und wirft eine Kiste ab.
## Roter Rauch zeigt sie allen, auch den Erfrorenen. Wer sie bis zum naechsten Morgen nicht holt, verliert sie.
## Stand (drop, dday) liegt in Story.state beim Host. drop: {} oder {x,z,a,t}; t zaehlt Sekunden seit dem Anflug.
## Ausserdem hier: Lauerer, die ab Tag 3 im Schnee vergraben warten.
const FRESH:={"drop":{},"dday":0}
const FIRST:=2
const EVERY:=2
const HIGH:=62.0
const PLANE_V:=52.0
const OUT_T:=6.0		## Sekunden bis zum Abwurf
const FALL:=4.4			## Sinkgeschwindigkeit am Schirm
const CALL:=["NORDSTERN an das Tal: Unser Bordflugzeug hat noch Sprit für ein paar Runden.","Kiste mit rotem Rauch. Beeilt euch, den sehen nicht nur wir."]
var S:Story
var hour:=11.0			## Uhrzeit des naechsten Abwurfs
var plane:Node3D
var crate:Node3D
var chute:Node3D
var smoke:GPUParticles3D
var act:Act
var hum:AudioStreamPlayer3D
var landed:=false		## beim Host: Gegner sind schon unterwegs
var lurk_t:=5.0

static func fall_time()->float: return OUT_T+HIGH/FALL
func on()->bool: return not S.state.get("drop",{}).is_empty()
func ground()->Vector3: return S.ter.at(S.state.drop.x,S.state.drop.z)
func down()->bool: return on() and S.state.drop.t>=fall_time()
# ---------- Host ----------
func start(c:Vector2)->void:
	S.state.drop={"x":c.x,"z":c.y,"a":randf()*TAU,"t":0.0}; S.state.dday=World.day; landed=false; S.push("drop",null)
func find()->Vector2: return place(Vector2.ZERO,55,135,25.0)
## Freier, ebener Platz im Ring um m, weit genug von Gebautem. near: auch dicht an der Huette
static func place(m:Vector2,rmin:float,rmax:float,far:float,near:=false)->Vector2:
	for tr in 120:
		var a:=randf()*TAU; var c:=m+Vector2(cos(a),sin(a))*randf_range(rmin,rmax)
		if (not World.forest.free_spot(c,1.0) if not near else Terrain.path_dist(c)<1.5 or c.distance_to(Terrain.LAKE)<Terrain.LAKE_R+6.0 or c.distance_to(Vector2(World.story.raupe.position.x,World.story.raupe.position.z))<7.0) or World.ter.normal(c.x,c.y).y<0.94 or World.orte.pos.values().any(func(o:Vector3)->bool: return Vector2(o.x,o.z).distance_to(c)<(16.0 if not near else 13.0)): continue
		if World.structs.values().any(func(s:Structure)->bool: return Vector2(s.position.x,s.position.z).distance_to(c)<far): continue
		if near: return c
		var ok:=true
		for i in World.forest.trees.size():
			var p:Vector3=World.forest.trees[i][0]; if not World.forest.gone.has(i) and Vector2(p.x,p.z).distance_to(c)<3.2: ok=false; break
		if ok: return c
	return Vector2.INF
func tick(d:float)->void:
	var s:=S.state
	if s.drop.is_empty():
		if Game.args.has("nospawn") and not Game.args.has("story"): return
		if s.heard>0 and World.day>=FIRST and World.day-s.dday>=EVERY and World.wx.hour>hour and World.wx.hour<16.0 and World.storm_left<=0 and World.storm_in>60.0:
			var c:=find(); hour=randf_range(9.5,14.0); if c!=Vector2.INF: start(c)
		return
	if World.day>s.dday and World.wx.hour>6.0: s.drop={}; S.push("droplost",null); return
	if multiplayer.is_server(): s.drop.t+=d
	if not landed and s.drop.t>=fall_time():
		landed=true
		if s.drop.has("old"): return	# nach dem Laden kommen sie nicht noch einmal
		s.drop.old=true; S.push("dropland",null); var k:=[]; var mix:Array=World._mix(); for i in 2+World.players.size()+mini(World.day/3,3): k.append(mix[i%mix.size()])
		if not (Game.args.has("nospawn") and not Game.args.has("story")): World.spawn_near(ground(),Trip.sized(k).size(),true,34.0,52.0,Trip.sized(k))
func ask(w:String,_v:Variant,by:int)->bool:
	if w!="dropopen": return false
	if not down() or not World.players.has(by): return true
	var a:=Bag.empty(Bag.BOX); var l:=loot(World.players.size(),World.day); for k in l: Bag.add(a,k,l[k])
	World._sack(a,ground()+Vector3(0.95,0.05,0.2)); S.state.drop={}; S.push("dropopen",null); return true
static func loot(n:int,dy:int)->Dictionary:
	var f:=1.0+0.4*(n-1); var o:={"ammo":roundi(randi_range(16,26)*f),"food":roundi(randi_range(3,4)*f),"bandage":roundi(randi_range(2,3)*f),"steel":roundi((2+mini(dy/3,4))*f)}
	var x:Array=[["molotov",3],["flare",4],["cloth",14],["scrap",18],["meal",3]][randi()%5]; o[x[0]]=o.get(x[0],0)+roundi(x[1]*f)
	if World.story.tapes.all(): o["lure"]=1
	return o
## Lauerer: ein paar warten vergraben im Wald, immer ausser Sicht gesetzt
func lurk(d:float)->void:
	lurk_t-=d; if lurk_t>0: return
	lurk_t=25.0; if World.day<3: return
	var n:=0; for e in World.enemies.values(): if e.kind=="lurk" and not e.dead: n+=1
	if n>=mini(2+World.day/2,7): return
	for tr in 10:
		var a:=randf()*TAU; var c:=Vector2(cos(a),sin(a))*randf_range(38,140); var p:=S.ter.at(c.x,c.y)
		if not World.forest.free_spot(c,-2.0) or S.ter.normal(c.x,c.y).y<0.9 or World.players.values().any(func(q:Player)->bool: return q.position.distance_to(p)<45.0) or World.structs.values().any(func(s:Structure)->bool: return s.position.distance_to(p)<20.0): continue
		var e:=World.spawn_enemy(p,Vector3.ZERO,"lurk"); World.e_sleep.rpc(e.id); return

# ---------- Alle ----------
func marks()->Array: return [[pos()+Vector3(0,1.6,0),Color(1.0,0.35,0.28),"Abwurf"]] if on() and S.state.drop.t>OUT_T else []
func goals()->Array: return [["Abwurf holen, bevor es Nacht wird",false]] if on() else []
func pos()->Vector3:
	var g:=ground(); var t:float=S.state.drop.t-OUT_T; var h:=maxf(0.0,HIGH-FALL*t); return g+Vector3(sin(t*0.9)*minf(1.0,h*0.05)*1.2,h,cos(t*0.7)*minf(1.0,h*0.05)*0.8)
func event(ev:String,_v:Variant)->void:
	match ev:
		"drop": S.journal.say(CALL)
		"dropland": Sfx.at("treefall",ground(),-4,70,0.8); World._puff(ground()+Vector3(0,0.3,0),Vector3.UP); World.hud.msg("Die Kiste ist unten. Folgt dem roten Rauch.",5)
		"dropopen": Sfx.at("chop1",global_position if crate==null else crate.position,-4,30,0.8); World.hud.toast("Abwurf gesichert")
		"droplost": World.hud.msg("Der rote Rauch ist weg. Jemand anderes war schneller.",5)
	refresh()
func refresh()->void:
	if not on():
		for n in [plane,crate]: if n: n.queue_free()
		plane=null; crate=null; chute=null; smoke=null; act=null; hum=null; return
	if crate==null: _build()
func _build()->void:
	var g:=Geo.new(5); g.box("planks_in",Vector3(0,0.45,0),Vector3(1.25,0.85,0.9)); for x in [-0.45,0.45]: g.box("darksteel",Vector3(x,0.45,0),Vector3(0.08,0.89,0.94),Vector3.ZERO,false)
	g.box("redpaint",Vector3(0,0.55,0.455),Vector3(0.34,0.10,0.01),Vector3.ZERO,false); g.box("redpaint",Vector3(0,0.55,0.456),Vector3(0.10,0.34,0.01),Vector3.ZERO,false); g.cyl("redpaint",Vector3(0.45,0.95,0.2),0.05,0.05,0.2)
	crate=Node3D.new(); add_child(crate); crate.add_child(g.body())
	chute=Node3D.new(); crate.add_child(chute); chute.add_child(_dome()); var c:=Geo.new(6)
	for i in 14:
		var a:=TAU*i/14; var f:=Vector3(cos(a)*2.9,5.0,sin(a)*2.9); var to:=Vector3(cos(a)*0.4,0.95,sin(a)*0.3); c.box("cloth",(f+to)/2,Vector3(0.018,0.018,f.distance_to(to)),Basis.looking_at((to-f).normalized(),Vector3.UP).get_euler(),false)
	var cm:=MeshInstance3D.new(); cm.mesh=c.mesh(); chute.add_child(cm)
	smoke=GPUParticles3D.new(); var pm:=ParticleProcessMaterial.new(); var q:=QuadMesh.new(); q.size=Vector2(1.9,1.9); var m:=StandardMaterial3D.new(); m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture=load("res://assets/tex/puff.png"); m.vertex_color_use_as_albedo=true; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; q.material=m
	pm.direction=Vector3.UP; pm.spread=7; pm.angle_min=-180; pm.angle_max=180; pm.initial_velocity_min=2.0; pm.initial_velocity_max=2.9; pm.gravity=Vector3(0.22,0.03,0.08); var gr:=Gradient.new(); gr.set_color(0,Color(0.75,0.10,0.07,0.0)); gr.set_color(1,Color(0.60,0.28,0.26,0.0)); gr.add_point(0.06,Color(0.78,0.10,0.07,0.75)); gr.add_point(0.5,Color(0.66,0.20,0.17,0.40)); var gt:=GradientTexture1D.new(); gt.gradient=gr; pm.color_ramp=gt
	var cv:=Curve.new(); cv.max_value=5.0; cv.add_point(Vector2(0,0.4)); cv.add_point(Vector2(1,4.6)); var ct:=CurveTexture.new(); ct.curve=cv; pm.scale_curve=ct; smoke.process_material=pm; smoke.draw_pass_1=q; smoke.amount=170; smoke.lifetime=15.0; smoke.position=Vector3(0.45,1.05,0.2); smoke.visibility_aabb=AABB(Vector3(-10,-2,-10),Vector3(50,60,40)); smoke.emitting=false; crate.add_child(smoke); if S.state.drop.t>OUT_T+12.0: smoke.preprocess=12.0
	act=Act.make(Vector3(1.5,1.2,1.2),Vector3(0,0.5,0),func()->String: return "Kiste aufbrechen" if down() else "",func()->void: if down(): World.c_story.rpc_id(1,"dropopen",null),2.5); crate.add_child(act)
	if S.state.drop.t>=fall_time(): return
	var p:=Geo.new(7); p.cyl("green",Vector3(0,0,0.4),0.75,0.75,6.0,Vector3(PI/2,0,0),false,14); p.cyl("green",Vector3(0,0.05,4.9),0.75,0.22,3.4,Vector3(-PI/2,0,0),false,14); p.cyl("darksteel",Vector3(0,0,-2.9),0.45,0.75,0.8,Vector3(PI/2,0,0),false,14); p.box("glass",Vector3(0,0.72,-1.4),Vector3(1.0,0.5,1.3),Vector3.ZERO,false)
	p.box("green",Vector3(0,0.75,-0.4),Vector3(13.0,0.16,1.9),Vector3.ZERO,false); p.box("redpaint",Vector3(-5.6,0.76,-0.4),Vector3(1.1,0.17,1.92),Vector3.ZERO,false); p.box("redpaint",Vector3(5.6,0.76,-0.4),Vector3(1.1,0.17,1.92),Vector3.ZERO,false); p.box("green",Vector3(0,0.35,6.0),Vector3(4.2,0.1,1.1),Vector3.ZERO,false); p.box("redpaint",Vector3(0,1.2,6.1),Vector3(0.1,1.8,1.1),Vector3.ZERO,false)
	for x in [-1.1,1.1]: p.box("darksteel",Vector3(x,-1.25,-0.6),Vector3(0.22,0.12,4.2),Vector3.ZERO,false); p.box("darksteel",Vector3(x*0.75,-0.8,-0.8),Vector3(0.06,0.9,0.06),Vector3(0,0,x*0.3),false)
	var pmi:=MeshInstance3D.new(); pmi.mesh=p.mesh(); plane=Node3D.new(); plane.add_child(pmi); var pr:=Geo.new(); pr.box("black",Vector3.ZERO,Vector3(2.6,0.14,0.05),Vector3.ZERO,false); var pi:=MeshInstance3D.new(); pi.name="P"; pi.mesh=pr.mesh(); pi.position=Vector3(0,0,-3.4); plane.add_child(pi); add_child(plane)
	hum=AudioStreamPlayer3D.new(); hum.stream=Sfx.loop("engine"); hum.unit_size=26; hum.max_db=-7; hum.volume_db=-6; hum.max_distance=420; hum.pitch_scale=0.85; hum.bus="Effekte"; plane.add_child(hum); hum.play()
## Schirm aus 14 Bahnen, abwechselnd rot und hell, mit Loch in der Mitte
static func _dome()->MeshInstance3D:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		st.set_color(Color(0.62,0.10,0.07) if i%2 else Color(0.80,0.78,0.72))
		for k in 7:
			var q:=[]
			for e in [[i,k],[i+1,k],[i+1,k+1],[i,k+1]]:
				var a:float=TAU*e[0]/14.0; var b:float=0.10+1.36*e[1]/7.0; var r:float=2.92*sin(b)*(1.0 if e[1]<7 else 0.98); q.append(Vector3(cos(a)*r,5.0+2.1*cos(b)-0.22,sin(a)*r))
			var m:Vector3=(q[0]+q[1]+q[2]+q[3])/4.0; var h:Vector3=m+Vector3(m.x,m.y-5.0,m.z).normalized()*0.13; if k>1: q.append(h)
			for x in ([[0,1,2],[0,2,3]] if q.size()==4 else [[0,1,4],[1,2,4],[2,3,4],[3,0,4]]): for y in x: st.add_vertex(q[y])
	st.generate_normals(); var ma:=StandardMaterial3D.new(); ma.vertex_color_use_as_albedo=true; ma.cull_mode=BaseMaterial3D.CULL_DISABLED; ma.roughness=0.9; ma.backlight_enabled=true; ma.backlight=Color(0.45,0.40,0.36); st.set_material(ma)
	var o:=MeshInstance3D.new(); o.mesh=st.commit(); return o
func _process(d:float)->void:
	if S.state.is_empty() or crate==null or not on(): return
	var s:Dictionary=S.state.drop; if not multiplayer.is_server(): s.t+=d
	crate.visible=s.t>OUT_T; crate.position=pos(); var dn:bool=s.t>=fall_time(); chute.visible=not dn; smoke.emitting=s.t>OUT_T+3.0
	if not dn: crate.rotation=Vector3(sin(s.t*0.9)*0.08,s.t*0.12,cos(s.t*0.7)*0.08)
	else: crate.rotation=Vector3(0.05,s.a,0.04)
	if plane:
		var v:=Vector3(-sin(s.a),0,-cos(s.a)); plane.position=ground()+Vector3(0,HIGH+6.0,0)+v*PLANE_V*(s.t-OUT_T); plane.rotation=Vector3(0,s.a,sin(s.t*0.6)*0.05); plane.get_node("P").rotation.z+=d*47.0
		if s.t>OUT_T+9.0: plane.queue_free(); plane=null; hum=null
