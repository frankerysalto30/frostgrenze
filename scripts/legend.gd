class_name Legend
extends Node3D
## Jagd auf Legenden: drei besondere Tiere, eines nach dem anderen. Spuren lesen, dem Pfad folgen, stellen. Stand: Story.state.leg
## Das Verhalten der Tiere steht in enemy.gd (boss = king, stag, digger). Trophaeen haengen in der Huette und helfen allen, auch in spaeteren Wintern.
const FRESH:={"leg":{"done":[],"id":"","step":0,"x":0.0,"z":0.0,"day":2,"n":0}}
const STEPS:=3
const FIRST:=4
const PAY:=6
## Kennung -> [Name, Trophaee, Wirkung, Spurtext, Rat]
const DEFS:={
	"king":["Der Graue König","Fangzahn des Königs","Wölfe verletzen euch ein Drittel weniger","Pfotenabdrücke, so breit wie eine Hand. Daneben kleinere, viele.","NORDSTERN: Der alte Leitwolf. Solange sein Rudel steht, kommt ihr kaum an ihn heran. Erst die anderen, dann er. Feuer fürchtet er nicht."],
	"stag":["Der Eishirsch","Geweih aus Eis","Rennen kostet ein Viertel weniger Ausdauer","Tiefe Hufspuren, schnurgerade. Ein Baum daneben ist gesplittert.","NORDSTERN: Der rennt alles über den Haufen. Stellt euch vor einen Baum oder Felsen und springt im letzten Moment zur Seite."],
	"digger":["Der Gräber","Klaue des Gräbers","Ihr spürt Lauerer schon von Weitem","Der Schnee ist aufgewühlt, als wäre etwas darunter geschwommen.","NORDSTERN: Er ist blind und hört nur eure Schritte. Wer stillsteht, den findet er nicht. Einer lockt, die anderen schießen, sobald er oben ist."]}
var S:Story
var node:Node3D
var act:Act
var made:=""
var beast:=0
var wall:Node3D
var gone_t:=0.0
func st()->Dictionary: return S.state.get("leg",FRESH.leg)
func has(id:String)->bool: return st().done.has(id)
func on()->bool: return st().id!=""
func at()->Vector3: return S.ter.at(st().x,st().z)
# ---------- Host ----------
func tick(d:float)->void:
	var s:=st(); var h:float=World.wx.hour
	if s.id=="":
		if (Game.args.has("nospawn") and not Game.args.has("story")) or S.state.heard<1 or World.day<FIRST or World.day-s.day<2 or h<8.5 or h>13.0 or World.storm_left>0: return
		var l:=DEFS.keys().filter(func(k:String)->bool: return not s.done.has(k)); if l.is_empty(): l=DEFS.keys()
		start(l[randi()%l.size()]); return
	if s.step<STEPS:
		if World.day>s.day+1 and h>8.0: s.id=""; s.day=World.day-1; S.push("legoff",null)
		return
	# Am Ende der Spur: das Tier wartet, bis jemand kommt
	if World.enemies.has(beast) and not World.enemies[beast].dead:
		var e:Enemy=World.enemies[beast]; var near:=1e9; for p:Player in World.players.values(): near=minf(near,p.position.distance_to(e.position))
		gone_t=gone_t+d if near>85.0 else 0.0
		if gone_t>25.0: World.s_egone.rpc(beast); beast=0; s.day=World.day; S.push("legrest",null)
		return
	if World.players.values().any(func(p:Player)->bool: return not p.downed and p.position.distance_to(at())<42.0): rise()
func start(id:String)->void:
	var c:=Drop.place(Vector2.ZERO,42,95,22.0); if c==Vector2.INF: return
	S.state.leg={"done":st().done,"id":id,"step":0,"x":c.x,"z":c.y,"day":World.day,"n":st().n}; S.push("leg",null)
func rise()->void:
	var id:String=st().id; var e:=World.spawn_enemy(at(),Vector3.ZERO,id); beast=e.id; gone_t=0.0; e.hp*=1.0+0.45*(World.players.size()-1); e.full=e.hp
	if id=="king": wolves(at(),2+World.players.size(),3.0,9.0,Vector3.ZERO)
	if id=="digger": World.e_anim.rpc(e.id,"!dig")
	S.push("legrise",null)
## Rudel dicht um den Leitwolf, auch wenn Spieler in der Naehe sind
static func wolves(p:Vector3,n:int,rmin:float,rmax:float,to:Vector3)->void:
	for i in n:
		for tr in 20:
			var a:=randf()*TAU; var q:=World.ter.at(p.x+cos(a)*randf_range(rmin,rmax),p.z+sin(a)*randf_range(rmin,rmax),0.2)
			if World.forest.free_spot(Vector2(q.x,q.z),-3.0) and not World.players.values().any(func(x:Player)->bool: return x.position.distance_to(q)<9.0): World.spawn_enemy(q,to,"wolf"); break
func fell(e:Enemy)->void:
	if e.boss=="" or st().id!=e.boss: return
	var s:=st(); var neu:bool=not s.done.has(e.boss); if neu: s.done.append(e.boss)
	S.state.coins+=PAY; var a:=Bag.empty(Bag.BOX); var f:=World.players.size(); for x in [["meat",4+2*f],["cloth",8+4*f],["steel",3+f],["ammo",16+8*f],["meal",f]]: Bag.add(a,x[0],x[1])
	World._sack(a,S.ter.at(e.position.x+0.8,e.position.z,0.05)); var id:=e.boss; beast=0; s.id=""; s.day=World.day; s.step=0; s.n+=1; S.push("legdone",[id,neu])
func ask(w:String,_v:Variant)->bool:
	if w!="trace": return false
	var s:=st(); if s.id=="" or s.step>=STEPS: return true
	var o:=Vector2(s.x,s.z); var c:=Drop.place(o,34,58,16.0); for i in 12: if c==Vector2.INF or c.length()>125.0: c=Drop.place(o,34,58,16.0)
	if c==Vector2.INF: c=o*0.5
	s.ox=s.x; s.oz=s.z; s.x=c.x; s.z=c.y; s.step+=1; S.push("trace",null); return true
# ---------- Alle ----------
func where()->String:
	var s:=st(); if not s.has("ox"): return ""
	var v:=Vector2(s.x-s.ox,s.z-s.oz); return "%s, etwa %d m weiter"%[["Osten","Südosten","Süden","Südwesten","Westen","Nordwesten","Norden","Nordosten"][posmod(int(round(v.angle()/(TAU/8))),8)],roundi(v.length()/5.0)*5]
func goals()->Array:
	if not on(): return []
	var s:=st(); if s.step==0: return [["Frische Spur: seht nach, was da unterwegs ist",false]]
	return [["%s: Spur nach %s"%[DEFS[s.id][0],where()] if s.step<STEPS or not World.enemies.values().any(func(e:Enemy)->bool: return e.boss==s.id) else "Erlegt: %s"%DEFS[s.id][0],false]]
func marks()->Array:
	var o:=[]; var p:=World.local
	if on() and p:
		if st().step==0 or (st().step<STEPS and p.position.distance_to(at())<20.0): o.append([at()+Vector3(0,1.4,0),Color(0.95,0.80,0.52),"Spur"])
	if has("digger") and p: for e:Enemy in World.enemies.values(): if e.kind=="lurk" and e.sleep and not e.dead and e.position.distance_to(p.position)<32.0: o.append([e.position+Vector3(0,1.0,0),Color(0.55,0.85,1.0),"Lauerer"])
	return o
func event(ev:String,v:Variant)->void:
	var hud:=World.hud
	match ev:
		"leg": S.journal.say(["NORDSTERN: Durchs Fernrohr sehen wir eine Spur bei euch im Tal, die zu keinem Tier passt, das wir kennen. Seht ihr nach?"])
		"trace":
			Sfx.at("snow1",at() if not st().has("ox") else S.ter.at(st().ox,st().oz),-6,20,0.8)
			if st().step==1: S.journal.say([DEFS[st().id][3],DEFS[st().id][4]])
			hud.msg("Die Spur führt nach %s."%where(),7)
		"legrise": hud.msg(DEFS[st().id][0],5); Sfx.at("growl1",at()+Vector3(0,2,0),6,140,0.45)
		"legrest": hud.msg("%s hat sich zurückgezogen. Er bleibt in der Nähe seiner letzten Spur."%DEFS[st().id][0],5)
		"legoff": hud.msg("Die Spur ist zugeschneit. Es wird eine neue geben.",5)
		"legdone":
			hud.msg("%s ist erlegt! +%d Marken."%[DEFS[v[0]][0],PAY],7); Sfx.ui("power",-10,0.6)
			if v[1]: S.journal.say(["Die Trophäe hängt jetzt in der Hütte: %s. %s."%[DEFS[v[0]][1],DEFS[v[0]][2]]])
func refresh()->void:
	if S.state.is_empty() or S.ter==null: return
	var s:=st(); var key:="" if s.id=="" or s.step>=STEPS else "%s%d%.1f"%[s.id,s.step,s.x]
	if key!=made:
		made=key; if node: node.queue_free(); node=null; act=null
		if key!="": _trace(s)
	_wall()
## Fussabdruecke im Schnee und ein Fund, der verraet, wer hier war
func _trace(s:Dictionary)->void:
	node=Node3D.new(); node.position=at(); add_child(node); var g:=Geo.new(int(absf(s.x)*7)+s.step); var r:=RandomNumberGenerator.new(); r.seed=int(s.x*13+s.z); var a:=r.randf()*TAU; var dir:=Vector3(cos(a),0,sin(a)); var sd:=Vector3(-dir.z,0,dir.x)
	for i in 14:
		var q:=dir*(i*0.75-5.0)+sd*(0.22 if i%2 else -0.22); q.y=S.ter.height(node.position.x+q.x,node.position.z+q.z)-node.position.y
		if s.id=="digger": g.blob("snowroof",q+sd*(0.35 if i%2 else -0.35),Vector3(0.9,0.42,0.7),i*0.7)
		else:
			var nn:=S.ter.normal(node.position.x+q.x,node.position.z+q.z); var tilt:=Vector3(nn.z,0,-nn.x); q.y+=0.006
			if s.id=="king": g.cyl("black",q,0.075,0.075,0.01,tilt,false,9); for k in 3: g.cyl("black",q+dir*0.12+sd*(0.07*(k-1))+nn*0.002-dir*0.03*absf(k-1.0),0.027,0.027,0.01,tilt,false,7)
			else: for k in [-1.0,1.0]: g.box("black",q+sd*0.045*k,Vector3(0.06,0.01,0.15),Vector3(tilt.x,atan2(dir.x,dir.z)+0.12*k,tilt.z),false)
	if s.id=="king":
		for k in 4: g.cyl("paper",Vector3(0.2+0.13*k,0.07,0.1*k),0.012,0.016,0.42,Vector3(PI/2,0.5*k,0.2),false,7)
		g.blob("cloth",Vector3(0.1,0.04,0.35),Vector3(0.6,0.2,0.4),0.4)
	elif s.id=="stag": for k in 6: g.box("beam",Vector3(r.randf_range(-.7,.7),0.05,r.randf_range(-.7,.7)),Vector3(0.05,0.04,r.randf_range(0.3,0.7)),Vector3(0.1,r.randf()*3,0.15),false)
	var m:=MeshInstance3D.new(); m.mesh=g.mesh(); node.add_child(m)
	if s.id!="king": for k in 4: var c:=MeshInstance3D.new(); var p:=PrismMesh.new(); p.size=Vector3(0.07,0.30+0.06*k,0.06); c.mesh=p; c.material_override=Enemy.ice(); c.position=Vector3(-0.3+0.2*k,0.12,0.2-0.13*k); c.rotation=Vector3(0.5*k-0.6,k,0.4*k-0.5); node.add_child(c)
	act=Act.make(Vector3(1.6,0.8,1.6),Vector3(0,0.35,0),func()->String: return "Spur lesen",func()->void: World.c_story.rpc_id(1,"trace",null),1.4); node.add_child(act)
## Trophaeen an der Rueckwand der Huette
const WALL:=Vector3(-2.35,2.05,17.62)
func _wall()->void:
	var k:=",".join(st().done); if wall and wall.get_meta("k")==k: return
	if wall: wall.queue_free()
	wall=Node3D.new(); wall.set_meta("k",k); add_child(wall); wall.position=Vector3(WALL.x,S.ter.pad_y["cabin"]+0.18+WALL.y-0.18,WALL.z)
	for i in st().done.size():
		var id:String=st().done[i]; var n:=Node3D.new(); n.position=Vector3(0.72*i,0,0); wall.add_child(n); var g:=Geo.new(3+i); g.box("planks",Vector3.ZERO,Vector3(0.34,0.42,0.04),Vector3.ZERO,false)
		if id=="king": for s in [-1.0,1.0]: g.cyl("paper",Vector3(0.07*s,-0.02,0.05),0.004,0.026,0.24,Vector3(PI,0,0.18*s),false,10)
		if id=="king": g.cyl("cloth",Vector3(0,0.12,0.05),0.03,0.03,0.24,Vector3(0,0,PI/2),false,9)
		if id=="digger": for q in 3: g.cyl("black",Vector3(-0.08+0.08*q,-0.02+0.03*(q%2),0.07),0.005,0.028,0.30,Vector3(PI+0.35,0,0.12*(1-q)),false,9)
		var m:=MeshInstance3D.new(); m.mesh=g.mesh(); n.add_child(m)
		if id=="stag":
			for s in [-1.0,1.0]:
				for q in 4: var c:=MeshInstance3D.new(); var p:=PrismMesh.new(); p.size=Vector3(0.045,0.34-0.05*q,0.04); c.mesh=p; c.material_override=Enemy.ice(); c.position=Vector3(s*(0.08+0.085*q),0.08+0.07*q,0.07+0.02*q); c.rotation=Vector3(0.25,0,-s*(0.7-0.16*q)); n.add_child(c)
			var l:=OmniLight3D.new(); l.light_color=Color(0.5,0.85,1.0); l.light_energy=0.25; l.omni_range=1.6; l.position=Vector3(0,0.2,0.3); n.add_child(l)
