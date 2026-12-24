class_name Tapes
extends Node3D
## Nebenspur "Der Ton": vier Tonbaender von Dr. Lind an den Orten im Tal. Wer alle hat, kann die Lockboje bauen.
## Der Stand liegt in Story.state.tapes (Host), er bleibt auch in den naechsten Wintern erhalten.
const TAPES:={
	"plane":["Tonband 1: Im Flugzeug",["Lind, erste Aufnahme. Wir bringen das Echolot ins Tal. Unter dem See liegt etwas, das antwortet, wenn man lange genug wartet.","Der Pilot sagt, da ist Licht unter dem Eis. Ich habe ihn gebeten, noch eine Runde zu drehen."]],
	"mill":["Tonband 2: Im Sägewerk",["Lind, zweite Aufnahme. Die Leute vom Sägewerk haben uns das Bohrgestänge gebaut. Bei elf Metern fing das Eis an zu singen.","Ein einziger Ton, sehr tief. Man hört ihn weniger, als dass man ihn im Brustkorb hat.","Am nächsten Morgen standen drei von ihnen am Ufer, barfuß. Sie haben nicht gefroren."]],
	"chapel":["Tonband 3: In der Kapelle",["Lind, dritte Aufnahme. Wir sind noch sechs. Wer einschläft, hört den Ton. Wer den Ton hört, geht hinaus.","Solange die Glocke läutet, bleibt er weg. Also läuten wir abwechselnd.","Die Wölfe hören ihn nicht. Nur wir."]],
	"tower":["Tonband 4: Auf dem Wachturm",["Lind, letzte Aufnahme. Ich habe den Ton auf Band. Spielt man ihn ab, kommen sie und bleiben stehen. Sie greifen nicht an. Sie hören zu.","Ein Stück Stahl, Schrott für das Gehäuse, etwas Stoff als Membran. Mehr braucht die Boje nicht.","Werft sie weit weg von euch. Und hört selbst nicht zu lange hin."]]}
const ALL_RADIO:=["NORDSTERN an das Tal: Dieser Ton auf eurer Frequenz. Den kennen wir.","Er kommt auch hier aus dem Eis, jede Nacht ein wenig lauter. Darum warten wir nicht ewig."]
var S:Story
var node:={}
var spool:={}
var t:=0.0

func count()->int: return S.state.get("tapes",[]).size()
func all()->bool: return count()==TAPES.size()
func ask(w:String,v:Variant)->bool:
	if w!="tape": return false
	if TAPES.has(v) and not S.state.tapes.has(v): S.state.tapes.append(v); S.push("tape",v)
	return true
func event(ev:String,v:Variant)->void:
	if ev!="tape": return
	refresh(); Sfx.ui("empty",-10,0.8); S.journal.say(TAPES[v][1]+(ALL_RADIO if all() else []))
	World.hud.toast("Tonband %d von %d. Zum Nachlesen im Tagebuch (J)."%[count(),TAPES.size()]); if all(): World.hud.toast("Neu an der Werkbank: Lockboje")
func goals()->Array:
	if count()==0: return []
	var o:=PackedStringArray(); for k in TAPES: if not S.state.tapes.has(k): o.append(Orte.NAMES[k])
	return [["Tonbänder von Dr. Lind: %d von %d%s"%[count(),TAPES.size(),"" if o.is_empty() else " (noch: %s)"%", ".join(o)],all()]]
func entries()->Array:
	var o:=[]
	for k in S.state.get("tapes",[]): if TAPES.has(k): o.append([TAPES[k][0],"\n".join(TAPES[k][1])])
	return o
func place()->void:
	for k in TAPES:
		var n:=Node3D.new(); add_child(n); node[k]=n; var g:=Geo.new(3)
		# Kleines Tonbandgeraet mit zwei Spulen
		g.box("green_in",Vector3(0,0.05,0),Vector3(0.30,0.10,0.22)); g.box("darksteel",Vector3(0,0.102,0),Vector3(0.27,0.006,0.19),Vector3.ZERO,false); g.box("lamp_red",Vector3(0.12,0.108,0.08),Vector3(0.012,0.008,0.012),Vector3.ZERO,false); g.box("black",Vector3(0,0.05,0.112),Vector3(0.2,0.05,0.006),Vector3.ZERO,false)
		var m:=MeshInstance3D.new(); m.mesh=g.mesh(); n.add_child(m); spool[k]=[]
		for x in [-0.065,0.065]:
			var sg:=Geo.new(); sg.cyl("black",Vector3.ZERO,0.052,0.052,0.012,Vector3.ZERO,false,20); sg.cyl("paper",Vector3(0,0.007,0),0.018,0.018,0.004); sg.box("paper",Vector3(0.033,0.007,0),Vector3(0.018,0.003,0.01),Vector3.ZERO,false)
			var sm:=MeshInstance3D.new(); sm.mesh=sg.mesh(); sm.position=Vector3(x,0.113,-0.015); n.add_child(sm); spool[k].append(sm)
		n.add_child(Act.make(Vector3(0.45,0.4,0.42),Vector3(0,0.1,0),func()->String: return "Tonband abhören" if not S.state.tapes.has(k) else "Tonband noch einmal hören",func()->void: _use(k)))
	refresh()
func _use(k:String)->void:
	if S.state.tapes.has(k): S.journal.say(TAPES[k][1])
	else: World.c_story.rpc_id(1,"tape",k)
## Wo jemand gebaut hat, fehlt der Ort. Dann steht das Geraet in der Jagdhuette
func refresh()->void:
	if node.is_empty() or World.orte==null: return
	var off:Array=World.orte.state.get("off",[]); var i:=0
	for k in TAPES:
		var o:Vector3=World.orte.pos[k]; var x:=Transform3D()
		match k:
			"tower": x=Transform3D(Basis(Vector3.UP,PI/2),o+Vector3(-1.2,Orte.TOP+0.747,-0.30))
			"mill": x=Transform3D(Basis(Vector3.UP,0.35),o)*Transform3D(Basis(Vector3.UP,0.2),Vector3(-4.2,0.902,-2.4))
			"chapel": x=Transform3D(Basis(Vector3.UP,2.4),o)*Transform3D(Basis(Vector3.UP,-0.2),Vector3(-1.45,0.482,-0.2))
			"plane": x=Transform3D(Basis(Vector3.UP,0.5),S.ter.at(o.x-1.55,o.z+5.9,0.03))
		if off.has(k): x=Transform3D(Basis(Vector3.UP,PI/2),Vector3(-2.35,S.ter.pad_y["cabin"]+0.19,18.3+i*0.4))
		node[k].transform=x; i+=1
func _process(d:float)->void:
	t-=d; if t<=0: t=2.0; refresh()
	if S.state.is_empty(): return
	for k in spool: if S.state.get("tapes",[]).has(k): for m in spool[k]: m.rotation.y-=d*1.6
