class_name Build
extends RefCounted
## Bauteile: Kosten, Aussehen, Raster
const G:=3.0
const WH:=2.85
const DEFS:={
	"campfire":{"name":"Lagerfeuer","cost":{"wood":4},"hp":60,"info":"Wärmt im Umkreis von 7 m. Ein Holz brennt 2,5 Minuten."},
	"foundation":{"name":"Fundament","cost":{"wood":4},"hp":400,"info":"Grundfläche 3 × 3 m. Weitere rasten daneben ein."},
	"wall":{"name":"Wand","cost":{"wood":4},"hp":300,"info":"Hält Wind ab."},
	"window":{"name":"Fensterwand","cost":{"wood":4,"scrap":1},"hp":240,"info":"Sicht nach draußen, trotzdem windgeschützt."},
	"door":{"name":"Türwand","cost":{"wood":5,"scrap":1},"hp":260,"info":"Mit E öffnen und schließen."},
	"roof":{"name":"Dach / Decke","cost":{"wood":5},"hp":300,"info":"Hält Schnee ab. Darauf kann man weiterbauen."},
	"stove":{"name":"Ofen","cost":{"scrap":6},"hp":300,"info":"Heizt stärker als ein Lagerfeuer. Ein Holz brennt 4 Minuten."},
	"chest":{"name":"Truhe","cost":{"wood":6},"hp":200,"info":"Gemeinsames Lager. Material daraus zählt beim Bauen mit."},
	"bench":{"name":"Werkbank","cost":{"wood":6,"scrap":4},"hp":200,"info":"Nötig für Kleidung und Munition."},
	"spikes":{"name":"Barrikade","cost":{"wood":3},"hp":350,"info":"Bremst Angreifer aus."},
	"lantern":{"name":"Laterne","cost":{"scrap":2},"hp":60,"info":"Licht für die Basis."},
	"bed":{"name":"Bett","cost":{"wood":6,"cloth":4},"hp":150,"info":"Hier wachst du auf. Nachts schlafen. Braucht Wände und Dach."},
	"trap":{"name":"Fangeisen","cost":{"scrap":5},"hp":120,"info":"Verletzt den ersten Angreifer und hält ihn fest. Danach neu spannen."},
	"stairs":{"name":"Treppe","cost":{"wood":6},"hp":250,"info":"Führt auf die nächste Decke. Darüber die Decke weglassen."},
	"slope":{"name":"Dachschräge","cost":{"wood":5},"hp":300,"info":"Zwei gegenüber ergeben ein Spitzdach. Mit Q drehen."},
	"palisade":{"name":"Palisade","cost":{"wood":5},"hp":450,"info":"Zaun aus Stämmen, ohne Fundament. Rastet am nächsten Stück ein."},
	"gate":{"name":"Palisadentor","cost":{"wood":6,"scrap":2},"hp":350,"info":"Tor für den Palisadenzaun. Mit E öffnen."},
	"torch":{"name":"Fackel","cost":{"wood":1,"cloth":1},"hp":50,"info":"Hält Wölfe auf Abstand. Ein Holz brennt 10 Minuten."},
	"table":{"name":"Tisch","cost":{"wood":5},"hp":150,"info":"Wer hier warm isst, bleibt 8 statt 5 Minuten satt."},
	"baro":{"name":"Wetterstation","cost":{"scrap":4,"wood":2},"hp":80,"info":"Sagt, wann der nächste Sturm kommt und wie kalt die Nacht wird."},
	"sign":{"name":"Schild","cost":{"wood":2},"hp":80,"info":"Mit E beschriften. Steht auch auf der Karte."},
	"sack":{"name":"Beutel","cost":{},"hp":100,"info":""},
}
const ORDER:=["campfire","foundation","wall","window","door","roof","stove","chest","bench","spikes","lantern","bed","trap","stairs","slope","palisade","gate","torch","table","baro","sign"]
## Gruppen im Baumenue
const GROUPS:=[["Haus",["foundation","wall","window","door","roof","slope","stairs"]],["Wärme und Licht",["campfire","stove","torch","lantern"]],["Einrichtung",["chest","bench","bed","table","baro","sign"]],["Schutz",["palisade","gate","spikes","trap"]]]
## Holz, das zum vollstaendigen Ausbessern noetig ist: 1 Holz fuer 40 %
static func repair_cost(s:Structure)->int: return ceili((1.0-s.hp/float(DEFS[s.type].hp))/0.4-0.001)
static var cache:={}

static func geo(t:String)->Geo:
	var g:=Geo.new(t.hash())
	match t:
		"foundation":
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,-0.03,G/2)),G,G,true,0.25,0.06)
			for x in [-1.42,0.0,1.42]: g.box("beam",Vector3(x,-0.16,0),Vector3(0.14,0.2,G),Vector3.ZERO,false)
			for x in [-1.4,1.4]:
				for z in [-1.4,1.4]: g.box("beam",Vector3(x,-1.1,z),Vector3(0.18,2.0,0.18),Vector3.ZERO,false)
			g.solid(Vector3(0,-0.15,0),Vector3(G,0.3,G)); g.solid(Vector3(0,-0.9,0),Vector3(G-.1,1.4,G-.1))
		"wall","window","door":
			var hole:=Rect2(-0.55,1.05,1.1,0.95) if t=="window" else (Rect2(-0.52,0,1.04,2.12) if t=="door" else Rect2())
			g.planks("newwood",Transform3D(Basis(),Vector3(0,0,0.045)),G,WH,true,0.2,0.035,hole); g.planks("newwood_h",Transform3D(Basis(),Vector3(0,0,-0.045)),G,WH,false,0.24,0.03,hole)
			for x in [-1.44,1.44]: g.box("beam",Vector3(x,WH/2,0),Vector3(0.12,WH,0.15),Vector3.ZERO,false)
			g.box("beam",Vector3(0,WH-0.06,0),Vector3(G,0.12,0.15),Vector3.ZERO,false)
			if t=="wall": g.solid(Vector3(0,WH/2,0),Vector3(G,WH,0.16))
			else:
				var w:=hole.size.x; var sx:=(G-w)/2
				for s in [-1,1]:
					g.solid(Vector3(s*(w/2+sx/2),WH/2,0),Vector3(sx,WH,0.16)); g.box("beam",Vector3(s*(w/2+0.03),hole.position.y+hole.size.y/2,0),Vector3(0.07,hole.size.y,0.17),Vector3.ZERO,false)
				var top:=hole.end.y; g.solid(Vector3(0,(top+WH)/2,0),Vector3(w,WH-top,0.16)); g.box("beam",Vector3(0,top+0.03,0),Vector3(w+0.2,0.07,0.17),Vector3.ZERO,false)
				if t=="window":
					g.solid(Vector3(0,0.52,0),Vector3(w,1.05,0.16)); g.box("beam",Vector3(0,1.03,0),Vector3(w+0.2,0.06,0.24),Vector3.ZERO,false); g.box("glass",Vector3(0,1.52,0),Vector3(w,0.95,0.012)); g.box("beam",Vector3(0,1.52,0),Vector3(0.04,0.95,0.04),Vector3.ZERO,false); g.box("beam",Vector3(0,1.52,0),Vector3(w,0.04,0.04),Vector3.ZERO,false)
		"doorleaf":
			g.planks("newwood_h",Transform3D(Basis(),Vector3(0.51,0.01,0)),1.0,2.09,true,0.2,0.045)
			for y in [0.4,1.7]: g.box("beam",Vector3(0.51,y,0.04),Vector3(0.96,0.13,0.03),Vector3.ZERO,false)
			g.box("darksteel",Vector3(0.93,1.05,0),Vector3(0.03,0.14,0.16),Vector3.ZERO,false); g.solid(Vector3(0.51,1.05,0),Vector3(1.0,2.09,0.07))
		"roof":
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,-0.12,G/2)),G,G,true,0.25,0.05)
			for x in [-1.42,0.0,1.42]: g.box("beam",Vector3(x,-0.08,0),Vector3(0.12,0.12,G),Vector3.ZERO,false)
			g.box("snowroof",Vector3(0,-0.005,0),Vector3(G+0.02,0.05,G+0.02),Vector3.ZERO,false)
			g.solid(Vector3(0,-0.07,0),Vector3(G,0.15,G))
		"campfire":
			for i in 11: var a:=TAU*i/11; g.box("rock",Vector3(cos(a)*0.42,0.05,sin(a)*0.42),Vector3(0.19,0.17,0.15),Vector3(i,a,i*2.0),false)
			for i in 6: var a:=TAU*i/6+0.3; g.cyl("bark",Vector3(cos(a)*0.13,0.17,sin(a)*0.13),0.035,0.045,0.5,Vector3(cos(a+PI/2)*0.0+sin(a)*-0.75,0,cos(a)*0.75))
			g.cyl("black",Vector3(0,0.015,0),0.33,0.36,0.04); g.solid(Vector3(0,0.1,0),Vector3(0.7,0.2,0.7))
		"stove":
			g.box("darksteel",Vector3(0,0.55,0),Vector3(0.62,0.62,0.52)); g.box("rust_in",Vector3(0,0.88,0),Vector3(0.7,0.045,0.6),Vector3.ZERO,false)
			for x in [-0.25,0.25]:
				for z in [-0.2,0.2]: g.box("darksteel",Vector3(x,0.12,z),Vector3(0.05,0.24,0.05),Vector3.ZERO,false)
			for s in [[Vector3(0,0.75,0.27),Vector3(0.36,0.05,0.03)],[Vector3(0,0.40,0.27),Vector3(0.36,0.05,0.03)],[Vector3(-0.17,0.57,0.27),Vector3(0.05,0.36,0.03)],[Vector3(0.17,0.57,0.27),Vector3(0.05,0.36,0.03)]]: g.box("rust_in",s[0],s[1],Vector3.ZERO,false)
			for x in [-0.08,0.0,0.08]: g.box("darksteel",Vector3(x,0.57,0.275),Vector3(0.02,0.32,0.02),Vector3.ZERO,false)
			g.cyl("darksteel",Vector3(0,1.95,-0.14),0.07,0.07,2.15); g.cyl("rust",Vector3(0,3.15,-0.14),0.075,0.075,0.5)
		"chest":
			g.planks("newwood_h",Transform3D(Basis(),Vector3(0,0.05,0.27)),1.05,0.5,false,0.17,0.03); g.planks("newwood_h",Transform3D(Basis(),Vector3(0,0.05,-0.27)),1.05,0.5,false,0.17,0.03)
			for x in [-0.51,0.51]: g.planks("newwood_h",Transform3D(Basis(Vector3.UP,PI/2),Vector3(x,0.05,0)),0.54,0.5,false,0.17,0.03); g.box("darksteel",Vector3(x*0.75,0.30,0.29),Vector3(0.05,0.52,0.02),Vector3.ZERO,false)
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.57,0.29)),1.1,0.58,false,0.145,0.04); g.box("darksteel",Vector3(0,0.46,0.295),Vector3(0.12,0.14,0.03),Vector3.ZERO,false); g.solid(Vector3(0,0.3,0),Vector3(1.08,0.6,0.58))
		"bench":
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.88,0.35)),1.7,0.7,false,0.175,0.06)
			for x in [-0.75,0.75]:
				for z in [-0.27,0.27]: g.box("beam",Vector3(x,0.43,z),Vector3(0.1,0.86,0.1),Vector3.ZERO,false)
			g.box("beam",Vector3(0,0.25,0),Vector3(1.5,0.05,0.5),Vector3.ZERO,false); g.box("darksteel",Vector3(-0.55,0.98,0.12),Vector3(0.13,0.14,0.2),Vector3.ZERO,false); g.box("rust_in",Vector3(-0.55,1.0,0.26),Vector3(0.15,0.09,0.05),Vector3.ZERO,false)
			g.cyl("newwood_h",Vector3(0.25,0.935,0.05),0.016,0.018,0.34,Vector3(0,0.6,PI/2)); g.box("darksteel",Vector3(0.39,0.94,-0.05),Vector3(0.05,0.05,0.13),Vector3(0,0.6,0),false); g.box("cloth",Vector3(0.6,0.94,-0.12),Vector3(0.3,0.06,0.25),Vector3(0,0.2,0),false); g.solid(Vector3(0,0.45,0),Vector3(1.7,0.9,0.7))
		"spikes":
			for i in 7: g.cyl("bark",Vector3(-1.2+i*0.4,0.55,0.1*(1 if i%2 else -1)),0.012,0.065,1.7,Vector3(0.75*(1 if i%2 else -1),0,0.05*i-0.15))
			g.cyl("bark",Vector3(0,0.55,0),0.06,0.06,2.9,Vector3(0,0,PI/2)); g.solid(Vector3(0,0.5,0),Vector3(2.8,1.1,0.5))
		"sack": g.box("tarp",Vector3(0,0.17,0),Vector3(0.42,0.34,0.30),Vector3(0.1,0,0.06)); g.box("tarp",Vector3(0,0.13,0.17),Vector3(0.30,0.20,0.10),Vector3(0.1,0,0),false); g.cyl("cloth",Vector3(0,0.37,0),0.07,0.07,0.44,Vector3(0,0,PI/2))
		"bed":
			for x in [-0.45,0.45]: g.box("beam",Vector3(x,0.26,0),Vector3(0.08,0.12,2.0),Vector3.ZERO,false)
			for z in [-0.95,0.95]:
				g.box("beam",Vector3(0,0.26,z),Vector3(0.98,0.12,0.08),Vector3.ZERO,false)
				for x in [-0.45,0.45]: g.box("beam",Vector3(x,0.26 if z>0 else 0.40,z),Vector3(0.09,0.52 if z>0 else 0.80,0.09),Vector3.ZERO,false)
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.30,0.93)),0.9,1.86,false,0.2,0.03); g.box("newwood_h",Vector3(0,0.66,-0.95),Vector3(0.86,0.2,0.03),Vector3.ZERO,false)
			g.box("cloth",Vector3(0,0.38,0.05),Vector3(0.84,0.13,1.75),Vector3.ZERO,false); g.box("tarp",Vector3(0,0.44,0.30),Vector3(0.90,0.09,1.30),Vector3(0.01,0,0.015),false); g.box("paper",Vector3(0,0.48,-0.66),Vector3(0.55,0.11,0.32),Vector3(0.12,0,0),false); g.solid(Vector3(0,0.24,0),Vector3(0.95,0.48,1.95))
		"trap":
			g.box("rust",Vector3(0,0.03,0),Vector3(0.10,0.03,0.95),Vector3.ZERO,false); g.cyl("darksteel",Vector3(0,0.06,0),0.10,0.10,0.02,Vector3.ZERO,false,16)
			for i in 6: g.box("rust",Vector3(0.62+i*0.09,0.03,0),Vector3(0.06,0.02,0.035 if i%2 else 0.012),Vector3(0.0 if i%2 else PI/2,0,0),false)
			g.solid(Vector3(0,0.02,0),Vector3(0.5,0.04,0.7))
		"trapjaw":
			for i in 13:
				var a:=PI*i/12.0; var q:=Vector3(sin(a)*0.40,0,cos(a)*0.42); g.box("rust",q,Vector3(0.115,0.035,0.022),Vector3(0,a+PI/2+PI/2*0,0),false)
				if i%2==0 and i>0 and i<12: g.cyl("steel",q+Vector3(0,0.05,0),0.002,0.016,0.09)
		"stairs":
			for i in 10: g.box("newwood_h",Vector3(0,0.27+i*0.3,1.35-i*0.3),Vector3(1.5,0.06,0.36),Vector3.ZERO,false)
			for x in [-0.78,0.78]: g.box("beam",Vector3(x,1.42,0.0),Vector3(0.09,0.26,4.2),Vector3(PI/4,0,0),false); g.box("beam",Vector3(x,2.30,0.0),Vector3(0.06,0.07,4.1),Vector3(PI/4,0,0),false); for k in 4: g.box("beam",Vector3(x,1.05+k*0.8,1.1-k*0.8),Vector3(0.06,0.95,0.06),Vector3.ZERO,false)
			for x in [-0.7,0.7]: g.box("beam",Vector3(x,1.35,-1.3),Vector3(0.1,2.7,0.1),Vector3.ZERO,false)
			g.solid(Vector3(0,1.44,0.0)+Vector3(0,-0.07,-0.07),Vector3(1.6,0.12,4.26),Vector3(PI/4,0,0)); g.solid(Vector3(0,0.6,-1.0),Vector3(1.5,1.2,0.9))
		"slope":
			var an:=atan2(1.5,3.0); var ln:=3.36
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,an-PI/2),Vector3(0,-0.02,1.52)),G,ln+0.28,true,0.25,0.05); for x in [-1.42,0.0,1.42]: g.box("beam",Vector3(x,0.66,0),Vector3(0.12,0.12,ln),Vector3(an,0,0),false)
			g.box("snowroof",Vector3(0,0.86,0.03),Vector3(G+0.02,0.13,ln+0.30),Vector3(an,0,0),false); g.solid(Vector3(0,0.72,0),Vector3(G,0.14,ln+0.2),Vector3(an,0,0))
		"slopeside":
			for i in 13: var z:=1.5-(i+0.5)*3.0/13.0; var hh:=(1.5-z)*0.5-0.03; if hh>0.05: g.box("newwood",Vector3(0,hh/2-0.02,z),Vector3(0.05,hh,0.225),Vector3.ZERO,false)
			g.solid(Vector3(0,0.35,-0.7),Vector3(0.08,0.7,1.6)); g.solid(Vector3(0,0.95,-1.2),Vector3(0.08,0.6,0.6))
		"palisade":
			for i in 11: var x:=-1.36+i*0.272; var hh:float=[2.55,2.75,2.48,2.66,2.80,2.52,2.70,2.58,2.78,2.50,2.68][i]; g.cyl("bark",Vector3(x,hh/2-0.6,0.02*(i%3)),0.115,0.13,hh+1.2,Vector3(0.012*(i%4-1.5),i*1.3,0.01*(i%3-1)),false,9); g.cyl("newwood",Vector3(x,hh+0.16,0.02*(i%3)),0.008,0.112,0.36,Vector3(0,i,0),false,9)
			for y in [0.7,1.9]: g.cyl("bark",Vector3(0,y,-0.16),0.055,0.06,2.95,Vector3(0,0.0,PI/2)); for x in [-0.95,0.14,1.0]: g.cyl("cloth",Vector3(x,y,-0.08),0.075,0.075,0.05,Vector3(0,0,PI/2))
			g.solid(Vector3(0,1.1,0),Vector3(G,3.4,0.3)); g.blob("snowroof",Vector3(0,-0.02,0.25),Vector3(3.0,0.34,0.8))
		"gate":
			for x in [-1.38,1.38]: g.cyl("bark",Vector3(x,1.1,0),0.15,0.17,4.4,Vector3(0,x,0),false,10); g.cyl("newwood",Vector3(x,3.42,0),0.01,0.147,0.3,Vector3.ZERO,false,10); g.solid(Vector3(x,1.2,0),Vector3(0.28,3.6,0.3))
			g.cyl("bark",Vector3(0,3.05,0),0.09,0.10,3.0,Vector3(0,0,PI/2)); g.solid(Vector3(0,3.05,0),Vector3(3.0,0.2,0.2))
		"gateleaf":
			for i in 9: var x:=0.14+i*0.272; g.cyl("bark",Vector3(x,1.32,0),0.10,0.115,2.5,Vector3(0,i*1.1,0),false,9); g.cyl("newwood",Vector3(x,2.68,0),0.008,0.098,0.24,Vector3(0,i,0),false,9)
			for y in [0.6,2.0]: g.box("beam",Vector3(1.23,y,0.12),Vector3(2.4,0.15,0.06),Vector3.ZERO,false)
			g.box("beam",Vector3(1.23,1.3,0.12),Vector3(2.6,0.12,0.05),Vector3(0,0,0.55),false); for y in [0.6,2.0]: g.box("rust",Vector3(0.18,y,0.16),Vector3(0.4,0.07,0.03),Vector3.ZERO,false)
			g.solid(Vector3(1.23,1.4,0),Vector3(2.44,2.7,0.2))
		"torch":
			g.cyl("bark",Vector3(0,0.75,0),0.03,0.045,1.7,Vector3(0.02,0,0.03),false,8); g.cyl("cloth",Vector3(-0.03,1.62,0.02),0.06,0.045,0.24); g.cyl("rust",Vector3(-0.03,1.52,0.02),0.052,0.052,0.03); g.solid(Vector3(0,0.75,0),Vector3(0.12,1.5,0.12)); g.blob("snowroof",Vector3(0,-0.02,0),Vector3(0.4,0.18,0.4))
		"table":
			g.planks("newwood_h",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.76,0.42)),1.6,0.84,false,0.21,0.05)
			for x in [-0.68,0.68]: for z in [-0.32,0.32]: g.box("beam",Vector3(x,0.37,z),Vector3(0.09,0.74,0.09),Vector3.ZERO,false)
			g.box("beam",Vector3(0,0.68,0),Vector3(1.4,0.08,0.05),Vector3.ZERO,false); for z in [-0.72,0.72]: g.box("newwood_h",Vector3(0,0.44,z),Vector3(1.4,0.05,0.26)); for x in [-0.55,0.55]: g.box("beam",Vector3(x,0.21,z),Vector3(0.07,0.42,0.22),Vector3.ZERO,false)
			g.cyl("darksteel",Vector3(0.45,0.80,0.05),0.05,0.045,0.09); g.cyl("darksteel",Vector3(-0.35,0.785,0.1),0.13,0.09,0.03); g.cyl("darksteel",Vector3(0.05,0.80,-0.12),0.05,0.06,0.02); g.cyl("lamp_warm",Vector3(0.05,0.87,-0.12),0.022,0.026,0.13)
			g.solid(Vector3(0,0.4,0),Vector3(1.6,0.8,0.84))
		"baro":
			g.box("beam",Vector3(0,0.75,0),Vector3(0.09,1.5,0.09),Vector3.ZERO,false); g.box("planks",Vector3(0,1.42,0.03),Vector3(0.42,0.5,0.06),Vector3.ZERO,false); g.box("snowroof",Vector3(0,1.72,0.02),Vector3(0.52,0.06,0.22),Vector3(0.12,0,0),false)
			g.cyl("yellow",Vector3(0,1.47,0.07),0.13,0.13,0.03,Vector3(PI/2,0,0),false,24); g.cyl("paper",Vector3(0,1.47,0.088),0.108,0.108,0.006,Vector3(PI/2,0,0),false,24); g.box("redpaint",Vector3(0.028,1.49,0.094),Vector3(0.012,0.11,0.004),Vector3(0,0,-0.6),false); g.cyl("glass",Vector3(-0.16,1.34,0.075),0.014,0.014,0.26)
			g.cyl("darksteel",Vector3(0,1.98,0),0.012,0.012,0.46); for k in 3: var a:=TAU*k/3; g.cyl("darksteel",Vector3(cos(a)*0.08,2.18,sin(a)*0.08),0.006,0.006,0.16,Vector3(0,-a,PI/2)); g.blob("rust",Vector3(cos(a)*0.17,2.18,sin(a)*0.17),Vector3(0.07,0.07,0.07))
			g.solid(Vector3(0,0.85,0),Vector3(0.2,1.7,0.2)); g.blob("snowroof",Vector3(0,-0.02,0),Vector3(0.5,0.2,0.5))
		"sign":
			g.box("beam",Vector3(0,0.75,0),Vector3(0.1,1.6,0.08),Vector3.ZERO,false); g.box("newwood_h",Vector3(0,1.42,0.055),Vector3(1.0,0.44,0.035),Vector3.ZERO,false); g.box("snowroof",Vector3(0,1.665,0.04),Vector3(1.0,0.05,0.09),Vector3.ZERO,false); g.solid(Vector3(0,0.85,0.02),Vector3(1.0,1.6,0.12)); g.blob("snowroof",Vector3(0,-0.02,0),Vector3(0.45,0.2,0.45))
		"lantern":
			g.cyl("beam",Vector3(0,0.75,0),0.035,0.05,1.5); g.box("beam",Vector3(0.12,1.46,0),Vector3(0.34,0.05,0.05),Vector3.ZERO,false); g.cyl("darksteel",Vector3(0.24,1.36,0),0.03,0.06,0.05); g.cyl("darksteel",Vector3(0.24,1.14,0),0.065,0.07,0.04); g.cyl("lamp_warm",Vector3(0.24,1.23,0),0.035,0.04,0.12); g.solid(Vector3(0,0.75,0),Vector3(0.12,1.5,0.12))
	return g
static func get_mesh(t:String)->ArrayMesh: return get_geo(t)[0]
static func get_geo(t:String)->Array:
	if not cache.has(t): var g:=geo(t); cache[t]=[g.mesh(),g.shapes]
	return cache[t]
static func cost_text(c:Dictionary)->String:
	var a:=PackedStringArray()
	for k in c: a.append("%d %s"%[c[k],Game.ITEMS[k]])
	return ", ".join(a)
## Kosten mit dem, was da ist (Rucksack und nahe Truhen): "Holz 4 (12)"
static func cost_have(c:Dictionary,p:Player)->String:
	var a:=PackedStringArray()
	for k in c: a.append("%s %d (%d da)"%[Bag.title(k),c[k],p.have(k)])
	return ", ".join(a)
static func fire_fx(power:float)->Node3D:
	var n:=Node3D.new(); n.name="Fire"
	var l:=OmniLight3D.new(); l.name="L"; l.light_color=Color(1.0,0.55,0.24); l.light_energy=2.6*power; l.omni_range=11.0*power; l.omni_attenuation=1.3; l.shadow_enabled=true; l.distance_fade_enabled=true; l.distance_fade_begin=80; l.distance_fade_shadow=24; l.position.y=0.55; l.light_volumetric_fog_energy=1.5; n.add_child(l)
	for k in 2:
		var p:=GPUParticles3D.new(); var pm:=ParticleProcessMaterial.new(); var q:=QuadMesh.new(); var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED if k==0 else BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture=load("res://assets/tex/puff.png"); m.vertex_color_use_as_albedo=true; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true
		pm.direction=Vector3.UP; pm.angle_min=-180; pm.angle_max=180; pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; var gr:=Gradient.new(); var gt:=GradientTexture1D.new(); var cv:=Curve.new(); var ct:=CurveTexture.new()
		if k==0:
			m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD; q.size=Vector2(0.42,0.5)*power; p.amount=34; p.lifetime=0.75; pm.emission_sphere_radius=0.13*power; pm.spread=12; pm.initial_velocity_min=0.7; pm.initial_velocity_max=1.3; pm.gravity=Vector3(0,0.6,0)
			gr.set_color(0,Color(2.2,1.3,0.45,0.9)); gr.set_color(1,Color(0.9,0.08,0.0,0.0)); gr.add_point(0.4,Color(1.9,0.55,0.1,0.75)); cv.add_point(Vector2(0,0.7)); cv.add_point(Vector2(0.25,1)); cv.add_point(Vector2(1,0.15))
		else:
			q.size=Vector2(0.9,0.9); p.amount=30; p.lifetime=9.0; pm.emission_sphere_radius=0.1; pm.spread=10; pm.initial_velocity_min=0.7; pm.initial_velocity_max=1.1; pm.gravity=Vector3(0.25,0.05,0.1); gr.set_color(0,Color(0.25,0.24,0.24,0.0)); gr.set_color(1,Color(0.5,0.5,0.52,0.0)); gr.add_point(0.15,Color(0.32,0.31,0.31,0.22)); cv.add_point(Vector2(0,0.35)); cv.add_point(Vector2(1,3.6)); p.name="Smoke"; cv.max_value=4.0
		gt.gradient=gr; pm.color_ramp=gt; ct.curve=cv; pm.scale_curve=ct; q.material=m; p.process_material=pm; p.draw_pass_1=q; p.position.y=0.18 if k==0 else 0.8; p.visibility_aabb=AABB(Vector3(-4,-1,-4),Vector3(18,16,12)); n.add_child(p)
	var em:=MeshInstance3D.new(); var cy:=CylinderMesh.new(); cy.top_radius=0.17*power; cy.bottom_radius=0.24*power; cy.height=0.05; em.mesh=cy; em.material_override=Mats.get_m("ember"); em.position.y=0.05; n.add_child(em)
	var a:=AudioStreamPlayer3D.new(); a.stream=Sfx.loop("fire"); a.unit_size=3.0; a.max_distance=28; a.volume_db=-6; a.max_db=-4.0; a.bus="Effekte"; a.autoplay=true; n.add_child(a)
	# Funken, die in Schleifen aufsteigen und verglimmen
	var s:=GPUParticles3D.new(); s.name="Sparks"; var sp:=ParticleProcessMaterial.new(); sp.direction=Vector3.UP; sp.spread=22; sp.initial_velocity_min=0.9; sp.initial_velocity_max=2.3; sp.gravity=Vector3(0.12,0.25,0.05); sp.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; sp.emission_sphere_radius=0.16*power
	sp.turbulence_enabled=true; sp.turbulence_noise_strength=1.2; sp.turbulence_noise_scale=2.2; sp.turbulence_influence_min=0.05; sp.turbulence_influence_max=0.16; sp.scale_min=0.5; sp.scale_max=1.2
	var sg:=Gradient.new(); sg.set_color(0,Color(5.0,2.4,0.7,1)); sg.set_color(1,Color(1.2,0.12,0.0,0.0)); sg.add_point(0.6,Color(3.4,1.0,0.2,1)); var st:=GradientTexture1D.new(); st.use_hdr=true; st.gradient=sg; sp.color_ramp=st
	var sq:=QuadMesh.new(); sq.size=Vector2(0.016,0.016); var sm:=StandardMaterial3D.new(); sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; sm.blend_mode=BaseMaterial3D.BLEND_MODE_ADD; sm.vertex_color_use_as_albedo=true; sm.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; sm.billboard_keep_scale=true; sq.material=sm
	s.process_material=sp; s.draw_pass_1=sq; s.amount=int(8+16*power); s.lifetime=2.4; s.randomness=0.6; s.position.y=0.25; s.visibility_aabb=AABB(Vector3(-2,-1,-2),Vector3(4,7,4)); n.add_child(s)
	return n
