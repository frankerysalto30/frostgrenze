class_name Story
extends Node3D
## "Der letzte Eisbrecher": Funk, Zettel, Fahrzeugteile, Schloesser. Alle Texte stehen hier oben.
## Zustand (state) gehoert dem Host und gilt fuer alle: Teile und Hinweise kann niemand verlieren.
const RADIO:=[
	["(Rauschen) … an alle, die das noch hören. Hier Eisbrecher NORDSTERN.","Wir liegen im Hafen Kaltenfjord, hinter dem Pass. Wir sind das letzte Schiff.","Solange das Eis uns lässt, warten wir. Danach kommt niemand mehr.","Euer Signal ist zu schwach. Relaisstation 7, nordöstlich von euch, würde reichen … (Rauschen)"],
	["NORDSTERN an Relais 7: Wir hören euch! Wir dachten, das Tal ist leer.","Zu Fuß überlebt den Pass niemand. Hinter der Jagdhütte steht eine alte Pistenraupe.","Ihr fehlen Batterie, Einspritzpumpe, eine Laufkette und Diesel.","Die Passkarte liegt im Tresor des Militärlagers. Die letzte Kennung der Einheit war:","%s. Ich wiederhole: %s.","Was die Wörter bedeuten, steht auf der Kodetafel in der Fischerhütte am See. Viel Glück. NORDSTERN, Ende."],
	["NORDSTERN: Ist das ein Motor? Das ist ein Motor!","Der Sturm oben am Pass lässt nach. Besser wird es nicht mehr.","Packt die Ladefläche voll: Patronen, Holz, Verbände, Schrott. Umkehren könnt ihr nicht.","Einer lenkt, die anderen halten euch den Weg frei. Der Hafen liegt gleich hinter dem Berg."]]
## Ab dem zweiten Winter
const RADIO2:=[
	["(Rauschen) … NORDSTERN ruft das Tal. Ihr seid wirklich zurückgekommen.","Wir hören drei Notrufe aus eurer Gegend. Jeden Abend werden sie schwächer.","Schaltet Relaisstation 7 wieder ein. Mit der Antenne könnt ihr sie anpeilen."],
	["NORDSTERN an Relais 7: Das Signal steht. Nehmt das Peilgerät, Taste T.","Dreht euch langsam. Wo der Ausschlag am stärksten ist, liegt der Sender.","Zu zweit geht es schneller: Stellt euch weit auseinander und vergleicht die Gradzahlen.","Nehmt für jeden einen Verband und etwas zu essen mit und bringt die Leute zur Jagdhütte.","Und eure Raupe braucht neuen Diesel. An den Schlitten ist wieder welcher."],
	["NORDSTERN: Alle drei? Ihr habt wirklich alle drei?","Wir machen die Kojen frei. Kommt über den Pass, wir warten am selben Kai.","Packt die Ladefläche voll. Der Berg hat euch nicht vergessen."]]
const NOTES:={
	"jaeger":["Zettel auf dem Tisch","Falls du das liest, Marta: Das Funkgerät geht wieder, wenn man lange genug hinhört.\n\nDie Raupe habe ich hinter der Hütte abgestellt. Die linke Kette ist beim Bauern im Osten, der wollte sie flicken. Geh nicht ohne Mütze. Und geh nicht nachts.\n\nJ."],
	"wache":["Wachbuch, letzte Seite","Tag 19. Der Große steht seit dem Frost am Tresor und rührt sich nicht. Er ist im Eis, aber die Augen gehen mit.\n\nTag 20. Kugeln platzen an ihm ab, außer am Kopf. Feuer mag er nicht, da taut der Panzer.\n\nTag 21. Der Tresor bleibt zu. Jedes Mal, wenn jemand den Griff dreht, knackt das Eis."],
	"bauer":["Brief des Bauern","Die Kette von der Raupe liegt im Silo, geflickt. Nur ist die Luke zugefroren, armdick.\n\nIch habe drei Feuerschalen darum gestellt. Eine allein bringt nichts, sie müssen alle drei zugleich brennen, mindestens eine Minute. Allein schaffe ich das nicht mehr. Und das Licht sieht man weit."],
	"fischer":["Zettel an der Kodetafel","Die Soldaten haben mir die Tafel dagelassen. Jedes Wort eine Ziffer, sagen sie, und die Reihenfolge zählt.\n\nSeit das Eis singt, gehe ich nicht mehr hinaus. Manchmal steht einer am Ufer und schreit. Danach ist mir stundenlang kalt. Hinter der Wand hört man es nur noch leise."],
	"funker":["Protokoll aus der Relaisstation","Dieseltransport verloren. Drei Schlitten, je ein Kanister:\n\nSchlitten 1 weit im Westen,\nSchlitten 2 weit im Norden,\nSchlitten 3 weit im Osten, alle am Fuß der Berge.\n\nDie Hunde sind weg, dafür sind jetzt Wölfe da. Vor Feuer haben sie Angst, Leuchtfackeln reichen."],
	"schlitten0":["Notiz am Schlitten","Wir haben den Hunden die Leinen durchgeschnitten. Es fühlte sich richtig an. Zwei sind bei uns geblieben."],
	"schlitten1":["Notiz am Schlitten","Von hier sieht man abends ein Licht über dem Pass. Karl sagt, das ist ein Schiff. Schiffe fahren nicht über Berge, Karl."],
	"schlitten2":["Notiz am Schlitten","Wenn jemand den Diesel findet: Nehmt ihn. Wir brauchen ihn nicht mehr. Fahrt für uns mit."]}
const WORDS:=["ANTON","BERTA","CÄSAR","DORA","EMIL","FRITZ","GUSTAV","HEINRICH","IDA","KONRAD"]
const PARTS:={"battery":"Batterie","pump":"Einspritzpumpe","track":"Laufkette"}
const DIR:=["Westen","Norden","Osten"]
const SPOTS:=[Vector2(-10,14),Vector2(11,14),Vector2(-10,27),Vector2(0,7),Vector2(12,26)]
const THAW:=60.0
var state:={}
var ter:Terrain
var raupe:Raupe
var journal:Journal
var trip:Trip		## die Fahrt ueber den Pass
var rescue:Rescue	## Ueberlebende ab dem zweiten Winter
var tapes:Tapes		## Nebenspur "Der Ton"
var drop:Drop			## Versorgungsabwuerfe und Lauerer
var jobs:Jobs		## Auftraege, Marken, Haendler
var omen:=Omen.new()		## Zeichen des Winters
var chron:=Chron.new()		## Chronik und Errungenschaften
var legend:Legend	## Jagd auf Legenden
var dawn:Dawn		## vierter Winter: die Heimkehrer
var dog:Dog			## Buran, der Schlittenhund
var nights:=Nights.new()	## besondere Naechte
var heart:Heart		## dritter Winter: das Bohrloch im See
var acts:=Node3D.new()
var props:={}		## sichtbare Dinge, die verschwinden, wenn man sie nimmt
var bowls:=[]		## [Position, Feuer oder null]
var hatch:Node3D
var ice:Node3D
var table_l:Label3D
var safe_door:Node3D
var at_:={}			## wichtige Orte fuer Markierungen
var boss_id:=0
var sync_t:=0.0
var hum:AudioStreamPlayer3D

static func fresh()->Dictionary: return {"seed":0,"heard":0,"parts":{},"inst":{},"fuel":[false,false,false],"filled":0,"braz":[0.0,0.0,0.0],"thaw":0.0,"silo":false,"safe":false,"map":false,"notes":[],"locks":[],"boss":0,"packs":[false,false,false],"spot":0,"running":false,"lured":false,"winter":0,"tapes":[]}.merged(Trip.FRESH.duplicate(true)).merged(Rescue.FRESH.duplicate(true)).merged(Heart.FRESH.duplicate(true)).merged(Drop.FRESH.duplicate(true)).merged(Jobs.FRESH.duplicate(true)).merged(Dog.FRESH.duplicate(true)).merged(Dawn.FRESH.duplicate(true)).merged(Nights.FRESH.duplicate(true)).merged(Legend.FRESH.duplicate(true)).merged(Omen.FRESH.duplicate(true)).merged(Chron.FRESH.duplicate(true))
func new_game()->void:
	state=fresh(); state.seed=randi_range(1,999999); refresh()
func set_state(d:Dictionary)->void:
	var sp:int=state.get("spot",0); state=fresh(); state.merge(d.duplicate(true),true); if World.is_host() or not World.running and multiplayer.is_server(): state.seats={}; state.aboard=[]; state.ava=2 if state.ava==1 else state.ava; state.trip=mini(state.trip,2)
	if d.is_empty():
		# Spielstand von vor der Geschichte: Raupe dorthin, wo niemand gebaut hat
		state.seed=randi_range(1,999999)
		state.spot=pick_spot()
	# Spielstand aus 0.6, schon im zweiten Winter: Notrufe nachtraeglich auslosen
	if rescue.on() and state.nspot.is_empty() and multiplayer.is_server(): rescue.choose()
	if state.spot!=sp and raupe: _place_raupe()
	refresh()
func pick_spot()->int:
	for i in SPOTS.size(): if not World.structs.values().any(func(s:Structure)->bool: return s.type!="sack" and Vector2(s.position.x,s.position.z).distance_to(SPOTS[i])<5.5): return i
	return 0
## Vor dem Speichern und bevor jemand dazukommt: Standort der Raupe festhalten
func snap_state()->Dictionary:
	if trip.pas: state.rp=[trip.x,trip.z,trip.ry]
	return state
func can_line(i:int)->bool: return trip.can_line(i)
func can_board()->bool: return trip.can_board()

# ---------- Kennung ----------
func _perm()->Array:
	var r:=RandomNumberGenerator.new(); r.seed=int(state.seed); var a:=[0,1,2,3,4,5,6,7,8,9]
	for i in range(9,0,-1): var j:=r.randi_range(0,i); var t=a[i]; a[i]=a[j]; a[j]=t
	return a
func code_words()->PackedStringArray:
	var r:=RandomNumberGenerator.new(); r.seed=int(state.seed)+77; var o:=PackedStringArray(); var left:=WORDS.duplicate()
	for i in 4: o.append(left.pop_at(r.randi_range(0,left.size()-1)))
	return o
func code()->String:
	var p:=_perm(); var o:=""; for w in code_words(): o+=str(p[WORDS.find(w)])
	return o

# ---------- Ziele, Tagebuch, Markierungen ----------
func goals(all:=false)->Array:
	var s:=state; var g:=[]; if s.is_empty(): return g
	g.append(["Funkgerät in der Hütte abhören",s.heard>0])
	if s.heard>0: g.append(["Relaisstation 7 einschalten (Nordosten, rotes Licht)",World.pz.powered])
	if World.pz.powered and s.heard>0: g.append(["Zurück ans Funkgerät: NORDSTERN rufen",s.heard>1])
	if s.heard>1:
		for k in PARTS: var w:={"battery":"im Lager der Relaisstation","pump":"im Tresor des Militärlagers","track":"im zugefrorenen Silo beim Hof"}; g.append(["%s einbauen"%PARTS[k] if s.parts.has(k) else "%s holen: %s"%[PARTS[k],w[k]],s.inst.has(k)])
		var f:int=s.fuel.count(true); g.append(["Diesel: %d von 3 Kanistern getankt%s"%[s.filled,", %d dabei"%(f-s.filled) if f>s.filled else ""],s.filled>=3])
		if ready(): g.append(["Pistenraupe starten",s.running])
		g.append_array(heart.goals()); g.append_array(dawn.goals())
		if rescue.on():
			for i in 3: if s.npc[i]==1: g.append(["%s zur Jagdhütte bringen"%Rescue.PEOPLE[i].name,false])
			g.append(["Notrufe anpeilen (T) und die Leute retten: %d von 3"%rescue.saved(),rescue.done()])
	if s.running and rescue.done() and heart.done() and dawn.done(): g.append(["Funkgerät: NORDSTERN Bescheid geben",s.heard>2])
	g.append_array(tapes.goals()); g.append_array(drop.goals()); g.append_array(jobs.goals()); g.append_array(omen.goals()); g.append_array(legend.goals())
	if s.trip>0:
		g=[]; var km:=maxi(0,int(trip.z-Passage.PORT_Z)); var rh:=" (Raupe %d %%)"%int(s.hp)
		g.append(["Über den Pass zum Hafen, noch %d m%s"%[km,rh],s.trip>1])
		if s.trip==1:
			if s.ev.has("log") and s.log.has(false): g.append(["Bäume von der Straße räumen (%d/3)"%s.log.count(true),false])
			if s.ice==1: g.append(["Motor auftauen: vorne kratzen oder Feuer daneben (%d %%)"%int(s.heat),false])
			if s.dig>0: g.append(["Raupe freischaufeln (noch %d)"%s.dig,false])
			if s.hp<=0: g.append(["Raupe flicken",false])
			if s.ev.has("gate") and not s.gate: g.append(["Hafentor aufkurbeln oder rammen",false])
		else:
			g.append(["Am Kai bleiben und ihn halten, bis der Kessel Dampf hat: %d:%02d"%[int(s.hold)/60,int(s.hold)%60],s.hold<=0])
			if s.hold<=0: g.append(["Leinen loseisen (%d/2)"%s.lines.count(true),not s.lines.has(false)]); if not s.lines.has(false): g.append(["Alle an Bord (%d/%d)"%[s.aboard.size(),World.players.size()],false])
	elif s.heard>2: g.append(["Ladefläche füllen: Patronen, Holz, Verbände, Schrott",false]); g.append(["Alle einsteigen und losfahren",false])
	if all: return g
	# Anzeige im Spiel: nur Offenes und das zuletzt Erledigte
	var o:=[]; for x in g: if not x[1]: o.append(x)
	return o
func ready()->bool: return state.inst.size()>=3 and state.filled>=3
func open_locks()->Array:
	var o:=[]
	if state.locks.has("safe") and not state.safe: o.append("Tresor im Militärlager: vier Ziffern"+("" if state.heard<2 else ". Kennung: "+", ".join(code_words())))
	if state.locks.has("silo") and not state.silo: o.append("Silo beim Hof: Luke zugefroren, drei Feuerschalen")
	if not World.pz.powered and World.pz.gate_open: o.append("Relaisstation 7: Lager, braucht Strom")
	return o
func entries()->Array:
	var o:=[]
	for i in range(state.heard-1,-1,-1): o.append(["Funkspruch %d"%(i+1),"\n".join(_radio(i))])
	o.append_array(tapes.entries())
	for n in state.notes: if NOTES.has(n): o.append([NOTES[n][0],NOTES[n][1]])
	if state.notes.has("fischer"): o.append(["Kodetafel",_table("   ")])
	return o
func _radio(i:int)->Array:
	var o:=[]; for l in (RADIO if state.winter==0 else (RADIO2 if rescue.on() else (Heart.RADIO if heart.on() else Dawn.RADIO)))[i]: o.append(l%[", ".join(code_words()),", ".join(code_words())] if l.contains("%s") else l)
	return o
func _table(sep:="\n")->String:
	var p:=_perm(); var a:=PackedStringArray(); for i in WORDS.size(): a.append("%s = %d"%[WORDS[i],p[i]])
	return sep.join(a)
func marks()->Array:
	var o:=[]; var s:=state; if s.is_empty(): return o
	o.append_array(drop.marks()); if s.trip==0: o.append_array(jobs.marks()); o.append_array(legend.marks())
	var c:=Color(0.95,0.85,0.45)
	if s.trip>0:
		if trip.pas==null: return o
		if World.local.seat<0: o.append([raupe.position+Vector3(0,2.6,0),Color(0.95,0.45,0.35),"Raupe"])
		if s.trip==1:
			if s.ev.has("log") and s.log.has(false): o.append([trip.pas.at_.log,c,"Baumsperre"])
			if s.ev.has("gate") and not s.gate: o.append([trip.pas.at_.gate,c,"Hafentor"])
		elif s.hold>0: o.append([trip.pas.at_.ship,c,"NORDSTERN"])
		elif s.lines.has(false): for i in 2: if not s.lines[i]: o.append([trip.pas.at_["line%d"%i],c,"Leine"])
		if s.trip==2 and can_board(): o.append([trip.pas.at_.gang+Vector3(0,1.5,0),c,"An Bord"])
		return o
	if s.heard==0 or (s.heard==1 and World.pz.powered): return o	# Huette ist schon markiert
	if s.heard==1: o.append([World.st.position,c,"Relaisstation 7"]); return o
	o.append([raupe.position,Color(0.95,0.45,0.35),"Raupe"])
	if not s.parts.has("battery"): o.append([World.st.position,c,"Batterie"])
	if not s.parts.has("pump"): o.append([at_.safe,c,"Tresor"]); if not s.notes.has("fischer"): o.append([at_.shack,c,"Kodetafel"])
	if not s.parts.has("track"): o.append([at_.silo,c,"Silo"])
	o.append_array(dawn.marks())
	if heart.on() and s.h<3: o.append([at_.hole+Vector3(0,2.0,0),c,"Bohrgerät"])
	for i in 3: if s.npc[i]==1: o.append([rescue.who[i].position+Vector3(0,2.0,0),Color(0.6,0.9,0.6),Rescue.PEOPLE[i].name])
	if s.notes.has("funker"): for i in 3: if not s.fuel[i]: o.append([at_["sled%d"%i],c,"Diesel"])
	return o

# ---------- Host: Bitten der Spieler ----------
func ask(w:String,v:Variant,by:int)->void:
	var s:=state; if omen.ask(w,v) or legend.ask(w,v) or jobs.ask(w,v,by) or dog.ask(w,v,by) or dawn.ask(w,v,by) or trip.ask(w,v,by) or rescue.ask(w,v,by) or tapes.ask(w,v) or heart.ask(w,v) or drop.ask(w,v,by): return
	match w:
		"rodel": if v in ["fast","hit"]: chron.hit("sled"+str(v))
		"radio":
			if s.heard==0: s.heard=1
			elif s.heard==1 and World.pz.powered: s.heard=2
			elif s.heard==2 and s.running and rescue.done() and heart.done() and dawn.done(): s.heard=3
			push("radio",s.heard-1)
		"note": if NOTES.has(v) and not s.notes.has(v): s.notes.append(v); push("note",v)
		"lock": if not s.locks.has(v) and v in ["safe","silo"]: s.locks.append(v); push("",null)
		"take":
			if v is int:
				if v>=0 and v<3 and not s.fuel[v]: s.fuel[v]=true; push("got","Kanister Diesel")
			elif PARTS.has(v) and not s.parts.has(v) and {"battery":World.pz.powered,"pump":s.safe,"track":s.silo}[v]:
				s.parts[v]=true; if v=="pump": s.map=true
				push("got",PARTS[v]+(" und Passkarte" if v=="pump" else ""))
		"install":
			for k in PARTS: if s.parts.has(k) and not s.inst.has(k): s.inst[k]=true; push("built",PARTS[k]); return
			if s.fuel.count(true)>s.filled: s.filled+=1; push("built","Diesel %d von 3"%s.filled); return
			if ready() and not s.running: s.running=true; push("engine",null)
		"braz":
			if s.silo or not v is int or v<0 or v>2: return
			s.braz[v]=110.0 if World.players.size()>1 else 170.0; push("",null)
			if not s.lured: s.lured=true; _lure()
		"code":
			if s.safe: return
			if v==code(): s.safe=true; push("safe",null); _wake_boss()
			else: World.s_sound.rpc("empty",at_.safe); World.s_msg.rpc("Falsch. Das Knacken hallt durch das Lager.",4); for e in World.enemies.values(): e.alert(at_.safe,45.0)
func push(ev:String,v:Variant)->void: chron.note(ev,v); World.s_story.rpc(state,ev,v)
func _lure()->void: World._wave("Das Feuer am Silo lockt etwas an …",2+World.players.size())
func _wake_boss()->void:
	state.boss=1; await get_tree().create_timer(3.5).timeout
	if not World.is_host(): return
	if World.enemies.has(boss_id) and World.enemies[boss_id].sleep: World.e_wake.rpc(boss_id); World.s_msg.rpc("Das Eis am Tresor bricht.",5); World.enemies[boss_id].alert(at_.safe,99.0)
func tick(d:float)->void:
	trip.tick(d); if trip.away(): return
	rescue.tick(d); heart.tick(d); dawn.tick(d); drop.tick(d); jobs.tick(d); nights.tick(); dog.tick(d); legend.tick(d); omen.tick(); chron.tick()
	var s:=state; var lit:=0
	for i in 3:
		if s.braz[i]>0:
			s.braz[i]-=d*(1.0+0.6*World.wx.storm); lit+=1
			if s.braz[i]<=0: s.braz[i]=0.0; push("",null)
	if not s.silo and lit==3:
		s.thaw+=d; sync_t-=d; if sync_t<=0: sync_t=3.0; push("",null)
		if s.thaw>=THAW: s.silo=true; push("silo",null)
	elif not s.silo and s.thaw>0: s.thaw=maxf(0.0,s.thaw-d*0.5)
	if Game.args.has("nospawn") and not Game.args.has("story"): return
	drop.lurk(d)
	# Rudel an den Schlitten: tauchen auf, solange man noch weit weg ist
	for i in 3:
		if s.packs[i] or s.fuel[i]: continue
		for p in World.players.values():
			var l:float=p.position.distance_to(at_["sled%d"%i])
			if l<75.0:
				s.packs[i]=true; if l<38.0: break
				var last:Enemy; for k in 2+mini(World.players.size(),2): last=World.spawn_enemy(at_["sled%d"%i]+Vector3(randf_range(-6,6),0,randf_range(-6,6)),Vector3.ZERO,"wolf")
				World.e_anim.rpc(last.id,"!howl"); break
	# Der Koloss am Tresor
	if s.boss<2:
		if not World.enemies.has(boss_id): var e:=World.spawn_enemy(at_.boss,Vector3.ZERO,"brute"); boss_id=e.id; e.rotation.y=PI*0.1; if s.boss==0: World.e_sleep.rpc(e.id)
		elif World.enemies[boss_id].dead: s.boss=2; World.s_msg.rpc("Der Koloss ist gefallen.",5); push("",null)

# ---------- Alle: neuer Stand ----------
func apply(d:Dictionary,ev:String,v:Variant)->void:
	if not multiplayer.is_server(): state=d
	refresh(); var hud:=World.hud; trip.event(ev,v); rescue.event(ev,v); heart.event(ev,v); dawn.event(ev,v); drop.event(ev,v); jobs.event(ev,v); nights.event(ev); legend.event(ev,v); omen.event(ev,v); chron.event(ev,v); dog.event(ev,v); tapes.event(ev,v)
	match ev:
		"radio": journal.say(_radio(v)); if v==1: hud.toast("Neue Ziele. Tagebuch mit J öffnen.")
		"note": hud.toast("Im Tagebuch (J): %s"%NOTES[v][0]); if v=="fischer": hud.toast("Die Kodetafel steht jetzt im Tagebuch (J).")
		"got": hud.msg("Gefunden: %s. Zählt für alle, bringt es zur Raupe."%v,5); Sfx.ui("pickup",-4)
		"built": hud.msg("Eingebaut: %s"%v,4); Sfx.at("build",raupe.position,0,30,0.8)
		"silo": hud.msg("Die Luke ist aufgetaut.",5); Sfx.at("door",at_.silo,0,40)
		"safe": hud.msg("Der Tresor ist offen.",4); Sfx.at("door",at_.safe,-4,30,1.3)
		"engine": hud.msg("Der Motor läuft!",6); Sfx.at("power",raupe.position,4,60,0.6)
func refresh()->void:
	if state.is_empty() or raupe==null: return
	var s:=state; raupe.set_parts(s.inst,s.filled,s.running); table_l.text=_table()
	props.battery.visible=not s.parts.has("battery"); props.pump.visible=s.safe and not s.parts.has("pump"); props.track.visible=s.silo and not s.parts.has("track")
	for i in 3: props["fuel%d"%i].visible=not s.fuel[i]
	hatch.visible=not s.silo; ice.visible=not s.silo; ice.scale=Vector3.ONE*lerpf(1.0,0.35,clampf(s.thaw/THAW,0,1)); safe_door.rotation.y=-1.9 if s.safe else 0.0
	for i in 3:
		var on:bool=s.braz[i]>0
		if on and bowls[i][1]==null: var f:=Build.fire_fx(0.9); add_child(f); f.position=bowls[i][0]+Vector3(0,0.86,0); bowls[i][1]=f
		elif not on and bowls[i][1]: bowls[i][1].queue_free(); bowls[i][1]=null
	if s.running and not hum.playing: hum.play()
	elif not s.running and hum.playing: hum.stop()
	if s.trip==0 and trip.pas or s.spot!=spot_now: _place_raupe()
	trip.refresh(); rescue.refresh(); drop.refresh(); jobs.refresh(); dog.refresh(); dawn.refresh(); legend.refresh()
func heat(p:Vector3)->float:
	if state.is_empty(): return 0.0
	var h:=dog.heat(p)
	for i in 3: if state.braz[i]>0: h=maxf(h,45.0*clampf(1.15-bowls[i][0].distance_to(p)/6.0,0,1))
	if state.running and state.hp>0 and state.ice!=1: h=maxf(h,30.0*clampf(1.3-raupe.position.distance_to(p)/5.0,0,1))
	return h
func fire_near(p:Vector3,r:float)->Vector3:
	for i in 3: if state.braz[i]>0 and bowls[i][0].distance_to(p)<r: return bowls[i][0]
	return Vector3.ZERO

# ---------- Orte ----------
## ebenste Stelle im Umkreis: haengt nur vom Gelaende ab, ist also bei allen gleich
func flat(c:Vector2,r:float,size:float)->Vector2:
	var best:=c; var bs:=1e9; var n:=5
	for i in range(-n,n+1):
		for j in range(-n,n+1):
			var q:=c+Vector2(i,j)*r/n; var lo:=1e9; var hi:=-1e9
			for k in 9: var a:=TAU*k/8; var o:=Vector2.ZERO if k==8 else Vector2(cos(a),sin(a))*size; var h:=ter.height(q.x+o.x,q.y+o.y); lo=minf(lo,h); hi=maxf(hi,h)
			var sc:=hi-lo+q.distance_to(c)*0.015; if sc<bs: bs=sc; best=q
	return best
## Baeume wegnehmen, ohne ihre Nummern zu aendern (Spielstaende merken sich die Nummern)
var cleared:={}	## hier waechst nichts nach
func clear_trees(c:Vector2,r:float)->void:
	var f:=World.forest; f.clear_deco(c,r+0.5)
	for i in f.trees.size():
		var p:Vector3=f.trees[i][0]; if Vector2(p.x,p.z).distance_to(c)>r: continue
		cleared[i]=true; if f.gone.has(i): continue
		f.gone[i]=true; for s in f.slot[i]: s[0].set_instance_transform(s[1],Transform3D(Basis().scaled(Vector3.ONE*0.0001),p-s[2]-Vector3(0,30,0)))
		f.bodies[i].queue_free(); f.bodies.erase(i)
func act(size:Vector3,p:Vector3,l:Callable,u:Callable,h:=0.0)->Act: var a:=Act.make(size,p,l,u,h); acts.add_child(a); return a
func _mesh(g:Geo,p:Vector3,ry:=0.0)->MeshInstance3D: var m:=MeshInstance3D.new(); m.mesh=g.mesh(); m.position=p; m.rotation.y=ry; add_child(m); return m
func _note(id:String,p:Vector3,ry:=0.0,wall:=false)->void:
	var g:=Geo.new(); if wall: g.box("paper",Vector3.ZERO,Vector3(0.24,0.32,0.006),Vector3(0,0,0.06),false)
	else: g.box("paper",Vector3.ZERO,Vector3(0.24,0.006,0.32),Vector3(0,0.2,0),false)
	_mesh(g,p,ry); act(Vector3(0.45,0.4,0.45),p,func()->String: return "Lesen: "+NOTES[id][0],func()->void: World.c_story.rpc_id(1,"note",id); journal.note(NOTES[id][0],NOTES[id][1]))
func _place_raupe()->void:
	spot_now=state.get("spot",0); var c:Vector2=SPOTS[spot_now]; raupe.stand(ter,c.x,c.y,2.5)
func setup(t:Terrain)->void:
	ter=t; name="Story"; add_child(acts); journal=null; var g:=Geo.new(31)
	# Funkgeraet in der Huette
	var hy:float=ter.pad_y["cabin"]+0.18; var r:=Vector3(2.55,hy+0.93,20.25); var rg:=Geo.new(); rg.prop("radio",Vector3(-0.02,-0.125,-0.13),-PI/2,false,false); rg.solid(Vector3(0,0.03,-0.13),Vector3(0.36,0.30,0.5)); _mesh(rg,r)
	act(Vector3(0.45,0.5,0.55),r,func()->String: return "Funkgerät: NORDSTERN rufen" if (state.heard==1 and World.pz.powered) or (state.heard==2 and state.running and rescue.done() and heart.done() and dawn.done()) else "Funkgerät abhören",func()->void: World.c_story.rpc_id(1,"radio"))
	_note("jaeger",Vector3(2.0,hy+0.80,20.12),0.3)
	# Pistenraupe
	raupe=Raupe.new(); add_child(raupe); _place_raupe()
	raupe_act=Act.make(Vector3(3.3,2.2,4.0),Vector3(0,1.1,-1.0),func()->String: return _raupe_label(),func()->void: _raupe_use(),1.6); raupe.add_child(raupe_act)
	raupe.add_child(Act.make(Vector3(3.3,2.2,1.5),Vector3(0,1.1,-2.5),func()->String: return trip.hood_label(),func()->void: trip.hood_use(),2.6)); trip=Trip.new(); trip.S=self; add_child(trip); rescue=Rescue.new(); rescue.S=self; add_child(rescue); tapes=Tapes.new(); tapes.S=self; add_child(tapes); heart=Heart.new(); heart.S=self; add_child(heart); heart.setup(); drop=Drop.new(); drop.S=self; add_child(drop); jobs=Jobs.new(); jobs.S=self; add_child(jobs); nights.S=self; legend=Legend.new(); legend.S=self; add_child(legend); omen.S=self; chron.S=self; dawn=Dawn.new(); dawn.S=self; add_child(dawn); dog=Dog.new(); dog.S=self; add_child(dog)
	hum=AudioStreamPlayer3D.new(); hum.stream=Sfx.loop("engine"); hum.unit_size=5; hum.max_db=-6; hum.volume_db=-8; hum.max_distance=70; hum.bus="Effekte"; raupe.add_child(hum)
	# Batterie im Lager der Relaisstation
	var sp:=World.st.position; var bg:=Geo.new(); bg.box("black",Vector3.ZERO,Vector3(0.42,0.26,0.24)); for x in [-0.14,0.14]: bg.cyl("steel",Vector3(x,0.15,0),0.022,0.022,0.05)
	g.box("planks_in",sp+Vector3(0.2,0.10,-6.2),Vector3(1.1,0.2,0.8)); props.battery=_mesh(bg,sp+Vector3(0.2,0.33,-6.2),0.2); act(Vector3(0.8,0.7,0.7),sp+Vector3(0.2,0.4,-6.2),func()->String: return "" if state.parts.has("battery") or not World.pz.powered else "Batterie mitnehmen",func()->void: World.c_story.rpc_id(1,"take","battery"),0.6); _note("funker",sp+Vector3(5.2,0.45,4.0),0.4)
	_camp(g); _farm(g); _shack(g)
	for i in 3: _sled(g,i,[Vector2(-134,-24),Vector2(-24,-138),Vector2(146,16)][i])
	add_child(g.body())
var raupe_act:Act
var spot_now:=0
func _raupe_use()->void:
	if state.running and state.heard>2: World.c_story.rpc_id(1,"seat")
	elif _can_build(): World.c_story.rpc_id(1,"install")
func _raupe_label()->String:
	var s:=state; raupe_act.hold=0.3 if s.running else 1.6
	if s.running and s.heard>2: return trip.board_label()
	if s.heard<2: return "Alte Pistenraupe. Ohne Teile fährt sie nicht."
	for k in PARTS: if s.parts.has(k) and not s.inst.has(k): return PARTS[k]+" einbauen"
	if s.fuel.count(true)>s.filled: return "Diesel einfüllen"
	if ready(): return "Motor starten" if not s.running else "Der Motor läuft. Gebt der NORDSTERN Bescheid"
	var m:=PackedStringArray(); for k in PARTS: if not s.inst.has(k): m.append(PARTS[k])
	if s.filled<3: m.append("Diesel (%d/3)"%s.filled)
	return "Es fehlt: "+", ".join(m)
func _can_build()->bool:
	var s:=state; if s.heard<2 or s.running: return false
	for k in PARTS: if s.parts.has(k) and not s.inst.has(k): return true
	return s.fuel.count(true)>s.filled or ready()
func _camp(g:Geo)->void:
	var c:=ter.at(-74.5,-108.5); at_.safe=c+Vector3(0,0.8,0); at_.boss=ter.at(-79.5,-107.0)
	for x in [-1.3,1.3]: for z in [-0.9,1.1]: g.cyl("beam",c+Vector3(x,1.15,z),0.04,0.05,2.4)
	g.box("tarp",c+Vector3(0,2.35,0.1),Vector3(3.0,0.05,2.5),Vector3(0.10,0,0.02)); g.box("tarp",c+Vector3(0,1.2,-0.95),Vector3(2.7,2.3,0.04))
	# Tresor mit Tuer auf der Suedseite
	var s:=c+Vector3(0,0.0,-0.35); g.box("green",s+Vector3(-0.40,0.62,0),Vector3(0.08,1.2,0.7)); g.box("green",s+Vector3(0.40,0.62,0),Vector3(0.08,1.2,0.7)); g.box("green",s+Vector3(0,1.2,0),Vector3(0.88,0.08,0.7)); g.box("green",s+Vector3(0,0.06,0),Vector3(0.88,0.08,0.7)); g.box("green",s+Vector3(0,0.62,-0.32),Vector3(0.8,1.2,0.06)); g.box("darksteel",s+Vector3(0,0.55,-0.02),Vector3(0.74,0.03,0.55),Vector3.ZERO,false)
	var dg:=Geo.new(); dg.box("green_in",Vector3(0.38,0.62,0),Vector3(0.74,1.06,0.09)); dg.cyl("steel",Vector3(0.40,0.72,0.07),0.07,0.08,0.05,Vector3(PI/2,0,0),false,20); dg.box("steel",Vector3(0.58,0.50,0.08),Vector3(0.16,0.03,0.03),Vector3.ZERO,false); safe_door=_mesh(dg,s+Vector3(-0.38,0,0.36))
	var pg:=Geo.new(); Raupe.pump(pg); props.pump=_mesh(pg,s+Vector3(0,0.66,0.02))
	act(Vector3(0.95,1.3,0.85),s+Vector3(0,0.65,0),func()->String: return ("" if state.parts.has("pump") else "Einspritzpumpe und Passkarte nehmen") if state.safe else "Tresor: vier Ziffern",func()->void: _safe_use())
	g.box("planks_in",c+Vector3(1.75,0.4,0.6),Vector3(0.8,0.8,0.6)); _note("wache",c+Vector3(1.75,0.81,0.6),0.5)
func _safe_use()->void:
	if state.safe: World.c_story.rpc_id(1,"take","pump")
	else: World.c_story.rpc_id(1,"lock","safe"); journal.code("Tresor")
func _farm(g:Geo)->void:
	var s:=ter.at(106,86); var v:=Vector3(-10,0,6).normalized(); var ry:=atan2(v.x,v.z); at_.silo=s+v*3.0
	var h:=Transform3D(Basis(Vector3.UP,ry),s+v*1.66)
	g.box("black",h*Vector3(0,1.15,0.0),Vector3(1.15,1.75,0.12),Vector3(0,ry,0),false); for x in [-0.62,0.62]: g.box("rust",h*Vector3(x,1.15,0.06),Vector3(0.09,1.9,0.16),Vector3(0,ry,0),false)
	for y in [0.23,2.08]: g.box("rust",h*Vector3(0,y,0.06),Vector3(1.3,0.09,0.16),Vector3(0,ry,0),false)
	var dg:=Geo.new(); dg.box("rust",Vector3(0,1.15,0.10),Vector3(1.12,1.72,0.06)); for x in [-0.3,0.3]: dg.box("darksteel",Vector3(x,1.15,0.15),Vector3(0.07,1.6,0.04),Vector3.ZERO,false)
	dg.cyl("darksteel",Vector3(0.35,1.15,0.2),0.02,0.02,0.35); hatch=_mesh(dg,h.origin,ry)
	ice=Node3D.new(); ice.transform=h*Transform3D(Basis(),Vector3(0,0.3,0.12)); add_child(ice); var rr:=RandomNumberGenerator.new(); rr.seed=9
	for i in 16: var m:=MeshInstance3D.new(); var p:=PrismMesh.new(); p.size=Vector3(rr.randf_range(0.2,0.5),rr.randf_range(0.5,1.5),rr.randf_range(0.12,0.3)); m.mesh=p; m.material_override=Enemy.ice(); m.position=Vector3(rr.randf_range(-0.6,0.6),rr.randf_range(0.0,1.3),0.05); m.rotation=Vector3(0,rr.randf_range(-.5,.5),PI*(i%2)+rr.randf_range(-.15,.15)); ice.add_child(m)
	# Laufkette, haengt nach dem Auftauen in der Luke
	var tg:=Geo.new(); for i in 15: var a:=i*0.42; tg.box("rust_in",Vector3(sin(a)*0.22,0.35+i*0.045,0.12+cos(a)*0.10),Vector3(0.66,0.035,0.2),Vector3(cos(a)*0.5,0,sin(a)*0.15),false); tg.box("steel",Vector3(sin(a)*0.22,0.38+i*0.045,0.12+cos(a)*0.10),Vector3(0.62,0.05,0.04),Vector3(cos(a)*0.5,0,sin(a)*0.15),false)
	props.track=_mesh(tg,h.origin,ry)
	act(Vector3(1.4,1.9,0.9),h*Vector3(0,1.1,0.2),func()->String: return ("" if state.parts.has("track") else "Laufkette herausziehen") if state.silo else "Luke zugefroren (%d %% getaut)"%int(state.thaw/THAW*100),func()->void: _silo_use())
	for i in 3:
		var p:Vector3=s+v.rotated(Vector3.UP,[-1.05,0.0,1.05][i])*[4.6,5.6,4.6][i]; p.y=ter.height(p.x,p.z); bowls.append([p,null])
		for k in 3: var a:=TAU*k/3; g.cyl("rust",p+Vector3(cos(a)*0.26,0.38,sin(a)*0.26),0.02,0.02,0.85,Vector3(sin(a)*0.25,0,-cos(a)*0.25))
		g.cyl("rust",p+Vector3(0,0.80,0),0.42,0.22,0.22,Vector3.ZERO,true,20); g.cyl("black",p+Vector3(0,0.905,0),0.38,0.38,0.02,Vector3.ZERO,false,20)
		act(Vector3(1.0,1.1,1.0),p+Vector3(0,0.65,0),func()->String: return "" if state.silo else ("Feuerschale brennt (noch %d s)"%int(state.braz[i]) if state.braz[i]>0 else "Feuerschale anzünden (2 Holz)"),func()->void: _bowl(i),0.8)
	_note("bauer",Vector3(96,ter.pad_y["farm"]+1.0,92)+Vector3(-1.2,-0.70,0.4),0.7)
func _silo_use()->void:
	if state.silo: World.c_story.rpc_id(1,"take","track")
	else: World.c_story.rpc_id(1,"lock","silo"); World.hud.msg("Armdickes Eis. Die drei Feuerschalen ringsum müssten gleichzeitig brennen.",4)
func _bowl(i:int)->void:
	if state.silo or state.braz[i]>20: return
	var p:=World.local; if not p.has({"wood":2}): World.hud.msg("Du brauchst 2 Holz.",2); return
	p.pay({"wood":2}); World.c_story.rpc_id(1,"braz",i)
func _shack(g:Geo)->void:
	var c:=flat(Vector2(-36,64),9.0,3.0); clear_trees(c,6.0); var hi:=-1e9; for x in [-2.0,0.0,2.0]: for z in [-1.7,0.0,1.7]: hi=maxf(hi,ter.height(c.x+x,c.y+z))
	var o:=Vector3(c.x,hi+0.22,c.y); var ry:=-PI/2; at_.shack=o; var h:=Geo.new(6); Places.shell(h,"planks","planks_in",4.0,3.4,2.3,Rect2(-0.5,0.02,1.0,2.05),Rect2(-0.4,1.0,0.8,0.7)); Places.gable(h,"planks",4.0,3.4,2.3,1.1)
	h.planks("floor",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,-0.02,1.7)),4.0,3.4,true,0.22,0.05); h.solid(Vector3(0,-0.45,0),Vector3(4.1,0.9,3.5)); h.box("beam",Vector3(0,-0.5,0),Vector3(4.0,0.9,3.4),Vector3.ZERO,false); h.box("planks",Vector3(0,-0.16,2.1),Vector3(1.4,0.12,0.8)); h.box("planks",Vector3(0,-0.38,2.6),Vector3(1.4,0.12,0.6))
	h.box("green_in",Vector3(0,1.5,-1.55),Vector3(1.25,1.15,0.04),Vector3.ZERO,false); h.box("black",Vector3(0,1.5,-1.525),Vector3(1.15,1.05,0.02),Vector3.ZERO,false)
	h.box("planks_in",Vector3(1.35,0.4,-0.9),Vector3(0.9,0.08,1.1)); for x in [1.0,1.7]: for z in [-1.35,-0.45]: h.box("beam",Vector3(x,0.18,z),Vector3(0.07,0.38,0.07),Vector3.ZERO,false)
	for i in 4: h.cyl("beam",Vector3(-1.75,1.1,-1.1+i*0.12),0.012,0.02,2.2,Vector3(0.05,0,-0.1)); h.cyl("lamp_warm",Vector3(-1.3,1.25,-1.45),0.035,0.04,0.1)
	h.cyl("darksteel",Vector3(-1.3,1.32,-1.45),0.02,0.06,0.05); h.box("planks_in",Vector3(-1.3,1.18,-1.45),Vector3(0.5,0.04,0.25),Vector3.ZERO,false)
	var x:=Transform3D(Basis(Vector3.UP,ry),o); Places.merge(g,h,x); var l:=OmniLight3D.new(); l.light_color=Color(1,0.66,0.34); l.light_energy=1.0; l.omni_range=5.0; l.position=x*Vector3(-1.2,1.35,-1.1); l.shadow_enabled=true; add_child(l)
	table_l=Label3D.new(); table_l.transform=x*Transform3D(Basis(),Vector3(0,1.5,-1.51)); table_l.pixel_size=0.0014; table_l.font_size=54; table_l.outline_size=0; table_l.modulate=Color(0.85,0.85,0.75); table_l.shaded=true; table_l.double_sided=false; add_child(table_l)
	_note("fischer",x*Vector3(0.82,1.35,-1.52),ry,true)
func _sled(g:Geo,i:int,c0:Vector2)->void:
	var c:=flat(c0,8.0,1.6); clear_trees(c,4.0); var p:=ter.at(c.x,c.y); at_["sled%d"%i]=p; var ry:=0.7+i*1.9; var x:=Transform3D(Basis(Vector3.UP,ry)*Basis(Vector3.BACK,0.12),p+Vector3(0,0.05,0)); var h:=Geo.new(3+i)
	for s in [-0.38,0.38]: h.box("beam",Vector3(s,0.06,0),Vector3(0.06,0.07,2.3)); h.box("beam",Vector3(s,0.22,-1.28),Vector3(0.06,0.06,0.45),Vector3(0.75,0,0),false); for z in [-0.8,0.0,0.8]: h.box("beam",Vector3(s,0.20,z),Vector3(0.05,0.24,0.05),Vector3.ZERO,false)
	h.planks("planks",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.32,1.05)),0.85,2.1,false,0.16,0.03,Rect2(),0.12); Places.crate(h,Vector3(0.0,0.33,-0.55),0.5,0.15,false); h.box("tarp",Vector3(0.05,0.42,0.35),Vector3(0.6,0.18,0.5),Vector3(0.1,0.3,0.05)); for s in [-0.38,0.38]: h.box("beam",Vector3(s,0.65,1.05),Vector3(0.05,0.8,0.05),Vector3(-0.25,0,0),false)
	h.box("beam",Vector3(0,1.02,1.14),Vector3(0.85,0.05,0.05),Vector3.ZERO,false); Places.merge(g,h,x)
	# Stange mit Tuch, damit man den Schlitten von weitem sieht
	g.cyl("beam",p+Vector3(1.1,1.5,0.4),0.02,0.03,3.2,Vector3(0,0,0.08)); g.box("redpaint",p+Vector3(0.75,2.85,0.4),Vector3(0.6,0.35,0.02),Vector3(0,0.2,-0.1),false)
	var cg:=Geo.new(); Raupe.canister(cg); var q:=x*Vector3(-0.95,0.20,0.3); q.y=ter.height(q.x,q.z)+0.22; props["fuel%d"%i]=_mesh(cg,q,0.5); act(Vector3(0.7,0.8,0.7),q+Vector3(0,0.1,0),func()->String: return "" if state.fuel[i] else "Dieselkanister mitnehmen",func()->void: World.c_story.rpc_id(1,"take",i),0.5); _note("schlitten%d"%i,x*Vector3(0.0,0.86,-0.55),ry)
