class_name Orte
extends Node3D
## Orte im Tal neben der Geschichte: Wachturm, Sägewerk, Flugzeugwrack, Kapelle, dazu die Eislöcher am Steg.
## Zustand (state) gehoert dem Host. Neue Fundkisten haengen hinten an, damit alte Spielstaende passen.
const NAMES:={"tower":"Wachturm","mill":"Sägewerk","plane":"Flugzeugwrack","chapel":"Kapelle","cabin":"Jagdhütte","camp":"Militärlager","farm":"Alter Hof","station":"Relaisstation 7","pier":"Steg am See","shack":"Fischerhütte","mine":"Bergwerk","bus":"Linienbus","stand":"Hochsitz","ring":"Steinkreis","post":"Horchposten"}
const WANT:={"tower":Vector2(-44,-8),"mill":Vector2(20,128),"plane":Vector2(48,-134),"chapel":Vector2(-100,118)}
const WANT2:={"mine":Vector2(-10,150),"bus":Vector2(52,75),"stand":Vector2(78,-18),"ring":Vector2(12,-62)}	## seit 0.9
const WANT3:={"post":Vector2(126,30)}	## seit 0.9.4
const RAD:={"tower":4.5,"mill":9.0,"plane":11.0,"chapel":7.5,"mine":8.0,"bus":6.0,"stand":3.5,"ring":6.5,"post":6.0}
const TOP:=7.4
const NOTES:={
	"tower":["Dienstbuch der Brandwache","14. Dezember. Kein Rauch. Kein Licht. Früher habe ich mich über so eine Schicht gefreut.\n\n15. Dezember. Rauch im Süden, beim Sägewerk. Der Funk ist tot, also bin ich hingegangen. Die Säge lief noch. Niemand da.\n\nVon hier oben sieht man das ganze Tal. Wer Orte sucht, soll sich Zeit nehmen und schauen."],
	"mill":["Aushang im Sägewerk","Die große Säge nur bei Tag anwerfen! Man hört sie bis zum See.\n\nWer sie nachts laufen lässt, macht die Tür danach selbst wieder zu. Ihr wisst, was ich meine.\n\nDer Meister"],
	"plane":["Frachtliste, halb verbrannt","1 Kiste Leuchtmittel\n1 Kiste Munition\n2 Kisten Werkzeugstahl\n\nVermerk von Hand: Pilot meldet Licht unter dem Eis. Kurs geändert. Danach kein Kontakt."],
	"mine":["Schichtbuch, letzte Seite","Sohle 1. Der hintere Stollen ist zu, nachdem es dort drinnen geklopft hat. Von innen.\n\nDie Zündmaschine steht noch am Hauptstollen. Sprengladung liegt beim Erz. Wer den Schutt wegmacht, soll vorher überlegen, wer ihn hingemacht hat.\n\nUnter Tage ist es immerhin nicht so kalt."],
	"bus":["Fahrplan, Rückseite beschrieben","Linie 4, Abfahrt 16:10. Der Motor läuft nicht mehr an.\n\n16:40 Wir warten auf die nächste Linie.\n18:00 Der Fahrer geht Hilfe holen.\n21:30 Der Fahrer ist wieder da. Er steht draußen und klopft. Er sagt nichts. Wir machen nicht auf."],
	"ring":["Eingeritzt in den größten Stein","Nicht wir haben sie gesetzt.\n\nWenn das Licht am Himmel steht, sind sie warm."],
	"stand":["Zettel am Hochsitz","Rentiere ziehen früh und spät über die Lichtung. Langsam gehen, dann bleiben sie stehen.\n\nDen Wölfen ist das auch schon aufgefallen."],
	"post":["Dienstanweisung für zwei","Einer in den Horchraum, einer in den Maschinenraum. Nie allein.\n\nDer Plan hängt beim Horcher, die Schalter hat der Maschinist. Wer falsch schaltet, weckt die Kollegen in der Halle. Sie stehen dort, seit die Heizung ausfiel.\n\nWenn der Strom läuft: Der Horcher sagt an, der Maschinist dreht. Grün und Gelb müssen aufeinander liegen. Dreimal."],
	"chapel":["Gesangbuch, Seite herausgerissen","Sechs Kerzen für sechs Nächte.\n\nKeine brennt für sich allein. Was du einer gibst oder nimmst, spürt die Nachbarin.\n\nErst wenn alle sechs brennen, gibt der Altar frei, was wir für die nach uns aufgehoben haben."]}
var ter:Terrain
var state:={}
var pos:={}			## Kennung -> Ort
var parts:={}		## Kennung -> Knoten, zum Ausblenden
var acts:={}
var finds:Finds
var spots:=[]		## [Kennung, Fundkiste]
var loot_ids:={}	## Nummer der Fundkiste -> Kennung
var flames:=[]
var altar:Node3D
var blade:Node3D
var holes:=[]
var fish:={}		## eigenes Angeln: {"i":Loch,"t":Sekunden bis zum Biss,"win":Restzeit}
var see_t:=0.0
var spin:=0.0
var mine:Mine
var post:Post
var stones:=[]		## Lichter im Steinkreis
static func fresh()->Dictionary: return {"seen":["cabin"],"saw":0,"candles":0,"crypt":false,"off":[],"mine":Mine.FRESH.duplicate(true),"post":Post.FRESH.duplicate(true),"finds":Finds.FRESH.duplicate(true),"v":10}
func new_game()->void: state=fresh(); state.candles=_start(); refresh(); finds.daily()
## Naechster Winter: Karte bleibt, Kapelle und Saege fangen neu an
func next_winter()->void: state.candles=_start(); state.crypt=false; state.saw=0; state.mine=Mine.FRESH.duplicate(true); state.finds.list=[]; push("",null)
func _start()->int: return [0b010110,0b100101,0b001001,0b110010][int(World.story.state.get("seed",1))%4]
func set_state(d:Dictionary)->void:
	state=fresh(); state.merge(d.duplicate(true),true)
	if d.is_empty():
		# Spielstand von vor 0.6: wo schon jemand gebaut hat, bleibt der neue Ort weg
		state.candles=_start()
		for k in WANT: for s in World.structs.values(): if s.position.distance_to(pos[k])<RAD[k]+3.0 and not state.off.has(k): state.off.append(k)
	if d.get("v",0)<9:
		# Spielstand von vor 0.9: dasselbe fuer die spaeter dazugekommenen Orte
		for k in WANT2: for s in World.structs.values(): if s.position.distance_to(pos[k])<RAD[k]+3.0 and not state.off.has(k): state.off.append(k)
	if d.get("v",0)<10:
		state.v=10; for k in WANT3: for s in World.structs.values(): if s.position.distance_to(pos[k])<RAD[k]+3.0 and not state.off.has(k): state.off.append(k)
	refresh()

# ---------- Host ----------
func ask(w:String,v:Variant,by:int)->void:
	match w:
		"mine": mine.ask(v,by)
		"post": post.ask(v,by)
		"find": finds.ask(v,by)
		"see": if NAMES.has(v) and not state.seen.has(v) and not state.off.has(v): state.seen.append(v); push("see",v)
		"look":
			var n:=0; for k in pos: if not state.seen.has(k) and not state.off.has(k): state.seen.append(k); n+=1
			push("look",n)
		"candle":
			if state.crypt or not v is int or v<0 or v>5: return
			state.candles=press(state.candles,v); if state.candles==63: state.crypt=true; push("crypt",null)
			else: push("candle",v)
		"bell": push("bell",null); World.story.heart.bell(); for e in World.enemies.values(): e.alert(pos.chapel,130.0)
		"saw":
			if state.saw==World.day: World.s_msg.rpc_id(by,"Der Tank ist leer. Morgen ist wieder etwas Diesel nachgelaufen.",4); return
			state.saw=World.day; push("saw",null); World.s_give.rpc_id(by,{"wood":24}); for e in World.enemies.values(): e.alert(pos.mill,95.0)
			World.spawn_near(pos.mill,2+World.players.size(),true,45.0,60.0,["husk"] if World.day<3 else ["wolf","husk"])
## Kerze i umschalten, die Nachbarn schalten mit
static func press(m:int,i:int)->int:
	for k in [i-1,i,i+1]: if k>=0 and k<6: m^=1<<k
	return m
func push(ev:String,v:Variant)->void: World.story.chron.note(ev,v); World.s_orte.rpc(state,ev,v)
func apply(d:Dictionary,ev:String,v:Variant)->void:
	if not multiplayer.is_server(): state=d
	refresh(); var hud:=World.hud
	match ev:
		"mine": mine.apply(v)
		"post": post.apply(v)
		"finds","found": finds.event(ev,v)
		"see": hud.toast("Entdeckt: %s"%NAMES[v])
		"look": hud.msg("Von hier oben sieht man das ganze Tal. %s"%("%d Orte stehen jetzt auf der Karte (M)."%v if v>0 else "Auf der Karte (M) ist schon alles verzeichnet."),5)
		"candle": Sfx.at("empty",pos.chapel+Vector3(0,1,0),-14,14,1.4)
		"crypt": hud.msg("Der Altar gleitet zur Seite.",5); Sfx.at("door",pos.chapel,0,30,0.7)
		"bell": Sfx.at("breaker",pos.chapel+Vector3(0,7,0),4,140,0.35); Sfx.at("breaker",pos.chapel+Vector3(0,7,0),0,140,0.52); hud.msg("Die Glocke hallt durch das Tal. Wer sie hört, kommt her.",4)
		"saw": spin=9.0; Sfx.at("engine",pos.mill+Vector3(0,1,0),2,90,1.5)
## Die Kiste unter dem Altar gibt es erst nach dem Kerzenraetsel
func locked(i:int)->bool: return state.is_empty() or (World.loot_acts[i].get_meta("tab")=="crypt" and not state.crypt)
func refresh()->void:
	if state.is_empty() or parts.is_empty(): return
	for i in 6: flames[i].visible=(state.candles>>i)&1==1
	altar.position.x=1.25 if state.crypt else 0.0; mine.refresh(); post.refresh(); finds.refresh()
	for k in parts:
		var on:bool=not state.off.has(k); parts[k].visible=on; acts[k].process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if not on: for c in parts[k].find_children("*","CollisionShape3D",true,false): c.disabled=true
	for i in loot_ids: if state.off.has(loot_ids[i]): World.loot_acts[i].visible=false; for c in World.loot_acts[i].find_children("*","CollisionShape3D",true,false): c.disabled=true

# ---------- Takt ----------
func _process(d:float)->void:
	var p:=World.local; if p==null or state.is_empty(): return
	see_t-=d
	if see_t<=0:
		see_t=0.7
		for k in pos: if not state.seen.has(k) and not state.off.has(k) and p.position.distance_to(pos[k])<(32.0 if k!="station" else 45.0): World.c_orte.rpc_id(1,"see",k)
	var au:=World.wx.aurora(); if World.story.dawn.sings(): au=1.0
	for i in stones.size(): var e:float=maxf(au*1.6,World.story.dawn.flash.get(i,0.0)*3.0); stones[i].light_energy=e; stones[i].visible=e>0.05
	if spin>0: spin-=d; blade.rotation.z+=d*minf(spin,3.0)*14.0
	if fish.is_empty(): return
	if p.downed or p.position.distance_to(holes[fish.i])>2.6: fish={}; World.hud.msg("Leine eingeholt.",2); return
	if fish.win>0:
		fish.win-=d; if fish.win<=0: fish={"i":fish.i,"t":randf_range(5,12),"win":0.0}; World.hud.msg("Zu langsam. Der Köder ist noch dran.",2)
	else:
		fish.t-=d; if fish.t<=0: fish.win=1.6; Sfx.ui("pickup",-6,0.7); World.hud.msg("Es zuckt! Jetzt E drücken.",1.6)
func _fish(i:int)->void:
	if fish.is_empty() or fish.i!=i: fish={"i":i,"t":randf_range(5,12),"win":0.0}; World.hud.msg("Leine ausgeworfen. Warte, bis es zuckt.",3); return
	if fish.win<=0: fish={}; World.hud.msg("Leine eingeholt.",2); return
	fish={}; if randf()<0.86: World.local.give({"fish":1}); World.c_story.rpc_id(1,"jobfish")
	else: World.local.give({"scrap":randi_range(1,3)})

# ---------- Aufbau ----------
func _act(k:String,size:Vector3,p:Vector3,l:Callable,u:Callable,h:=0.0)->void: acts[k].add_child(Act.make(size,p,l,u,h))
func _note(k:String,g:Geo,p:Vector3,ry:=0.0)->void:
	g.box("paper",p,Vector3(0.24,0.006,0.32),Vector3(0,ry,0),false); _act(k,Vector3(0.5,0.4,0.5),p,func()->String: return "Lesen: "+NOTES[k][0],func()->void: World.story.journal.note(NOTES[k][0],NOTES[k][1]))
func _root(k:String)->Node3D: var n:=Node3D.new(); n.name=k; add_child(n); parts[k]=n; var a:=Node3D.new(); n.add_child(a); acts[k]=a; return n
func _lamp(k:String,p:Vector3,e:=1.0,r:=5.5)->void: var l:=OmniLight3D.new(); l.light_color=Color(1,0.66,0.34); l.light_energy=e; l.omni_range=r; l.position=p; l.shadow_enabled=true; l.distance_fade_enabled=true; l.distance_fade_begin=60; l.distance_fade_shadow=18; parts[k].add_child(l)
func _top(c:Vector2,r:Vector2,ry:float)->float:
	var h:=-1e9; for x in [-1.0,0.0,1.0]: for z in [-1.0,0.0,1.0]: var q:=Vector2(x*r.x,z*r.y).rotated(-ry)+c; h=maxf(h,ter.height(q.x,q.y))
	return h
func setup(t:Terrain)->void:
	ter=t; name="Orte"; pos={"cabin":t.at(0,20),"camp":t.at(-78,-98),"farm":t.at(96,92),"station":t.at(112,-88),"pier":Vector3(-62,t.lake_y,56),"shack":World.story.at_.shack}
	finds=Finds.new(); finds.O=self; add_child(finds); _tower(); _mill(); _plane(); _chapel(); _ice(); _bus(); _stand(); _ring(); _mine(); _signs(); _post(); World.story.dawn.setup()
func _spot(k:String,p:Vector3,ry:float,kind:String,tab:String)->void: spots.append([k,[p,ry,kind,tab]])
func _tower()->void:
	var c:=World.story.flat(WANT.tower,14.0,2.4) as Vector2; World.story.clear_trees(c,5.5); var n:=_root("tower"); var y:=ter.height(c.x,c.y); var o:=Vector3(c.x,y,c.y); pos.tower=o; var g:=Geo.new(61)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			var a:=Vector3(x*2.1,-0.8,z*2.1); var b:=Vector3(x*1.5,TOP,z*1.5); _beam(g,o+a,o+b,0.2); g.box("beam",o+Vector3(x*1.62,TOP+1.15,z*1.62),Vector3(0.13,2.3,0.13),Vector3.ZERO,false)
	for lv in 3:
		var y0:=0.4+lv*2.3; var w0:=lerpf(2.05,1.5,(y0+0.8)/(TOP+0.8)); var w1:=lerpf(2.05,1.5,(y0+3.1)/(TOP+0.8))
		for k in 4: var b:=Basis(Vector3.UP,k*PI/2); _beam(g,o+b*Vector3(-w0,y0,w0),o+b*Vector3(w1,y0+2.2,w1),0.09); _beam(g,o+b*Vector3(-w0,y0,w0),o+b*Vector3(w0,y0,w0),0.11)
	g.planks("planks_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),o+Vector3(0,TOP,1.75)),3.5,3.5,true,0.22,0.06); g.solid(o+Vector3(0,TOP,0),Vector3(3.5,0.14,3.5))
	for k in 4:
		var b:=Basis(Vector3.UP,k*PI/2)
		for h in [0.5,1.0]: g.box("beam",o+Vector3(0,TOP+h,0)+b*Vector3(0,0,1.68),Vector3(3.4,0.09,0.06),Vector3(0,k*PI/2,0),false)
		g.solid(o+Vector3(0,TOP+0.55,0)+b*Vector3(0,0,1.70),Vector3(3.4,1.1,0.1),Vector3(0,k*PI/2,0))
	var r:=Geo.new(62); Places.gable(r,"planks",3.4,3.4,2.3,0.9); Places.merge(g,r,Transform3D(Basis(),o+Vector3(0,TOP,0)))
	# Leiter an der Suedseite
	for x in [-0.24,0.24]: _beam(g,o+Vector3(x,-0.3,2.55),o+Vector3(x,TOP+0.9,1.80),0.06)
	for i in 24: g.box("beam",o+Vector3(0,0.1+i*0.32,2.50-i*0.0291),Vector3(0.48,0.04,0.04),Vector3.ZERO,false)
	var top:=o+Vector3(0,TOP+0.12,0.75); var foot:=o+Vector3(0,0,3.5); foot.y=ter.height(foot.x,foot.z)+0.1
	_act("tower",Vector3(0.9,2.2,0.7),o+Vector3(0,1.1,2.7),func()->String: return "Hochklettern",func()->void: World.local.climb(top)); _act("tower",Vector3(0.9,1.2,0.5),o+Vector3(0,TOP+0.7,1.55),func()->String: return "Hinunterklettern",func()->void: World.local.climb(foot))
	_act("tower",Vector3(1.6,0.9,0.5),o+Vector3(0,TOP+0.9,-1.45),func()->String: return "Das Tal absuchen",func()->void: World.c_orte.rpc_id(1,"look"),2.5); g.cyl("darksteel",o+Vector3(0.25,TOP+1.12,-1.5),0.035,0.05,0.34,Vector3(PI/2,0,0)); g.cyl("darksteel",o+Vector3(0.35,TOP+1.12,-1.5),0.035,0.05,0.34,Vector3(PI/2,0,0))
	g.box("planks_in",o+Vector3(-1.2,TOP+0.72,-0.6),Vector3(0.6,0.05,0.9)); g.box("beam",o+Vector3(-1.2,TOP+0.36,-0.6),Vector3(0.1,0.7,0.1),Vector3.ZERO,false); _note("tower",g,o+Vector3(-1.15,TOP+0.752,-0.6),0.4)
	_spot("tower",o+Vector3(1.15,TOP+0.07,-0.2),-PI/2,"boxi","mil"); _lamp("tower",o+Vector3(-1.2,TOP+1.9,-1.2),0.8,6.0); g.cyl("lamp_warm",o+Vector3(-1.2,TOP+1.95,-1.2),0.04,0.04,0.11); g.prop("stool",o+Vector3(-0.6,TOP+0.03,-0.5),0.4); g.prop("binoc",o+Vector3(-1.22,TOP+0.745,-0.25),0.8,false,false); g.prop("cans",o+Vector3(-1.3,TOP+0.745,-0.9),0.4,false,false); n.add_child(g.body())
func _beam(g:Geo,a:Vector3,b:Vector3,w:float,m:="beam")->void:
	var d:=b-a; var up:=Vector3.UP if absf(d.normalized().y)<0.95 else Vector3.RIGHT; g.box(m,(a+b)/2,Vector3(w,w,d.length()),Basis.looking_at(d.normalized(),up).get_euler(),w>0.15)
## Stufen vor einem Sockel ab z nach vorn; begehbar ist eine glatte Schraege darunter
func _steps(h:Geo,w:float,z:float)->void:
	for i in 7: h.box("concrete",Vector3(0,-0.29-i*0.2,z+0.18+i*0.36),Vector3(w,0.42,0.38),Vector3.ZERO,false)
	var a:=atan2(0.2,0.36); h.solid(Vector3(0,-0.70,z+1.30)+Vector3(0,-0.06,0),Vector3(w,0.2,3.0),Vector3(a,0,0))
func _mill()->void:
	var c:=World.story.flat(WANT.mill,14.0,6.0) as Vector2; World.story.clear_trees(c,10.5); var n:=_root("mill"); var ry:=0.35; var y:=_top(c,Vector2(5.2,3.2),ry)+0.1; var x:=Transform3D(Basis(Vector3.UP,ry),Vector3(c.x,y,c.y)); pos.mill=x.origin; var h:=Geo.new(71)
	h.box("concrete",Vector3(0,-0.9,0),Vector3(10.6,1.9,6.6)); h.planks("floor",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.05,3.2)),10.2,6.3,false,0.26,0.05); h.box("concrete_floor",Vector3(0,0.054,0.0),Vector3(10.3,0.004,6.3),Vector3.ZERO,false); _steps(h,3.0,3.3)
	for i in 4: for z in [-3.0,3.0]: h.box("beam",Vector3(-4.8+i*3.2,1.75,z),Vector3(0.24,3.5,0.24))
	for z in [-3.0,3.0]: h.box("beam",Vector3(0,3.5,z),Vector3(10.6,0.24,0.24),Vector3.ZERO,false)
	h.planks("planks",Transform3D(Basis(),Vector3(0,0.05,-3.05)),9.8,3.3,true,0.24,0.04,Rect2(),0.06); h.solid(Vector3(0,1.7,-3.05),Vector3(9.8,3.4,0.14))
	h.planks("planks",Transform3D(Basis(Vector3.UP,PI/2),Vector3(4.9,0.05,0)),6.0,3.3,true,0.24,0.04,Rect2(),0.05); h.solid(Vector3(4.9,1.7,0),Vector3(0.14,3.4,6.0))
	for s in [-1.0,1.0]: h.box("corr",Vector3(0,4.15,s*1.85),Vector3(11.4,0.06,4.0),Vector3(s*0.33,0,0)); h.box("snowroof",Vector3(0,4.26,s*1.88),Vector3(11.4,0.14,3.9),Vector3(s*0.33,0,0),false)
	for i in 4: _beam(h,Vector3(-4.8+i*3.2,3.5,-3.0),Vector3(-4.8+i*3.2,3.5,3.0),0.14); h.box("beam",Vector3(-4.8+i*3.2,4.0,0),Vector3(0.14,1.0,0.14),Vector3.ZERO,false)
	# Saegetisch mit Schlitten, Blatt extra, damit es sich drehen kann
	h.box("rust",Vector3(0,0.75,0),Vector3(4.6,0.1,0.95)); for sx in [-2.0,-0.7,0.7,2.0]: h.box("darksteel",Vector3(sx,0.36,0),Vector3(0.12,0.72,0.8),Vector3.ZERO,false)
	h.cyl("bark",Vector3(-1.3,1.02,-0.1),0.22,0.24,2.0,Vector3(0,0,PI/2),true); h.box("green",Vector3(1.6,0.45,-1.4),Vector3(1.1,0.9,0.8)); h.cyl("darksteel",Vector3(1.85,1.4,-1.5),0.05,0.05,1.2); h.box("darksteel",Vector3(1.2,0.9,-0.8),Vector3(0.08,0.05,1.2),Vector3(0.4,0,0),false)
	for i in 12: h.box("newwood_h",Vector3(3.3+(i%2)*0.04,0.15+(i/3)*0.09,-1.9+(i%3)*0.32),Vector3(2.4,0.07,0.29),Vector3(0,0.02*(i%4),0),false)
	h.solid(Vector3(3.3,0.3,-1.6),Vector3(2.4,0.6,1.0)); h.blob("newwood_h",Vector3(0.2,0.0,0.7),Vector3(1.6,0.45,1.1))
	for k in 3:
		for i in 5-k: h.cyl("bark",Vector3(-7.4+0.0,-0.35+k*0.42,-2.0+(i+k*0.5)*0.5),0.23,0.25,4.2,Vector3(0,0,PI/2),false,10)
	h.solid(Vector3(-7.4,0.1,-1.0),Vector3(4.2,1.4,2.4)); h.blob("snowroof",Vector3(-7.4,0.62,-1.0),Vector3(4.0,0.35,1.3)); h.blob("snowroof",Vector3(-7.4,-0.8,0.4),Vector3(5.0,0.9,2.0))
	var bg:=Geo.new(); bg.cyl("steel",Vector3.ZERO,0.42,0.42,0.015,Vector3(PI/2,0,0),false,32); for i in 16: var a:=TAU*i/16; bg.box("steel",Vector3(cos(a)*0.43,sin(a)*0.43,0),Vector3(0.06,0.05,0.016),Vector3(0,0,a+0.5),false)
	var bm:=MeshInstance3D.new(); bm.mesh=bg.mesh(); blade=Node3D.new(); blade.add_child(bm); blade.transform=x*Transform3D(Basis(),Vector3(0.35,0.92,-0.1)); n.add_child(blade)
	_act("mill",Vector3(1.4,1.1,1.1),x*Vector3(1.6,0.6,-1.3),func()->String: return "Säge anwerfen (24 Holz, sehr laut)" if state.saw!=World.day else "Säge: Tank leer bis morgen",func()->void: World.c_orte.rpc_id(1,"saw"),1.5)
	h.box("planks_in",Vector3(-3.8,0.45,-2.4),Vector3(1.6,0.9,0.7)); _note("mill",h,Vector3(-3.6,0.905,-2.35),0.3)
	_spot("mill",x*Vector3(-4.2,0.05,1.7),ry+PI/2,"box","wood"); _spot("mill",x*Vector3(4.2,0.05,1.2),ry-PI/2,"box","scrap"); _spot("mill",x*Vector3(-2.2,0.05,-2.55),ry,"box","food")
	for k in [Vector3(4.2,0.05,2.4)]: Places.barrel(h,k,"rust",false)
	h.prop("vice",Vector3(-4.35,0.90,-2.3),0.3,false,false); h.prop("saw",Vector3(-3.0,0.98,-2.2),1.3,false,false,1.0,Vector3(0,0,PI/2)); h.prop("toolbox",Vector3(-3.9,0.90,-2.55),0.1,false,false); h.prop("ladder",Vector3(4.35,0.05,0.0),PI/2,false,true,1.35); h.prop("jerrycan",Vector3(2.5,0.05,-0.75),0.7); h.prop("handtruck",Vector3(-4.5,0.05,0.2),PI/2+0.2); h.prop("spade",Vector3(-1.0,0.05,-2.93),0.0,false,false,1.1); h.prop("lamp",Vector3(0,3.45,0.4),0.0,false,false,0.9)
	var g:=Geo.new(); Places.merge(g,h,x); n.add_child(g.body()); _lamp("mill",x*Vector3(-3.8,2.6,-2.2),0.9,7.0)
func _plane()->void:
	var c:=World.story.flat(WANT.plane,14.0,6.0) as Vector2; World.story.clear_trees(c,12.0); var n:=_root("plane"); var o:=ter.at(c.x,c.y); pos.plane=o; var h:=Geo.new(81); var ry:=0.9
	# Rumpf: Ringe aus Blechen, vorne offen aufgerissen
	var hull:=func(z0:float,z1:float,r0:float,r1:float,xf:Transform3D,miss:Array)->void:
		var sg:=14; var ln:=z1-z0
		for i in sg:
			if miss.has(i): continue
			var a:=TAU*(i+0.5)/sg; var r:=(r0+r1)/2; var w:=TAU*r/sg*1.04; var b:=Basis(Vector3.BACK,a-PI/2)*Basis(Vector3.RIGHT,atan2(r1-r0,ln)); var t:=xf*Transform3D(b,Vector3(cos(a)*r,sin(a)*r,(z0+z1)/2)); h.box("green" if i%7==3 else "steel",t.origin,Vector3(w,0.05,ln*1.02),t.basis.get_euler(),i%2==0)
	var f:=Transform3D(Basis(Vector3.UP,ry)*Basis(Vector3.RIGHT,-0.06)*Basis(Vector3.BACK,0.22),o+Vector3(0,0.85,0)); hull.call(-3.6,0.0,1.35,1.35,f,[3]); hull.call(0.0,2.6,1.35,1.30,f,[2,3,4]); hull.call(-5.0,-3.6,0.9,1.35,f,[]); hull.call(-5.7,-5.0,0.35,0.9,f,[])
	for z in [-3.6,-1.8,0.0,2.6]: for i in 12: var a:=TAU*i/12; var t:=f*Transform3D(Basis(Vector3.BACK,a),Vector3(cos(a)*1.29,sin(a)*1.29,z)); h.box("darksteel",t.origin,Vector3(0.05,0.70,0.06),t.basis.get_euler(),false)
	h.box("darksteel",f*Vector3(0,-0.78,-0.5),Vector3(1.9,0.06,6.0),f.basis.get_euler()); for s in [-0.42,0.42]: h.box("glass",f*Vector3(s,0.55,-4.65),Vector3(0.55,0.45,0.05),(f.basis*Basis(Vector3.RIGHT,-0.7)).get_euler(),false)
	# Tragflaeche, eine ist abgerissen und steckt im Schnee
	var wx:=f*Transform3D(Basis(Vector3.BACK,-0.10),Vector3(-4.3,0.75,-1.0)); h.box("steel",wx.origin,Vector3(6.6,0.16,1.7),wx.basis.get_euler()); h.box("snowroof",wx*Vector3(0,0.12,0),Vector3(6.4,0.12,1.5),wx.basis.get_euler(),false); h.cyl("darksteel",wx*Vector3(0.6,-0.15,-0.9),0.42,0.5,1.5,(wx.basis*Basis(Vector3.RIGHT,PI/2)).get_euler(),true)
	for k in 3: var a:=TAU*k/3+0.4; var t:=wx*Transform3D(Basis(Vector3.BACK,a),Vector3(0.6,-0.15,-1.72)); h.box("black",t*Vector3(0,0.55,0),Vector3(0.16,1.1,0.04),(t.basis*Basis(Vector3.UP,0.4)).get_euler(),false)
	var q:=ter.at(c.x+6.0,c.y-5.0); h.box("steel",q+Vector3(0,1.7,0),Vector3(1.6,4.6,0.15),Vector3(0.35,1.2,0.25)); h.blob("snowroof",q+Vector3(0,-0.1,0),Vector3(3.0,0.9,2.0))
	# Heck
	var e:=Transform3D(Basis(Vector3.UP,ry+0.5)*Basis(Vector3.BACK,-0.5),ter.at(c.x+4.5,c.y+7.0,0.55)); hull.call(-1.5,1.2,1.2,0.75,e,[10,11]); hull.call(1.2,3.2,0.75,0.35,e,[]); h.box("steel",e*Vector3(0,1.5,2.7),Vector3(0.12,2.2,1.2),(e.basis*Basis(Vector3.RIGHT,-0.25)).get_euler()); h.box("redpaint",e*Vector3(0,2.0,2.75),Vector3(0.13,0.45,1.1),(e.basis*Basis(Vector3.RIGHT,-0.25)).get_euler(),false); h.box("steel",e*Vector3(0,0.5,2.8),Vector3(3.8,0.1,0.9),e.basis.get_euler())
	var r:=RandomNumberGenerator.new(); r.seed=12
	for i in 16: var p:=ter.at(c.x+r.randf_range(-9,9),c.y+r.randf_range(-8,9),0.05); h.box(["steel","darksteel","green"][i%3],p,Vector3(r.randf_range(0.2,0.9),0.05,r.randf_range(0.2,0.6)),Vector3(r.randf_range(-.6,.6),r.randf()*3,r.randf_range(-.6,.6)),false)
	for i in 5: h.blob("snowroof",f*Vector3(r.randf_range(-1.9,1.9),-0.85,r.randf_range(-5,3)),Vector3(2.0,0.8,1.8))
	var g:=Geo.new(); Places.merge(g,h,Transform3D()); for w in [["suitcase",-3.2,3.4,0.4,0.06,1.3],["suitcase",2.8,-2.6,2.0,0.0,0.1],["carton",-4.2,1.6,0.8,-0.04,0.0],["carton",4.4,2.9,2.6,-0.08,0.3],["lifejacket",-1.6,4.6,0.5,0.06,-1.45],["lifejacket",5.8,5.2,1.9,0.06,1.5],["medbox",-3.4,-1.4,0.9,0.0,0.05],["jerrycan",3.6,-0.8,0.3,0.08,1.45],["crate_mil",-5.4,3.4,0.7,-0.08,0.08]]: g.prop(w[0],ter.at(c.x+w[1],c.y+w[2],w[4]),w[3],true,w[0]=="crate_mil",1.0,Vector3(w[5],0,0))
	_note("plane",g,f*Vector3(0.35,-0.73,-2.6),ry); n.add_child(g.body())
	_spot("plane",f*Vector3(0,-0.72,-1.4),ry+PI/2,"boxi","air"); _spot("plane",ter.at(c.x-2.5,c.y+5.5),0.6,"box","air"); _spot("plane",ter.at(c.x+7.5,c.y+3.0),2.2,"sack","mil")
func _chapel()->void:
	var c:=World.story.flat(WANT.chapel,14.0,4.5) as Vector2; World.story.clear_trees(c,9.0); var n:=_root("chapel"); var ry:=2.4; var y:=_top(c,Vector2(2.9,4.6),ry)+0.15; var x:=Transform3D(Basis(Vector3.UP,ry),Vector3(c.x,y,c.y)); pos.chapel=x.origin; var h:=Geo.new(91); var W:=5.2; var D:=8.0; var H:=3.0
	h.box("concrete",Vector3(0,-0.9,0),Vector3(W+0.6,1.8,D+0.6)); h.box("concrete_floor",Vector3(0,0.004,0),Vector3(W-0.3,0.004,D-0.2),Vector3.ZERO,false); h.planks("floor",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.005,D/2)),W-0.3,D,true,0.24,0.02); _steps(h,2.4,D/2+0.3)
	for s in [-1.0,1.0]:
		# Laengswaende mit je drei schmalen Fenstern
		for k in 4: h.box("brick",Vector3(s*W/2,H/2,-D/2+1.0+k*2.0-0.0),Vector3(0.35,H,1.4))
		for k in 3: h.box("brick",Vector3(s*W/2,0.6,-2.0+k*2.0),Vector3(0.35,1.2,0.7)); h.box("brick",Vector3(s*W/2,H-0.25,-2.0+k*2.0),Vector3(0.35,0.5,0.7)); h.box("glass",Vector3(s*W/2,1.85,-2.0+k*2.0),Vector3(0.04,1.3,0.6)); h.box("beam",Vector3(s*W/2,1.85,-2.0+k*2.0),Vector3(0.06,1.3,0.05),Vector3.ZERO,false)
		h.box("brick",Vector3(s*1.65,H/2,D/2),Vector3(1.9,H,0.35))
	h.box("brick",Vector3(0,H/2,-D/2),Vector3(W,H,0.35)); h.box("brick",Vector3(0,H-0.35,D/2),Vector3(1.5,0.7,0.35))
	for z in [-D/2,D/2]: for i in 6: var hh:=2.4*(1.0-(i+0.5)/6.0); h.box("brick",Vector3(0,H+i*0.4+0.2,z),Vector3(W*hh/2.4,0.4,0.33),Vector3.ZERO,i<4)
	var r:=Geo.new(92); Places.gable(r,"planks_in",W+0.3,D,H,2.5)
	Places.merge(h,r,Transform3D())
	# Glockenturm ueber dem Eingang
	for sx in [-0.75,0.75]: for sz in [-0.75,0.75]: h.box("beam",Vector3(sx,6.3,D/2-0.9+sz),Vector3(0.18,2.2,0.18),Vector3.ZERO,false)
	h.box("planks",Vector3(0,5.3,D/2-0.9),Vector3(1.8,0.9,1.8)); for s in [-1.0,1.0]: h.box("snowroof",Vector3(s*0.55,7.75,D/2-0.9),Vector3(1.5,0.12,2.2),Vector3(0,0,-s*0.85),false)
	h.cyl("yellow",Vector3(0,6.5,D/2-0.9),0.16,0.42,0.62,Vector3.ZERO,false,20); h.cyl("darksteel",Vector3(0,6.9,D/2-0.9),0.03,0.03,0.4); h.cyl("beam",Vector3(0,8.75,D/2-0.9),0.03,0.03,1.3); h.box("beam",Vector3(0,8.95,D/2-0.9),Vector3(0.55,0.06,0.06),Vector3.ZERO,false)
	h.cyl("cloth",Vector3(1.9,2.4,D/2-0.7),0.015,0.015,3.2); _act("chapel",Vector3(0.5,1.6,0.5),x*Vector3(1.9,1.3,D/2-0.7),func()->String: return "Glocke läuten",func()->void: World.c_orte.rpc_id(1,"bell"),1.0)
	# Baenke, Altar, Gruft
	for k in 3: for s in [-1.0,1.0]:
		var bz:=-0.2+k*1.25; h.box("planks_in",Vector3(s*1.45,0.45,bz),Vector3(1.6,0.06,0.4)); h.box("planks_in",Vector3(s*1.45,0.75,bz+0.2),Vector3(1.6,0.5,0.05),Vector3.ZERO,false); for e in [-0.7,0.7]: h.box("beam",Vector3(s*1.45+e,0.22,bz),Vector3(0.07,0.44,0.36),Vector3.ZERO,false)
	h.box("black",Vector3(0,0.012,-2.9),Vector3(1.0,0.02,0.8),Vector3.ZERO,false); h.box("beam",Vector3(0,2.0,-D/2+0.24),Vector3(0.12,1.5,0.08),Vector3.ZERO,false); h.box("beam",Vector3(0,2.3,-D/2+0.24),Vector3(0.8,0.12,0.08),Vector3.ZERO,false)
	var ag:=Geo.new(); ag.box("concrete_in",Vector3(0,0.5,0),Vector3(1.5,1.0,0.85)); ag.box("cloth",Vector3(0,1.015,0),Vector3(0.6,0.03,0.9),Vector3.ZERO,false); ag.box("concrete_in",Vector3(0,1.02,0),Vector3(1.6,0.05,0.95),Vector3.ZERO,false); var hold:=Node3D.new(); hold.transform=x*Transform3D(Basis(),Vector3(0,0,-2.9)); n.add_child(hold); altar=ag.body(); hold.add_child(altar)
	for i in 6:
		var p:=Vector3(-2.0+i*0.8,0,-1.75); h.cyl("darksteel",p+Vector3(0,0.55,0),0.02,0.03,1.1); h.cyl("darksteel",p+Vector3(0,0.02,0),0.14,0.16,0.04); h.cyl("darksteel",p+Vector3(0,1.1,0),0.08,0.05,0.04); h.cyl("paper",p+Vector3(0,1.21,0),0.028,0.032,0.2)
		var fl:=Node3D.new(); fl.position=x*(p+Vector3(0,1.36,0)); var m:=MeshInstance3D.new(); var sm:=SphereMesh.new(); sm.radius=0.013; sm.height=0.075; m.mesh=sm; m.material_override=Mats.get_m("lamp_warm"); m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fl.add_child(m); var l:=OmniLight3D.new(); l.light_color=Color(1,0.62,0.28); l.light_energy=0.5; l.omni_range=4.5; l.distance_fade_enabled=true; l.distance_fade_begin=40; fl.add_child(l); n.add_child(fl); flames.append(fl)
		_act("chapel",Vector3(0.45,1.5,0.45),x*(p+Vector3(0,0.85,0)),func()->String: return "" if state.crypt else ("Kerze löschen" if (state.candles>>i)&1 else "Kerze anzünden"),func()->void: World.c_orte.rpc_id(1,"candle",i))
	_note("chapel",h,Vector3(1.45,0.485,1.05),0.3)
	_spot("chapel",x*Vector3(0,0.03,-2.9),ry,"boxi","crypt"); _spot("chapel",x*Vector3(-1.9,0.03,-3.3),ry,"boxi","cloth")
	h.prop("cabinet",Vector3(1.7,0.0,-3.5),0.0); h.prop("oillamp",Vector3(1.45,1.18,-3.5),0.0,false,false,0.7); h.prop("bucket",Vector3(-2.1,0,3.3),0.5)
	# Friedhof
	var rr:=RandomNumberGenerator.new(); rr.seed=5
	for i in 9:
		var q:=x*Vector3(-5.5-(i%3)*1.7,0,-2.5+(i/3)*2.3); q.y=ter.height(q.x,q.z); if i%2: h.box("concrete",x.affine_inverse()*(q+Vector3(0,0.35,0)),Vector3(0.55,0.95,0.14),Vector3(rr.randf_range(-.15,.15),rr.randf_range(-.2,.2),rr.randf_range(-.1,.1)))
		else: var u:=x.affine_inverse()*q; h.box("beam",u+Vector3(0,0.5,0),Vector3(0.09,1.2,0.07),Vector3(0,0,rr.randf_range(-.15,.15)),false); h.box("beam",u+Vector3(0,0.75,0),Vector3(0.6,0.09,0.06),Vector3(0,0,rr.randf_range(-.15,.15)),false)
		h.blob("snowroof",x.affine_inverse()*q+Vector3(0,-0.02,0.8),Vector3(0.9,0.4,1.7))
	var g:=Geo.new(); Places.merge(g,h,x); n.add_child(g.body())
func _ice()->void:
	var n:=_root("pier"); var g:=Geo.new(95)
	for p in [Vector2(-71,53),Vector2(-73.5,60),Vector2(-78,55)]:
		var o:=Vector3(p.x,ter.lake_y,p.y); var i:=holes.size(); holes.append(o); g.cyl("black",o+Vector3(0,0.012,0),0.32,0.32,0.012,Vector3.ZERO,false,20)
		for k in 9: var a:=TAU*k/9; g.blob("snowroof",o+Vector3(cos(a)*0.42,0.0,sin(a)*0.42),Vector3(0.28,0.16,0.24),a)
		g.box("planks_in",o+Vector3(0.95,0.32,0),Vector3(0.5,0.05,0.35)); for e in [-0.2,0.2]: g.box("beam",o+Vector3(0.95+e,0.15,0),Vector3(0.05,0.3,0.3),Vector3.ZERO,false)
		_beam(g,o+Vector3(0.6,0.0,0.35),o+Vector3(0.12,0.75,0.05),0.02); _act("pier",Vector3(0.95,0.7,0.95),o+Vector3(0,0.2,0),func()->String: return "Anschlag!" if fish.get("i",-1)==i and fish.win>0 else ("Leine einholen" if fish.get("i",-1)==i else "Eisangeln"),func()->void: _fish(i))
	n.add_child(g.body())

# ---------- Orte seit 0.9 ----------
func heat(p:Vector3)->float:
	# Der Steinkreis ist warm, solange das Polarlicht steht
	var ff:=finds.heat(p) if state.has("finds") else 0.0; if ff>0: return ff
	return 26.0*World.wx.aurora()*clampf(1.4-p.distance_to(pos.ring)/6.0,0.0,1.0) if pos.has("ring") and not state.get("off",[]).has("ring") else 0.0
static func deep(p:Vector3)->bool: return p.y<-40.0
func _mine()->void:
	var c:=World.story.flat(WANT2.mine,12.0,5.0) as Vector2; World.story.clear_trees(c,9.0); var n:=_root("mine"); var ry:=PI; var y:=_top(c,Vector2(3.2,3.2),ry)+0.1; var x:=Transform3D(Basis(Vector3.UP,ry),Vector3(c.x,y,c.y)); pos.mine=x.origin; var h:=Geo.new(101)
	# Foerderturm ueber einem Schachthaus
	h.box("concrete",Vector3(0,-0.9,0),Vector3(6.6,1.8,6.6)); _steps(h,2.6,3.3); h.box("concrete_floor",Vector3(0,0.004,0),Vector3(6.2,0.004,6.2),Vector3.ZERO,false)
	h.planks("planks",Transform3D(Basis(),Vector3(0,0,-3.0)),6.0,2.9,true,0.24,0.04,Rect2(),0.03); h.solid(Vector3(0,1.45,-3.0),Vector3(6.0,2.9,0.14))
	for s in [-1.0,1.0]: h.planks("planks",Transform3D(Basis(Vector3.UP,PI/2),Vector3(s*3.0,0,0)),6.0,2.9,true,0.24,0.04,Rect2(),0.05); h.solid(Vector3(s*3.0,1.45,0),Vector3(0.14,2.9,6.0)); h.planks("planks",Transform3D(Basis(),Vector3(s*2.15,0,3.0)),1.7,2.9,true,0.24,0.04); h.solid(Vector3(s*2.15,1.45,3.0),Vector3(1.7,2.9,0.14)); h.box("beam",Vector3(s*1.3,1.45,3.0),Vector3(0.16,2.9,0.2),Vector3.ZERO,false)
	h.box("beam",Vector3(0,2.85,3.0),Vector3(6.2,0.2,0.22),Vector3.ZERO,false); h.box("corr",Vector3(0,3.02,0),Vector3(6.6,0.08,6.6)); h.box("snowroof",Vector3(0,3.12,0),Vector3(6.4,0.16,6.4),Vector3.ZERO,false)
	for sx in [-1.0,1.0]: for sz in [-1.0,1.0]: _beam(h,Vector3(sx*1.9,3.0,sz*1.9),Vector3(sx*0.8,10.4,sz*0.8),0.22,"rust")
	for lv in 3: var w0:=lerpf(1.9,0.8,lv/3.0); var w1:=lerpf(1.9,0.8,(lv+1)/3.0); for k in 4: var b:=Basis(Vector3.UP,k*PI/2); _beam(h,Vector3(0,3.0+lv*2.47,0)+b*Vector3(-w0,0,w0),Vector3(0,3.0+(lv+1)*2.47,0)+b*Vector3(w1,0,w1),0.10,"rust"); _beam(h,Vector3(0,3.0+(lv+1)*2.47,0)+b*Vector3(-w1,0,w1),Vector3(0,3.0+(lv+1)*2.47,0)+b*Vector3(w1,0,w1),0.12,"rust")
	for s in [-0.45,0.45]: h.cyl("darksteel",Vector3(s,10.9,0),0.85,0.85,0.10,Vector3(0,0,PI/2),false,26); h.cyl("rust",Vector3(s,10.9,0),0.70,0.70,0.13,Vector3(0,0,PI/2),false,26); h.cyl("darksteel",Vector3(s,6.4,0.0),0.018,0.018,8.0)
	h.box("beam",Vector3(0,10.45,0),Vector3(2.0,0.2,2.0),Vector3.ZERO,false)
	# Schacht mit Leiter, Haspel
	h.box("black",Vector3(0,0.012,-0.8),Vector3(1.7,0.02,1.7),Vector3.ZERO,false); for s in [-1.0,1.0]: h.box("rust",Vector3(s*0.95,0.5,-0.8),Vector3(0.08,1.0,1.9)); h.box("beam",Vector3(s*0.26,0.75,-1.45),Vector3(0.07,1.6,0.07),Vector3.ZERO,false)
	h.box("rust",Vector3(0,0.5,-1.75),Vector3(1.9,1.0,0.08)); for i in 5: h.box("beam",Vector3(0,0.15+i*0.3,-1.45),Vector3(0.5,0.05,0.05),Vector3.ZERO,false)
	h.box("green",Vector3(-2.2,0.55,-2.2),Vector3(1.2,1.1,1.0)); h.cyl("darksteel",Vector3(-2.2,1.0,-1.5),0.32,0.32,0.8,Vector3(0,0,PI/2),false,18); Places.crate(h,Vector3(2.2,0,-2.3),0.8,0.3,false); h.prop("gasmask",Vector3(2.88,0.62,-1.0),-PI/2,false,false); h.prop("jerrycan",Vector3(-1.3,0,-2.6),0.2); h.prop("cask",Vector3(-2.4,0,-0.6),0.0); h.prop("torch6v",Vector3(2.4,0.83,1.05),0.8,false,false); h.prop("spade",Vector3(1.35,0,-2.88),0.0,false,false,1.1); h.box("planks_in",Vector3(2.4,0.8,0.6),Vector3(0.7,0.06,1.3)); h.box("beam",Vector3(2.4,0.4,0.6),Vector3(0.5,0.8,0.1),Vector3.ZERO,false)
	for i in 9: h.blob("rock",Vector3(-6.0+1.3*cos(i*2.4)*(i%3)*0.6,-0.7+0.28*(i%4),1.5+1.2*sin(i*2.4)*(i%3)*0.6),Vector3(1.9-0.1*i,1.5,1.7),i*1.3)
	h.blob("snowroof",Vector3(-6.0,-0.75,1.5),Vector3(5.2,1.2,4.8),0.4); h.solid(Vector3(-6.0,-0.6,1.5),Vector3(3.0,1.6,2.8)); h.box("rust",Vector3(4.4,-0.55,2.6),Vector3(1.0,0.7,1.6),Vector3(0.2,0.6,0.3))
	_note("mine",h,Vector3(2.35,0.84,0.5),0.3); _lamp("mine",x*Vector3(1.8,2.3,-1.4),0.9,6.5); var g:=Geo.new(); Places.merge(g,h,x); n.add_child(g.body()); _spot("mine",x*Vector3(-2.3,0.02,1.7),ry+PI/2,"box","food")
	# Notiz und Schacht liegen im gedrehten Haus
	for a in acts.mine.get_children(): a.position=x*a.position
	mine=Mine.new(); n.add_child(mine); mine.setup(self,x*Vector3(0,0.1,1.4)); _act("mine",Vector3(1.7,1.3,1.7),x*Vector3(0,0.6,-0.8),func()->String: return "In den Schacht steigen",func()->void: mine.enter(true),0.6)
## Horchposten: kleiner Betonbau mit Luke, daneben der Mast mit den Schuesseln
func _post()->void:
	var c:=World.story.flat(WANT3.post,12.0,3.5) as Vector2; World.story.clear_trees(c,7.0); var n:=_root("post"); var ry:=-PI/2; var y:=_top(c,Vector2(2.2,2.2),ry)+0.1; var x:=Transform3D(Basis(Vector3.UP,ry),Vector3(c.x,y,c.y)); pos.post=x.origin; var h:=Geo.new(141)
	h.box("concrete",Vector3(0,-0.9,0),Vector3(4.2,1.8,4.2)); _steps(h,1.6,2.1); h.box("concrete",Vector3(0,1.2,-2.0),Vector3(4.2,2.4,0.3)); for s in [-1.0,1.0]: h.box("concrete",Vector3(s*1.95,1.2,0),Vector3(0.3,2.4,4.2)); h.box("concrete",Vector3(s*1.35,1.2,2.0),Vector3(1.1,2.4,0.3))
	h.box("concrete",Vector3(0,2.3,2.0),Vector3(1.8,0.3,0.3),Vector3.ZERO,false); h.box("concrete",Vector3(0,2.52,0),Vector3(4.6,0.25,4.6)); h.box("snowroof",Vector3(0,2.74,0),Vector3(4.4,0.22,4.4),Vector3.ZERO,false); h.blob("snowroof",Vector3(-3.1,-0.4,-0.4),Vector3(2.0,2.4,4.6),0.1); h.blob("snowroof",Vector3(0.2,-0.4,-3.2),Vector3(4.8,2.2,1.9),0.0)
	h.box("darksteel",Vector3(0,0.03,-0.7),Vector3(1.3,0.06,1.3)); h.cyl("yellow",Vector3(0,0.12,-0.7),0.26,0.26,0.05,Vector3.ZERO,false,20); h.cyl("darksteel",Vector3(0,0.09,-0.7),0.05,0.05,0.12); h.box("planks_in",Vector3(1.45,0.95,-0.9),Vector3(0.6,0.05,1.2)); h.box("darksteel",Vector3(1.6,0.8,-0.9),Vector3(0.3,0.3,0.06),Vector3.ZERO,false)
	# Mast mit zwei Schuesseln und Abspannung
	var m:=Vector3(3.9,-0.6,-1.2); for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(0,1)]: _beam(h,m+Vector3(s.x*0.55,0,s.y*0.5),m+Vector3(s.x*0.16,10.5,s.y*0.15),0.09,"rust")
	for i in 9: for k in 3: var a:=[Vector2(-1,-1),Vector2(1,-1),Vector2(0,1)]; var w0:=lerpf(0.5,0.16,i/9.0); var w1:=lerpf(0.5,0.16,(i+1)/9.0); _beam(h,m+Vector3(a[k].x*w0,i*1.15,a[k].y*w0),m+Vector3(a[(k+1)%3].x*w1,(i+1)*1.15,a[(k+1)%3].y*w1),0.035,"rust")
	for e in [[7.4,0.0,1.1],[9.4,2.2,0.8]]: var b:=Basis(Vector3.UP,e[1]); h.cyl("corr",m+Vector3(0,e[0],0)+b*Vector3(0,0,0.55),e[2]*0.25,e[2],e[2]*0.38,(b*Basis(Vector3.RIGHT,PI/2)).get_euler(),false,22); h.cyl("darksteel",m+Vector3(0,e[0],0)+b*Vector3(0,0,0.95),0.03,0.03,0.8,(b*Basis(Vector3.RIGHT,PI/2)).get_euler())
	for k in 3: var a:=TAU*k/3+0.5; _beam(h,m+Vector3(0,9.6,0),m+Vector3(cos(a)*4.6,-0.4,sin(a)*4.6),0.018,"darksteel")
	h.solid(m+Vector3(0,1.5,0),Vector3(0.9,3.0,0.9)); h.cyl("lamp_red",m+Vector3(0,10.7,0),0.07,0.07,0.14)
	h.prop("stool",Vector3(0.95,0.0,-1.45),0.4); h.prop("rack",Vector3(-1.45,0.0,1.2),PI/2,false,true,0.95); h.prop("carton",Vector3(-1.45,0.62,1.2),1.4,false,false,0.8); h.prop("jerrycan",Vector3(-1.5,0,-1.6),0.3)
	_note("post",h,Vector3(1.4,0.98,-0.8),0.3); for a in acts.post.get_children(): a.position=x*a.position
	var g:=Geo.new(); Places.merge(g,h,x); n.add_child(g.body()); _lamp("post",x*Vector3(-1.2,2.1,-1.0),0.7,5.0)
	post=Post.new(); n.add_child(post); post.setup(self,x*Vector3(0,0.15,1.0)); _act("post",Vector3(1.3,0.7,1.3),x*Vector3(0,0.3,-0.7),func()->String: return "Durch die Luke steigen",func()->void: post.enter(true),0.6)
func _bus()->void:
	var c:=World.story.flat(WANT2.bus,6.0,3.5) as Vector2; World.story.clear_trees(c,7.0); var n:=_root("bus"); var o:=ter.at(c.x,c.y); pos.bus=o; var ry:=0.75; var h:=Geo.new(111); var x:=Transform3D(Basis(Vector3.UP,ry)*Basis(Vector3.BACK,0.07)*Basis(Vector3.RIGHT,0.03),o+Vector3(0,0.55,0)); var L:=9.0
	h.box("darksteel",Vector3(0,0.0,0),Vector3(2.4,0.16,L)); h.box("plate",Vector3(0,0.09,0),Vector3(2.3,0.02,L-0.1),Vector3.ZERO,false); h.box("yellow",Vector3(0,2.42,0),Vector3(2.5,0.10,L)); h.box("snowroof",Vector3(0,2.55,0),Vector3(2.4,0.22,L-0.1),Vector3.ZERO,false)
	h.box("yellow",Vector3(1.22,0.48,0),Vector3(0.06,0.95,L)); h.box("yellow",Vector3(-1.22,0.48,-1.1),Vector3(0.06,0.95,L-2.2)); h.box("yellow",Vector3(-1.22,0.48,4.35),Vector3(0.06,0.95,0.3))
	for s in [-1.0,1.0]:
		h.box("yellow",Vector3(s*1.22,2.22,0),Vector3(0.06,0.32,L),Vector3.ZERO,false); h.box("redpaint",Vector3(s*1.255,0.80,-1.1),Vector3(0.012,0.10,L-2.3),Vector3.ZERO,false)
		for i in 7:
			var z:=-4.45+i*1.37; if s<0 and i==5: continue
			h.box("darksteel",Vector3(s*1.22,1.52,z),Vector3(0.07,1.12,0.09),Vector3.ZERO,false); if i<6 and not (s<0 and i>=4) and i!=2: h.box("glass",Vector3(s*1.22,1.5,z+0.68),Vector3(0.015,1.05,1.25),Vector3.ZERO,false)
		h.solid(Vector3(s*1.22,1.6,-1.2 if s<0 else 0.0),Vector3(0.08,1.3,6.6 if s<0 else L))
		for z in [-2.9,2.6]: h.cyl("black",Vector3(s*1.05,-0.12,z),0.46,0.46,0.28,Vector3(0,0,PI/2),false,20); h.cyl("rust",Vector3(s*1.2,-0.12,z),0.22,0.24,0.03,Vector3(0,0,PI/2))
	h.box("yellow",Vector3(0,1.2,-4.48),Vector3(2.45,2.35,0.07)); h.box("yellow",Vector3(0,0.5,4.48),Vector3(2.45,1.0,0.07)); h.box("glass",Vector3(0,1.62,4.48),Vector3(2.3,1.2,0.02)); h.box("black",Vector3(0,2.28,4.50),Vector3(1.5,0.24,0.06),Vector3.ZERO,false); for s in [-0.8,0.8]: h.cyl("darksteel",Vector3(s,0.45,4.53),0.13,0.13,0.05,Vector3(PI/2,0,0))
	for i in 5: for s in [-1.0,1.0]:
		if s<0 and i==4: continue
		var z:=-3.6+i*1.25; h.box("cloth",Vector3(s*0.72,0.48,z),Vector3(0.82,0.12,0.45)); h.box("cloth",Vector3(s*0.72,0.85,z-0.24),Vector3(0.82,0.72,0.09),Vector3(-0.1,0,0),false); h.box("darksteel",Vector3(s*0.72,0.25,z),Vector3(0.6,0.35,0.06),Vector3.ZERO,false)
	h.box("cloth",Vector3(0.62,0.50,3.2),Vector3(0.6,0.12,0.5)); h.box("darksteel",Vector3(0.62,0.95,4.0),Vector3(0.9,0.5,0.3)); h.cyl("black",Vector3(0.62,1.22,3.72),0.21,0.21,0.03,Vector3(1.0,0,0),false,20)
	h.prop("suitcase",Vector3(0.75,1.06,-3.6),0.1,false,false,0.8); h.prop("suitcase",Vector3(-0.75,0.55,0.15),1.4,false,false,0.8); h.prop("carton",Vector3(-0.72,0.55,-2.35),0.4,false,false,0.8)
	# Trittstufe zur offenen Tuer vorne links
	h.box("snowroof",Vector3(-1.75,-0.35,3.45),Vector3(1.1,0.34,1.5)); h.solid(Vector3(-2.3,-0.55,3.45),Vector3(1.0,0.34,1.5))
	h.blob("snowroof",Vector3(1.6,-0.5,-1.5),Vector3(1.6,1.3,6.5)); h.blob("snowroof",Vector3(0.2,-0.5,5.1),Vector3(3.0,1.2,1.6)); h.blob("snowroof",Vector3(-1.6,-0.6,-3.2),Vector3(1.4,1.1,3.4))
	var g:=Geo.new(); Places.merge(g,h,x); _note("bus",g,x*Vector3(-0.72,0.56,-1.05),ry); n.add_child(g.body()); _spot("bus",x*Vector3(0.0,0.10,-4.0),ry,"boxi","cloth"); _spot("bus",x*Vector3(0.72,0.55,0.18),ry+0.3,"sack","food")
func _stand()->void:
	var c:=World.story.flat(WANT2.stand,8.0,2.0) as Vector2; World.story.clear_trees(c,4.5); var n:=_root("stand"); var o:=Vector3(c.x,ter.height(c.x,c.y),c.y); pos.stand=o; var g:=Geo.new(121); var H:=3.6
	for sx in [-1.0,1.0]: for sz in [-1.0,1.0]: _beam(g,o+Vector3(sx*1.15,-0.6,sz*1.15),o+Vector3(sx*0.9,H,sz*0.9),0.15,"bark")
	for k in 4: var b:=Basis(Vector3.UP,k*PI/2); _beam(g,o+b*Vector3(-1.1,0.4,1.1),o+b*Vector3(0.95,H-0.3,0.95),0.08,"bark"); g.planks("planks",Transform3D(b,o+Vector3(0,H,0)+b*Vector3(0,0,0.95)),1.9,1.0,false,0.2,0.03,Rect2(-0.4,0.0,0.8,1.0) if k==0 else Rect2()); g.box("beam",o+Vector3(0.95,H+1.0,0.95).rotated(Vector3.UP,k*PI/2)-Vector3(0,H+1.0,0)*0.0+Vector3.ZERO,Vector3(0.09,2.0,0.09),Vector3.ZERO,false)
	for k in 4: var b:=Basis(Vector3.UP,k*PI/2); if k>0: g.solid(o+Vector3(0,H+0.5,0)+b*Vector3(0,0,0.97),Vector3(1.9,1.0,0.08),Vector3(0,k*PI/2,0))
	for s in [-1.0,1.0]: g.solid(o+Vector3(s*0.7,H+0.5,0.97),Vector3(0.55,1.0,0.08))
	g.planks("planks_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),o+Vector3(0,H,1.0)),2.0,2.0,true,0.2,0.05); g.solid(o+Vector3(0,H-0.03,0),Vector3(2.0,0.12,2.0)); g.box("planks",o+Vector3(0,H+2.1,0),Vector3(2.4,0.06,2.5),Vector3(0.14,0,0)); g.box("snowroof",o+Vector3(0,H+2.2,0),Vector3(2.4,0.14,2.45),Vector3(0.14,0,0),false); g.box("planks_in",o+Vector3(0,H+0.42,-0.7),Vector3(1.7,0.05,0.32))
	for s in [-0.24,0.24]: _beam(g,o+Vector3(s,-0.3,2.0),o+Vector3(s,H+0.9,1.10),0.06,"bark")
	for i in 11: g.box("beam",o+Vector3(0,0.15+i*0.33,1.92-i*0.066),Vector3(0.48,0.045,0.045),Vector3.ZERO,false)
	var top:=o+Vector3(0,H+0.12,0.3); var foot:=o+Vector3(0,0,2.9); foot.y=ter.height(foot.x,foot.z)+0.1
	_act("stand",Vector3(0.9,2.2,0.6),o+Vector3(0,1.1,2.0),func()->String: return "Hochklettern",func()->void: World.local.climb(top)); _act("stand",Vector3(0.8,0.7,0.4),o+Vector3(0,H+0.35,1.0),func()->String: return "Hinunterklettern",func()->void: World.local.climb(foot))
	_note("stand",g,o+Vector3(-0.3,H+0.452,-0.68),0.2); n.add_child(g.body()); _spot("stand",o+Vector3(0.62,H+0.04,-0.15),-PI/2,"sack","mil")
func _ring()->void:
	var c:=World.story.flat(WANT2.ring,12.0,5.0) as Vector2; World.story.clear_trees(c,7.5); var n:=_root("ring"); var o:=ter.at(c.x,c.y); pos.ring=o; var g:=Geo.new(131); var r:=RandomNumberGenerator.new(); r.seed=31
	for i in 9:
		var a:=TAU*i/9; var q:=ter.at(c.x+cos(a)*4.6,c.y+sin(a)*4.6); var hh:=r.randf_range(1.7,2.7) if i!=2 else 3.3; if i==6: g.box("rock",q+Vector3(0,0.2,0),Vector3(0.8,0.6,2.4),Vector3(0.1,a,0.2)); g.blob("snowroof",q+Vector3(0,0.3,0),Vector3(1.0,0.7,2.4),a); continue
		var tl:=Vector3(r.randf_range(-.09,.09),-a,r.randf_range(-.09,.09)); g.cyl("rock",q+Vector3(0,hh/2-0.3,0),0.34,0.60,hh+0.6,tl,true,7); for k in 3: g.blob("rock",q+Vector3(r.randf_range(-.12,.12),hh*(0.2+0.3*k),r.randf_range(-.22,.22)),Vector3(0.85-0.12*k,hh*0.55,1.15-0.18*k),-a+k*0.5)
		g.blob("snowroof",q+Vector3(0,hh,0),Vector3(0.62,0.20,0.72),-a); g.blob("snowroof",q,Vector3(1.7,0.55,1.9),a)
		var l:=OmniLight3D.new(); l.light_color=Color(0.35,0.95,0.70); l.omni_range=4.0; l.light_energy=0.0; l.visible=false; l.position=q.lerp(o,0.22)+Vector3(0,0.9,0); l.distance_fade_enabled=true; l.distance_fade_begin=70; n.add_child(l); stones.append(l)
	g.box("rock",o+Vector3(0,0.25,0),Vector3(1.6,0.7,1.1),Vector3(0.03,0.4,0.02)); g.blob("snowroof",o+Vector3(-0.4,0.56,0.2),Vector3(0.9,0.2,0.7)); var big:=ter.at(c.x+cos(TAU*2/9)*4.6,c.y+sin(TAU*2/9)*4.6)
	_act("ring",Vector3(1.4,2.2,1.4),big+Vector3(0,1.2,0),func()->String: return "Lesen: "+NOTES.ring[0],func()->void: World.story.journal.note(NOTES.ring[0],NOTES.ring[1])); n.add_child(g.body()); _spot("ring",o+Vector3(0.15,0.60,-0.05),0.6,"sack","mil")
## Wegweiser an den Gabelungen der Wege
const SIGNS:=[[Vector2(2.6,31.5),[["Alter Hof",Vector2(96,92)],["Relaisstation 7",Vector2(48,-48)],["Bergwerk",Vector2(-10,150)]]],[Vector2(24.8,-8.0),[["Relaisstation 7",Vector2(48,-48)],["Militärlager",Vector2(-22,-44)],["Hütte",Vector2(0,28)]]],[Vector2(37.0,60.0),[["Alter Hof",Vector2(66,78)],["Hütte",Vector2(4,30)],["Sägewerk",Vector2(31,114)]]],[Vector2(-56.0,-75.0),[["Militärlager",Vector2(-78,-90)],["Hütte",Vector2(-22,-44)]]]]
func _signs()->void:
	var g:=Geo.new(141)
	for s in SIGNS:
		var o:=ter.at(s[0].x,s[0].y); g.box("beam",o+Vector3(0,1.15,0),Vector3(0.13,2.5,0.13),Vector3(0.03,0.2,0.02)); g.box("snowroof",o+Vector3(0,2.42,0),Vector3(0.18,0.07,0.18),Vector3(0,0.2,0),false); g.blob("snowroof",o+Vector3(0,-0.04,0),Vector3(0.9,0.4,0.9))
		for i in s[1].size():
			var d:Vector2=(s[1][i][1]-s[0]).normalized(); var ry:=atan2(-d.y,d.x); var b:=Basis(Vector3.UP,ry); var q:=o+Vector3(0,2.12-i*0.33,0)+b*Vector3(0.55,0,0.085); g.box("newwood_h",q,Vector3(1.25,0.26,0.035),Vector3(0,ry,0),false); g.box("newwood_h",q+b*Vector3(0.62,0,0),Vector3(0.184,0.184,0.034),Vector3(0,ry,PI/4),false); g.box("snowroof",q+Vector3(0,0.14,0),Vector3(1.25,0.03,0.05),Vector3(0,ry,0),false)
			for k in 2:
				var l:=Label3D.new(); l.text=s[1][i][0]; l.font=Ui.head; l.font_size=64; l.pixel_size=0.0026; l.modulate=Color(0.93,0.90,0.82); l.outline_size=10; l.outline_modulate=Color(0.05,0.04,0.03,0.6); l.shaded=true; l.visibility_range_end=32.0; l.transform=Transform3D(b*Basis(Vector3.UP,PI*k),q+b*Vector3(0,0,0.026 if k==0 else -0.026)); add_child(l)
	add_child(g.body())
