class_name Jobs
extends Node3D
## Auftraege ueber Funk, Marken und Raenge, dazu Juri der Haendler. Stand (job, jday, coins, jobs, ups, trade) liegt in Story.state beim Host.
## Marken gehoeren allen zusammen. Jeden Morgen kommt ein Auftrag, er gilt zwei Tage. Juri haelt alle drei Tage an der Huette.
const FRESH:={"job":{},"jday":0,"jlast":"","coins":0,"jobs":0,"ups":[],"trade":{"day":0,"x":0.0,"z":0.0,"on":false,"sold":0}}
## Kennung -> [ab Tag, Menge, Marken, Ziel, Funkspruch]
const DEFS:={
	"husk":[1,5,3,"Schaltet %d Erfrorene aus","Auf der Straße wird es eng. Fünf weniger wären ein Anfang."],
	"tree":[1,6,2,"Fällt %d Bäume","Wir brauchen freie Sicht auf das Tal. Macht ein paar Lücken in den Wald."],
	"fish":[1,3,3,"Angelt %d Fische am Steg","Der Koch hier an Bord glaubt nicht, dass im See noch etwas lebt. Beweist es ihm."],
	"probe":[1,1,4,"Findet die abgestürzte Messsonde","Eine Wettersonde ist im Tal heruntergekommen. Grob wissen wir wo. Sie piept noch."],
	"fire":[1,1,3,"Macht ein Lagerfeuer am Ort: %s","Wir testen das Fernrohr. Macht dort ein Feuer, wir suchen den Rauch."],
	"night":[2,1,4,"Kommt durch die Nacht, ohne dass jemand zu Boden geht","Der Arzt an Bord hat gewettet, dass ihr heute Nacht keinen Kratzer abbekommt."],
	"wolf":[2,4,4,"Erlegt %d Wölfe","Das Rudel ist zu groß geworden. Der Ton hält es nicht auf, also müsst ihr es tun."],
	"howler":[3,2,5,"Bringt %d Heuler zum Schweigen","Wir hören die Heuler bis hierher. Sorgt für eine ruhige Schicht."],
	"lurk":[4,2,5,"Grabt %d Lauerer aus","Achtet auf kleine Hügel mit Eisspitzen. Wer schläft, kann nicht springen."],
	"brute":[6,1,7,"Bringt einen Koloss zu Fall","Etwas Großes stapft durch das Tal. Nehmt Feuer mit."]}
const PLACES:=["tower","mill","chapel","bus","stand","ring"]
## [Name, ab so vielen erledigten Auftraegen]
const RANKS:=[["Neulinge",0],["Späher",3],["Grenzgänger",7],["Winterfeste",12],["Legenden der Frostgrenze",20]]
## Ware -> [Menge, Marken, ab Rang]
const WARES:=[["ammo",12,2,0],["bandage",2,1,0],["meal",2,1,0],["flare",3,1,0],["steel",2,2,0],["molotov",2,2,0],["binoc",1,4,0],["thermos",1,4,0],["lure",1,4,1],["lamp",1,6,1],["axe2",1,10,2],["rifle2",1,14,2],["body3",1,16,3]]
## Ausruestung fuer die ganze Gruppe, bleibt fuer immer
const UPS:={"schuhe":["Schneeschuhe für alle",8,1,"Rennen ist 6 % schneller"],"wolle":["Merinowolle für alle",8,1,"Ihr kühlt 10 % langsamer aus"],"kohle":["Ein Schlitten Kohle",10,2,"Öfen, Feuer und Fackeln brennen ein Drittel länger"]}
## Was Juri annimmt: [Gegenstand, Menge] fuer eine Marke
const TAKES:=[["meat",2],["fish",2],["cloth",8],["scrap",14],["wood",30],["steel",2]]
const SELL_MAX:=8
const HI:=["Juri: Zehn Winter fahre ich diese Strecke. Früher haben mehr Leute gewunken.","Juri: Eure Marken nehme ich gern. Die NORDSTERN zahlt immer.","Juri: Wenn es nachts singt, singe ich lauter. Hat bisher geholfen.","Juri: Nicht die Kälte ist gefährlich. Das Stehenbleiben ist es."]
var S:Story
var who:Node3D
var probe:Node3D
var beep:=0.0
var open_:=false
func _s()->Dictionary: return S.state
func rank()->int:
	var r:=0; for i in RANKS.size(): if _s().get("jobs",0)>=RANKS[i][1]: r=i
	return r
func up(k:String)->bool: return k in _s().get("ups",[])
func text()->String:
	var j:Dictionary=_s().job; var t:String=DEFS[j.id][3]
	if j.id=="fire": t=t%Orte.NAMES[j.place]
	elif t.contains("%d"): t=t%j.need
	if j.need>1: t+=" (%d/%d)"%[j.n,j.need]
	return t
func goals()->Array: return [["Auftrag: %s, %d Marken"%[text(),j_pay()],false]] if _s().job.size() else []
func j_pay()->int: return int(_s().job.pay)
func marks()->Array:
	var o:=[]; var j:Dictionary=_s().job; if _s().trade.on: o.append([_at()+Vector3(0,2.2,0),Color(0.95,0.75,0.40),"Juri"])
	if j.size() and j.id=="probe": o.append([S.ter.at(j.mx,j.mz,3.0),Color(0.65,0.85,1.0),"Suchgebiet"])
	elif j.size() and j.id=="fire": o.append([World.orte.pos[j.place]+Vector3(0,3,0),Color(1.0,0.72,0.35),"Feuer machen"])
	return o
func _at()->Vector3: return S.ter.at(_s().trade.x,_s().trade.z)
# ---------- Host ----------
func offer(id:="")->void:
	var s:=_s(); var l:=DEFS.keys().filter(func(k:String)->bool: return World.day>=DEFS[k][0] and k!=s.jlast and not (k=="fire" and _place()==""))
	if id=="": id=l[randi()%l.size()]
	var j:={"id":id,"n":0,"need":DEFS[id][1],"pay":DEFS[id][2]+(1 if rank()>=2 else 0)+(2 if S.omen.is_("marken") else 0),"day":World.day}
	if id=="probe":
		var c:=Drop.place(Vector2.ZERO,45,130,20.0); if c==Vector2.INF: return
		var a:=randf()*TAU; j.x=c.x; j.z=c.y; j.mx=c.x+cos(a)*randf_range(6,20); j.mz=c.y+sin(a)*randf_range(6,20)
	if id=="fire": j.place=_place()
	s.job=j; s.jday=World.day; s.jlast=id; S.push("job",null)
func _place()->String:
	var l:=PLACES.filter(func(k:String)->bool: return not World.orte.state.off.has(k)); return "" if l.is_empty() else l[randi()%l.size()]
## Fortschritt melden, von ueberall beim Host
func hit(id:String,n:=1)->void:
	if id in ["husk","tree","fish","wolf","howler","lurk","brute"]: S.chron.hit(id,n)
	var j:Dictionary=_s().get("job",{}); if j.is_empty() or j.id!=id: return
	j.n=mini(j.need,j.n+n)
	if j.n>=j.need: _done()
	else: S.push("jobn",null)
func _done()->void:
	var s:=_s(); var r:=rank(); s.coins+=int(s.job.pay); s.jobs+=1; var t:=text(); var pay:=int(s.job.pay); s.job={}; S.push("jobdone",[pay,rank()>r])
func tick(d:float)->void:
	var s:=_s(); if s.heard<1: return
	var quiet:bool=Game.args.has("nospawn") and not Game.args.has("story"); var h:float=World.wx.hour
	if s.job.size():
		var j:Dictionary=s.job
		if j.id=="night" and World.day>j.day and h>7.5: hit("night"); return
		if j.id=="fire":
			beep-=d
			if beep<=0: beep=1.0; var c:Vector3=World.orte.pos[j.place]; if World.structs.values().any(func(x:Structure)->bool: return x.type=="campfire" and x.fuel>0 and Vector2(x.position.x-c.x,x.position.z-c.z).length()<16.0): hit("fire"); return
		if World.day>j.day+1 and h>7.5: s.job={}; S.push("joblost",null)
	elif not quiet and World.day>s.jday and h>8.0 and h<15.0: offer()
	# Juri
	var t:Dictionary=s.trade
	if t.on and (World.day>t.day or h>16.2): t.on=false; S.push("tradeoff",null)
	elif not t.on and not quiet and World.day>=3 and World.day-t.day>=3 and h>9.5 and h<13.0 and World.storm_left<=0: arrive()
func arrive()->void:
	var c:=Drop.place(Vector2(0,20),14,30,6.0,true); if c==Vector2.INF: return
	_s().trade={"day":World.day,"x":c.x,"z":c.y,"on":true,"sold":0}; S.push("trade",null)
func ask(w:String,v:Variant,by:int)->bool:
	var s:=_s()
	match w:
		"downed":
			if s.job.size() and s.job.id=="night" and (World.wx.hour>15.5 or World.wx.hour<7.6): s.job={}; S.push("joblost",null)
			return false	# trip.gd zaehlt mit
		"jobfish": hit("fish")
		"probe": if s.job.size() and s.job.id=="probe": World.s_give.rpc_id(by,{"scrap":4}); hit("probe")
		"buy":
			if not s.trade.on or not v is String: return true
			if UPS.has(v):
				if up(v) or rank()<UPS[v][2] or s.coins<UPS[v][1]: return true
				s.coins-=UPS[v][1]; s.ups.append(v); S.push("bought",UPS[v][0]); return true
			for x in WARES: if x[0]==v and rank()>=x[3] and s.coins>=x[2]: s.coins-=x[2]; World.s_give.rpc_id(by,{v:x[1]}); S.push("bought",Bag.title(v)); return true
		"sell":
			if not v is String: return true
			for x in TAKES:
				if x[0]!=v: continue
				if s.trade.on and s.trade.sold<SELL_MAX: s.trade.sold+=1; s.coins+=1; S.push("sold",null)
				else: World.s_give.rpc_id(by,{v:x[1]})
				return true
		_: return false
	return true
# ---------- Alle ----------
func event(ev:String,v:Variant)->void:
	var hud:=World.hud
	match ev:
		"job": S.journal.say(["NORDSTERN: "+DEFS[_s().job.id][4]]); hud.toast("Neuer Auftrag: %s"%text())
		"jobn": hud.toast(text())
		"jobdone":
			Sfx.ui("pickup",-8,0.8); hud.msg("Auftrag erledigt: +%d Marken. Ihr habt jetzt %d."%[v[0],_s().coins],5)
			if v[1]: S.journal.say(["NORDSTERN: An Bord reden sie über euch. Ab heute heißt ihr hier „%s“."%RANKS[rank()][0]])
		"joblost": hud.msg("Der Auftrag ist verfallen. Morgen kommt ein neuer.",4)
		"trade": Sfx.at("breaker",_at(),-10,60,2.2); hud.msg("Glöckchen an der Hütte: Juri der Händler ist da. Er bleibt bis zum Nachmittag.",6)
		"tradeoff": hud.msg("Juri fährt weiter. In drei Tagen kommt er wieder.",4)
		"bought": hud.toast("Gekauft: %s"%v); Sfx.ui("pickup",-10)
	refresh(); if open_ and ev in ["bought","sold","trade","tradeoff"]:
		if hud.mode=="journal" and _s().trade.on: window()
		elif hud.mode=="journal": hud.close(); open_=false
func refresh()->void:
	if _s().is_empty() or S.ter==null or World.orte==null: return
	var j:Dictionary=_s().get("job",{}); var want:bool=j.size() and j.id=="probe"
	if probe and (not want or Vector2(probe.position.x-j.x,probe.position.z-j.z).length()>0.1): probe.queue_free(); probe=null
	if want and probe==null: _probe(j)
	var t:Dictionary=_s().trade
	if who and (not t.on or Vector2(who.position.x-t.x,who.position.z-t.z).length()>0.1): who.queue_free(); who=null
	if t.on and who==null: _juri()
func _process(d:float)->void:
	if probe==null or World.local==null: return
	beep-=d; if World.is_host() and World.wx.hour<0: return
	var l:=probe.position.distance_to(World.local.position); var k:=probe.get_node("L") as OmniLight3D; k.light_energy=2.0 if fmod(Time.get_ticks_msec()/1000.0,1.4)<0.15 else 0.0
	var b:float=probe.get_meta("b",0.0)-d; if b<=0: b=1.4; if l<45.0: Sfx.at("empty",probe.position,-7,45,1.35)
	probe.set_meta("b",b)
func _probe(j:Dictionary)->void:
	probe=Node3D.new(); probe.position=S.ter.at(j.x,j.z); add_child(probe); var g:=Geo.new(9); g.cyl("yellow",Vector3(0,0.12,0),0.22,0.22,0.5,Vector3(0.5,0,1.1),false,16); g.cyl("darksteel",Vector3(0.28,0.28,0.05),0.02,0.02,0.6,Vector3(0.4,0,0.3)); g.box("darksteel",Vector3(-0.2,0.1,0.1),Vector3(0.25,0.18,0.2),Vector3(0.3,0.4,0.2),false); g.blob("snowroof",Vector3(-0.15,-0.05,-0.15),Vector3(0.9,0.3,0.8)); g.box("tarp",Vector3(0.9,0.03,-0.5),Vector3(1.4,0.03,1.0),Vector3(0.05,0.6,0.08),false)
	var m:=MeshInstance3D.new(); m.mesh=g.mesh(); probe.add_child(m); var l:=OmniLight3D.new(); l.name="L"; l.light_color=Color(1.0,0.25,0.15); l.omni_range=5.0; l.position=Vector3(0,0.7,0); probe.add_child(l)
	probe.add_child(Act.make(Vector3(0.9,0.8,0.9),Vector3(0,0.3,0),func()->String: return "Messsonde bergen",func()->void: World.c_story.rpc_id(1,"probe",null),1.5))
func _juri()->void:
	who=Node3D.new(); who.position=_at(); who.rotation.y=atan2(-(0.0-who.position.x),-(20.0-who.position.z)); add_child(who); S.clear_trees(Vector2(who.position.x,who.position.z),2.6)
	var h:=Human.new(); h.player_look({"head":2,"body":2,"hands":2,"feet":2,"beard":true},Color(0.16,0.10,0.05)); who.add_child(h); h.play("idle"); var g:=Geo.new(8)
	for s in [-0.42,0.42]: g.box("beam",Vector3(1.7+s,0.10,0.2),Vector3(0.08,0.08,2.8),Vector3.ZERO,false); g.box("beam",Vector3(1.7+s,0.34,-1.25),Vector3(0.07,0.07,0.8),Vector3(0.8,0,0),false); for z in [-0.8,0.2,1.2]: g.box("beam",Vector3(1.7+s,0.24,z),Vector3(0.06,0.24,0.06),Vector3.ZERO,false)
	g.box("planks",Vector3(1.7,0.38,0.2),Vector3(1.0,0.06,2.5)); Places.crate(g,Vector3(1.6,0.41,-0.4),0.7,0.15); Places.crate(g,Vector3(1.8,0.41,0.5),0.62,-0.2); g.box("tarp",Vector3(1.7,0.72,1.1),Vector3(0.9,0.55,0.7),Vector3(0,0.1,0),false); g.cyl("darksteel",Vector3(1.65,1.22,-0.4),0.09,0.09,0.04); g.cyl("lamp_warm",Vector3(1.65,1.32,-0.4),0.05,0.05,0.14); g.cyl("darksteel",Vector3(1.65,1.41,-0.4),0.02,0.09,0.06)
	for i in 3: g.box("cloth",Vector3(1.7,1.05-0.01*i,0.35+0.18*i),Vector3(0.75,0.07,0.16),Vector3(0,0.1*i,0.05),false)
	who.add_child(g.body()); var l:=OmniLight3D.new(); l.light_color=Color(1.0,0.66,0.34); l.light_energy=1.4; l.omni_range=7.0; l.position=Vector3(1.4,1.6,-0.6); l.shadow_enabled=true; who.add_child(l)
	who.add_child(Act.make(Vector3(0.9,1.8,0.9),Vector3(0,0.9,0),func()->String: return "Mit Juri handeln",func()->void: S.journal.say([HI[randi()%HI.size()]]); window()))
func window()->void:
	var J:=S.journal; var hud:=World.hud; var s:=_s(); var p:=World.local; J._start("journal","Juris Schlitten"); open_=true
	J.box.add_child(J._text("Marken: %d     Rang: %s     Erledigte Aufträge: %d"%[s.coins,RANKS[rank()][0],s.jobs],18,860,Color(0.95,0.80,0.52)))
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",30); J.box.add_child(h); var a:=VBoxContainer.new(); a.add_theme_constant_override("separation",5); h.add_child(a); var b:=VBoxContainer.new(); b.add_theme_constant_override("separation",7); h.add_child(b); a.add_child(J._text("Kaufen",20,400))
	var gr:=GridContainer.new(); gr.columns=2; gr.add_theme_constant_override("h_separation",18); gr.add_theme_constant_override("v_separation",4); a.add_child(gr)
	for x in WARES:
		var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",8); gr.add_child(r); var t:=TextureRect.new(); t.texture=Bag.icon(x[0]); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size=Vector2(38,38); r.add_child(t)
		var ok:bool=rank()>=x[3]; r.add_child(J._text("%s%s\n%s"%["" if x[1]==1 else "%d "%x[1],Bag.title(x[0]),"%d Marken"%x[2] if ok else "ab Rang: %s"%RANKS[x[3]][0]],13,165)); r.add_child(hud.btn("Kaufen",func()->void: World.c_story.rpc_id(1,"buy",x[0]),ok and s.coins>=x[2]))
	b.add_child(J._text("Für die ganze Gruppe, für immer",20,400))
	for k in UPS:
		var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",8); b.add_child(r); var u:Array=UPS[k]; var ok:bool=rank()>=u[2]; r.add_child(J._text("%s\n%s\n%s"%[u[0],u[3],"Habt ihr" if up(k) else ("%d Marken"%u[1] if ok else "ab Rang: %s"%RANKS[u[2]][0])],13,290)); r.add_child(hud.btn("Kaufen",func()->void: World.c_story.rpc_id(1,"buy",k),ok and not up(k) and s.coins>=u[1]))
	b.add_child(J._text("Eintauschen, je 1 Marke (heute noch %d)"%(SELL_MAX-s.trade.sold),20,400)); var g2:=GridContainer.new(); g2.columns=2; g2.add_theme_constant_override("h_separation",10); b.add_child(g2)
	for x in TAKES: g2.add_child(hud.btn("%d %s (%d da)"%[x[1],Bag.title(x[0]),p.count(x[0])],func()->void:
		if p.count(x[0])>=x[1] and _s().trade.sold<SELL_MAX: Bag.take(p.bag,x[0],x[1]); p.bag_changed(); World.c_story.rpc_id(1,"sell",x[0]),p.count(x[0])>=x[1] and s.trade.sold<SELL_MAX))
	J.box.add_child(hud.btn("Auf Wiedersehen (Esc)",hud.close))
