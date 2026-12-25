class_name Finds
extends Node3D
## Fundstellen: Jeden Morgen tauchen im Tal kleine Szenen auf, am naechsten Morgen sind sie zugeschneit.
## Kraehen kreisen darueber, Rauch oder ein blinkendes Licht verraten manche von weitem.
## Stand (state.finds bei den Orten) gehoert dem Host: {"day":Tag,"n":gefunden,"list":[{k,x,z,a,s,done}]}
const FRESH:={"day":0,"n":0,"list":[]}
const KINDS:=["camp","sled","frozen","kill","balloon","cache","fire","skidoo"]
const NAMES:={"camp":"Verlassenes Nachtlager","sled":"Umgekippter Schlitten","frozen":"Erfrorener Wanderer","kill":"Gerissenes Rentier","balloon":"Abgestürzter Wetterballon","cache":"Rote Fahne im Schnee","fire":"Brennendes Feuer","skidoo":"Liegengebliebener Motorschlitten"}
const VERB:={"camp":"Lager durchsuchen","sled":"Schlitten durchsuchen","frozen":"Taschen durchsuchen","kill":"Fleisch herausschneiden","balloon":"Messkasten öffnen","cache":"Vorrat ausgraben","fire":"Feuerstelle durchsuchen","skidoo":"Motorschlitten ausschlachten"}
const HOLD:={"cache":4.0,"kill":2.5,"skidoo":3.0}
const NOTES:=[
	["Zettel aus einem Zelt","Tag 6. Peter sagt, wir laufen nur nachts, dann friert man nicht im Schlaf fest.\n\nTag 7. Peter hat recht gehabt. Wir hätten nicht anhalten sollen."],
	["Einkaufsliste","Mehl\nKerzen\nBatterien (viele!)\nSchokolade für Nele\n\nAuf der Rückseite, andere Schrift: Laden war offen. Niemand da. Kasse voll. Haben Geld hingelegt."],
	["Brief ohne Umschlag","Liebe Oma, wir sind jetzt bei den Leuten am Sägewerk. Es gibt jeden Tag Fisch. Papa sagt, wenn das Eis singt, sollen wir uns die Ohren zuhalten und laut zählen. Ich kann schon bis 400."],
	["Notizbuch, durchnässt","Spuren gezählt: 14 rein ins Tal, 3 wieder raus.\nDie drei laufen barfuß."],
	["Fahrbefehl","Kolonne B nimmt die Passstraße. Bei Ausfall Fahrzeug zurücklassen, Motor laufen lassen. Nicht aussteigen, wenn jemand am Straßenrand winkt."],
	["Seite aus einem Tagebuch","Heute Rentiere gesehen. Sie sind einfach zwischen den Erfrorenen hindurchgelaufen. Keiner hat sich gerührt. Wir sind für sie wohl lauter, als wir denken."],
	["Zettel an einer Thermoskanne","Falls du das findest: Der Tee ist noch vom Dienstag, aber er ist heiß gewesen, als ich ihn hingestellt habe. Nimm ihn. Ich gehe jetzt zum Licht."],
	["Messprotokoll Wetterballon","Höhe 11 400 m, minus 61 Grad.\nHöhe 200 m, minus 74 Grad.\n\nHandschriftlich: Es ist unten kälter als oben. Gerät dreimal geprüft."],
	["Kinderzeichnung","Ein Haus, eine Sonne, vier Menschen. Einer davon ist ganz blau gemalt und steht vor dem Fenster."],
	["Jagdkarte","Rote Fahnen: unsere Vorräte. Nehmt, was ihr braucht, und lasst etwas da.\n\nDarunter gekritzelt: Etwas gräbt sie aus. Kein Bär."]]
var O:Orte
var nodes:=[]			## Gebaute Szenen, gleiche Reihenfolge wie die Liste
var birds:=[]			## [Knoten, Mitte, Radius, Hoehe, Versatz]
var lamp:OmniLight3D
var t:=0.0
static var bird_m:ArrayMesh

func st()->Dictionary: return O.state.finds
# ---------- Host ----------
func daily()->void:
	if Game.args.has("nospawn") and not Game.args.has("finds") or World.story.trip.away(): return
	var l:=[]; var ks:=KINDS.duplicate(); ks.shuffle(); var at:=[]
	for i in 3+(1 if World.players.size()>2 else 0):
		var c:=_free(at); if c==Vector2.INF: continue
		at.append(c); l.append({"k":ks[i],"x":c.x,"z":c.y,"a":randf()*TAU,"s":randi()%1000,"done":false})
	O.state.finds={"day":World.day,"n":st().n,"list":l}; O.push("finds",null)
func _free(at:Array)->Vector2:
	for tr in 12:
		var c:=Drop.place(Vector2.ZERO,42,140,24.0)
		if c!=Vector2.INF and not World.ter.is_ice(c.x,c.y) and at.all(func(q:Vector2)->bool: return q.distance_to(c)>45.0) and not World.players.values().any(func(p:Player)->bool: return Vector2(p.position.x,p.position.z).distance_to(c)<35.0): return c
	return Vector2.INF
func ask(v:Variant,by:int)->void:
	var l:Array=st().list; if not v is int or v<0 or v>=l.size() or l[v].done or not World.players.has(by): return
	var e:Dictionary=l[v]; var p:=ground(e); if World.players[by].position.distance_to(p)>6.0: return
	e.done=true; st().n+=1; World.story.chron.hit("fund"); var a:=Bag.empty(Bag.BOX); var g:Dictionary=World.rich(loot(e.k)); for k in g: Bag.add(a,k,g[k])
	World._sack(a,p+Basis(Vector3.UP,e.a)*Vector3(0,0.05,1.7)); O.push("found",[v,by])
	if Game.args.has("nospawn"): return
	# Nicht jede Fundstelle ist verlassen
	if e.k=="kill": World.spawn_near(p,2+World.players.size()/2,true,26.0,38.0,["wolf"])
	elif e.k in ["cache","fire"] and randf()<0.6 or World.day>3 and randf()<0.25: World.spawn_near(p,1+World.players.size(),true,26.0,40.0,World._mix())
static func loot(k:String)->Dictionary:
	match k:
		"camp": return {"cloth":randi_range(3,6),"food":randi_range(1,2),"bandage":randi_range(1,2)}
		"sled": return {"wood":randi_range(10,18),"scrap":randi_range(4,8),"food":randi_range(1,3)}
		"frozen": return {"ammo":randi_range(4,9),"cloth":randi_range(2,4),["flare","molotov","bandage"][randi()%3]:randi_range(1,2)}
		"kill": return {"meat":randi_range(3,5),"cloth":randi_range(1,3)}
		"balloon": return {"steel":randi_range(1,2),"scrap":randi_range(5,9),"cloth":randi_range(4,7)}
		"cache": return {"ammo":randi_range(8,14),"food":randi_range(2,3),"steel":1,"bandage":1}
		"fire": return {"meal":randi_range(1,2),"wood":randi_range(5,9)}
	return {"scrap":randi_range(8,14),"steel":randi_range(1,3),"cloth":randi_range(0,2)}
# ---------- Alle ----------
func ground(e:Dictionary)->Vector3: return O.ter.at(e.x,e.z)
func event(ev:String,v:Variant)->void:
	if ev=="finds": World.hud.msg("Krähen kreisen über dem Tal. Dort liegt etwas.",5)
	elif ev=="found":
		var e:Dictionary=st().list[v[0]]; Sfx.at("chop1",ground(e),-8,25,0.8); World.hud.toast("%s (%d gefunden)"%[NAMES[e.k],st().n])
		if v[1]==World.local.pid and e.k!="kill": var n:Array=NOTES[7] if e.k=="balloon" else (NOTES[9] if e.k=="cache" else NOTES[[0,1,2,3,4,5,6,8][int(e.s)%8]]); World.story.journal.note(n[0],n[1])
func heat(p:Vector3)->float:
	for e in st().list: if e.k=="fire": return 40.0*clampf(1.2-ground(e).distance_to(p)/5.0,0.0,1.0)
	return 0.0
func refresh()->void:
	var l:Array=st().list; var key:=str(l.map(func(e:Dictionary)->String: return "%s%.1f"%[e.k,e.x]))
	if get_meta("key","")!=key:
		set_meta("key",key); for c in get_children(): c.queue_free()
		nodes.clear(); birds.clear(); lamp=null; for i in l.size(): _build(i,l[i])
	for i in nodes.size(): for b in birds: if b[5]==i: b[0].visible=not l[i].done
func _process(d:float)->void:
	t+=d; var night:=World.wx.dayl<0.12 or World.wx.storm>0.6 if World.wx else false
	for b in birds:
		if not b[0].visible: continue
		var a:float=t*b[4]+b[6]; b[0].position=b[1]+Vector3(cos(a)*b[2],b[3]+sin(t*0.7+b[6])*1.2,sin(a)*b[2]); b[0].rotation=Vector3(0,-a,0.35)
		b[0].scale=Vector3.ONE*(0.001 if night else 1.0); var f:=sin(t*9.0+b[6]*3.0)*0.55*clampf(sin(t*0.6+b[6])*2.0+0.6,0.1,1.0); b[0].get_child(0).rotation.z=f; b[0].get_child(1).rotation.z=-f
	if lamp: lamp.visible=fmod(t,1.6)<0.18; (lamp.get_child(0) as Node3D).visible=lamp.visible
func _wing(s:float)->MeshInstance3D:
	var st_:=SurfaceTool.new(); st_.begin(Mesh.PRIMITIVE_TRIANGLES); for v in [Vector3(0,0,-0.10),Vector3(s*0.42,0.02,-0.16),Vector3(s*0.30,0,0.10),Vector3(0,0,-0.10),Vector3(s*0.30,0,0.10),Vector3(0,0,0.12)]: st_.set_normal(Vector3.UP); st_.add_vertex(v)
	var m:=StandardMaterial3D.new(); m.albedo_color=Color(0.02,0.02,0.025); m.cull_mode=BaseMaterial3D.CULL_DISABLED; st_.set_material(m); var o:=MeshInstance3D.new(); o.mesh=st_.commit(); o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return o
func _crows(i:int,p:Vector3,n:int)->void:
	for k in n:
		var b:=Node3D.new(); b.add_child(_wing(1.0)); b.add_child(_wing(-1.0)); var g:=Geo.new(); g.blob("black",Vector3(0,0,0.02),Vector3(0.11,0.10,0.42)); var m:=MeshInstance3D.new(); m.mesh=g.mesh(); m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(m)
		add_child(b); birds.append([b,p,5.0+k*1.1,15.0+k*1.7,(0.55-0.04*k)*(1 if k%2 else -1)*-1.0,i,k*1.9])
		if k%2==0: b.get_child(2).rotation.y=PI
func _build(i:int,e:Dictionary)->void:
	var n:=Node3D.new(); n.position=ground(e); n.rotation.y=e.a; add_child(n); nodes.append(n); var g:=Geo.new(int(e.s)); var ter:=O.ter; var b:=Basis(Vector3.UP,e.a)
	# Hoehe des Bodens an einer Stelle der Szene
	var y:=func(x:float,z:float)->float: var q:Vector3=n.position+b*Vector3(x,0,z); return ter.height(q.x,q.z)-n.position.y
	var at:=func(x:float,z:float,up:=0.0)->Vector3: return Vector3(x,y.call(x,z)+up,z)
	match e.k:
		"camp":
			Places.tent(g,at.call(-1.6,-0.8),0.3); g.prop("suitcase",at.call(0.6,-1.4),0.4,true); g.prop("stool",at.call(1.2,0.9),0.0,true); g.prop("pot",at.call(0.35,0.75,0.05),0.6,true,false,1.0,Vector3(1.2,0,0)); g.prop("lantern",at.call(-0.1,-0.6),1.0,true,false)
			for k in 9: var a:=TAU*k/9; g.blob("rock",at.call(0.2+cos(a)*0.4,1.1+sin(a)*0.4,0.04),Vector3(0.18,0.16,0.18),a)
			g.cyl("black",at.call(0.2,1.1,0.02),0.33,0.36,0.03)
		"sled":
			for s in [-0.35,0.35]: g.box("planks",at.call(0,0,0.36+s)+Vector3(0,0,0.18),Vector3(2.5,0.06,0.05),Vector3.ZERO,false); g.cyl("darksteel",at.call(-0.9,0.25,0.35+s*0.9),0.015,0.015,0.6,Vector3(PI/2,0,0)); g.cyl("darksteel",at.call(0.9,0.25,0.35+s*0.9),0.015,0.015,0.6,Vector3(PI/2,0,0))
			g.planks("planks",Transform3D(Basis(),at.call(0,-0.05,0.0)),2.2,0.75,false,0.15,0.04); g.prop("crate_a",at.call(0.5,0.95),0.5,true); g.prop("crate_old",at.call(-0.8,1.1,-0.03),1.9,true,true,1.0,Vector3(0.12,0,0)); g.prop("jerrycan",at.call(1.5,0.5,0.08),0.3,true,false,1.0,Vector3(1.45,0,0)); g.prop("carton",at.call(-1.7,0.4,-0.05),0.8,true,false,1.0,Vector3(0.3,0,0))
			for k in 3: g.cyl("bark",at.call(0.2+k*0.3,1.7+k*0.12,0.08),0.08,0.09,0.9,Vector3(PI/2,k*0.7,0))
		"frozen":
			var h:=Human.new(); n.add_child(h); h.position=at.call(0,0,-0.12); h.player_look({"head":int(e.s)%3,"body":1+int(e.s)%2,"hands":1,"feet":1},[Color(0.09,0.12,0.17),Color(0.17,0.10,0.07),Color(0.14,0.13,0.09)][int(e.s)%3]); h.ap.play("kneel" if int(e.s)%2 else "death",0.0); h.ap.advance(0.0); h.ap.seek(h.ap.current_animation_length*(0.5 if int(e.s)%2 else 0.98),true); h.ap.pause()
			for m in Human.OUTFIT+["BodyP","Mask"]: var ma=h.part(m).material_override; if ma is ShaderMaterial: ma=ma.duplicate(); ma.set_shader_parameter("frost",0.75); h.part(m).material_override=ma
			g.prop("torch6v",at.call(0.7,0.5,0.0),0.5,true,false,1.2); g.prop("spade",at.call(-0.8,0.3,0.0),0.4,true,false,1.0,Vector3(0,0,0.12)); g.blob("snowroof",at.call(0,-0.5,-0.05),Vector3(1.5,0.45,0.9)); g.blob("snowroof",at.call(0.3,0.35,-0.10),Vector3(1.2,0.30,0.8))
		"kill":
			var w:=Wolf.new(true); n.add_child(w); w.scale=Vector3.ONE*1.3; w.position=at.call(0,0,0.02); w.play("death"); for k in 60: w._process(0.05)
			w.set_process(false); for k in 7: var a:=k*2.4; g.blob("gore",at.call(cos(a)*(0.4+k*0.16),sin(a)*(0.4+k*0.14),0.0),Vector3(0.95-0.07*k,0.035,0.75-0.06*k),a)
		"balloon":
			var m:=MeshInstance3D.new(); var sp:=SphereMesh.new(); sp.radius=1.5; sp.height=1.5; sp.radial_segments=18; sp.rings=8; m.mesh=sp; var ma:=StandardMaterial3D.new(); ma.albedo_color=Color(0.72,0.25,0.06); ma.roughness=0.55; ma.normal_enabled=true; ma.normal_texture=load("res://assets/tex/Snow006_n.jpg"); ma.normal_scale=1.6; m.material_override=ma; m.scale=Vector3(1.2,0.55,0.9); m.position=at.call(-1.7,-1.2,0.12); m.rotation=Vector3(0.1,0.4,0.12); n.add_child(m)
			for k in 5: var q0:Vector3=at.call(-1.4+k*0.35,-0.9+k*0.25,0.1); var q1:Vector3=at.call(-1.05+k*0.35,-0.65+k*0.25,0.1); g.box("darksteel",(q0+q1)/2,Vector3(0.015,0.015,0.45),Basis.looking_at((q1-q0).normalized()).get_euler(),false)
			g.prop("powerbox",at.call(0.4,0.5,-0.03),0.4,true); g.cyl("darksteel",at.call(0.55,0.35,0.7),0.008,0.012,0.7); lamp=OmniLight3D.new(); lamp.light_color=Color(1,0.12,0.06); lamp.omni_range=9; lamp.light_energy=2.2; lamp.position=at.call(0.55,0.35,1.1); var lg:=Geo.new(); lg.blob("lamp_red",Vector3.ZERO,Vector3(0.10,0.10,0.10)); var lm:=MeshInstance3D.new(); lm.mesh=lg.mesh(); lamp.add_child(lm); n.add_child(lamp)
		"cache":
			g.cyl("bark",at.call(0,-0.3,1.2),0.02,0.03,2.6); g.box("redpaint",at.call(0.32,-0.3,2.2),Vector3(0.6,0.38,0.02),Vector3(0,0.12,0.05),false); g.blob("snowroof",at.call(0,0.35,-0.05),Vector3(1.7,0.75,1.4)); g.solid(at.call(0,0.35,0.05),Vector3(1.0,0.4,0.8)); g.prop("spade",at.call(0.95,0.3,0.0),0.6,true,false,1.05)
			for k in 5: var a:=k*1.3; g.blob("rock",at.call(cos(a)*0.95,0.35+sin(a)*0.8,0.02),Vector3(0.3,0.24,0.28),a)
		"fire":
			for k in 10: var a:=TAU*k/10; g.blob("rock",at.call(cos(a)*0.45,sin(a)*0.45,0.04),Vector3(0.21,0.18,0.2),a)
			for k in 5: g.cyl("bark",at.call(cos(k*1.26)*0.12,sin(k*1.26)*0.12,0.16),0.035,0.045,0.5,Vector3(sin(k*1.26)*-0.75,0,cos(k*1.26)*0.75))
			var fx:=Build.fire_fx(1.0); fx.position=at.call(0,0,0.05); n.add_child(fx); g.prop("stool",at.call(1.1,0.4),0.3,true); g.prop("stool",at.call(-0.9,0.9),1.3,true); g.prop("pot",at.call(0.65,-0.35),0.3,false,false); g.prop("crate_a",at.call(-1.2,-0.6),0.4,true); _smoke(n)
		"skidoo": _skidoo(g,Transform3D(Basis(Vector3.BACK,0.32),at.call(0,0,0.12))); g.prop("jerrycan",at.call(1.3,0.6),0.7,true); g.prop("toolbox",at.call(1.1,-0.3),2.1,true,false)
	n.add_child(g.body()); var hold:float=HOLD.get(e.k,1.4)
	n.add_child(Act.make(Vector3(1.8,1.3,1.8),at.call(0,0.2,0.55),func()->String: return "" if st().list.size()<=i or st().list[i].done else VERB[e.k],func()->void: World.c_orte.rpc_id(1,"find",i),hold)); _crows(i,n.position,0 if e.k=="fire" else (5 if e.k in ["kill","frozen"] else 3))
## Motorschlitten, liegt etwas schief im Schnee
func _skidoo(g:Geo,x:Transform3D)->void:
	var h:=Geo.new(3); h.box("black",Vector3(0,0.18,0.45),Vector3(0.42,0.30,1.5)); h.box("redpaint",Vector3(0,0.50,-0.45),Vector3(0.62,0.36,0.95)); h.box("redpaint",Vector3(0,0.42,-1.02),Vector3(0.50,0.22,0.35),Vector3(0.35,0,0),false); h.box("darksteel",Vector3(0,0.42,0.5),Vector3(0.34,0.2,1.2),Vector3.ZERO,false)
	h.box("cloth",Vector3(0,0.60,0.55),Vector3(0.36,0.14,1.05),Vector3(-0.04,0,0),false); h.box("glass",Vector3(0,0.82,-0.62),Vector3(0.48,0.34,0.02),Vector3(0.6,0,0),false); h.cyl("darksteel",Vector3(0,0.86,-0.22),0.014,0.014,0.70,Vector3(0,0,PI/2)); for s in [-1.0,1.0]:
		h.cyl("black",Vector3(s*0.33,0.86,-0.22),0.022,0.022,0.13,Vector3(0,0,PI/2)); h.box("darksteel",Vector3(s*0.42,0.03,-0.95),Vector3(0.13,0.03,1.05),Vector3.ZERO,false); h.box("darksteel",Vector3(s*0.42,0.10,-1.50),Vector3(0.13,0.03,0.22),Vector3(0.8,0,0),false); h.cyl("darksteel",Vector3(s*0.34,0.22,-0.90),0.02,0.02,0.45,Vector3(0,0,s*0.5)); h.box("black",Vector3(s*0.34,0.24,0.2),Vector3(0.18,0.03,1.0),Vector3.ZERO,false)
		h.cyl("lamp_off",Vector3(s*0.14,0.52,-0.935),0.07,0.07,0.03,Vector3(PI/2,0,0))
	h.cyl("darksteel",Vector3(0.12,0.62,1.15),0.012,0.012,0.4,Vector3(0,0,PI/2)); Places.merge(g,h,x)
func _smoke(n:Node3D)->void:
	var s:=GPUParticles3D.new(); var pm:=ParticleProcessMaterial.new(); var q:=QuadMesh.new(); q.size=Vector2(2.2,2.2); var m:=StandardMaterial3D.new(); m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture=load("res://assets/tex/puff.png"); m.vertex_color_use_as_albedo=true; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; q.material=m
	pm.direction=Vector3.UP; pm.spread=5; pm.initial_velocity_min=1.8; pm.initial_velocity_max=2.4; pm.gravity=Vector3(0.16,0.02,0.07); pm.angle_min=-180; pm.angle_max=180; var gr:=Gradient.new(); gr.set_color(0,Color(0.30,0.31,0.33,0.0)); gr.set_color(1,Color(0.5,0.52,0.55,0.0)); gr.add_point(0.1,Color(0.32,0.33,0.35,0.42)); gr.add_point(0.55,Color(0.45,0.47,0.5,0.22)); var gt:=GradientTexture1D.new(); gt.gradient=gr; pm.color_ramp=gt
	var cv:=Curve.new(); cv.max_value=4.0; cv.add_point(Vector2(0,0.35)); cv.add_point(Vector2(1,3.6)); var ct:=CurveTexture.new(); ct.curve=cv; pm.scale_curve=ct; s.process_material=pm; s.draw_pass_1=q; s.amount=90; s.lifetime=16.0; s.preprocess=14.0; s.position=Vector3(0,0.7,0); s.visibility_aabb=AABB(Vector3(-12,-2,-12),Vector3(50,60,40)); n.add_child(s)
