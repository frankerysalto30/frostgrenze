class_name Tips
extends RefCounted
## Kurze Hinweise, wenn etwas zum ersten Mal vorkommt. Welche schon gezeigt wurden, merkt sich die Einstellungsdatei.
const T:={
	"start":"Durchsuche die Hütte mit {use}. Holz bekommst du mit der Axt von Bäumen.",
	"cold":"Du kühlst aus. Der orange Balken unten links zeigt deine Körpertemperatur. Feuer, Wände und dichte Kleidung helfen.",
	"wet":"Nasse Kleidung wärmt kaum. Am Feuer trocknest du.",
	"night":"Nachts wird es kälter, und es kommen mehr Gegner. Hinter Wänden an einem Feuer bist du am sichersten.",
	"storm":"Im Sturm kühlst du viermal so schnell aus. Vier Wände und ein Dach reichen als Schutz.",
	"full":"Der Rucksack ist fast voll. Baue eine Truhe ({build}). {stash} lagert alles ein, wovon dort schon etwas liegt.",
	"chest":"Material aus Truhen in der Nähe zählt beim Bauen und Herstellen mit. {fill} füllt Patronen, Verbände und Essen auf.",
	"bench":"An der Werkbank nähst du warme Kleidung. Gedrückt halten stellt weiter her, mit Umschalt gleich fünf.",
	"hurt":"Du bist verletzt. {heal} legt einen Verband an. Wer warm ist, heilt langsam von selbst.",
	"ammo":"Patronen sind knapp. An der Werkbank werden aus 3 Schrott 6 Patronen.",
	"lock":"Mit der mittleren Maustaste sperrst du Fächer. Sortieren und Einlagern lassen sie dann in Ruhe.",
	"dmg":"Ein Bauteil ist beschädigt. Im Baumodus bessert {reload} aus, mit Umschalt alles im Umkreis.",
	"map":"{map} öffnet die Karte. Mit Umschalt und Linksklick schreibst du eine Notiz darauf."}
static func check(p:Player,hud:Hud)->String:
	var w:=World; var c:={
		"start":true,"cold":p.body<36.2,"wet":p.wet>45.0,"night":w.wx.dayl<0.25,"storm":w.wx.storm>0.5,"hurt":p.hp<55.0 and p.count("bandage")>0,"ammo":p.wpn==1 and p.count("ammo")+p.mag<5,
		"full":p.bag.slice(Bag.HOT).filter(func(s:Dictionary)->bool: return s.is_empty()).size()<6,"chest":w.near_chests(p.position).size()>0,"bench":hud.inv.open and hud.inv.bench,"lock":hud.inv.open and Bag.totals(p.bag).size()>9,
		"dmg":w.structs.size()<200 and w.damaged(p.position).size()>0,"map":w.orte.state.get("seen",[]).size()>2}
	for k in c: if c[k] and not Game.cfg.told.has(k): return k
	return ""
