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
	rifle.visible=wpn==1; axe.visible=wpn==2; hand.visible=wpn==0 and item!=""
	n.Scope.visible=item=="rifle2"; n.Wrap.visible=item=="rifle2"; var a:=axe.get_child(0); a.get_node("Axe").visible=item!="axe2"; a.get_node("Axe2").visible=item=="axe2"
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
