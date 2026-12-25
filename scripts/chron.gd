class_name Chron
extends RefCounted
## Chronik der Gruppe: Zaehler, Errungenschaften und die wichtigsten Tage. Gehoert allen, liegt in Story.state.chron und uebersteht jeden Winter.
const FRESH:={"chron":{"n":{},"ach":{},"log":[]}}
const LOG_MAX:=80
## Kennung -> [Name, Text, Zaehler, Menge, Marken]
const DEFS:={
	"n1":["Erste Nacht","Überlebt eine Nacht","day",1,1],
	"n7":["Eine Woche Eis","Erlebt sieben Morgen","day",7,3],
	"n30":["Dauerfrost","Erlebt dreißig Morgen","day",30,10],
	"k25":["Aufgetaut","Besiegt 25 Erfrorene","husk",25,2],
	"k150":["Räumkommando","Besiegt 150 Erfrorene","husk",150,8],
	"w20":["Rudelführer","Erlegt 20 Wölfe","wolf",20,3],
	"h10":["Ruhe jetzt","Bringt 10 Heuler zum Schweigen","howler",10,3],
	"l8":["Minenräumer","Grabt 8 Lauerer aus","lurk",8,3],
	"b5":["Eisbrecher","Bringt 5 Kolosse zu Fall","brute",5,5],
	"fu1":["Spurensucher","Durchsucht 8 Fundstellen","fund",8,3],
	"fu2":["Folge den Krähen","Durchsucht 40 Fundstellen","fund",40,10],
	"t60":["Holzfäller","Fällt 60 Bäume","tree",60,3],
	"f15":["Petri Heil","Angelt 15 Fische","fish",15,3],
	"d3":["Post von oben","Öffnet 3 Versorgungsabwürfe","dropopen",3,2],
	"j5":["Auf Zuruf","Erledigt 5 Funkaufträge","jobdone",5,2],
	"j25":["Rechte Hand der NORDSTERN","Erledigt 25 Funkaufträge","jobdone",25,10],
	"hunt":["Gejagte Jäger","Übersteht die große Jagd","huntpay",1,3],
	"dog":["Bester Freund","Nehmt Buran auf","dogjoin",1,1],
	"dug":["Feine Nase","Buran gräbt 5 Funde aus","dogdug",5,2],
	"leg1":["Fährtenleser","Erlegt eine Legende","legdone",1,2],
	"leg3":["Legendenjäger","Erlegt drei Legenden","legdone",3,8],
	"found":["Spürnase","Durchsucht zehn Fundstellen","found",10,3],
	"snow":["Schneeballschlacht","Trefft einander zehnmal mit Schneebällen","snow",10,1],
	"sf":["Schussfahrt","Fahrt mit dem Rodel 50 km/h","sledfast",1,2],
	"sh":["Kegelbahn","Fahrt fünf Gegner mit dem Rodel um","sledhit",5,3],
	"ton":["Ganz Ohr","Hört alle vier Tonbänder","tape",4,3],
	"crypt":["Unter der Kapelle","Öffnet die Gruft","crypt",1,3],
	"mine":["Glück auf","Bringt das Bergwerk zum Beben","boom",1,3],
	"post":["Horchposten","Öffnet den Horchposten","postopen",1,3],
	"e1":["Der letzte Eisbrecher","Erreicht die NORDSTERN","end",1,5],
	"npc":["Niemand bleibt zurück","Bringt drei Verschollene nach Hause","npchome",3,5],
	"see":["Stille im See","Besiegt den Sänger","quiet",1,8],
	"dawn":["Heimgeleuchtet","Haltet den Gegenton durch","dawn",1,8],
	"free":["Fährmann","Befreit 25 Heimkehrer","freed",25,5],
	"e4":["Vier Winter","Erreicht die NORDSTERN viermal","end",4,20]}
## Ereignis -> Zeile in der Chronik
const LINES:={"dogjoin":"Buran zieht bei uns ein.","huntpay":"Die große Jagd überstanden.","crypt":"Die Gruft unter der Kapelle steht offen.","safe":"Der Tresor im Militärlager ist auf.","silo":"Das Silo ist aufgetaut.","engine":"Die Raupe läuft.","depart":"Aufbruch zum Pass.","end":"An Bord der NORDSTERN.","home":"Zurück im Tal. Ein neuer Winter.","rise":"Etwas ist aus dem See gestiegen.","quiet":"Der Sänger ist tot. Der See schweigt.","dawn":"Der Gegenton hat gehalten. Sie sind heimgegangen."}
var S:Story
var checked:=false
func st()->Dictionary: return S.state.get("chron",FRESH.chron)
func n(k:String)->int: return int(st().n.get(k,0))
func has(id:String)->bool: return st().ach.has(id)
# ---------- Host ----------
func hit(k:String,a:=1)->void:
	var c:=st(); c.n[k]=int(c.n.get(k,0))+a
	for id in DEFS:
		var d:Array=DEFS[id]
		if d[2]==k and not c.ach.has(id) and c.n[k]>=d[3]: c.ach[id]=World.day; S.state.coins+=int(d[4]); _line("Errungenschaft: %s"%d[0]); S.push.call_deferred("ach",id)
## Beim ersten Mal: was ein aelterer Spielstand schon erreicht hat, zaehlt mit
func tick()->void:
	if checked: return
	checked=true; var c:=st(); var s:=S.state
	if c.n.is_empty() and World.day>1: c.n={"day":World.day-1,"jobdone":s.jobs,"tape":s.tapes.size(),"end":s.winter}
	var o:Dictionary=World.orte.state	# Orte haben in 0.9.8 noch nicht gezaehlt
	for x in [["crypt",o.crypt],["boom",o.mine.step>=3],["postopen",o.post.step==2]]: if x[1] and n(x[0])==0: hit(x[0])
	if c.n.is_empty(): return
	for k in c.n.keys(): hit(k,0)
## Laeuft vor jedem Ereignis mit, siehe Story.push
func note(ev:String,v:Variant)->void:
	if ev in ["","ach"]: return
	if ev=="mine": ev=str(v)
	elif ev=="post": ev="post"+str(v)
	if LINES.has(ev): _line(LINES[ev])
	if ev=="legdone": _line("%s ist erlegt."%Legend.DEFS[v[0]][0])
	if ev=="omenset": _line("Zeichen des Winters: %s."%Omen.DEFS[v][0])
	for id in DEFS: if DEFS[id][2]==ev: hit(ev); return
func _line(t:String)->void:
	var l:Array=st().log; l.append([World.day,t]); if l.size()>LOG_MAX: l.pop_front()
# ---------- Alle ----------
func event(ev:String,v:Variant)->void:
	if ev!="ach": return
	World.hud.msg("Errungenschaft: %s (+%d %s)"%[DEFS[v][0],DEFS[v][4],"Marke" if DEFS[v][4]==1 else "Marken"],6); Sfx.ui("pickup",-7,0.7)
