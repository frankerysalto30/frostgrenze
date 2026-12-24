class_name Tracks
extends MultiMeshInstance3D
## Fussspuren im Schnee von Spielern und Gegnern. Jeder Rechner zeichnet sie selbst, es geht nichts uebers Netz.
const MAXN:=700
const STEP:=0.72
const MAXD:=70.0
var n:=0
var last:={}	# Objekt-Id -> [Position, Seite]
var clock:=0.0
var mat:ShaderMaterial
func _ready()->void:
	mat=ShaderMaterial.new(); mat.shader=preload("res://shaders/track.gdshader"); var q:=PlaneMesh.new(); q.size=Vector2(0.24,0.42); q.material=mat; multimesh=MultiMesh.new(); multimesh.transform_format=MultiMesh.TRANSFORM_3D; multimesh.use_custom_data=true; multimesh.mesh=q; multimesh.instance_count=MAXN; multimesh.visible_instance_count=0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb=AABB(Vector3(-260,-60,-1200),Vector3(3560,260,1460))
func _process(d:float)->void:
	# Im Sturm wehen Spuren schneller zu
	clock+=d*(1.0+7.0*World.wx.storm); mat.set_shader_parameter("clock",clock)
	if World.local==null: return
	for p in World.players.values(): if not p.downed: _walk(p)
	for e in World.enemies.values(): if not e.dead: _walk(e)
func _walk(o:Node3D)->void:
	var k:=o.get_instance_id(); var p:=o.position
	if not last.has(k): last[k]=[p,1.0]; return
	var v:Vector3=p-last[k][0]; v.y=0; var l:=v.length(); if l<STEP: return
	last[k][0]=p; if l>3.0 or p.distance_to(World.local.position)>MAXD: return
	var h:=World.ter.height(p.x,p.z); if absf(p.y-h)>0.16 or World.ter.is_ice(p.x,p.z): return
	var s:float=last[k][1]; last[k][1]=-s; var f:=v.normalized(); var up:=World.ter.normal(p.x,p.z); var r:=f.cross(up).normalized(); var q:=p+r*0.11*s; q.y=World.ter.height(q.x,q.z)
	var b:=Basis(r,up,r.cross(up)).orthonormalized(); var i:=n%MAXN; n+=1
	multimesh.set_instance_transform(i,Transform3D(b,q+up*0.018)); multimesh.set_instance_custom_data(i,Color(clock,s,randf(),0)); multimesh.visible_instance_count=mini(n,MAXN)
