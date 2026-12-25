class_name Station
extends Node3D
## Relaisstation 7: Koop-Raetsel. Zustand liegt in World.pz (Host), hier nur Darstellung und Bedienung.
var gate:Node3D
var vault:Node3D
var wheels:=[]
var lamps:=[]
var brk:=[]
var main_lever:Node3D
var strips:=[]
var lights:=[]
var alarm:OmniLight3D
var mast:MeshInstance3D
var status:Label3D
var t:=0.0
var gate_snd:AudioStreamPlayer3D
var last_gate:=0.0
func lab(txt:String,p:Vector3,ry:float,s:=0.004,c:=Color(0.75,0.72,0.62))->Label3D:
	var l:=Label3D.new(); l.text=txt; l.position=p; l.rotation.y=ry; l.pixel_size=s; l.font_size=48; l.modulate=c; l.outline_size=0; l.shaded=true; l.double_sided=false; add_child(l); return l
func setup(ter:Terrain)->void:
	position=Vector3(112,ter.pad_y["station"]+0.12,-88)
	var g:=Geo.new(17); var ci:="concrete_in"
	g.box("concrete_floor",Vector3(0,-0.2,-1),Vector3(16.6,0.4,12.6)); var H:=3.3
	# Aussenwaende
	g.box("concrete",Vector3(-4.95,H/2,5),Vector3(6.7,H,0.35)); g.box("concrete",Vector3(4.95,H/2,5),Vector3(6.7,H,0.35)); g.box("concrete",Vector3(0,3.05,5),Vector3(3.2,0.5,0.35))
	g.box("concrete",Vector3(-8.15,H/2,-1),Vector3(0.35,H,12.3)); g.box("concrete",Vector3(8.15,H/2,-1),Vector3(0.35,H,12.3)); g.box("concrete",Vector3(0,H/2,-7),Vector3(16.6,H,0.35)); g.box("concrete",Vector3(0,H+0.17,-1),Vector3(17.2,0.36,12.9))
	for x in [-8.0,-4.0,4.0,8.0]: g.box("concrete",Vector3(x,H/2,5.3),Vector3(0.45,H+0.3,0.4))
	g.box("corr",Vector3(0,3.62,5.9),Vector3(4.6,0.07,1.8),Vector3(0.12,0,0)); for x in [-2.1,2.1]: g.box("rust",Vector3(x,1.7,6.6),Vector3(0.1,3.4,0.1))
	# Innenwaende: Flur / Pruefstand links / Schaltraum rechts / Lager hinten
	for s in [-1,1]:
		var z0:=3.0 if s<0 else 0.0; var z1:=z0+1.2
		if z0>-0.8: g.box(ci,Vector3(s*2.0,H/2,(z0-0.85)/2-0.0),Vector3(0.22,H,z0+0.85))
		g.box(ci,Vector3(s*2.0,H/2,(z1+4.85)/2),Vector3(0.22,H,4.85-z1)); g.box(ci,Vector3(s*2.0,2.75,(z0+z1)/2),Vector3(0.22,1.1,1.2))
		for z in [z0,z1]: g.box("rust_in",Vector3(s*2.0,1.1,z),Vector3(0.28,2.2,0.07),Vector3.ZERO,false)
	g.box(ci,Vector3(-4.6,H/2,-1),Vector3(6.8,H,0.3)); g.box(ci,Vector3(4.6,H/2,-1),Vector3(6.8,H,0.3)); g.box(ci,Vector3(0,2.9,-1),Vector3(2.4,0.8,0.3))
	# Einrichtung
	g.box("green_in",Vector3(-7.45,0.45,2),Vector3(0.8,0.9,3.2)); g.box("darksteel",Vector3(-7.4,0.92,2),Vector3(0.85,0.05,3.25),Vector3.ZERO,false); g.box("green_in",Vector3(-7.85,1.75,2),Vector3(0.22,1.0,3.0)); g.box("black",Vector3(-7.735,1.75,2),Vector3(0.02,0.75,2.75),Vector3.ZERO,false)
	g.box("green_in",Vector3(7.85,1.45,2.2),Vector3(0.24,1.7,3.6)); g.box("darksteel",Vector3(7.72,1.45,2.2),Vector3(0.02,1.55,3.45),Vector3.ZERO,false)
	for z in [-3.0,-4.6]: g.box("rust_in",Vector3(-6.5,1.0,z),Vector3(2.2,0.04,0.6)); g.box("rust_in",Vector3(-6.5,1.7,z),Vector3(2.2,0.04,0.6)); g.box("rust_in",Vector3(-6.5,0.3,z),Vector3(2.2,0.04,0.6)); for x in [-7.55,-5.45]: g.box("rust_in",Vector3(x,1.0,z),Vector3(0.05,2.0,0.55),Vector3.ZERO,false)
	for i in 3: Places.barrel(g,Vector3(6.9-i*0.65,0,-6.3),["redpaint","green","redpaint"][i],false); Places.crate(g,Vector3(6.6,0,-2.2-i*1.1),0.8,0.1*i+PI/2*float(i%2),false)
	g.box("yellow",Vector3(3.2,0.7,-6.0),Vector3(2.0,1.4,0.9)); g.cyl("rust_in",Vector3(3.6,2.3,-6.0),0.09,0.09,1.9); g.box("darksteel",Vector3(3.2,0.75,-5.53),Vector3(1.2,0.8,0.03),Vector3.ZERO,false)
	for y in [2.95,3.08]: g.cyl("rust_in",Vector3(-1.8+(y-2.95)*2.0,y,2),0.05,0.05,5.8,Vector3(PI/2,0,0))
	g.box("darksteel",Vector3(5.2,0.4,4.2),Vector3(1.4,0.05,0.6)); g.box("paper",Vector3(-2.13,1.55,1.4),Vector3(0.01,0.6,0.45),Vector3.ZERO,false)
	g.prop("generator",Vector3(-3.2,0,-6.3),0.2); g.prop("jerrycan",Vector3(-2.3,0,-6.4),0.6); g.prop("powerbox",Vector3(7.75,1.2,-0.4),-PI/2,false,false); g.prop("stool",Vector3(-5.9,0,2.7),0.4); g.prop("toolbox",Vector3(-7.3,0.95,3.2),PI/2,false,false); g.prop("chair",Vector3(5.6,0,2.6),2.0)
	for y in [0.32,1.02,1.72]: g.prop(["carton","toolbox","ammobox"][int(y*1.5)],Vector3(-6.9,y,-3.0),0.3+y,false,false); g.prop(["ammobox","medbox","carton"][int(y*1.5)],Vector3(-6.0,y,-4.6),1.2+y,false,false); g.prop(["cans","carton","cans"][int(y*1.5)],Vector3(-6.1,y,-3.0),y,false,false,1.3 if y!=1.02 else 0.8)
	g.prop("gasmask",Vector3(-2.18,0.75,3.9),-PI/2,false,false)
	# Kurbelsaeulen draussen
	for s in [-1,1]: g.box("concrete",Vector3(s*10.0,0.5,9),Vector3(0.6,1.3,0.5)); g.box("rust",Vector3(s*10.0,1.25,9),Vector3(0.5,0.35,0.45)); g.cyl("rust",Vector3(s*5.5,0.12,7.4),0.04,0.04,9.5,Vector3(0,s*0.33,PI/2))
	# Mast
	var mp:=Vector3(12.5,0,-6); var top:=27.0
	for k in 3:
		var a:=TAU*k/3; var b:=TAU*(k+1)/3; var q:=func(y:float,an:float)->Vector3: return mp+Vector3(cos(an),0,sin(an))*lerpf(1.25,0.25,y/top)+Vector3(0,y,0)
		for i in 14:
			var y0:=top*i/14.0; var y1:=top*(i+1)/14.0
			for e in [[q.call(y0,a),q.call(y1,a),0.05],[q.call(y0,a),q.call(y1,b),0.02],[q.call(y1,a),q.call(y1,b),0.02]]:
				var d:Vector3=e[1]-e[0]; var bb:=Basis(Quaternion(Vector3.UP,d.normalized())); g.cyl("rust",(e[0]+e[1])/2,e[2],e[2],d.length(),bb.get_euler(),false,5)
	g.solid(mp+Vector3(0,3,0),Vector3(1.4,6,1.4)); g.cyl("rust",mp+Vector3(0.5,21,0.4),1.0,0.15,0.5,Vector3(PI/2,0,0.6),false,20)
	# Zaun
	for s in [-1,1]:
		for i in 6: g.cyl("rust",Vector3(s*(3.6+i*2.6),0.9,15.5),0.035,0.035,2.1); if i<5: for y in [0.5,1.1,1.7]: g.cyl("rust",Vector3(s*(4.9+i*2.6),y,15.5),0.012,0.012,2.6,Vector3(0,0,PI/2+g.rng.randf_range(-.04,.04)),false,5)
	add_child(g.body())
	mast=MeshInstance3D.new(); var sm:=SphereMesh.new(); sm.radius=0.16; sm.height=0.32; mast.mesh=sm; mast.position=mp+Vector3(0,top+0.2,0); add_child(mast); var ml:=OmniLight3D.new(); ml.light_color=Color(1,0.1,0.05); ml.omni_range=14; ml.light_energy=3; ml.light_volumetric_fog_energy=4.0; mast.add_child(ml)
	lab("RELAISSTATION 7",Vector3(0,2.95,5.19),0,0.0085); lab("ZUTRITT NUR ZU ZWEIT\nBEIDE KURBELN GLEICHZEITIG HALTEN",Vector3(3.3,1.75,5.19),0,0.0032,Color(0.8,0.55,0.15)); lab("KURBEL A",Vector3(-10,0.85,9.27),0,0.003); lab("KURBEL B",Vector3(10,0.85,9.27),0,0.003)
	lab("PRÜFSTAND",Vector3(-1.87,2.45,3.6),PI/2,0.004); lab("SCHALTRAUM",Vector3(1.87,2.45,0.6),-PI/2,0.004)
	lab("BETRIEBSANWEISUNG\n\nDie Prüftafel zeigt die\nSchaltfolge nur, solange\nder Taster gedrückt ist.\n\nHELL = EIN  DUNKEL = AUS\n\nFolge im Schaltraum\neinstellen, dann Haupt-\nschalter umlegen.\n\nFalsche Folge: ALARM!",Vector3(-2.145,1.55,1.4),-PI/2,0.00095,Color(0.05,0.05,0.05))
	# Tor und Tresortuer
	gate=door_leaf(3.15,2.8); gate.position=Vector3(0,0,5); add_child(gate); vault=door_leaf(2.35,2.5); vault.position=Vector3(0,0,-1); add_child(vault)
	lab("LAGER",Vector3(0,2.75,-0.84),0,0.005)
	# Bedienung
	for i in 2:
		var s:=-1 if i==0 else 1; var wh:=Node3D.new(); wh.position=Vector3(s*10.0,1.28,9.30); add_child(wh); var wg:=Geo.new(); wg.cyl("redpaint",Vector3.ZERO,0.05,0.05,0.16,Vector3(PI/2,0,0))
		for k in 16: var a:=TAU*k/16; wg.box("redpaint",Vector3(cos(a)*0.26,sin(a)*0.26,0.05),Vector3(0.035,0.11,0.035),Vector3(0,0,a),false)
		for k in 3: wg.box("redpaint",Vector3(0,0,0.05),Vector3(0.52,0.03,0.03),Vector3(0,0,k*PI/3),false)
		var mi:=MeshInstance3D.new(); mi.mesh=wg.mesh(); wh.add_child(mi); wheels.append(wh)
		var a:=Act.make(Vector3(0.8,0.8,0.5),wh.position,func()->String: return "Tor ist entriegelt" if World.pz.gate_open else "Kurbel gedrückt halten",Callable()); a.held=func(on:bool)->void: World.c_crank.rpc_id(1,i,on); add_child(a)
	for i in 6:
		var lm:=MeshInstance3D.new(); var cy:=CylinderMesh.new(); cy.top_radius=0.13; cy.bottom_radius=0.13; cy.height=0.05; lm.mesh=cy; lm.rotation.z=-PI/2; lm.position=Vector3(-7.71,1.78,3.05-i*0.42); add_child(lm); lamps.append(lm); lab(str(i+1),Vector3(-7.71,1.52,3.05-i*0.42),PI/2,0.003)
		var bk:=Node3D.new(); bk.position=Vector3(7.66,1.75,0.95+i*0.42); add_child(bk); var bg:=Geo.new(); bg.box("black",Vector3.ZERO,Vector3(0.06,0.34,0.16)); bg.box("yellow",Vector3(-0.06,0.09,0),Vector3(0.09,0.06,0.07)); var bm:=MeshInstance3D.new(); bm.mesh=bg.mesh(); bk.add_child(bm); brk.append(bk); lab(str(i+1),Vector3(7.68,2.05,0.95+i*0.42),-PI/2,0.003); lab("EIN",Vector3(7.68,1.97,0.95+i*0.42),-PI/2,0.0013); lab("AUS",Vector3(7.68,1.53,0.95+i*0.42),-PI/2,0.0013)
		add_child(Act.make(Vector3(0.3,0.5,0.36),bk.position,func()->String: return "" if World.pz.powered else "Schalter %d umlegen"%(i+1),func()->void: World.c_breaker.rpc_id(1,i)))
	main_lever=Node3D.new(); main_lever.position=Vector3(7.66,1.1,3.55); add_child(main_lever); var lg:=Geo.new(); lg.box("redpaint",Vector3(-0.17,0,0),Vector3(0.34,0.05,0.05)); lg.box("redpaint",Vector3(-0.34,0,0),Vector3(0.06,0.08,0.22)); var lm2:=MeshInstance3D.new(); lm2.mesh=lg.mesh(); main_lever.add_child(lm2); lab("HAUPTSCHALTER",Vector3(7.68,0.80,3.4),-PI/2,0.002,Color(0.85,0.3,0.2))
	add_child(Act.make(Vector3(0.5,0.6,0.5),main_lever.position,func()->String: return "" if World.pz.powered else "Hauptschalter umlegen",func()->void: World.c_main.rpc_id(1),0.6))
	var bt:=Geo.new(); bt.cyl("redpaint",Vector3(-7.25,0.98,2),0.07,0.08,0.07); bt.cyl("darksteel",Vector3(-7.25,0.95,2),0.11,0.12,0.03); var bi:=MeshInstance3D.new(); bi.mesh=bt.mesh(); add_child(bi); lab("PRÜFTAFEL",Vector3(-7.72,2.05,2),PI/2,0.003)
	var ta:=Act.make(Vector3(0.5,0.4,0.5),Vector3(-7.25,1.0,2),func()->String: return "Prüftaster gedrückt halten",Callable()); ta.held=func(on:bool)->void: World.c_test.rpc_id(1,on); add_child(ta)
	for p in [Vector3(0,3.2,2),Vector3(-5,3.2,2),Vector3(5,3.2,2),Vector3(-4,3.2,-4),Vector3(4,3.2,-4)]:
		var sm2:=MeshInstance3D.new(); var bx:=BoxMesh.new(); bx.size=Vector3(1.3,0.06,0.14); sm2.mesh=bx; sm2.position=p; sm2.material_override=Mats.get_m("lamp_off"); add_child(sm2); strips.append(sm2)
		var ol:=OmniLight3D.new(); ol.position=p-Vector3(0,0.25,0); ol.light_color=Color(0.86,0.94,1.0); ol.light_energy=1.7; ol.omni_range=7.5; ol.shadow_enabled=true; ol.visible=false; add_child(ol); lights.append(ol)
	alarm=OmniLight3D.new(); alarm.light_color=Color(1,0.12,0.06); alarm.omni_range=9; alarm.light_energy=0.9; alarm.position=Vector3(0,2.7,1.5); alarm.shadow_enabled=true; add_child(alarm)
	gate_snd=AudioStreamPlayer3D.new(); gate_snd.stream=Sfx.loop("door"); gate_snd.unit_size=6; gate_snd.max_db=-3.0; gate_snd.bus="Effekte"; gate_snd.position=Vector3(0,1.5,5); add_child(gate_snd)
	refresh()
func door_leaf(w:float,h:float)->Node3D:
	var g:=Geo.new(); g.box("rust_in",Vector3(0,h/2,0),Vector3(w,h,0.16)); g.box("rust",Vector3(0,h/2,0.085),Vector3(w-0.05,h-0.05,0.02),Vector3.ZERO,false)
	for y in [0.35,h/2,h-0.35]: g.box("darksteel",Vector3(0,y,0.11),Vector3(w-0.1,0.12,0.05),Vector3.ZERO,false)
	for x in [-w/2+0.2,w/2-0.2]: g.box("darksteel",Vector3(x,h/2,0.11),Vector3(0.12,h-0.1,0.05),Vector3.ZERO,false)
	var n:=AnimatableBody3D.new(); n.sync_to_physics=false; n.collision_layer=1; n.collision_mask=0; g.add_shapes(n); var mi:=MeshInstance3D.new(); mi.mesh=g.mesh(); n.add_child(mi); return n
func refresh()->void:
	var z=World.pz
	for i in 6:
		var on:bool=(z.pattern>>i)&1; lamps[i].material_override=Mats.get_m(("lamp_green" if on else "lamp_off") if (z.show or z.powered) else "black"); (brk[i].get_child(0) as Node3D).rotation.x=0.0 if (z.brk>>i)&1 else PI
	for i in strips.size(): strips[i].material_override=Mats.get_m("lamp_white" if z.powered else "lamp_off"); lights[i].visible=z.powered
	main_lever.rotation.z=-0.7 if z.powered else 0.7
func _process(d:float)->void:
	t+=d; var z=World.pz; var gy:float=-2.79 if z.gate_open else z.gate*-2.79
	var mv=absf(z.gate-last_gate)>0.0005 and not z.gate_open; last_gate=z.gate
	if mv and not gate_snd.playing: gate_snd.play()
	elif not mv and gate_snd.playing:
		gate_snd.stop()
	gate.position.y=lerpf(gate.position.y,gy,minf(1.0,d*8)); vault.position.y=lerpf(vault.position.y,-2.49 if z.powered else 0.0,minf(1.0,d*1.2))
	for i in 2: if z.cr[i] and not z.gate_open: wheels[i].rotation.z+=d*2.4
	var bl:=fmod(t,2.2)<0.35; mast.material_override=Mats.get_m("lamp_red" if bl else "lamp_off"); (mast.get_child(0) as OmniLight3D).visible=bl
	alarm.visible=not z.powered and (z.alarm<=0.0 or fmod(t,0.5)<0.25); alarm.light_energy=0.25 if z.alarm<=0.0 else 3.5
