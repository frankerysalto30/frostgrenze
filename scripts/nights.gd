class_name Nights
extends RefCounted
## Besondere Naechte ab Tag 3. Der Host waehlt am Nachmittag, alle sehen es an Himmel und Meldung. Stand: Story.state.night
const FRESH:={"night":{"day":0,"k":""}}
## Kennung -> [Gewicht, Ansage, Text der Nachtwelle]
const DEFS:={
	"":[40,"",""],
	"wolf":[14,"Die Vögel sind still und das Rudel sammelt sich. Heute wird eine Wolfsnacht. Fackeln helfen.","Das Rudel jagt!"],
	"fog":[16,"Vom See zieht Nebel auf. Heute Nacht seht ihr sie erst, wenn sie da sind.","Schritte im Nebel …"],
	"frost":[14,"Eisnacht: Es wird so kalt, dass selbst die Erfrorenen kaum vorankommen. Bleibt am Feuer.",""],
	"hunt":[16,"Der Ton ist heute lauter als sonst. Sie kommen von zwei Seiten. Haltet durch, die NORDSTERN zahlt dafür.","Die große Jagd beginnt!"]}
var S:Story
var bonus:=false		## grosse Jagd ueberstanden: Marken am Morgen
func kind()->String:
	var n:Dictionary=S.state.get("night",{}); if n.is_empty() or n.k=="": return ""
	var h:float=World.wx.hour; return n.k if (World.day==n.day and h>15.6) or (World.day==n.day+1 and h<7.2) else ""
func tick()->void:
	var s:=S.state; var h:float=World.wx.hour
	if bonus and h>7.5 and h<12.0: bonus=false; s.coins+=3; S.push("huntpay",null)
	if s.omen.k=="nord" and s.night.k!="" and World.day==s.night.day+1 and h>7.5 and h<12.0 and not s.night.has("paid"): s.night.paid=true; s.coins+=2; S.push("nordpay",null)
	if World.day<3 or h<14.6 or h>15.5 or s.night.day==World.day or (Game.args.has("nospawn") and not Game.args.has("story")): return
	pick()
func pick(k:="?")->void:
	if k=="?":
		var l:=DEFS.keys().filter(func(x:String)->bool: return x=="" or x!=S.state.night.k)	# nie zweimal dieselbe
		if S.omen.is_("nord"): l.erase("")
		var sum:=0; for x in l: sum+=DEFS[x][0]
		var r:=randi()%sum
		for x in l:
			r-=DEFS[x][0]
			if r<0: k=x; break
		if quiet() and k in ["wolf","hunt"]: k=""
	S.state.night={"day":World.day,"k":k}; S.push("night",null)
func event(ev:String)->void:
	if ev=="night" and S.state.night.k!="": S.journal.say(["NORDSTERN: "+DEFS[S.state.night.k][1]])
	if ev=="nordpay": World.hud.msg("Nordlichtjahr: +2 Marken für diese Nacht.",4); Sfx.ui("pickup",-10,0.8)
	if ev=="huntpay": World.hud.msg("Die große Jagd ist überstanden: +3 Marken.",5); Sfx.ui("pickup",-8,0.8)
## Zeichen "Stille Naechte": an ungeraden Tagen kommt nichts
func quiet()->bool: return S.omen.is_("still") and World.day%2==1
## Nachtwelle, n ist die uebliche Zahl
func wave(n:int)->void:
	if quiet(): World.s_msg.rpc("Heute Nacht bleibt es still.",5); return
	var k:=kind(); var t:String=DEFS[k][2]; n=roundi((n+S.omen.foes())*S.omen.f("still",1.5))
	match k:
		"wolf": World._wave(t,n+1,["wolf"])
		"fog": World._wave(t,n)
		"frost": pass
		"hunt": bonus=true; World._wave(t,n); World._wave("Und noch mehr!",maxi(2,n/2))
		_: World._wave("Etwas kommt aus der Dunkelheit …",n,["wolf","wolf","husk"] if S.omen.is_("wolf") else [])
func cold()->float: return -13.0 if kind()=="frost" else 0.0
