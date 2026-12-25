class_name Dawn
extends Node3D
## Vierter Winter "Die Heimkehrer": Linds Gegenton. Der Schalltrichter muss vom Flugzeugwrack zum Steinkreis getragen werden,
## die Steine geben die Tonfolge vor. Dann drei Minuten den Ton halten: Wer als Heimkehrer in den Kreis kommt, ist frei.
## Auf die Heimkehrer darf man nicht schiessen, Woelfe und Kolosse zehren am Ton.
## Stand (dn) liegt in Story.state beim Host. st: 0 Vorbereitung, 1 der Ton laeuft, 2 geschafft
const FRESH:={"dn":{"st":0,"horn":0,"by":0,"x":0.0,"z":0.0,"seq":0,"t":0.0,"pow":100.0,"free":0,"lost":0}}	## horn: 0 liegt, 1 wird getragen, 2 aufgestellt
const SONG:=180.0
const KEYS:=[[0,1.0],[1,1.125],[4,1.25],[5,1.5],[7,1.6667]]		## [Licht im Steinkreis, Tonhoehe]
const LEN:=[4,6]
const RADIO:=[
	["(Rauschen) … NORDSTERN an das Tal. Setzt euch hin, bevor ihr weiterhört.","Vorgestern stand ein Mann am Kai. Barfuß, ganz ruhig. Er hat nach seiner Schicht gefragt.","Seine Schicht war vor elf Jahren. Schaltet Relaisstation 7 ein. Wir haben da etwas gefunden."],
	["NORDSTERN an Relais 7: Lind hat einen zweiten Ton geschrieben. Einen, der zurückruft.","Dafür braucht es einen Schalltrichter. Der letzte liegt im Flugzeugwrack im Süden. Er ist schwer.","Tragt ihn zum Steinkreis. Die Steine kennen die Melodie, hört ihnen zu.","Und wenn dann welche kommen, langsam und ohne einen Laut: Schießt nicht. Die wollen nach Hause.","Die Raupe braucht wieder Diesel. Aber das kennt ihr ja."],
	["NORDSTERN: Sie sitzen bei uns in der Messe und trinken Tee. Einer lacht.","Wir wissen von keinem einzigen, dass er je zurückgekommen wäre. Bis heute.","Kommt über den Pass. Hier wollen euch ein paar Leute die Hand geben."]]
const END:=["Leinen los. Langsam voraus.","An der Reling stehen Menschen, die ihr aus dem Eis geholt habt. Sie winken dem Tal.","Einer fragt, wie der Winter war. Lang, sagt ihr.","Hinter dem Pass wird der Himmel hell. Zum ersten Mal riecht es nach Erde."]
const FREED:=["Eine Frau sieht auf ihre Hände. Sie sind warm.","Ein Mann sucht in den Taschen nach seinen Schlüsseln.","Jemand sagt leise: Wie spät ist es?","Zwei nehmen sich an der Hand und gehen los.","Ein Junge blinzelt in das Licht.","Einer im Soldatenmantel salutiert und muss lachen."]
var S:Story
var horn:Node3D
var act:Act
var seq:=[]			## Tonfolge, beim Host
var got:=0
var play_q:=[]		## [Sekunden, Stein]
var flash:={}		## Licht -> Resthelligkeit
var send_t:=0.0
var home_t:=0.0
var foe_t:=0.0
var step:=0
var hum:AudioStreamPlayer3D
func st()->Dictionary: return S.state.get("dn",{})
func on()->bool: var w:int=S.state.get("winter",0); return w>0 and w%3==0
func done()->bool: return not on() or st().st==2
func freed()->bool: return on() and st().st==2
func ready()->bool: return on() and S.state.heard>1 and not S.trip.away()
func sings()->bool: return on() and not st().is_empty() and st().st==1
func ring()->Vector3: return World.orte.pos.ring
func start_p()->Vector3: var p:Vector3=World.orte.pos.plane; return S.ter.at(p.x-7.5,p.z+6.5)
func carries(pid:int)->bool: return on() and not st().is_empty() and st().horn==1 and st().by==pid
func setup()->void:
	var o:=ring(); S.act(Vector3(1.8,0.6,1.3),o+Vector3(0,0.25,0),_label,_use,1.2)
	for i in KEYS.size():
		var a:float=TAU*[0,1,4,5,8][i]/9; var q:=S.ter.at(o.x+cos(a)*4.6,o.z+sin(a)*4.6); S.act(Vector3(1.3,2.0,1.3),q+Vector3(0,1.1,0),func()->String: return "Den Stein anschlagen" if ready() and st().horn==2 and st().seq<LEN.size() else "",func()->void: World.c_story.rpc_id(1,"stone",i))
	hum=AudioStreamPlayer3D.new(); hum.stream=Sfx.loop("lure"); hum.unit_size=9; hum.max_db=-7; hum.volume_db=-8; hum.max_distance=130; hum.bus="Effekte"; hum.pitch_scale=1.5; hum.position=o+Vector3(0,2,0); add_child(hum)
func _label()->String:
	if not ready(): return ""
	var s:=st()
	if s.horn==1: return "Schalltrichter aufstellen" if carries(World.local.pid) else ""
	if s.horn==0: return "Hier fehlt der Schalltrichter"
	if s.seq<LEN.size(): return "Den Steinen zuhören (%d von %d)"%[s.seq+1,LEN.size()]
	return "Den Gegenton anstimmen" if s.st==0 else ""
func _use()->void: World.c_story.rpc_id(1,"altar",null)
func refresh()->void:
	if World.orte==null or not World.orte.pos.has("ring") or st().is_empty(): return
	var want:bool=ready() and st().st<2
	if not want: if horn: horn.queue_free(); horn=null
	if not want or horn: return
	horn=Node3D.new(); add_child(horn); var g:=Geo.new(12); g.cyl("yellow",Vector3(0,0.42,-0.35),0.10,0.42,0.95,Vector3(PI/2,0,0),false,22); g.cyl("darksteel",Vector3(0,0.42,0.28),0.13,0.13,0.36,Vector3(PI/2,0,0),false,16); g.cyl("darksteel",Vector3(0,0.42,-0.83),0.44,0.44,0.03,Vector3(PI/2,0,0),false,22)
	for x in [-0.22,0.22]: g.box("darksteel",Vector3(x,0.18,0.1),Vector3(0.05,0.42,0.05),Vector3(0,0,-x),false)
	var m:=MeshInstance3D.new(); m.mesh=g.mesh(); horn.add_child(m); act=Act.make(Vector3(1.1,1.0,1.5),Vector3(0,0.4,0),func()->String: return "Schalltrichter tragen" if st().horn==0 else "",func()->void: World.c_story.rpc_id(1,"horn",null),1.0); horn.add_child(act)
# ---------- Host ----------
func ask(w:String,v:Variant,by:int)->bool:
	var s:=st()
	match w:
		"horn": if ready() and s.horn==0: s.horn=1; s.by=by; S.push("horn",null)
		"downed":
			if carries(by): _drop(by)
			return false
		"horndrop": if carries(by): _drop(by)
		"altar":
			if not ready(): return true
			if carries(by): s.horn=2; s.by=0; S.push("hornup",null)
			elif s.horn==2 and s.seq<LEN.size(): _new_seq()
			elif s.horn==2 and s.st==0: _begin()
		"stone":
			if not ready() or s.horn!=2 or s.seq>=LEN.size() or not v is int or v<0 or v>=KEYS.size(): return true
			S.push("tone",v); if seq.is_empty(): return true
			if seq[got]!=v: seq=[]; got=0; S.push("wrong",null); _wolves(); return true
			got+=1; if got>=seq.size(): s.seq+=1; seq=[]; got=0; S.push("right",null)
		_: return false
	return true
func _wolves()->void: if not quiet_test(): World.spawn_near(ring(),1+World.players.size(),true,34.0,46.0,["wolf"])
func quiet_test()->bool: return Game.args.has("nospawn") and not Game.args.has("story")
func _drop(by:int)->void:
	var p:Player=World.players.get(by); var s:=st(); s.horn=0; s.by=0; if p: s.x=p.position.x; s.z=p.position.z
	S.push("horndown",null)
func _new_seq()->void:
	seq=[]; got=0
	for i in LEN[st().seq]:
		var k:=randi()%KEYS.size(); if seq.size() and seq[-1]==k: k=(k+1)%KEYS.size()
		seq.append(k)
	S.push("song",seq)
func _begin()->void: var s:=st(); s.st=1; s.t=SONG; s.pow=100.0; s.free=0; s.lost=0; home_t=3.0; foe_t=16.0; step=0; S.push("begin",null)
func total()->int: return 12+4*(World.players.size()-1)
func tick(d:float)->void:
	if not on(): return
	var s:=st(); if s.horn==1 and not World.players.has(s.by): _drop(int(s.by))
	if horn==null and ready() and s.st<2: refresh()
	if s.st!=1: return
	var near:=0; for e:Enemy in World.enemies.values(): if not e.dead and e.kind!="heim" and e.kind!="ren" and e.position.distance_to(ring())<8.5: near+=2 if e.big else 1
	var here:bool=World.players.values().any(func(p:Player)->bool: return not p.downed and p.position.distance_to(ring())<30.0)
	s.pow=clampf(s.pow+d*(2.5 if near==0 and here else -3.5*maxi(near,1)),0.0,100.0); if here: s.t-=d
	send_t-=d; if send_t<=0: send_t=2.0; S.push("",null)
	if s.pow<=0: s.st=0; _clear(); S.push("fail",null); return
	if s.t<=0: s.t=0.0; s.st=2; s.free+=_clear(); var pay:=3+int(s.free)/2; S.state.coins+=pay; S.push("dawn",pay); return
	home_t-=d; foe_t-=d
	if home_t<=0 and step<total() and s.t>22.0: home_t=(SONG-34.0)/total(); step+=1; _spawn("heim",30.0,36.0)
	if foe_t<=0 and s.t>15.0:
		foe_t=30.0; var i:=int((SONG-s.t)/30.0); if quiet_test(): return
		var k:Array=[["wolf","wolf"],["wolf","wolf","wolf"],["howler","wolf","wolf"],["wolf","wolf","wolf","wolf"],["brute","wolf"],["wolf","wolf","howler"]][mini(i,5)].duplicate(); for j in World.players.size()-1: k.append("wolf")
		World.s_msg.rpc("Das Rudel hört den Ton nicht. Aber es sieht das Licht.",4); for t in Trip.sized(k): var e:=_spawn(t,38.0,46.0); if e: e.alert(ring(),999)
func _spawn(k:String,a:float,b:float)->Enemy:
	var w:=randf()*TAU; var c:=ring()+Vector3(cos(w),0,sin(w))*randf_range(a,b); return World.spawn_enemy(S.ter.at(c.x,c.z,0.1),ring(),k)
## Uebrige Heimkehrer: bei Erfolg sind auch sie frei
func _clear()->int:
	var n:=0; for id in World.enemies.keys(): if World.enemies[id].kind=="heim" and not World.enemies[id].dead: n+=1; World.s_egone.rpc(id)
	return n
func home(e:Enemy)->void: st().free+=1; S.push("freed",e.position); World.s_egone.rpc(e.id)
func hurt_one()->void: if sings(): st().lost+=1; S.push("lost",null)
# ---------- Alle ----------
func goals()->Array:
	if not on() or S.state.heard<2: return []
	var s:=st()
	if s.st==2: return [["Den Heimkehrern den Weg gezeigt (%d)"%s.free,true]]
	if s.st==1: return [["Den Ton halten: %d:%02d, Kraft %d %%. Nicht auf Heimkehrer schießen (%d frei)"%[int(s.t)/60,int(s.t)%60,int(s.pow),s.free],false]]
	var o:=[["Schalltrichter vom Flugzeugwrack zum Steinkreis tragen",s.horn==2]]; if s.horn==2: o.append(["Den Steinen zuhören und die Tonfolge nachspielen (%d von %d)"%[s.seq,LEN.size()],s.seq>=LEN.size()])
	if s.seq>=LEN.size(): o.append(["Am Steinkreis den Gegenton anstimmen und drei Minuten halten",false])
	return o
func marks()->Array:
	if not ready() or st().st==2: return []
	var c:=Color(0.55,0.95,0.80); var s:=st()
	if s.horn==0: return [[(horn.position if horn else start_p())+Vector3(0,1.5,0),c,"Schalltrichter"]]
	return [[ring()+Vector3(0,2.5,0),c,"Steinkreis"]]
func event(ev:String,v:Variant)->void:
	var hud:=World.hud
	match ev:
		"horn": hud.msg("%s trägt den Schalltrichter. Das geht nur langsam. Linksklick setzt ihn ab."%World.names.get(st().by,"Jemand"),4)
		"horndown": hud.msg("Der Schalltrichter liegt im Schnee.",4)
		"hornup": Sfx.at("build",ring(),-3,40,0.7); hud.msg("Der Trichter steht. Jetzt den Steinen zuhören.",5)
		"song": play_q=[]; for i in v.size(): play_q.append([0.8+i*0.85,v[i]])
		"tone": _tone(v)
		"wrong": hud.msg("Falscher Ton. Hört noch einmal zu.",4); Sfx.at("empty",ring(),-6,30,0.5)
		"right": hud.msg("Die Steine schwingen mit."+(" Noch eine Folge, diesmal länger." if st().seq<LEN.size() else " Der Gegenton ist bereit."),5); for i in KEYS.size(): flash[KEYS[i][0]]=1.6
		"begin": hud.msg("Der Ton steht. Sie kommen, langsam und still. Schießt nicht auf sie.",7); Sfx.at("tone",ring(),0,120,0.75)
		"freed":
			for k in 2: World._puff(v+Vector3(0,0.9,0),Vector3.UP)
			Sfx.at("tone",v,-5,70,[1.0,1.125,1.25,1.5,1.6667][randi()%5]); hud.toast(FREED[int(st().free)%FREED.size()])
		"lost": hud.msg("Das war ein Heimkehrer. Schießt nicht auf die mit dem warmen Licht.",5)
		"fail": hud.msg("Der Ton bricht ab. Vertreibt die Wölfe und stimmt ihn noch einmal an.",6)
		"dawn": hud.msg("Der Ton verklingt. %d sind frei. +%d Marken"%[st().free,v],8); Sfx.at("horn",ring()+Vector3(0,3,-200),-6,300,0.9); S.journal.say(["NORDSTERN: Wir sehen Lichter am Pass. Viele. Sie gehen aufrecht.","Heute Nacht wird es ruhiger bei euch."])
func _tone(i:int)->void: var o:=ring(); var a:float=TAU*[0,1,4,5,8][i]/9; Sfx.at("tone",o+Vector3(cos(a)*4.6,1.2,sin(a)*4.6),-1,45,KEYS[i][1]); flash[KEYS[i][0]]=1.0
func _process(d:float)->void:
	if S.state.is_empty() or hum==null: return
	for k in flash.keys(): flash[k]-=d*1.5; if flash[k]<=0: flash.erase(k)
	for q in play_q: q[0]-=d
	if play_q.size() and play_q[0][0]<=0: _tone(play_q.pop_front()[1])
	var s:=st(); if sings() and not hum.playing: hum.play()
	elif not sings() and hum.playing: hum.stop()
	if sings() and not multiplayer.is_server(): s.t=maxf(0.0,s.t-d)
	if horn==null or World.local==null: return
	if s.horn==1 and World.players.has(s.by): var p:Player=World.players[s.by]; var y:=p.yaw if p.mine else p.net_yaw; horn.position=horn.position.lerp(p.position+Vector3(0.1,0.75,0.5).rotated(Vector3.UP,y),minf(1,d*14)); horn.rotation.y=y+PI
	elif s.horn==2: horn.position=ring()+Vector3(0,0.55,0); horn.rotation.y=0.4
	elif s.horn==0: var q:=S.ter.at(s.x,s.z) if s.x!=0.0 or s.z!=0.0 else start_p(); horn.position=q
	act.process_mode=Node.PROCESS_MODE_INHERIT
	for c in act.get_children(): c.disabled=s.horn!=0
