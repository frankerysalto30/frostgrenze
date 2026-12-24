class_name Places
extends RefCounted
## Feste Orte: Huette, Lager, Hof, Lkw, Kisten
static func shell(g:Geo,m:String,mi:String,w:float,d:float,h:float,door:Rect2,win:Rect2)->void:
	# Huette aus Brettern: Tuer vorne (+z), Fenster links
	for k in 4:
		var ln:=w if k%2==0 else d; var off:=(d if k%2==0 else w)/2; var ro:=Basis(Vector3.UP,k*PI/2); var hole:=door if k==0 else (win if k==3 or k==1 else Rect2())
		g.planks(m,Transform3D(ro,ro*Vector3(0,0,off)),ln+0.1,h,true,0.19,0.04,hole,0.02 if hole.size.x==0 else 0.0); g.planks(mi,Transform3D(ro,ro*Vector3(0,0,off-0.09)),ln,h,false,0.21,0.03,hole)
		if hole.size.x==0.0: g.solid(ro*Vector3(0,h/2,off-0.04),Vector3(ln,h,0.18),Vector3(0,k*PI/2,0))
		else:
			var l:=hole.position.x+ln/2; var r:=ln/2-hole.end.x
			g.solid(ro*Vector3(-ln/2+l/2,h/2,off-0.04),Vector3(l,h,0.18),Vector3(0,k*PI/2,0)); g.solid(ro*Vector3(ln/2-r/2,h/2,off-0.04),Vector3(r,h,0.18),Vector3(0,k*PI/2,0))
			g.solid(ro*Vector3(hole.get_center().x,(hole.end.y+h)/2,off-0.04),Vector3(hole.size.x,h-hole.end.y,0.18),Vector3(0,k*PI/2,0))
			if hole.position.y>0.1: g.solid(ro*Vector3(hole.get_center().x,hole.position.y/2,off-0.04),Vector3(hole.size.x,hole.position.y,0.18),Vector3(0,k*PI/2,0))
			for s in [hole.position.x-0.04,hole.end.x+0.04]: g.box("beam",ro*Vector3(s,hole.get_center().y,off-0.04),Vector3(0.1,hole.size.y+0.1,0.2),Vector3(0,k*PI/2,0),false)
			g.box("beam",ro*Vector3(hole.get_center().x,hole.end.y+0.05,off-0.04),Vector3(hole.size.x+0.3,0.1,0.22),Vector3(0,k*PI/2,0),false)
		g.box("beam",ro*Vector3(ln/2,h/2,off),Vector3(0.2,h+0.05,0.2),Vector3(0,k*PI/2,0),false)
static func gable(g:Geo,m:String,w:float,d:float,h:float,rise:float,snow:=true)->void:
	var ang:=atan2(rise,w/2); var L:=(w/2)/cos(ang)+0.45
	for s in [-1,1]:
		var b:=Basis(Vector3.BACK,-s*ang); var c:=Vector3(s*(w/4+0.12),h+rise/2-0.10,0)
		var dn:=b*Vector3(s,0,0); var up:=b*Vector3.UP; var xf:=Transform3D(Basis(dn.cross(up),dn,up),c-dn*L/2); g.planks(m,xf,d+0.9,L,true,0.3,0.05)
		g.solid(c,Vector3(L,0.16,d+0.9),Vector3(0,0,-s*ang))
		if snow: g.box("snowroof",c+b*Vector3(0,0.12,0),Vector3(L+0.03,0.17,d+0.94),Vector3(0,0,-s*ang),false)
	if snow: g.box("snowroof",Vector3(0,h+rise+0.06,0),Vector3(0.34,0.16,d+0.94),Vector3(0,0,PI/4),false)
	for z in [-d/2,d/2]:
		var n:=int(w/0.2)
		for i in n:
			var x:=-w/2+(i+0.5)*w/n; var hh:=rise*(1.0-absf(x)/(w/2)); if hh<0.06: continue
			g.box(m,Vector3(x,h+hh/2-0.03,z),Vector3(w/n-0.012,hh,0.04),Vector3.ZERO,false); g.box(m,Vector3(x+w/n*0.5,h+hh/2-0.05,z-signf(z)*0.04),Vector3(w/n+0.01,maxf(0.05,hh-0.08),0.03),Vector3.ZERO,false)
		g.solid(Vector3(0,h+rise*0.3,z),Vector3(w*0.6,rise*0.6,0.1))
	for z in [-d/2+0.6,0.0,d/2-0.6]: g.box("beam",Vector3(0,h-0.08,z),Vector3(w,0.14,0.14),Vector3.ZERO,false)
## Kistenstapel mit etwa s Kantenlaenge; snow: steht draussen
static func crate(g:Geo,p:Vector3,s:float,r:float,snow:=true)->void:
	var b:=Basis(Vector3.UP,r)
	if s<0.7: g.prop("crate_a",p,r,snow,true,s/0.62); return
	var k:=s/0.82
	if int(absf(p.x*3.1+p.z*7.7))%2==0: g.prop("crate_mil",p,r,snow,true,k); g.prop("crate_a",p+b*Vector3(-0.12,0.46,0)*k,r+0.22,snow,true,k*0.95)
	else: g.prop("crate_b",p+b*Vector3(-0.28,0,0)*k,r,snow,true,k*0.9); g.prop("crate_b",p+b*Vector3(0.28,0,0.04)*k,r+0.07,snow,true,k*0.9); g.prop("crate_old",p+b*Vector3(0,0.42,0.1)*k,r-0.15,snow,true,k)
static func barrel(g:Geo,p:Vector3,m:="rust",snow:=true)->void:
	g.prop({"rust":"barrel_red","green":"barrel_blue","redpaint":"barrel_red"}[m] if int(absf(p.x*5.3+p.z*3.7))%3>0 or m!="rust" else "barrel_burn",p,p.x*2.3+p.z,snow,false)
	g.solid(p+Vector3(0,0.44,0),Vector3(0.52,0.88,0.52))
static func truck(g:Geo,x:Transform3D)->void:
	var t:=Geo.new(3)
	t.box("darksteel",Vector3(0,0.72,-0.3),Vector3(0.9,0.2,6.2)); t.box("green",Vector3(0,1.15,2.55),Vector3(1.55,0.65,1.25)); t.box("green",Vector3(0,1.52,2.5),Vector3(1.35,0.12,1.15),Vector3(0.06,0,0),false)
	t.box("green",Vector3(0,1.10,1.30),Vector3(2.15,0.85,1.35)); t.box("green",Vector3(0,2.27,1.2),Vector3(2.1,0.08,1.35))
	for s in [-1,1]:
		t.box("green",Vector3(s*1.02,1.9,1.88),Vector3(0.08,0.8,0.08),Vector3(-0.15,0,0),false); t.box("green",Vector3(s*1.02,1.9,0.62),Vector3(0.08,0.8,0.1),Vector3.ZERO,false); t.box("glass",Vector3(s*1.03,1.88,1.25),Vector3(0.02,0.62,1.15),Vector3.ZERO,false)
		t.box("green",Vector3(s*0.95,1.05,2.72),Vector3(0.55,0.08,1.2),Vector3(0.05,0,0),false); t.cyl("darksteel",Vector3(s*0.55,1.12,3.2),0.13,0.13,0.08,Vector3(PI/2,0,0)); t.box("darksteel",Vector3(s*1.2,0.75,1.2),Vector3(0.25,0.05,0.8),Vector3.ZERO,false)
		for z in [2.55,-1.35,-2.6]: t.cyl("black",Vector3(s*0.95,0.48,z),0.5,0.5,0.3,Vector3(0,0,PI/2),false,20); t.cyl("rust",Vector3(s*1.11,0.48,z),0.23,0.26,0.03,Vector3(0,0,PI/2))
		t.planks("planks",Transform3D(Basis(Vector3.UP,PI/2),Vector3(s*1.15,1.1,-1.6)),4.1,0.65,false,0.2,0.05,Rect2(),0.05)
	t.box("green",Vector3(0,1.78,1.95),Vector3(2.05,0.1,0.06),Vector3.ZERO,false); t.box("glass",Vector3(0,1.95,1.82),Vector3(1.9,0.62,0.02),Vector3(-0.15,0,0),false); t.box("rust",Vector3(0,1.9,0.57),Vector3(2.05,0.75,0.05))
	for i in 5: t.box("darksteel",Vector3(-0.5+i*0.25,1.13,3.19),Vector3(0.07,0.42,0.03),Vector3.ZERO,false)
	t.box("darksteel",Vector3(0,0.72,3.32),Vector3(2.1,0.2,0.1)); t.box("planks",Vector3(0,1.02,-1.6),Vector3(2.3,0.08,4.1))
	for z in [-3.5,-2.3,-1.0,0.35]:
		for s in [-1,1]: t.box("rust",Vector3(s*1.12,1.85,z),Vector3(0.05,1.5,0.05),Vector3.ZERO,false)
		t.box("rust",Vector3(0,2.6,z),Vector3(2.25,0.05,0.05),Vector3.ZERO,false)
	t.box("tarp",Vector3(0,2.66,-0.95),Vector3(2.36,0.05,2.7),Vector3(0.02,0,0.03)); t.box("tarp",Vector3(1.17,2.0,-0.95),Vector3(0.04,1.35,2.65),Vector3(0,0,0.05))
	merge(g,t,x)
static func merge(g:Geo,t:Geo,x:Transform3D)->void:
	for m in t.tools: g.st(m).append_from((t.tools[m] as SurfaceTool).commit(),0,x)
	for s in t.shapes: g.shapes.append([s[0],x*s[1]])
static func tent(g:Geo,p:Vector3,r:float)->void:
	var b:=Basis(Vector3.UP,r)
	for s in [-1,1]: g.box("tarp",p+b*Vector3(s*0.72,0.92,0),Vector3(0.05,2.35,3.1),Vector3(0,r,s*0.66),true)
	for z in [-1.5,1.5]: g.cyl("beam",p+b*Vector3(0,0.95,z),0.03,0.035,1.95)
	g.box("tarp",p+b*Vector3(0,0.03,0),Vector3(2.6,0.05,3.0),Vector3(0,r,0),false); g.box("cloth",p+b*Vector3(-0.5,0.11,0),Vector3(0.7,0.14,1.9),Vector3(0,r,0),false)
static func fence(g:Geo,t:Terrain,a:Vector2,b:Vector2)->void:
	var n:=int(a.distance_to(b)/2.6); var pv:=Vector3.ZERO
	for i in n+1:
		var q:=a.lerp(b,float(i)/n); var p:=t.at(q.x,q.y); g.box("beam",p+Vector3(0,0.5,0),Vector3(0.12,1.3,0.12),Vector3(g.rng.randf_range(-.1,.1),0,g.rng.randf_range(-.1,.1)))
		if i>0 and g.rng.randf()>0.25:
			for y in [0.45,0.85]: var d:=p-pv; g.box("planks",(p+pv)/2+Vector3(0,y,0),Vector3(0.04,0.13,d.length()+0.2),Basis.looking_at(d.normalized()).get_euler(),false)
		pv=p
static func build_all(w:Node3D,t:Terrain)->void:
	var g:=Geo.new(21)
	# Jagdhuette (Startpunkt)
	var c:=Vector3(0,t.pad_y["cabin"]+0.18,20); var h:=Geo.new(5); shell(h,"planks","planks_in",6.0,5.0,2.5,Rect2(-0.55,0.02,1.1,2.1),Rect2(-0.6,1.0,1.2,0.9)); gable(h,"planks",6.0,5.0,2.5,1.5)
	h.planks("floor",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,-0.02,2.5)),6.0,5.0,true,0.22,0.05); h.solid(Vector3(0,-0.25,0),Vector3(6.1,0.5,5.1)); h.box("beam",Vector3(0,-0.25,0),Vector3(6.05,0.4,5.05),Vector3.ZERO,false); h.box("planks",Vector3(0,-0.13,3.0),Vector3(1.6,0.12,0.8))
	h.box("planks_in",Vector3(-2.35,0.35,-1.5),Vector3(0.95,0.12,1.95)); h.box("cloth",Vector3(-2.35,0.47,-1.5),Vector3(0.88,0.16,1.88),Vector3.ZERO,false); h.box("cloth",Vector3(-2.35,0.60,-2.15),Vector3(0.6,0.14,0.4),Vector3(0.1,0,0),false)
	for p in [Vector3(-2.75,0.15,-2.4),Vector3(-1.95,0.15,-2.4),Vector3(-2.75,0.15,-0.6),Vector3(-1.95,0.15,-0.6)]: h.box("beam",p,Vector3(0.1,0.3,0.1),Vector3.ZERO,false)
	h.planks("planks_in",Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(2.1,0.78,0.5)),1.3,0.8,false,0.2,0.05); h.solid(Vector3(2.1,0.4,0.1),Vector3(1.3,0.8,0.8))
	for p in [Vector3(1.55,0.38,-0.2),Vector3(2.65,0.38,-0.2),Vector3(1.55,0.38,0.4),Vector3(2.65,0.38,0.4)]: h.box("beam",p,Vector3(0.08,0.76,0.08),Vector3.ZERO,false)
	h.box("paper",Vector3(2.0,0.812,0.15),Vector3(0.42,0.004,0.3),Vector3(0,0.3,0),false); h.prop("lantern",Vector3(1.62,0.80,-0.08),0.5,false,false,0.72); h.cyl("lamp_warm",Vector3(1.62,0.93,-0.08),0.022,0.026,0.13)
	h.box("planks_in",Vector3(0.6,1.5,-2.33),Vector3(1.6,0.04,0.25),Vector3.ZERO,false)
	h.prop("pot",Vector3(0.05,1.52,-2.33),0.3,false,false); h.prop("cans",Vector3(0.42,1.52,-2.31),0.1,false,false,1.5); h.prop("cans",Vector3(0.72,1.52,-2.35),2.8,false,false,1.5); h.prop("oillamp",Vector3(1.05,1.52,-2.33),0.0,false,false,0.55)
	h.prop("saw",Vector3(-2.88,1.45,0.75),0.0,false,false,1.0,Vector3(0.0,0,0.10)); h.prop("spade",Vector3(-2.80,0.02,0.35),PI/2,false,false,1.05,Vector3(0,0,0)); h.prop("bucket",Vector3(2.65,0.02,1.9),0.4,false,false,0.9)
	merge(g,h,Transform3D(Basis(),c)); var ll:=OmniLight3D.new(); ll.light_color=Color(1,0.66,0.34); ll.light_energy=1.1; ll.omni_range=6.5; ll.position=c+Vector3(1.6,1.05,0.0); ll.shadow_enabled=true; ll.distance_fade_enabled=true; ll.distance_fade_begin=60; ll.distance_fade_shadow=22; w.add_child(ll)
	for i in 14: g.cyl("bark",t.at(4.0,18.6+(i%5)*0.0)+Vector3(0,0.13+(i/5)*0.21,-0.0+(i%5)*0.24),0.11,0.12,1.3,Vector3(0,0,PI/2)) # Holzstapel
	# Schneewehen und Eiszapfen an der Huette (eigener Zufall, damit alles andere gleich bleibt)
	var r:=RandomNumberGenerator.new(); r.seed=404; var gy:float=t.pad_y["cabin"]
	for i in 26:
		var a:=r.randf()*TAU; var e:=Vector3(cos(a)*3.35,0,sin(a)*2.85); e=e/maxf(absf(e.x)/3.35,absf(e.z)/2.85)
		if e.z>2.0 and absf(e.x)<1.7: continue
		g.blob("snowroof",Vector3(e.x,gy-0.10,20+e.z),Vector3(r.randf_range(0.9,1.9),r.randf_range(0.45,1.0),r.randf_range(0.9,1.6)),a)
	for s in [-1,1]:
		for i in 34:
			var ln:=r.randf_range(0.08,0.42)*(1.0 if r.randf()<0.7 else 0.4); g.cyl("icicle",Vector3(s*3.50,gy+0.18+2.36-ln/2,20+r.randf_range(-2.9,2.9)),0.018,0.002,ln,Vector3.ZERO,false,6)
	barrel(g,t.at(-3.9,21.0)); barrel(g,t.at(-4.2,20.2)); g.cyl("bark",t.at(4.2,24.5,0.22),0.30,0.33,0.55,Vector3.ZERO,true)
	# Militaerlager
	var q:=Vector2(-78,-98); truck(g,Transform3D(Basis(Vector3.UP,0.7)*Basis(Vector3.BACK,0.05),t.at(q.x+5,q.y+3,-0.18))); tent(g,t.at(q.x-6,q.y-3),0.5); tent(g,t.at(q.x-3,q.y-7.5),-0.2)
	for p in [[-1.5,-3.5,0.9,0.3],[-0.5,-4.0,0.7,1.1],[8.5,-2.0,0.9,0.1],[-8.5,1.5,0.8,0.7]]: crate(g,t.at(q.x+p[0],q.y+p[1]),p[2],p[3])
	for p in [[2.0,-6.0],[2.6,-6.3],[2.2,-6.8],[-9,-1]]: barrel(g,t.at(q.x+p[0],q.y+p[1]),"rust" if p[0]<2.5 else "green")
	g.prop("generator",t.at(q.x+1.2,q.y+0.6),0.5,true); g.prop("jerrycan",t.at(q.x+0.2,q.y+0.9),1.2,true); g.prop("jerrycan",t.at(q.x-0.1,q.y+1.3),0.4,true); g.prop("table",t.at(q.x-3.6,q.y+1.5,-0.05),0.35,true); g.prop("ammobox",t.at(q.x-3.9,q.y+1.5,0.90),0.9,true,false); g.prop("medbox",t.at(q.x-3.1,q.y+1.35,0.90),0.6,true,false)
	g.prop("stool",t.at(q.x-3.8,q.y+2.6),0.2,true); g.prop("stool",t.at(q.x-2.6,q.y+2.4,0.14),1.2,true,true,1.0,Vector3(1.5,0,0)); g.prop("tyre",t.at(q.x+7.6,q.y+0.6,0.1),0.4,true,true,1.0,Vector3(PI/2,0,0)); g.prop("tyre",t.at(q.x+7.7,q.y+0.65,0.30),1.4,true,true,1.0,Vector3(PI/2,0,0)); g.prop("cask",t.at(q.x-8.0,q.y-6.5),0.0,true)
	for i in [0,1,2,6,7,8]: 
		var br:=g.rng.randf_range(-.15,.15); var bp:=t.at(q.x-10+i*2.5,q.y+11.5,0.0); g.solid(bp+Vector3(0,0.4,0),Vector3(2.2,0.9,0.5),Vector3(0,br,0))
		for k in 4: g.box("concrete",bp+Vector3(0,[0.08,0.28,0.52,0.74][k],0),Vector3(2.2,[0.24,0.2,0.3,0.18][k],[0.62,0.46,0.27,0.22][k]),Vector3(0,br,0),false)
		g.blob("snowroof",bp+Vector3(0,-0.05,0.35),Vector3(2.4,0.5,0.9),br)
	# Hof
	q=Vector2(96,92); var f:=Geo.new(8); var y0=t.pad_y["farm"]
	for k in 4:
		var ro:=Basis(Vector3.UP,k*PI/2); var hh:float=[3.0,2.2,3.0,1.3][k]; var ln:=8.0 if k%2==0 else 6.0; var off:=3.0 if k%2==0 else 4.0
		if k==0: f.box("brick",ro*Vector3(-2.5,hh/2,off),Vector3(3.0,hh,0.3)); f.box("brick",ro*Vector3(2.5,hh/2,off),Vector3(3.0,hh,0.3)); f.box("brick",ro*Vector3(0,hh-0.35,off),Vector3(2.0,0.7,0.3))
		elif k==1:
			f.box("brick",ro*Vector3(-2,hh/2,off),Vector3(2.0,hh,0.3),Vector3(0,PI/2,0)); f.box("brick",ro*Vector3(1.5,hh/4,off),Vector3(3.0,hh/2,0.3),Vector3(0,PI/2,0)); f.box("brick",ro*Vector3(0.0,0.5,off),Vector3(2,1.0,0.3),Vector3(0,PI/2,0))
		else:
			f.box("brick",ro*Vector3(0,hh/2,off),Vector3(ln,hh,0.3),Vector3(0,k*PI/2,0))
	f.box("concrete",Vector3(0,-0.1,0),Vector3(8.2,0.3,6.2)); f.box("brick",Vector3(3.2,2.4,-2.6),Vector3(1.1,4.8,0.9))
	for i in 5: f.box("beam",Vector3(-3.2+i*1.5,2.9-i*0.18,-0.6),Vector3(0.16,0.2,5.6),Vector3(-0.12*i,0,0.1),false)
	for i in 7: f.box("planks",Vector3(-1.0+i*0.35,0.25+i*0.05,-1.6),Vector3(0.2,0.04,2.6),Vector3(0.4,i*0.4,0.15),false)
	f.prop("cabinet",Vector3(-1.2,0.05,-2.5),0.0,true); f.prop("settle",Vector3(-3.4,0.05,0.4),PI/2,true); f.prop("chair",Vector3(1.9,0.35,-0.4),0.8,true,false,1.0,Vector3(-1.4,0,0)); f.prop("daybed",Vector3(2.7,0.05,0.9),-PI/2,true); f.prop("bucket",Vector3(-2.2,0.05,2.3),0.7,true)
	merge(g,f,Transform3D(Basis(Vector3.UP,0.5),Vector3(q.x,y0+0.1,q.y))); g.prop("handtruck",t.at(q.x+8.0,q.y-3.6),0.9,true); g.prop("cask",t.at(q.x-6.9,q.y+7.4),0.4,true); g.prop("tyre",t.at(q.x+8.6,q.y+1.0,0.05),0.8,true,true,1.0,Vector3(PI/2-0.1,0,0)); g.prop("ladder",t.at(q.x-4.0,q.y-6.0,-0.05),1.0,true,true,1.5)
	g.cyl("corr",t.at(q.x+10,q.y-6,3.2),1.7,1.7,6.8,Vector3.ZERO,true,28); g.cyl("rust",t.at(q.x+10,q.y-6,7.1),0.15,1.8,1.1,Vector3.ZERO,false,28)
	fence(g,t,q+Vector2(-13,-10),q+Vector2(6,-14)); fence(g,t,q+Vector2(-13,-10),q+Vector2(-14,9)); crate(g,t.at(q.x-6,q.y+7),0.8,0.4); barrel(g,t.at(q.x+6.5,q.y-3)); barrel(g,t.at(q.x+7.2,q.y-3.2))
	# Fischerhuetten-Reste am See
	var l:=t.at(-52,58); for i in 6: g.box("planks",Vector3(-54-i*2.0,t.lake_y+0.45,56),Vector3(1.96,0.08,1.5),Vector3(0,0,g.rng.randf_range(-.04,.04))); g.cyl("beam",Vector3(-54-i*2.0,t.lake_y,56.7),0.07,0.07,1.2); g.cyl("beam",Vector3(-54-i*2.0,t.lake_y,55.3),0.07,0.07,1.2)
	g.prop("bucket",Vector3(-62.6,t.lake_y+0.49,55.7),0.3,true); g.prop("lifejacket",Vector3(-58.0,t.lake_y+0.52,56.45),0.4,true,false,1.0,Vector3(-PI/2+0.12,0,0)); crate(g,Vector3(-64,t.lake_y+0.49,56.2),0.5,0.5); fence(g,t,Vector2(l.x+6,l.z-8),Vector2(l.x+14,l.z+4))
	var sb:=StaticBody3D.new(); sb.collision_layer=1; sb.collision_mask=0; g.add_shapes(sb); w.add_child(sb); g.split(sb)
## Durchsuchbare Behaelter: [Position, Drehung, Art, Tabelle]
static func loot_spots(t:Terrain)->Array:
	var cy:float=t.pad_y["cabin"]+0.18; var c:=Vector2(-78,-98); var f:=Vector2(96,92); var a:=[]
	a.append([Vector3(1.0,cy,-2.05+20),0.0,"locker","start"]); a.append([Vector3(-2.3,cy,21.6),PI/2,"boxi","food"])
	for p in [[9.8,1.5,"mil"],[-2.5,-2.3,"mil"],[-6.0,-1.2,"cloth"],[4.0,-6.4,"mil"],[-7.6,-4.6,"food"]]: a.append([t.at(c.x+p[0],c.y+p[1]),p[0]*1.3,"box",p[2]])
	for p in [[-2.0,-1.0,"cloth"],[1.8,1.2,"food"],[8.0,-4.0,"scrap"],[-5.2,7.6,"scrap"]]: var q:=t.at(f.x+p[0],f.y+p[1]); q.y=maxf(q.y,t.pad_y["farm"]+0.15) if Vector2(p[0],p[1]).length()<3 else q.y; a.append([q,p[0],"box",p[2]])
	a.append([Vector3(-64.8,t.lake_y+0.49,55.9),0.4,"box","food"]); a.append([t.at(118,-66),1.0,"box","scrap"]); a.append([t.at(100,-70),2.0,"box","mil"])
	var r:=RandomNumberGenerator.new(); r.seed=77
	for p in [[-30,-70],[40,-20],[60,40],[-40,110],[30,130],[-140,-30],[-20,-140],[150,10],[60,-140],[-150,90]]: a.append([t.at(p[0],p[1]),r.randf()*TAU,"sack",["scrap","cloth","food","mil"][r.randi()%4]])
	return a
static func loot_node(kind:String)->Geo:
	var g:=Geo.new(kind.hash())
	match kind:
		"locker": g.box("green_in",Vector3(0,0.9,0),Vector3(0.6,1.8,0.45)); g.box("darksteel",Vector3(0,0.9,0.228),Vector3(0.01,1.7,0.01),Vector3.ZERO,false); g.box("darksteel",Vector3(0.05,0.95,0.24),Vector3(0.02,0.16,0.03),Vector3.ZERO,false)
		"box": g.prop("crate_old",Vector3.ZERO,0.0,true,false,1.08); g.solid(Vector3(0,0.2,0),Vector3(0.85,0.38,0.45))
		"boxi": g.prop("crate_a",Vector3.ZERO,0.0,false,false,1.06); g.solid(Vector3(0,0.2,0),Vector3(0.85,0.38,0.45))
		"sack": g.box("tarp",Vector3(0,0.22,0),Vector3(0.45,0.44,0.30),Vector3(0.15,0,0.05)); g.box("tarp",Vector3(0,0.16,0.18),Vector3(0.32,0.24,0.12),Vector3(0.1,0,0),false); g.cyl("cloth",Vector3(0,0.48,0),0.09,0.09,0.5,Vector3(0,0,PI/2)); g.box("snowroof",Vector3(0,0.02,0),Vector3(0.7,0.1,0.6),Vector3(0,0.4,0),false)
		"vault": g.prop("crate_mil",Vector3.ZERO,0.0,false,false,1.12); g.solid(Vector3(0,0.28,0),Vector3(1.3,0.56,0.58))
	return g
