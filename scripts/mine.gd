class_name Mine
extends Node3D
## Bergwerk unter Tage, liegt weit unter der Karte. Zustand haengt an Orte.state.mine und gehoert dem Host.
## Ablauf: Sprengladung beim Erz holen, am Schutt anbringen, Zuendmaschine druecken, dann ist die Kaverne offen.
const FRESH:={"step":0,"by":0,"ore":[0,0,0,0,0,0],"day":0}	## step: 0 nichts, 1 Ladung unterwegs, 2 angebracht, 3 gesprengt. ore: Tag, an dem die Ader zuletzt leer wurde
const DEPTH:=-70.0
const ORE:=[Vector3(15.6,0,-19.6),Vector3(15.8,0,-17.0),Vector3(12.6,0,-15.6),Vector3(-5.6,0,-37.0),Vector3(6.0,0,-39.5),Vector3(3.5,0,-46.2)]
var o:Orte
var top:Vector3
var base:Vector3		## Sohle, unter dem Schacht
var rubble:Node3D
var charge:Node3D
var pack:Node3D
var veins:=[]
var fuse:=-1.0
## Nur das Bergwerk, nicht andere Raeume unter Tage
func here(p:Vector3)->bool: return Orte.deep(p) and Vector2(p.x-base.x,p.z-base.z).length()<70.0
func at(v:Vector3)->Vector3: return base+v
func st()->Dictionary: return o.state.mine
func setup(ow:Orte,t:Vector3)->void:
	o=ow; top=t; base=Vector3(t.x,DEPTH,t.z); position=Vector3.ZERO; _build()
## Rein oder raus: kurz abblenden, der Host stellt Bewohner hinein
func enter(down:bool)->void:
	var p:=World.local; World.hud.fade(1.1); p.set_build(-1); p.velocity=Vector3.ZERO; p.position=at(Vector3(0,0.15,-0.6)) if down else top+Vector3(0,0.1,0); p.spawn_grace=maxf(p.spawn_grace,1.5); p.show_weapon(); Sfx.ui("wood1",-10)
	if down: World.c_orte.rpc_id(1,"mine","down")
func ask(w:Variant,by:int)->void:
	var s:=st(); var P:Player=World.players.get(by)
	if w is Array and w.size()==2 and w[0]=="ore":
		var i:=int(w[1]); if i<0 or i>5 or s.ore[i]>0 and World.day-s.ore[i]<2 or (i>2 and s.step<3): return
		s.ore[i]=World.day; World.s_give.rpc_id(by,{"steel":1,"scrap":randi_range(1,3)}); o.push("mine","ore"); for e in World.enemies.values(): if here(e.position): e.alert(P.position if P else base,26.0)
		return
	match w:
		"down":
			if s.day==World.day: return
			s.day=World.day; if World.enemies.values().any(func(e:Enemy)->bool: return not e.dead and here(e.position)): return
			for q in [Vector3(11.5,0,-18.4),Vector3(-13.0,0,-9.0)]+([Vector3(2.5,0,-23.0)] if World.players.size()>1 or World.day>3 else []): foe(q,"husk")
			if s.step>=3: foe(Vector3(-3.0,0,-41.0),"husk"); foe(Vector3(4.0,0,-43.0),"howler")
		"take": if s.step==0: s.step=1; s.by=by; o.push("mine","take")
		"put": if s.step==1: s.step=2; o.push("mine","put")
		"blow": if s.step==2 and fuse<0: fuse=4.0; o.push("mine","fuse")
func foe(q:Vector3,k:String,sleep:=false)->void:
	var id:=World.next_e; World.s_espawn.rpc(id,at(q+Vector3(0,0.15,0)),k); if sleep: World.e_sleep.rpc(id)
func apply(w:Variant)->void:
	var h:=World.hud; var near:=World.local!=null and here(World.local.position)
	match w:
		"take": h.msg("Die Sprengladung ist eingepackt. Der hintere Stollen ist verschüttet, dort gehört sie hin.",5)
		"put": h.msg("Die Ladung sitzt. Jetzt zur Zündmaschine, und keiner bleibt beim Schutt.",5)
		"fuse": h.msg("Achtung, es wird gesprengt!",3); if near: Sfx.at("breaker",at(Vector3(1.2,1,-12.5)),0,30)
		"boom":
			if near:
				Sfx.at("treefall",at(Vector3(0,1.2,-27)),4,70,0.5); World.local.recoil=0.05; for i in 6: World._puff(at(Vector3(randf_range(-1.3,1.3),randf_range(0.3,2.2),-26.0)),Vector3(0,0.3,1))
				if World.local.position.distance_to(at(Vector3(0,0,-27)))<7.5: World.local.hurt(55.0,at(Vector3(0,1,-27)))
			h.msg("Der Schutt ist weg. Dahinter atmet etwas.",5)
func _process(d:float)->void:
	if not World.running or not multiplayer.is_server() or fuse<0: return
	fuse-=d; if fuse>0: return
	fuse=-1.0; st().step=3; o.push("mine","boom"); foe(Vector3(0,0,-43.0),"brute"); foe(Vector3(-4.0,0,-38.0),"husk"); if World.players.size()>1: foe(Vector3(4.0,0,-38.5),"husk")
	await get_tree().create_timer(1.5).timeout
	if World.running: for e in World.enemies.values(): if here(e.position): e.alert(at(Vector3(0,0,-24)),60.0)
func ripe(i:int)->bool: return o.state.has("mine") and (st().ore[i]==0 or World.day-st().ore[i]>=2)
func refresh()->void:
	if o==null or rubble==null: return
	var s:=st(); pack.visible=s.step==0; charge.visible=s.step==2; rubble.visible=s.step<3
	for c in rubble.find_children("*","CollisionShape3D",true,false): c.disabled=s.step>=3
	for i in veins.size(): veins[i].visible=ripe(i)

# ---------- Aufbau ----------
var g:=Geo.new(151)
var rng:=RandomNumberGenerator.new()
## Stollen von a nach b (waagerecht), Breite w, Hoehe h: Boden, Decke, zwei Waende aus Fels, dazu Holzausbau
func _tunnel(a:Vector3,b:Vector3,w:=3.0,h:=2.7,cut:=[])->void:
	var d:=b-a; var ln:=d.length(); var ry:=atan2(d.x,d.z); var B:=Basis(Vector3.UP,ry); var m:=(a+b)/2
	g.box("rock_in",at(m+Vector3(0,-0.25,0)),Vector3(w+1.4,0.5,ln),Vector3(0,ry,0)); g.box("rock_in",at(m+Vector3(0,h+0.35,0)),Vector3(w+1.4,0.7,ln),Vector3(0,ry,0))
	for s in [-1.0,1.0]:
		# cut: Oeffnungen [Seite, Anfang, Ende] entlang des Stollens
		var seg:=[[0.0,ln]]
		for c in cut:
			if c[0]!=s: continue
			var n:=[]
			for q in seg:
				if c[1]>q[0]: n.append([q[0],minf(c[1],q[1])])
				if c[2]<q[1]: n.append([maxf(c[2],q[0]),q[1]])
			seg=n
		for q in seg:
			var l:float=q[1]-q[0]; if l<0.1: continue
			var z:float=(q[0]+q[1])/2-ln/2; g.box("rock_in",at(m+B*Vector3(s*(w/2+0.35),h/2,z)),Vector3(0.7,h+0.4,l),Vector3(0,ry,0))
			for i in int(l*1.5): var u:=rng.randf_range(q[0]+0.3,q[1]-0.3)-ln/2; var sz:=rng.randf_range(0.5,1.2); g.blob("rock_in",at(m+B*Vector3(s*(w/2+0.10),rng.randf_range(0.1,h),u)),Vector3(rng.randf_range(0.35,0.75),sz,sz*1.2),rng.randf()*TAU)
	for i in int(ln*0.8): var u:=rng.randf_range(0.4,ln-0.4)-ln/2; g.blob("rock_in",at(m+B*Vector3(rng.randf_range(-w/2,w/2),h+0.05,u)),Vector3(1.0,rng.randf_range(0.2,0.45),1.1),rng.randf()*TAU)
	var n2:=int(ln/3.2)
	for i in n2:
		var u:=(i+0.5)*ln/n2-ln/2; if cut.any(func(c:Array)->bool: return u+ln/2>c[1]-0.3 and u+ln/2<c[2]+0.3): continue
		for s in [-1.0,1.0]: g.box("beam_in",at(m+B*Vector3(s*(w/2-0.16),h/2,u)),Vector3(0.2,h,0.2),Vector3(0,ry,rng.randf_range(-.03,.03)))
		g.box("beam_in",at(m+B*Vector3(0,h-0.12,u)),Vector3(w,0.22,0.24),Vector3(0,ry,rng.randf_range(-.02,.02)),false)
func _room(c:Vector3,sx:float,sz:float,h:float,open:=[])->void:
	# Kammer mit Oeffnungen: open=[[Seite 0..3 (+z,+x,-z,-x), Mitte, Breite]]
	g.box("rock_in",at(c+Vector3(0,-0.25,0)),Vector3(sx+1.4,0.5,sz+1.4)); g.box("rock_in",at(c+Vector3(0,h+0.35,0)),Vector3(sx+1.4,0.7,sz+1.4))
	for k in 4:
		var ln:=sx if k%2==0 else sz; var off:=(sz if k%2==0 else sx)/2; var B:=Basis(Vector3.UP,k*PI/2); var seg:=[[-ln/2-0.6,ln/2+0.6]]
		for e in open: if e[0]==k: seg=[[-ln/2-0.6,e[1]-e[2]/2],[e[1]+e[2]/2,ln/2+0.6]]; if h>2.75: g.box("rock_in",at(c+B*Vector3(e[1],(h+2.7)/2+0.1,off+0.35)),Vector3(e[2],h-2.5,0.7),Vector3(0,k*PI/2,0))
		for q in seg:
			var l:float=q[1]-q[0]; if l<0.15: continue
			g.box("rock_in",at(c+B*Vector3((q[0]+q[1])/2,h/2,off+0.35)),Vector3(l,h+0.4,0.7),Vector3(0,k*PI/2,0))
			for i in int(l*h*0.55): var sc:=rng.randf_range(0.6,1.5); var u=rng.randf_range(q[0]+0.4,q[1]-0.4) if l>1.0 else (q[0]+q[1])/2; g.blob("rock_in",at(c+B*Vector3(u,rng.randf_range(0,h),off+0.10)),Vector3(sc*1.2,sc,rng.randf_range(0.3,0.8)),k*PI/2)
	for i in int(sx*sz*0.35): g.blob("rock_in",at(c+Vector3(rng.randf_range(-sx/2,sx/2),h+0.05,rng.randf_range(-sz/2,sz/2))),Vector3(1.6,rng.randf_range(0.25,0.7),1.5),rng.randf()*TAU)
func _light(v:Vector3,e:=0.8,r:=7.0,c:=Color(1,0.66,0.34))->void:
	var l:=OmniLight3D.new(); l.light_color=c; l.light_energy=e*2.6; l.omni_attenuation=0.8; l.omni_range=r; l.position=at(v); l.shadow_enabled=true; l.distance_fade_enabled=true; l.distance_fade_begin=40; l.distance_fade_shadow=16; add_child(l)
	if c.r>0.9: g.cyl("darksteel",at(v+Vector3(0,0.14,0)),0.02,0.08,0.07); g.cyl("lamp_warm",at(v),0.045,0.045,0.13)
func _build()->void:
	rng.seed=152
	# Fuellort unter dem Schacht, Hauptstollen, zwei Seitenstrecken, Kaverne
	_room(Vector3(0,0,-0.5),4.6,4.6,3.2,[[2,0.0,3.0]]); _tunnel(Vector3(0,0,-2.8),Vector3(0,0,-28.6),3.0,2.7,[[1.0,5.4,8.2],[-1.0,14.0,16.8]])
	_tunnel(Vector3(-1.4,0,-9.6),Vector3(-8.6,0,-9.6),2.8,2.6); _room(Vector3(-11.8,0,-9.6),6.4,5.6,2.8,[[1,0.0,2.8]])
	_tunnel(Vector3(1.4,0,-18.2),Vector3(9.6,0,-18.2),2.8,2.6); _room(Vector3(12.9,0,-18.0),6.6,6.4,3.4,[[3,-0.2,2.8]])
	_room(Vector3(0,0,-38.3),14.0,19.4,5.6,[[0,0.0,3.0]])
	# Gleis und Hunte
	for s in [-0.42,0.42]: g.box("rust_in",at(Vector3(s,0.07,-14.3)),Vector3(0.06,0.10,24.0),Vector3.ZERO,false)
	for i in 34: g.box("beam_in",at(Vector3(0,0.02,-2.8-i*0.7)),Vector3(1.3,0.07,0.18),Vector3(0,rng.randf_range(-.05,.05),0),false)
	for q in [[Vector3(0,0,-22.6),0.0],[Vector3(10.6,0,-20.4),0.5]]: var B:=Basis(Vector3.UP,q[1]); var c:Vector3=q[0]; g.box("rust_in",at(c+Vector3(0,0.72,0)),Vector3(1.0,0.75,1.5),Vector3(0,q[1],0)); g.blob("rock_in",at(c+Vector3(0,1.08,0)),Vector3(0.95,0.5,1.4),q[1]); for x in [-0.42,0.42]: for z in [-0.45,0.45]: g.cyl("darksteel",at(c+B*Vector3(x,0.22,z)),0.2,0.2,0.08,Vector3(0,q[1],PI/2))
	# Leiter nach oben
	for x in [-0.26,0.26]: g.box("beam_in",at(Vector3(x,1.8,1.45)),Vector3(0.08,3.8,0.08),Vector3.ZERO,false)
	for i in 11: g.box("beam_in",at(Vector3(0,0.2+i*0.3,1.45)),Vector3(0.5,0.05,0.05),Vector3.ZERO,false)
	add_child(Act.make(Vector3(1.0,2.4,0.5),at(Vector3(0,1.2,1.4)),func()->String: return "Nach oben klettern",func()->void: enter(false),0.6)); _light(Vector3(1.6,2.1,-0.5),0.9,7.5)
	# Aufenthaltsraum
	g.box("planks_in",at(Vector3(-12.2,0.76,-10.2)),Vector3(1.8,0.06,0.9)); for x in [-0.75,0.75]: g.box("beam_in",at(Vector3(-12.2+x,0.38,-10.2)),Vector3(0.09,0.76,0.7),Vector3.ZERO,false)
	for z in [-9.3,-11.1]: g.box("planks_in",at(Vector3(-12.2,0.44,z)),Vector3(1.7,0.05,0.3)); g.box("beam_in",at(Vector3(-12.2,0.22,z)),Vector3(1.4,0.4,0.08),Vector3.ZERO,false)
	for i in 4: g.cyl("darksteel",at(Vector3(-12.8+i*0.35,0.84,-10.1+0.12*(i%2))),0.045,0.045,0.11)
	for i in 5: g.box("cloth",at(Vector3(-14.7,1.45,-11.4+i*0.75)),Vector3(0.12,0.9,0.42),Vector3(0,0,0.04*i),false); g.cyl("yellow",at(Vector3(-14.72,2.0,-11.4+i*0.75)),0.05,0.15,0.14)
	_light(Vector3(-12.2,1.02,-10.3),0.8,6.5)
	# Zuendmaschine im Hauptstollen
	g.box("redpaint",at(Vector3(1.15,0.28,-12.6)),Vector3(0.42,0.55,0.34)); g.box("darksteel",at(Vector3(1.15,0.72,-12.6)),Vector3(0.05,0.4,0.05),Vector3.ZERO,false); g.box("darksteel",at(Vector3(1.15,0.92,-12.6)),Vector3(0.42,0.05,0.05),Vector3.ZERO,false); g.box("black",at(Vector3(1.32,0.03,-19.5)),Vector3(0.025,0.02,13.5),Vector3.ZERO,false); _light(Vector3(-1.1,2.2,-12.2),0.6,6.0)
	add_child(Act.make(Vector3(0.7,1.2,0.7),at(Vector3(1.15,0.6,-12.6)),func()->String: return "Zünden!" if st().step==2 else ("" if st().step==3 else "Zündmaschine (keine Ladung angeschlossen)"),func()->void: World.c_orte.rpc_id(1,"mine","blow"),1.0))
	# Ladung beim Erz, Schutt am Ende
	var pg:=Geo.new(); pg.box("planks_in",at(Vector3(10.6,0.16,-15.6)),Vector3(0.7,0.32,0.45),Vector3(0,0.4,0),false); for i in 4: pg.cyl("redpaint",at(Vector3(10.45+i*0.1,0.36,-15.6)),0.035,0.035,0.3,Vector3(PI/2,0.4,0))
	pack=Node3D.new(); var pm:=MeshInstance3D.new(); pm.mesh=pg.mesh(); pack.add_child(pm); add_child(pack)
	add_child(Act.make(Vector3(0.9,0.7,0.8),at(Vector3(10.6,0.3,-15.6)),func()->String: return "Sprengladung nehmen" if st().step==0 else "",func()->void: World.c_orte.rpc_id(1,"mine","take"),0.8))
	var rg:=Geo.new(153); for i in 34: rg.blob("rock_in",at(Vector3(rng.randf_range(-1.5,1.5),rng.randf_range(0,2.5),-27.3+rng.randf_range(-0.5,0.5))),Vector3.ONE*rng.randf_range(0.6,1.25),i)
	rg.box("rock_in",at(Vector3(0,1.35,-27.7)),Vector3(3.1,2.8,0.5),Vector3.ZERO,false); rg.solid(at(Vector3(0,1.35,-27.3)),Vector3(3.2,2.9,1.2)); for i in 3: rg.box("beam_in",at(Vector3(-0.8+i*0.8,0.9+i*0.3,-26.6)),Vector3(0.2,2.6,0.2),Vector3(0.5,i,0.7-i*0.5),false)
	rubble=rg.body(); add_child(rubble); charge=Node3D.new(); var cg:=Geo.new(); for i in 4: cg.cyl("redpaint",at(Vector3(-0.15+i*0.1,1.1,-26.45)),0.035,0.035,0.3)
	cg.box("darksteel",at(Vector3(0,1.1,-26.42)),Vector3(0.45,0.05,0.09),Vector3.ZERO,false); var cm:=MeshInstance3D.new(); cm.mesh=cg.mesh(); charge.add_child(cm); add_child(charge)
	add_child(Act.make(Vector3(2.4,2.0,0.8),at(Vector3(0,1.1,-26.4)),func()->String: return {0:"Verschüttet. Hier hilft nur Sprengstoff",1:"Sprengladung anbringen"}.get(st().step,""),func()->void: World.c_orte.rpc_id(1,"mine","put"),1.2))
	# Kaverne: Saeulen, gefrorener See, Licht
	for q in [Vector3(-4.0,0,-33.5),Vector3(4.4,0,-34.5),Vector3(-3.6,0,-43.5)]: for i in 5: g.blob("rock_in",at(q+Vector3(rng.randf_range(-.2,.2),i*1.35,rng.randf_range(-.2,.2))),Vector3(1.7-0.18*absf(2-i)*-1.0,1.9,1.7),i*1.3)
	for q in [Vector3(-4.0,0,-33.5),Vector3(4.4,0,-34.5),Vector3(-3.6,0,-43.5)]: g.solid(at(q+Vector3(0,2.8,0)),Vector3(1.4,5.6,1.4))
	for i in 26: var ln:=rng.randf_range(0.3,1.5); g.cyl("icicle",at(Vector3(rng.randf_range(-6,6),5.5-ln/2,rng.randf_range(-47,-30))),0.07,0.004,ln,Vector3.ZERO,false,7)
	g.cyl("mine_ice",at(Vector3(1.0,0.02,-39.5)),3.2,3.2,0.03,Vector3.ZERO,false,36); _light(Vector3(1.0,1.2,-39.5),1.6,11.0,Color(0.35,0.72,1.0)); _light(Vector3(-5.6,2.2,-31.0),0.6,6.0)
	for i in 7: var a:=TAU*i/7; g.cyl("mine_ice",at(Vector3(1.0+cos(a)*2.9,0.4+0.25*(i%3),-39.5+sin(a)*2.9)),0.02,0.22,1.0+0.5*(i%3),Vector3(rng.randf_range(-.3,.3),i,rng.randf_range(-.3,.3)),false,6)
	# Erzadern
	for i in ORE.size():
		var v:Vector3=ORE[i]; g.blob("rock_in",at(v+Vector3(0,0.7,0)),Vector3(1.5,2.1,1.3),i); g.solid(at(v+Vector3(0,0.7,0)),Vector3(1.0,1.7,0.9)); var vg:=Geo.new(160+i)
		for k in 16: var a:=TAU*k/16.0; vg.box("ore",at(v+Vector3(cos(a)*0.50,0.35+0.28*(k*7%5),sin(a)*0.42)),Vector3(0.30,0.12,0.26),Vector3(k,a,k*0.7),false)
		var vm:=MeshInstance3D.new(); vm.mesh=vg.mesh(); add_child(vm); veins.append(vm)
		add_child(Act.make(Vector3(1.7,1.9,1.5),at(v+Vector3(0,0.8,0)),func()->String: return "" if not ripe(i) else ("Erz schlagen (Stahl)" if World.local.count("axe")+World.local.count("axe2")>0 else "Erzader. Dafür brauchst du eine Axt"),func()->void: if World.local.count("axe")+World.local.count("axe2")>0: Sfx.at("chop1",at(v),-4,20,0.7); World.c_orte.rpc_id(1,"mine",["ore",i]),2.0))
	add_child(g.body())
	o._spot("mine",at(Vector3(-14.0,0.02,-7.4)),PI/2,"boxi","food"); o._spot("mine",at(Vector3(14.9,0.02,-20.6)),-0.6,"boxi","scrap"); o._spot("mine",at(Vector3(-0.4,0.02,-46.9)),0.0,"vault","mine")
