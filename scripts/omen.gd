class_name Omen
extends RefCounted
## Zeichen des Winters: zu Beginn jedes Winters liegen drei Eigenheiten zur Wahl, eine gilt bis zur Abfahrt.
## Jede bringt einen Vorteil und einen Haken. Stand: Story.state.omen, die Wirkung fragen die anderen Dateien ueber is_()/f() ab.
const FRESH:={"omen":{"opts":[],"k":""},"omenlast":""}
## Kennung -> [Name, Vorteil, Haken]
const DEFS:={
	"wolf":["Wolfswinter","Wölfe geben doppelt so viel Fleisch und Stoff","Nachts kommen vor allem Rudel"],
	"still":["Stille Nächte","Nur jede zweite Nacht greift etwas an","Dann sind es um die Hälfte mehr"],
	"sturm":["Sturmwinter","Nach jedem Sturm kommt ein Versorgungsabwurf","Stürme ziehen doppelt so oft auf"],
	"klar":["Klarer Himmel","Es gibt keine Stürme","Es ist immer 5 Grad kälter"],
	"reich":["Volle Speicher","In Kisten liegt die Hälfte mehr","Gegner halten ein Viertel mehr aus"],
	"marken":["Gute Preise","Jeder Auftrag bringt 2 Marken mehr","In Kisten liegt ein Viertel weniger"],
	"mild":["Milder Winter","Es ist 6 Grad wärmer","Aufgetaute Erfrorene laufen schneller"],
	"nord":["Nordlichtjahr","Nach jeder besonderen Nacht gibt es 2 Marken","Jede Nacht ist eine besondere Nacht"],
	"harz":["Harziges Holz","Feuer und Fackeln brennen die Hälfte länger","Der Rauch lockt nachts zwei Gegner mehr an"],
	"glas":["Dünnes Eis","Eure Treffer sind ein Viertel stärker","Die der Gegner auch"]}
const FIRST:=2		## im ersten Winter erst ab Tag 2, damit der Anfang ruhig bleibt
var S:Story
var asked:=0
func st()->Dictionary: return S.state.get("omen",FRESH.omen)
func is_(k:String)->bool: return st().get("k","")==k
## Faktor a, wenn das Zeichen gilt, sonst 1
func f(k:String,a:float)->float: return a if is_(k) else 1.0
func boxes()->float: return f("reich",1.5)*f("marken",0.75)
func temp()->float: return 6.0 if is_("mild") else (-5.0 if is_("klar") else 0.0)
func foes()->int: return 2 if is_("harz") else 0
func open()->bool: return st().opts.size()>0 and st().k==""
func tick()->void:
	var o:=st(); if o.k!="" or o.opts.size() or S.state.heard<1 or (S.state.winter==0 and World.day<FIRST) or (Game.args.has("nospawn") and not Game.args.has("story")): return
	draw()
func draw()->void:
	var l:=DEFS.keys().filter(func(k:String)->bool: return k!=S.state.get("omenlast","")); l.shuffle(); S.state.omen={"opts":l.slice(0,3),"k":""}; S.push("omen",null)
func ask(w:String,v:Variant)->bool:
	if w!="omen": return false
	if open() and v is String and st().opts.has(v):
		S.state.omen.k=v; S.state.omenlast=v; if v=="klar": World.storm_left=minf(World.storm_left,1.0); World.warned=false; World.wx.storm_t=0.0
		S.push("omenset",v)
	return true
func goals()->Array: return [["Zeichen des Winters wählen (Tagebuch, J)",false]] if open() else []
func event(ev:String,v:Variant)->void:
	var hud:=World.hud
	if ev=="omen": S.journal.say(["Auf der Rückseite des Hüttenkalenders hat jemand drei Winter vorhergesagt. Einer davon wird eurer. Seht im Tagebuch nach (J)."])
	if ev=="omenset":
		hud.msg("%s: %s. %s."%[DEFS[v][0],DEFS[v][1],DEFS[v][2]],8); Sfx.ui("power",-14,0.7)
		if hud.mode=="journal" and S.journal.page=="omen": S.journal.omen()
