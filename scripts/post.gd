class_name Post
extends Node3D
## Horchposten: Bunker unter der Erde, liegt wie das Bergwerk weit unter der Karte. Zustand haengt an Orte.state.post, gehoert dem Host.
## Zwei Raeume, zwei Leute: Im Horchraum haengt der Plan und steht der Schirm, geschaltet und gedreht wird im Maschinenraum.
## 1. Sicherungen so waehlen, dass die Summe genau passt. 2. Dreimal die gruene Kurve treffen, sie wandert weiter.
## Danach sagt der Horchposten jeden Nachmittag, aus welcher Richtung die Nacht kommt.
const FRESH:={"step":0,"sd":0,"br":0,"k":[1,1,0],"goal":[3,3,0],"round":0,"day":0}	## step: 0 ohne Strom, 1 Strom an, 2 Archiv offen
const DEPTH:=-70.0
const USE:=["Pumpe","Licht","Heizung","Tür","Funk","Lüfter"]
const KNOB:=["Wellen","Höhe","Form"]
const FORM:=["rund","eckig","spitz"]
const ROUNDS:=3
const HOLD:=2.5
const LOG:=["Abhörprotokoll 117","Der Ton kommt nicht aus dem See. Er kommt aus jedem See, zur selben Sekunde.\n\nLind sagt, es ist kein Signal. Es ist eine Antwort. Wir haben 1961 zum ersten Mal in das Eis hineingesendet, und seitdem hört es zu.\n\nEines ist nützlich: Bevor sie losgehen, wird es in ihrer Richtung still. Wer am Nachmittag horcht, weiß, woher die Nacht kommt."]
var o:Orte
var top:Vector3
var base:Vector3
var g:=Geo.new(171)
var levers:=[]
var knobs:=[]
var dots:=[]		## Lampen fuer die Runden, zweimal drei
var lamps:=[]
var door:Node3D
var scope:ShaderMaterial
var plan:Label3D
var hit_l:MeshInstance3D
var held:=0.0
var drift:=60.0
var ang:=-1.0		## Richtung der naechsten Nacht, beim Host
static func spot(p:Vector3)->bool: return Orte.deep(p) and World.orte.post!=null and Vector2(p.x-World.orte.post.base.x,p.z-World.orte.post.base.z).length()<34.0
func at(v:Vector3)->Vector3: return base+v
func st()->Dictionary: return o.state.post
func setup(ow:Orte,t:Vector3)->void: o=ow; top=t; base=Vector3(t.x,DEPTH,t.z); _build()
func enter(down:bool)->void:
	var p:=World.local; World.hud.fade(1.1); p.set_build(-1); p.velocity=Vector3.ZERO; p.position=at(Vector3(0,0.15,0.3)) if down else top; p.spawn_grace=maxf(p.spawn_grace,1.5); p.show_weapon(); Sfx.ui("wood1",-10)
	if down: World.c_orte.rpc_id(1,"post","down")
## Lasten der sechs Verbraucher und die Summe. Tuer und Funk gehoeren immer dazu, die Loesung ist eindeutig
static func loads(sd:int)->Array:
	var r:=RandomNumberGenerator.new(); r.seed=sd*7919+13
	for tr in 200:
		var a:=[]; for i in 6: a.append(r.randi_range(2,13)*5)
		var sol:=0b011000|(1<<r.randi_range(0,2)); if r.randf()<0.5: sol|=1<<5
		var sum:=total(a,sol); var n:=0
		for m in 64: if m&0b011000==0b011000 and total(a,m)==sum: n+=1
		if n==1: return [a,sum,sol]
	return [[10,20,40,15,25,60],60,0b011010]
static func total(a:Array,m:int)->int:
	var s:=0; for i in 6: s+=a[i] if (m>>i)&1 else 0
	return s
func match_()->bool: return st().k==st().goal

# ---------- Host ----------
func ask(w:Variant,by:int)->void:
	var s:=st(); var P:Player=World.players.get(by)
	if w is Array and w.size()==2 and w[1] is int:
		var i:int=w[1]
		if w[0]=="br" and s.step==0 and i>=0 and i<6: s.br=s.br^(1<<i); o.push("post","br")
		elif w[0]=="knob" and s.step==1 and i>=0 and i<3: s.k[i]=[s.k[0]%8+1,s.k[1]%5+1,(s.k[2]+1)%3][i]; held=0.0; o.push("post","knob")
		return
	match w:
		"down":
			if s.sd==0: s.sd=1+randi()%9999; o.push("post","")
			if s.day==World.day or s.step==2 or (Game.args.has("nospawn") and not Game.args.has("story")): return
			s.day=World.day; if World.enemies.values().any(func(e:Enemy)->bool: return not e.dead and spot(e.position)): return
			for q in [Vector3(-3.2,0,-11.0),Vector3(8.0,0,-11.0),Vector3(3.4,0,-6.9)]+([Vector3(-7.4,0,-6.9)] if World.players.size()>1 else []): sleeper(q)
		"main":
			if s.step!=0: return
			var l:=loads(s.sd)
			if s.br==l[2]: s.step=1; _roll(); o.push("post","power")
			else: s.br=0; o.push("post","blow"); wake(1,P)
func sleeper(q:Vector3)->void: var id:=World.next_e; World.s_espawn.rpc(id,at(q+Vector3(0,0.1,0)),"husk"); World.e_sleep.rpc(id)
## n Eingefrorene aufwecken, die naechsten zuerst
func wake(n:int,P:Player)->void:
	var a:=World.enemies.values().filter(func(e:Enemy)->bool: return e.sleep and not e.dead and spot(e.position)); var c:=P.position if P else base
	a.sort_custom(func(x:Enemy,y:Enemy)->bool: return x.position.distance_to(c)<y.position.distance_to(c))
	for e in a.slice(0,n): World.e_wake.rpc(e.id); e.alert(c,40.0)
func _roll()->void:
	var old:Array=st().goal
	while st().goal==old or st().goal==st().k: st().goal=[randi_range(2,7),randi_range(1,5),randi_range(0,2)]
	drift=_wait(); held=0.0
## Allein bleibt mehr Zeit, weil man zwischen den Raeumen laufen muss
func _wait()->float: return 90.0 if World.players.size()<2 else 35.0
func _process(d:float)->void:
	if o==null or not World.running or o.state.is_empty() or not o.state.has("post"): return
	var s:=st()
	if scope and World.local and spot(World.local.position): hit_l.visible=s.step>=1 and match_()
	if not multiplayer.is_server(): return
	if s.step==1:
		if match_():
			held+=d
			if held>=HOLD:
				s.round+=1; held=0.0
				if s.round>=ROUNDS: s.step=2; o.push("post","open")
				else: _roll(); o.push("post","lock"); if s.round==ROUNDS-1: wake(9,null)
		else:
			drift-=d
			if drift<=0: drift=_wait(); var i:=randi()%3; s.goal[i]=[s.goal[0]%6+2,s.goal[1]%5+1,(s.goal[2]+1)%3][i]; o.push("post","drift")
	elif s.step==2 and ang<0 and World.wx.hour>13.5 and World.wx.hour<16.0 and not o.state.off.has("post"):
		ang=randf()*TAU; World.s_msg.rpc("Horchposten: Im %s wird es still. Von dort kommen sie heute Nacht."%WHERE[int(round(ang/(TAU/8)))%8],9)
const WHERE:=["Osten","Südosten","Süden","Südwesten","Westen","Nordwesten","Norden","Nordosten"]
## Fuer World._wave: vorhergesagte Richtung einmal verbrauchen
func take_dir()->float: var a:=ang if ang>=0 else randf()*TAU; ang=-1.0; return a

# ---------- Alle ----------
func apply(w:Variant)->void:
	var h:=World.hud; var near:=World.local!=null and spot(World.local.position); if not near: return
	match w:
		"br","knob": Sfx.at("empty",at(Vector3(11.5,1.3,-8.5)),-6,16,0.8)
		"blow": Sfx.at("breaker",at(Vector3(11.8,1.5,-9)),-4,34,0.8); h.msg("Die Sicherungen fliegen heraus. Irgendwo knackt Eis.",5)
		"power": Sfx.at("breaker",at(Vector3(0,1.5,-9)),-5,40,0.6); h.msg("Der Strom ist da. Im Horchraum läuft der Schirm an.",5)
		"lock": Sfx.at("pickup",at(Vector3(0,1.8,-9)),0,40,0.7); h.msg("Signal %d von %d erfasst.%s"%[st().round,ROUNDS," Das Eis in den Räumen reißt!" if st().round==ROUNDS-1 else ""],5)
		"drift": if World.local.position.x<at(Vector3(-5,0,0)).x: h.toast("Das Signal wandert")
		"open": Sfx.at("door",at(Vector3(0,1.2,-12)),2,40,0.6); h.msg("Alle Signale erfasst. Das Archiv öffnet sich.",6)
func refresh()->void:
	if door==null or not o.state.has("post"): return
	var s:=st(); var l:=loads(s.sd)
	for i in 6: levers[i].rotation.x=-0.7 if (s.br>>i)&1 or s.step>0 and (l[2]>>i)&1 else 0.7
	for i in 3: knobs[i].rotation.z=-TAU*[(s.k[0]-1)/8.0,(s.k[1]-1)/5.0,s.k[2]/3.0][i]
	for i in dots.size(): dots[i].material_override=Mats.get_m("lamp_green" if s.step==2 or i%3<s.round else ("lamp_red" if s.step==1 else "lamp_off"))
	for x in lamps: x[0].visible=x[1]==(s.step>0)
	scope.set_shader_parameter("power",1.0 if s.step>0 else 0.0); scope.set_shader_parameter("goal",Vector3(s.goal[0],s.goal[1],s.goal[2])); scope.set_shader_parameter("own",Vector3(s.k[0],s.k[1],s.k[2])); scope.set_shader_parameter("hit",1.0 if match_() else 0.0)
	door.position.y=base.y+(2.35 if s.step==2 else 0.0)
	var t:="NOTSTROM  %d A GENAU\nTür und Funk müssen laufen\n\n"%l[1]; for i in 6: t+="%s   %d A\n"%[USE[i],l[0][i]]
	plan.text=t if s.sd>0 else ""

# ---------- Aufbau ----------
## Raum aus Beton, open: [[Seite 0..3 (+z,+x,-z,-x), Mitte, Breite]]
func _room(c:Vector3,sx:float,sz:float,h:float,open:=[])->void:
	g.box("concrete_floor",at(c+Vector3(0,-0.15,0)),Vector3(sx+0.6,0.3,sz+0.6)); g.box("concrete_in",at(c+Vector3(0,h+0.15,0)),Vector3(sx+0.6,0.3,sz+0.6))
	for k in 4:
		var ln:=(sx if k%2==0 else sz)+0.6; var off:=(sz if k%2==0 else sx)/2+0.15; var B:=Basis(Vector3.UP,k*PI/2); var seg:=[[-ln/2,ln/2]]
		for e in open: if e[0]==k: seg=[[-ln/2,e[1]-e[2]/2],[e[1]+e[2]/2,ln/2]]; g.box("concrete_in",at(c+B*Vector3(e[1],(h+2.2)/2,off)),Vector3(e[2],h-2.2,0.3),Vector3(0,k*PI/2,0)); for q in [-1.0,1.0]: g.box("rust_in",at(c+B*Vector3(e[1]+q*(e[2]/2-0.05),1.1,off)),Vector3(0.1,2.2,0.36),Vector3(0,k*PI/2,0),false)
		for q in seg: g.box("concrete_in",at(c+B*Vector3((q[0]+q[1])/2,h/2,off)),Vector3(q[1]-q[0],h,0.3),Vector3(0,k*PI/2,0))
		g.box("green_in",at(c+B*Vector3(0,0.16,off-0.16)),Vector3(ln-0.6,0.05,0.03),Vector3(0,k*PI/2,0),false) if open.all(func(e:Array)->bool: return e[0]!=k) else null
	for z in [-0.28,0.28]: g.cyl("rust_in",at(c+Vector3(0,h-0.18,z*sz)),0.06,0.06,sx,Vector3(0,0,PI/2))
## Gang entlang z (oder x), lichte Breite w
func _hall(a:Vector3,b:Vector3,w:float)->void:
	var d:=b-a; var ry:=atan2(d.x,d.z); var m:=(a+b)/2; var ln:=d.length(); var B:=Basis(Vector3.UP,ry)
	g.box("concrete_floor",at(m+Vector3(0,-0.16,0)),Vector3(w+0.6,0.3,ln),Vector3(0,ry,0)); g.box("concrete_in",at(m+Vector3(0,2.36,0)),Vector3(w+0.6,0.3,ln),Vector3(0,ry,0))
	for s in [-1.0,1.0]: g.box("concrete_in",at(m+B*Vector3(s*(w/2+0.15),1.1,0)),Vector3(0.3,2.3,ln),Vector3(0,ry,0))
func _lamp(v:Vector3,pow_:bool,e:=1.0,r:=8.0)->void:
	var n:=Node3D.new(); n.position=at(v); add_child(n); var l:=OmniLight3D.new(); l.light_color=Color(0.86,0.95,1.0) if pow_ else Color(1.0,0.22,0.12); l.light_energy=e*(4.2 if pow_ else 1.4); l.omni_attenuation=0.9; l.omni_range=r; l.position.y=-0.25; l.shadow_enabled=true; l.distance_fade_enabled=true; l.distance_fade_begin=36; l.distance_fade_shadow=16; n.add_child(l)
	var m:=MeshInstance3D.new(); var b:=BoxMesh.new(); b.size=Vector3(0.9,0.06,0.14) if pow_ else Vector3(0.16,0.10,0.16); m.mesh=b; m.material_override=Mats.get_m("lamp_white" if pow_ else "lamp_red"); m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m); lamps.append([n,pow_])
func _text(t:String,p:Vector3,ry:float,sz:=40,px:=0.0022,c:=Color(0.86,0.84,0.76))->Label3D:
	var l:=Label3D.new(); l.text=t; l.font=Ui.head; l.font_size=sz; l.pixel_size=px; l.outline_size=0; l.modulate=c; l.shaded=true; l.position=at(p); l.rotation.y=ry; l.visibility_range_end=26.0; add_child(l); return l
func _dot(p:Vector3)->void: var m:=MeshInstance3D.new(); var s:=SphereMesh.new(); s.radius=0.05; s.height=0.1; m.mesh=s; m.position=at(p); add_child(m); dots.append(m)
func _build()->void:
	_room(Vector3.ZERO,4.2,4.2,2.7,[[2,0.0,1.6]]); _hall(Vector3(0,0,-2.4),Vector3(0,0,-5.7),1.6)
	_room(Vector3(0,0,-9),9.0,6.0,3.0,[[0,0.0,1.6],[1,0.0,1.5],[2,0.0,1.6],[3,0.0,1.5]])
	_hall(Vector3(-4.8,0,-9),Vector3(-5.9,0,-9),1.5); _hall(Vector3(4.8,0,-9),Vector3(5.9,0,-9),1.5); _room(Vector3(-9.2,0,-9),6.0,6.0,2.8,[[1,0.0,1.5]]); _room(Vector3(9.2,0,-9),6.0,6.0,2.8,[[3,0.0,1.5]])
	_hall(Vector3(0,0,-12.3),Vector3(0,0,-13.5),1.6); _room(Vector3(0,0,-17.3),7.0,7.0,2.8,[[0,0.0,1.6]])
	# Schacht
	for x in [-0.26,0.26]: g.box("darksteel",at(Vector3(x,1.4,1.95)),Vector3(0.06,2.8,0.06),Vector3.ZERO,false)
	for i in 9: g.box("darksteel",at(Vector3(0,0.2+i*0.3,1.95)),Vector3(0.5,0.04,0.04),Vector3.ZERO,false)
	add_child(Act.make(Vector3(1.0,2.4,0.5),at(Vector3(0,1.2,1.8)),func()->String: return "Nach oben klettern",func()->void: enter(false),0.6))
	for v in [Vector3(0,2.6,0),Vector3(-3.0,2.9,-9),Vector3(-9.2,2.7,-8.2),Vector3(9.2,2.7,-8.2),Vector3(0,2.7,-16)]: _lamp(v+Vector3(0.7,0,0),false,1.0,7.0); _lamp(v,true)
	_text("HORCHRAUM",Vector3(-4.47,2.45,-9),PI/2,70); _text("MASCHINENRAUM",Vector3(4.47,2.45,-9),-PI/2,70); _text("ARCHIV",Vector3(0,2.62,-11.97),0,70)
	# Horchraum: Schirm an der Westwand, Plan an der Nordwand, Tisch mit Kopfhoerern
	g.box("green_in",at(Vector3(-11.95,1.45,-9)),Vector3(0.5,1.5,2.3)); g.box("darksteel",at(Vector3(-11.66,1.55,-9)),Vector3(0.08,1.12,1.86),Vector3.ZERO,false); g.box("planks_in",at(Vector3(-11.45,0.72,-9)),Vector3(1.0,0.06,2.6)); for z in [-10.1,-7.9]: g.box("darksteel",at(Vector3(-11.45,0.36,z)),Vector3(0.8,0.72,0.06),Vector3.ZERO,false)
	scope=ShaderMaterial.new(); scope.shader=load("res://shaders/scope.gdshader"); var q:=QuadMesh.new(); q.size=Vector2(1.7,0.98); var sm:=MeshInstance3D.new(); sm.mesh=q; sm.material_override=scope; sm.position=at(Vector3(-11.61,1.55,-9)); sm.rotation.y=PI/2; sm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sm)
	_text("GRÜN: SIGNAL    GELB: EIGENE KURVE",Vector3(-11.64,2.155,-9),PI/2,48,0.0021); g.cyl("black",at(Vector3(-11.3,0.78,-8.1)),0.09,0.09,0.05); g.cyl("black",at(Vector3(-11.3,0.78,-7.9)),0.09,0.09,0.05); g.box("cloth",at(Vector3(-10.4,0.46,-9.1)),Vector3(0.5,0.08,0.5)); g.box("darksteel",at(Vector3(-10.4,0.22,-9.1)),Vector3(0.08,0.44,0.08),Vector3.ZERO,false); g.box("cloth",at(Vector3(-10.14,0.8,-9.1)),Vector3(0.06,0.5,0.46),Vector3.ZERO,false)
	g.box("paper",at(Vector3(-9.0,1.5,-11.97)),Vector3(1.5,1.35,0.02),Vector3.ZERO,false); plan=_text("",Vector3(-9.0,1.5,-11.95),0,44,0.0024,Color(0.07,0.06,0.05)); plan.line_spacing=-4
	add_child(Act.make(Vector3(1.5,1.4,0.3),at(Vector3(-9.0,1.5,-11.9)),func()->String: return "Schaltplan lesen",func()->void: World.story.journal.note("Schaltplan",plan.text+"\nDie Schalter sind im Maschinenraum.")))
	for i in 3: _dot(Vector3(-11.62,2.32,-9.3+i*0.3))
	for i in 3: g.box("green_in",at(Vector3(-7.6-i*0.75,0.95,-6.3)),Vector3(0.7,1.9,0.55)); for k in 5: g.box("black",at(Vector3(-7.6-i*0.75,0.4+k*0.32,-6.59)),Vector3(0.55,0.2,0.02),Vector3.ZERO,false)
	# Maschinenraum: Sicherungen an der Ostwand, Drehknoepfe an der Suedwand, Aggregat
	g.box("green_in",at(Vector3(12.1,1.45,-9)),Vector3(0.22,1.3,3.0)); _text("SICHERUNGEN",Vector3(11.97,1.98,-9.25),-PI/2,64)
	for i in 6:
		var z:=-10.15+i*0.36; var lv:=Node3D.new(); lv.position=at(Vector3(11.96,1.45,z)); lv.rotation.y=-PI/2; add_child(lv); var pv:=Node3D.new(); lv.add_child(pv); var lg:=Geo.new(); lg.box("redpaint",Vector3(0,0,0.10),Vector3(0.06,0.05,0.2),Vector3.ZERO,false); lg.cyl("black",Vector3(0,0,0.2),0.035,0.035,0.12,Vector3(0,0,PI/2)); var lm:=MeshInstance3D.new(); lm.mesh=lg.mesh(); pv.add_child(lm); levers.append(pv)
		g.box("black",at(Vector3(11.985,1.45,z)),Vector3(0.012,0.4,0.05),Vector3.ZERO,false); _text(USE[i],Vector3(11.97,1.10,z),-PI/2,44,0.0020)
		add_child(Act.make(Vector3(0.3,0.7,0.33),at(Vector3(11.9,1.4,z)),func()->String: return "" if st().step>0 else "%s %s"%[USE[i],"ausschalten" if (st().br>>i)&1 else "einschalten"],func()->void: World.c_orte.rpc_id(1,"post",["br",i])))
	g.box("yellow",at(Vector3(11.95,1.45,-7.62)),Vector3(0.12,0.5,0.4)); g.box("redpaint",at(Vector3(11.84,1.45,-7.62)),Vector3(0.14,0.08,0.24),Vector3.ZERO,false); _text("STROM",Vector3(11.88,1.80,-7.62),-PI/2,56)
	add_child(Act.make(Vector3(0.4,0.8,0.5),at(Vector3(11.85,1.45,-7.62)),func()->String: return "Strom einschalten" if st().step==0 else "",func()->void: World.c_orte.rpc_id(1,"post","main"),1.0))
	g.box("green_in",at(Vector3(9.2,0.95,-6.25)),Vector3(2.4,1.0,0.5)); g.box("darksteel",at(Vector3(9.2,1.2,-6.52)),Vector3(2.1,0.46,0.03),Vector3.ZERO,false)
	for i in 3:
		var x:=9.9-i*0.7; var kn:=Node3D.new(); kn.position=at(Vector3(x,1.15,-6.56)); kn.rotation.y=PI; add_child(kn); var pv:=Node3D.new(); kn.add_child(pv); var kg:=Geo.new(); kg.cyl("black",Vector3(0,0,0.03),0.11,0.13,0.08,Vector3(PI/2,0,0),false,20); kg.box("lamp_white",Vector3(0,0.07,0.075),Vector3(0.015,0.07,0.01),Vector3.ZERO,false); var km:=MeshInstance3D.new(); km.mesh=kg.mesh(); pv.add_child(km); knobs.append(pv); _text(KNOB[i],Vector3(x,1.36,-6.545),PI,44)
		add_child(Act.make(Vector3(0.55,0.7,0.4),at(Vector3(x,1.2,-6.6)),func()->String: return "%s: %s  (weiterdrehen)"%[KNOB[i],FORM[st().k[2]] if i==2 else str(st().k[i])] if st().step==1 else ("Kein Strom" if st().step==0 else ""),func()->void: if st().step==1: World.c_orte.rpc_id(1,"post",["knob",i])))
	hit_l=MeshInstance3D.new(); var hb:=BoxMesh.new(); hb.size=Vector3(0.5,0.08,0.03); hit_l.mesh=hb; hit_l.material_override=Mats.get_m("lamp_green"); hit_l.position=at(Vector3(9.2,1.72,-6.4)); add_child(hit_l); g.box("darksteel",at(Vector3(9.2,1.72,-6.2)),Vector3(0.6,0.16,0.4),Vector3.ZERO,false)
	g.cyl("rust_in",at(Vector3(8.7,0.85,-10.9)),0.55,0.55,1.7,Vector3(0,0,PI/2),true,22); g.box("darksteel",at(Vector3(8.7,0.2,-10.9)),Vector3(1.9,0.4,1.0)); g.cyl("rust_in",at(Vector3(8.7,2.1,-10.9)),0.09,0.09,1.6)
	# Halle: Bank, Tuer zum Archiv, Rundenlampen
	for i in 3: _dot(Vector3(-0.3+i*0.3,2.32,-11.9))
	g.box("planks_in",at(Vector3(-2.9,0.45,-6.4)),Vector3(1.8,0.06,0.4)); for x in [-3.6,-2.2]: g.box("darksteel",at(Vector3(x,0.22,-6.4)),Vector3(0.06,0.44,0.36),Vector3.ZERO,false)
	var dg:=Geo.new(172); dg.box("darksteel",Vector3(0,1.1,0),Vector3(1.6,2.2,0.14)); for y in [0.4,1.1,1.8]: dg.box("rust_in",Vector3(0,y,0.08),Vector3(1.5,0.1,0.03),Vector3.ZERO,false)
	dg.cyl("yellow",Vector3(0,1.25,0.11),0.22,0.22,0.03,Vector3(PI/2,0,0),false,20); door=dg.body(); door.position=at(Vector3(0,0,-12.35)); add_child(door)
	add_child(Act.make(Vector3(1.5,2.0,0.3),at(Vector3(0,1.1,-12.15)),func()->String: return ["Verriegelt. Ohne Strom geht hier nichts","Verriegelt. Erst drei Signale erfassen",""][st().step],func()->void: pass))
	# Archiv
	for s in [-1.0,1.0]: for i in 3:
		var v:=Vector3(s*3.1,0,-15.4-i*1.7); g.box("darksteel",at(v+Vector3(0,1.0,0)),Vector3(0.7,0.05,1.4),Vector3.ZERO,false); g.box("darksteel",at(v+Vector3(0,1.75,0)),Vector3(0.7,0.05,1.4),Vector3.ZERO,false); g.box("darksteel",at(v+Vector3(0,0.3,0)),Vector3(0.7,0.05,1.4),Vector3.ZERO,false); g.solid(at(v+Vector3(0,1.0,0)),Vector3(0.7,2.0,1.4)); for z in [-0.68,0.68]: g.box("darksteel",at(v+Vector3(0,1.0,z)),Vector3(0.66,2.0,0.04),Vector3.ZERO,false)
		for k in 9: g.box(["paper","cloth","green_in"][(k+i)%3],at(v+Vector3(0,[0.49,1.19,1.94][k%3],-0.5+0.36*(k/3)+0.06*(k%3))),Vector3(0.4,0.32,0.26-0.04*(k%2)),Vector3(0,0.05*(k%3),0),false)
	g.box("green_in",at(Vector3(0,0.75,-20.4)),Vector3(2.4,1.5,0.7)); g.cyl("darksteel",at(Vector3(-0.5,1.15,-20.02)),0.24,0.24,0.04,Vector3(PI/2,0,0),false,24); g.cyl("darksteel",at(Vector3(0.15,1.15,-20.02)),0.24,0.24,0.04,Vector3(PI/2,0,0),false,24); g.box("lamp_warm",at(Vector3(0.8,1.2,-20.04)),Vector3(0.4,0.2,0.02),Vector3.ZERO,false)
	g.box("paper",at(Vector3(0.7,1.515,-20.3)),Vector3(0.24,0.01,0.32),Vector3(0,0.3,0),false); add_child(Act.make(Vector3(1.9,0.9,0.6),at(Vector3(0.0,1.35,-20.2)),func()->String: return "Lesen: "+LOG[0],func()->void: World.story.journal.note(LOG[0],LOG[1])))
	add_child(g.body()); o._spot("post",at(Vector3(-1.9,0.02,-14.4)),PI/2,"vault","post"); o._spot("post",at(Vector3(-6.75,0.02,-11.5)),0.0,"boxi","mil")
