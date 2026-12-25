class_name Arms
extends Node3D
## Waffen und Arme in der Ich-Sicht. Die Modelle kommen aus tools/fp10.py: Verschluss, Magazin, Zielfernrohr und beide Arme
## sind einzelne Netze, die Griffe ("Bolt", "Mag") Formschluessel. Ablaeufe laufen ueber die Zeit seit Beginn der Handlung.
const BOLT_T:=0.95			## Nachladen des Verschlusses nach dem Schuss
const LOAD_T:=2.3			## Magazinwechsel samt Durchladen
var rifle:Node3D
var axe:Node3D
var hand:Node3D				## leere rechte Hand, fuer Dinge
var n:={}					## Teile des Gewehrs
var ar:=[]					## Netze des rechten Arms am Gewehr
var al:=[]
var home:={}
var shells:GPUParticles3D
var smoke:GPUParticles3D
var vel:=Vector3.ZERO		## Feder fuer Bewegungen
var rvel:=Vector3.ZERO
var last_look:=Vector2.ZERO
var lag:=Vector2.ZERO
static func load_model(m:String)->Node3D: return (load("res://assets/models/%s.glb"%m) as PackedScene).instantiate()
func _init()->void:
	rifle=_mount("fp_rifle"); axe=_mount("fp_axe"); hand=_mount("fp_axe"); hand.get_child(0).get_node("Axe").visible=false; hand.get_child(0).get_node("Axe2").visible=false
	var r:=rifle.get_child(0); for k in ["Rifle","Bolt","BoltBody","Mag","Scope","Wrap","Round"]: n[k]=r.get_node(k); home[k]=n[k].position
	n.Round.visible=false
	for k in ["Gloves","Parka"]: ar.append(r.get_node("ArmR_"+k)); al.append(r.get_node("ArmL_"+k))
	var x:=axe.get_child(0); for k in ["Axe","Axe2"]: axes.append(x.get_node(k))
	for k in ["Gloves","Parka"]: arx.append(x.get_node("ArmR_"+k))
	keys=[Transform3D()]; for k in SWING: keys.append((x.get_node("K_"+k) as Node3D).transform)
	_effects()
func _mount(m:String)->Node3D:
	var s:=load_model(m); s.rotation.y=PI; var h:=Node3D.new(); h.add_child(s); add_child(h); Player.dress(s); return h
func _effects()->void:
	shells=GPUParticles3D.new(); shells.amount=1; shells.lifetime=0.9; shells.one_shot=true; shells.explosiveness=1.0; shells.emitting=false; shells.local_coords=false; shells.position=Vector3(0.15,-0.105,-0.53)
	var pm:=ParticleProcessMaterial.new(); pm.direction=Vector3(1,0.9,0.25); pm.spread=8; pm.initial_velocity_min=1.7; pm.initial_velocity_max=2.3; pm.gravity=Vector3(0,-9,0); pm.angular_velocity_min=400; pm.angular_velocity_max=800; pm.angle_min=70; pm.angle_max=110; pm.particle_flag_rotate_y=true
	var c:=CylinderMesh.new(); c.top_radius=0.0048; c.bottom_radius=0.006; c.height=0.052; c.radial_segments=8; var bm:=StandardMaterial3D.new(); bm.albedo_color=Color(0.72,0.50,0.22); bm.metallic=0.85; bm.roughness=0.35; c.material=bm; shells.process_material=pm; shells.draw_pass_1=c; rifle.add_child(shells)
	smoke=GPUParticles3D.new(); smoke.amount=10; smoke.lifetime=1.3; smoke.one_shot=true; smoke.explosiveness=0.75; smoke.emitting=false; smoke.local_coords=false; smoke.position=Vector3(0.125,-0.11,-1.36)
	var sp:=ParticleProcessMaterial.new(); sp.direction=Vector3(0,0.15,-1); sp.spread=16; sp.initial_velocity_min=0.5; sp.initial_velocity_max=2.4; sp.damping_min=2.0; sp.damping_max=3.0; sp.gravity=Vector3(0.15,0.35,0); sp.scale_min=0.7; sp.scale_max=1.6; sp.angle_min=-180; sp.angle_max=180
	var g:=Gradient.new(); g.set_color(0,Color(1,1,1,0.35)); g.set_color(1,Color(1,1,1,0)); var gt:=GradientTexture1D.new(); gt.gradient=g; sp.color_ramp=gt; var cv:=Curve.new(); cv.add_point(Vector2(0,0.3)); cv.add_point(Vector2(1,1)); var ct:=CurveTexture.new(); ct.curve=cv; sp.scale_curve=ct
	var q:=QuadMesh.new(); q.size=Vector2(0.22,0.22); var m:=StandardMaterial3D.new(); m.albedo_texture=load("res://assets/tex/puff.png"); m.albedo_color=Color(0.75,0.76,0.78); m.vertex_color_use_as_albedo=true; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale=true; m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX; q.material=m; smoke.process_material=sp; smoke.draw_pass_1=q; rifle.add_child(smoke)
	for p in [shells,smoke]: p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb=AABB(Vector3(-3,-3,-3),Vector3(6,6,6))
func show_for(wpn:int,item:String)->void:
	rifle.visible=wpn==1; axe.visible=wpn==2; hand.visible=wpn==0 and (item in HELD or item in Thrown.KINDS)
	n.Scope.visible=item=="rifle2"; n.Wrap.visible=item=="rifle2"; var a:=axe.get_child(0); a.get_node("Axe").visible=item!="axe2"; a.get_node("Axe2").visible=item=="axe2"
## Dinge, die man in der Hand sieht
const HELD:=["food","bandage","thermos","thermos0","meat","meal","fish","lamp","wood"]
static func _mat(c:Color,rough:=0.7,metal:=0.0)->StandardMaterial3D: var m:=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=rough; m.metallic=metal; return m
static func _cyl(p:Node3D,y:float,r1:float,r2:float,h:float,m:Material,seg:=20)->MeshInstance3D: var i:=MeshInstance3D.new(); var c:=CylinderMesh.new(); c.top_radius=r1; c.bottom_radius=r2; c.height=h; c.radial_segments=seg; c.material=m; i.mesh=c; i.position.y=y; i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(i); return i
static func item(id:String)->Node3D:
	var o:=Node3D.new()
	match id:
		"food": _cyl(o,0.03,0.037,0.037,0.10,_mat(Color(0.55,0.56,0.55),0.35,0.9)); _cyl(o,0.03,0.0376,0.0376,0.078,_mat(Color(0.36,0.09,0.06),0.75)); _cyl(o,0.03,0.0379,0.0379,0.024,_mat(Color(0.72,0.66,0.50),0.8)); for y in [-0.018,0.078]: _cyl(o,y,0.0385,0.0385,0.004,_mat(Color(0.6,0.6,0.58),0.3,0.9))
		"bandage": _cyl(o,0.03,0.030,0.030,0.085,_mat(Color(0.80,0.77,0.70),0.95)); _cyl(o,0.03,0.0306,0.0306,0.016,_mat(Color(0.55,0.08,0.06),0.95)); _cyl(o,0.074,0.012,0.012,0.002,_mat(Color(0.35,0.33,0.30)))
		"thermos","thermos0": _cyl(o,0.02,0.036,0.036,0.21,_mat(Color(0.10,0.16,0.11),0.45,0.3)); _cyl(o,0.15,0.033,0.037,0.055,_mat(Color(0.62,0.62,0.60),0.28,0.95)); _cyl(o,-0.082,0.0375,0.0375,0.012,_mat(Color(0.62,0.62,0.60),0.28,0.95)); _cyl(o,0.122,0.0375,0.0375,0.006,_mat(Color(0.62,0.62,0.60),0.28,0.95))
		"lamp": _cyl(o,0.02,0.03,0.03,0.15,_mat(Color(0.12,0.12,0.12),0.5,0.4)); _cyl(o,0.11,0.042,0.032,0.04,_mat(Color(0.65,0.55,0.25),0.3,0.9))
		"wood": var m:=_mat(Color(0.24,0.17,0.11),0.95); for k in 3: var l:=_cyl(o,0.02,0.022,0.024,0.34,m,9); l.position+=Vector3([-0.02,0.022,0.0][k],0,[0.0,0.0,0.034][k])
		_:
			var c:Color={"meat":Color(0.42,0.10,0.08),"meal":Color(0.26,0.13,0.06),"fish":Color(0.42,0.47,0.50)}[id]; var i:=MeshInstance3D.new(); var s:=SphereMesh.new(); s.radius=0.05; s.height=0.1; s.material=_mat(c,0.45 if id!="meal" else 0.7,0.5 if id=="fish" else 0.0); i.mesh=s; i.scale=Vector3(0.62,2.0,0.95) if id!="fish" else Vector3(0.4,2.9,0.85); i.position.y=0.05; i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(i)
			if id=="fish": var t:=_cyl(o,-0.115,0.004,0.034,0.05,_mat(Color(0.34,0.38,0.42),0.4,0.4),8); t.scale.x=0.2
			else: _cyl(o,-0.05,0.010,0.012,0.11,_mat(Color(0.75,0.68,0.58),0.8),8)
	return o
func shot()->void: smoke.restart(); vel+=Vector3(randf_range(-0.10,0.10),0.25,1.9); rvel+=Vector3(3.2,randf_range(-0.7,0.7),randf_range(-1.2,1.2))
static func ramp(t:float,a:float,b:float)->float: return smoothstep(a,b,t)
static func bump(t:float,a:float,b:float,c:float,d:float)->float: return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))
## Verschluss: up 0..1 Hebel hoch, back 0..1 zurueckgezogen. grip: rechte Hand am Hebel, mag: linke Hand am Magazin, drop: Magazin nach unten
func pose(up:float,back:float,grip:float,mag:float,drop:float)->void:
	var ang:=up*1.35; n.Bolt.rotation.z=ang; var z:=-0.082*back; n.Bolt.position=home.Bolt+Vector3(0,0,z); n.BoltBody.position=home.BoltBody+Vector3(0,0,z)
	for m in ar: m.set("blend_shapes/Bolt",grip); m.position=Vector3(0.012*up,0.034*up,z)*grip
	var dv:=Vector3(0.05,-0.34,-0.10)*drop; for m in al: m.set("blend_shapes/Mag",mag); m.position=dv
	n.Mag.position=home.Mag+dv; n.Mag.rotation.x=-0.25*sin(minf(1.0,drop*2.0)*PI*0.5)
## Ablauf zur Zeit t (Sekunden seit Beginn)
## Hieb: Ausholen, Treffen, Durchziehen, zurueck. q laeuft von 0 bis 1, Arm und Axt folgen denselben Schluesseln
const SWING:=["Wind","Hit","Follow"]
const SWING_AT:=[0.0,0.30,0.43,0.60,1.0]
var axes:=[]
var arx:=[]
var keys:=[]
func swing(q:float)->void:
	var i:=0; while i<3 and q>SWING_AT[i+1]: i+=1
	var u:=clampf((q-SWING_AT[i])/(SWING_AT[i+1]-SWING_AT[i]),0,1); u=smoothstep(0,1,u) if i!=1 else u*u; var a:Transform3D=keys[i]; var b:Transform3D=keys[(i+1)%4]; var x:=a.interpolate_with(b,u)
	# Griffpunkt gerade fuehren, damit die Axt in der Faust bleibt
	x.origin+=a*GRIP+(b*GRIP-a*GRIP)*u-x*GRIP
	for m in axes: m.transform=x
	for k in 3: var w:=(1.0-u if k==i-1 else 0.0)+(u if k==i else 0.0); for m in arx: m.set("blend_shapes/"+SWING[k],w)
const GRIP:=Vector3(-0.25,-0.27,0.53)	## in Modellachsen (Blick nach +z)
func act(kind:String,t:float)->void:
	if kind=="bolt": _bolt(t); return
	if kind=="reload":
		if t>1.30: _bolt((t-1.30)*0.98); return
		pose(0,0,0,bump(t,0.02,0.28,1.10,1.32),bump(t,0.32,0.60,0.78,1.08)); return
	pose(0,0,0,0,0)
func _bolt(t:float)->void:
	var up:=bump(t,0.28,0.38,0.70,0.79); var back:=bump(t,0.38,0.50,0.56,0.70); pose(up,back,bump(t,0.10,0.27,0.79,0.94),0,0)
	if t>0.47 and not ejected: ejected=true; shells.restart()
var ejected:=false
