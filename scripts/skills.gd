class_name Skills
extends RefCounted
## Fertigkeiten: Wer etwas oft tut, wird darin besser. Jeder Spieler hat eigene, sie liegen in Player.data() beim Host.
## Stufe 0 bis 10. Nach Winterwechsel und Tod bleiben sie erhalten.
const MAX:=10
## Name, wodurch sie steigt, Wirkung je Stufe in Prozent, Text zur Wirkung
const DEFS:={
	"lauf":["Ausdauer","Rennen",4,"Rennen kostet %d %% weniger Kraft"],
	"schuss":["Schießen","Treffer mit dem Gewehr",4,"%d %% schneller laden und ruhiger zielen, etwas mehr Schaden"],
	"axt":["Nahkampf","Treffer mit der Axt",4,"%d %% mehr Schaden, Schläge kosten weniger Kraft"],
	"holz":["Holzfällen","Bäume schlagen",5,"%d %% Aussicht, dass ein Hieb doppelt zählt"],
	"frost":["Abhärtung","Frieren und trotzdem weitergehen",2,"Du kühlst %d %% langsamer aus"],
	"heil":["Versorgen","Verbände anlegen, Mitspielern aufhelfen",7,"Verbände heilen %d %% mehr, Aufhelfen geht schneller"],
	"hand":["Handwerk","Bauen, ausbessern, herstellen",4,"%d %% Aussicht auf ein Stück mehr bei Patronen, Verbänden und Wurfsachen"]}
var xp:={}
var p:Player
func _init(o:Player)->void: p=o
## Punkte, die man insgesamt fuer eine Stufe braucht
static func need(l:int)->float: return 8.0*pow(l,1.6)
func lvl(k:String)->int: return level(xp.get(k,0.0))
static func level(x:float)->int:
	var l:=0; while l<MAX and x>=need(l+1): l+=1
	return l
## Fortschritt zur naechsten Stufe, 0 bis 1
func part(k:String)->float: var l:=lvl(k); return 1.0 if l>=MAX else (xp.get(k,0.0)-need(l))/(need(l+1)-need(l))
## Wirkung als Anteil, z. B. 0.12 fuer 12 %
func f(k:String)->float: return lvl(k)*DEFS[k][2]*0.01
static func effect(k:String,l:int)->String: return DEFS[k][3]%(l*DEFS[k][2])
func up(k:String,n:float)->void:
	if not p.mine: return
	var a:=lvl(k); xp[k]=minf(need(MAX),xp.get(k,0.0)+n); var b:=lvl(k)
	if b>a: World.hud.toast("%s Stufe %d: %s"%[DEFS[k][0],b,effect(k,b)]); Sfx.ui("pickup",-13,0.8)
func load_from(d:Dictionary)->void: xp={}; for k in DEFS: if d.has(k): xp[k]=clampf(float(d[k]),0,need(MAX))
