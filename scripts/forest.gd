class_name Forest
extends Node3D
## Baeume (faellbar), Felsen und Graeser. Position haengt nur vom Seed ab, Index = Netzwerk-ID
const CH:=40.0
var trees:=[]      # [pos, rot, scale, variant]
var bodies:={}
var slot:={}       # id -> [[MultiMesh, index], ...]
var meshes:=[]     # [nah, fern]
var gone:={}
var stumps:={}
var cap:=CylinderShape3D.new()
var ter:Terrain
var rng:=RandomNumberGenerator.new()

static func card(st:SurfaceTool,o:Vector3,dir:Vector3,up:Vector3,len:float,wid:float,droop:float,ao0:float,ao1:float)->void:
	# zweiteilige, nach unten gebogene Zweigkarte
	var side:=dir.cross(up).normalized(); var pts:=[]
	for k in 3:
		var t:=k/2.0; var c:=o+dir*len*t+Vector3.DOWN*droop*t*t*len
		pts.append([c-side*wid/2*(1.0 if k<2 else 0.9),c+side*wid/2*(1.0 if k<2 else 0.9),t])
	var nrm:=(up+dir*0.35).normalized()
	for k in 2:
		var a=pts[k]; var b=pts[k+1]
		var q:=[[a[0],0.0,a[2]],[b[0],0.0,b[2]],[b[1],1.0,b[2]],[a[0],0.0,a[2]],[b[1],1.0,b[2]],[a[1],1.0,a[2]]]
		for e in q:
			st.set_normal(nrm); st.set_uv(Vector2(e[1],1.0-e[2]*0.98)); st.set_color(Color(e[2],lerpf(ao0,ao1,e[2]),0)); st.add_vertex(e[0])
func fol_mat(tex:String,sway:float,tint:=Color.WHITE)->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/foliage.gdshader"); m.set_shader_parameter("t_col",load(tex)); m.set_shader_parameter("sway",sway); m.set_shader_parameter("tint",tint); return m
func trunk(st:SurfaceTool,h:float,r0:float,r1:float,bend:float,seg:=8,rings:=7,o:=Vector3.ZERO,dir:=Vector3.UP)->void:
	var b:=Basis(Quaternion(Vector3.UP,dir.normalized())); var prev:=[]
	for i in rings+1:
		var t:=float(i)/rings; var rr:=lerpf(r0,r1,t)*(1.0+0.55*pow(1.0-t,10.0) if o==Vector3.ZERO else 1.0); var c:=o+b*Vector3(sin(t*2.5)*bend,h*t-(0.4 if i==0 and o==Vector3.ZERO else 0.0),cos(t*2.0)*bend*0.6-bend*0.6); var cur:=[]
		for k in seg+1: var a:=TAU*k/seg; var d:=b*Vector3(cos(a),0,sin(a)); cur.append([c+d*rr,d])
		if i>0:
			for k in seg:
				for e in [prev[k],cur[k],cur[k+1],prev[k],cur[k+1],prev[k+1]]: st.set_normal(e[1]); st.set_uv(Vector2.ZERO); st.set_color(Color(0,1,0)); st.add_vertex(e[0])
		prev=cur
func spruce(s:int,h:float,wid:float,far:bool)->ArrayMesh:
	var r:=RandomNumberGenerator.new(); r.seed=s; var ts:=SurfaceTool.new(); ts.begin(Mesh.PRIMITIVE_TRIANGLES); trunk(ts,h*0.97,h*0.0165+0.05,0.015,0.10,5 if far else 9)
	var fs:=SurfaceTool.new(); fs.begin(Mesh.PRIMITIVE_TRIANGLES); var y:=h*r.randf_range(0.10,0.17); var a:=0.0
	while y<h*0.985:
		var t:=y/h; var L:=wid*pow(1.0-t,0.78)*r.randf_range(0.82,1.1)+0.22; var cnt:=(3 if far else (6 if t<0.75 else 5))
		for k in cnt:
			a+=TAU/cnt+r.randf_range(-0.25,0.25); var pitch:=lerpf(-0.22,0.55,t)+r.randf_range(-0.1,0.1)
			var d:=Vector3(cos(a)*cos(pitch),sin(pitch),sin(a)*cos(pitch)).normalized(); var up:=(Vector3.UP-d*d.dot(Vector3.UP)).normalized(); up=up.rotated(d,r.randf_range(-0.35,0.35))
			card(fs,Vector3(0,y,0)+d*0.03,d,up,L*(1.12 if far else 1.0),L*(1.15 if far else 0.86),0.30*(1.0-t),0.18,1.0)
		y+=(h*0.075 if far else h*0.043)*lerpf(1.1,0.62,t); a+=0.7
	# Spitze
	for k in 2: var d2:=Vector3.UP; card(fs,Vector3(0,h*0.90,0),d2,Vector3(cos(k*1.57),0,sin(k*1.57)),h*0.11,h*0.05,0,0.7,1.0)
	var am:=ts.commit(); fs.commit(am); am.surface_set_material(0,Mats.get_m("bark")); am.surface_set_material(1,fol_mat("res://assets/tex/branch.png",0.05)); return am
func dead(s:int,h:float,far:bool)->ArrayMesh:
	var r:=RandomNumberGenerator.new(); r.seed=s; var ts:=SurfaceTool.new(); ts.begin(Mesh.PRIMITIVE_TRIANGLES); trunk(ts,h,h*0.015+0.06,0.03,0.25,5 if far else 8)
	for i in (10 if far else 26):
		var y:=h*r.randf_range(0.28,0.95); var a:=r.randf()*TAU; var d:=Vector3(cos(a),r.randf_range(-0.15,0.6),sin(a)).normalized(); var L:=(1.0-y/h)*h*0.24+0.35; var o:=Vector3(sin(y/h*2.5)*0.25,y,cos(y/h*2.0)*0.15-0.15)
		trunk(ts,L,0.032,0.006,0.05,4,3,o,d)
		if not far:
			for q in 2: trunk(ts,L*0.45,0.014,0.004,0.02,3,2,o+d*L*r.randf_range(0.4,0.7),(d+Vector3(r.randf_range(-1,1),r.randf_range(-.2,.9),r.randf_range(-1,1))*0.8).normalized())
	var am:=ts.commit(); am.surface_set_material(0,Mats.get_m("bark")); return am
static func rock_mesh(s:int)->ArrayMesh:
	var sp:=SphereMesh.new(); sp.radial_segments=22; sp.rings=12; var n:=FastNoiseLite.new(); n.seed=s; n.frequency=0.55; n.noise_type=FastNoiseLite.TYPE_CELLULAR; n.cellular_return_type=FastNoiseLite.RETURN_DISTANCE; var n2:=FastNoiseLite.new(); n2.seed=s; n2.frequency=1.1
	var a:=sp.get_mesh_arrays(); var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	for i in v.size(): var p:=v[i]*2.0; v[i]=p*(0.80+n.get_noise_3dv(p*1.2)*0.38+n2.get_noise_3dv(p)*0.30)*Vector3(1.0,0.72,0.85)
	var am:=ArrayMesh.new(); a[Mesh.ARRAY_VERTEX]=v; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); var st:=SurfaceTool.new(); st.create_from(am,0); st.generate_normals(); am=st.commit(); am.surface_set_material(0,Mats.get_m("rock")); return am

func free_spot(p:Vector2,extra:=0.0)->bool:
	for k in Terrain.PADS: if p.distance_to(Terrain.PADS[k][0])<Terrain.PADS[k][1]+4.0+extra: return false
	return p.distance_to(Terrain.LAKE)>Terrain.LAKE_R+5.0+extra and Terrain.path_dist(p)>3.2+extra

func generate(t:Terrain,low:bool)->void:
	ter=t; rng.seed=99; var dn:=FastNoiseLite.new(); dn.seed=5; dn.frequency=0.016
	var defs:=[[13.0,2.7],[9.5,2.2],[16.5,3.0],[6.0,1.7]]
	for i in defs.size(): meshes.append([spruce(10+i,defs[i][0],defs[i][1],false),spruce(10+i,defs[i][0],defs[i][1],true)])
	for i in 2: meshes.append([dead(30+i,8.0+i*2.5,false),dead(30+i,8.0+i*2.5,true)])
	var g:=5.2; var x:=-205.0
	while x<205.0:
		var z:=-205.0
		while z<205.0:
			var p:=Vector2(x+rng.randf_range(-2.3,2.3),z+rng.randf_range(-2.3,2.3)); var d:=dn.get_noise_2dv(p); var roll:=rng.randf(); var sc:=rng.randf_range(0.75,1.2); var rot:=rng.randf()*TAU; var vv:=rng.randf(); var w:=rng.randi()
			if roll<0.44+d*1.5 and free_spot(p) and p.distance_to(Vector2(0,20))>17.0 and ter.normal(p.x,p.y).y>0.80:
				var vr:=(w%4) if vv>0.13 else 4+w%2
				trees.append([ter.at(p.x,p.y,-0.08),rot,sc,vr])
			z+=g
		x+=g
	var groups:={}
	for i in trees.size():
		var tr=trees[i]; var key:=Vector3i(floori(tr[0].x/CH),floori(tr[0].z/CH),tr[3])
		if not groups.has(key): groups[key]=[]
		groups[key].append(i); slot[i]=[]
	var near_d:float=[16.0,24.0,40.0][Game.cfg.quality]
	for key in groups:
		var ids:Array=groups[key]; var cen:=Vector3((key.x+0.5)*CH,0,(key.y+0.5)*CH); cen.y=ter.height(cen.x,cen.z)
		for lod in 2:
			var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=meshes[key.z][lod]; mm.instance_count=ids.size()
			for k in ids.size(): mm.set_instance_transform(k,Transform3D(Basis(),-cen)*xf(ids[k])); slot[ids[k]].append([mm,k,cen])
			var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.position=cen; add_child(mi)
			if lod==0: mi.visibility_range_end=near_d+CH*0.5
			else:
				mi.visibility_range_begin=near_d+CH*0.5; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_mounds()
	cap.radius=0.24; cap.height=6.0; for i in trees.size(): _body(i)
	# Felsen
	for vr in 4:
		var m:=rock_mesh(50+vr); var cv:=m.create_convex_shape(true,true); var xs:=[]
		for i in 46:
			var p:=Vector2(rng.randf_range(-190,190),rng.randf_range(-190,190)); var s:=rng.randf_range(0.5,1.5)*(2.2 if rng.randf()<0.15 else 1.0); var rb:=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-0.25,0.25))
			if not free_spot(p,s): continue
			xs.append(Transform3D(rb.scaled(Vector3.ONE*s),ter.at(p.x,p.y,-0.15*s)))
		var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=m; mm.instance_count=xs.size(); var bd:=StaticBody3D.new(); bd.collision_layer=1; bd.collision_mask=0; add_child(bd)
		for k in xs.size(): mm.set_instance_transform(k,xs[k]); var cs:=CollisionShape3D.new(); cs.shape=cv; cs.transform=xs[k]; bd.add_child(cs)
		var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; add_child(mi)
	# trockenes Gras, das aus dem Schnee ragt
	var gs:=SurfaceTool.new(); gs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3: var a:=k*PI/3; card(gs,Vector3(0,-0.03,0),Vector3.UP,Vector3(cos(a),0,sin(a)),0.75,0.8,0,0.5,1.0)
	var gm:=gs.commit(); gm.surface_set_material(0,fol_mat("res://assets/tex/grass.png",0.10,Color(0.85,0.82,0.8)))
	var gg:={}
	for i in (1500 if low else 4200):
		var p:=Vector2(rng.randf_range(-170,170),rng.randf_range(-170,170)); var s:=rng.randf_range(0.45,1.15); var ro:=rng.randf()*TAU
		if dn.get_noise_2d(p.x*2.0+300,p.y*2.0)<0.02 or not free_spot(p,-3.5) or ter.normal(p.x,p.y).y<0.85: continue
		var k:=Vector2i(floori(p.x/CH),floori(p.y/CH))
		if not gg.has(k): gg[k]=[]
		gg[k].append(Transform3D(Basis(Vector3.UP,ro).scaled(Vector3(s,s*rng.randf_range(0.7,1.2),s)),ter.at(p.x,p.y)))
	for k in gg:
		var cen:=Vector3((k.x+0.5)*CH,0,(k.y+0.5)*CH); cen.y=ter.height(cen.x,cen.z); var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=gm; mm.instance_count=gg[k].size()
		for i in gg[k].size(): mm.set_instance_transform(i,Transform3D(Basis(),-cen)*gg[k][i])
		var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.position=cen; mi.visibility_range_end=75.0; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

	_undergrowth(low)
## Schneehuegel um jeden Stamm: verdeckt die harte Kante zum Boden
func _mounds()->void:
	var s:=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var pr:=[[0.0,0.31],[0.10,0.30],[0.32,0.27],[0.62,0.16],[1.0,0.03],[1.45,-0.22]]; var sg:=12
	for i in pr.size()-1:
		for k in sg:
			var a:=TAU*k/sg; var b:=TAU*(k+1)/sg; var q:=[Vector3(cos(a)*pr[i][0],pr[i][1],sin(a)*pr[i][0]),Vector3(cos(b)*pr[i][0],pr[i][1],sin(b)*pr[i][0]),Vector3(cos(b)*pr[i+1][0],pr[i+1][1],sin(b)*pr[i+1][0]),Vector3(cos(a)*pr[i+1][0],pr[i+1][1],sin(a)*pr[i+1][0])]
			for e in [q[0],q[2],q[1],q[0],q[3],q[2]]: s.set_smooth_group(0); s.add_vertex(e)
	s.index(); s.generate_normals(); var m:=s.commit(); m.surface_set_material(0,Mats.get_m("snowroof")); var gr:={}
	for i in trees.size(): var p:Vector3=trees[i][0]; var c:=Vector2i(floori(p.x/CH),floori(p.z/CH)); if not gr.has(c): gr[c]=[]
	for i in trees.size():
		var p:Vector3=trees[i][0]; var n:=ter.normal(p.x,p.z); var sc:float=trees[i][2]*[1.0,0.8,1.2,0.6,0.7,0.85][trees[i][3]]
		var b:=Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,trees[i][1]); gr[Vector2i(floori(p.x/CH),floori(p.z/CH))].append(Transform3D(b.scaled_local(Vector3(sc*1.05,sc*0.9,sc*0.9)),p+Vector3(0,0.06,0)))
	for c in gr: _scatter(m,gr[c],Vector3((c.x+0.5)*CH,0,(c.y+0.5)*CH),[45.0,65.0,95.0][Game.cfg.quality],false)
## Unterholz und Schneehuegel an einem Ort entfernen
var deco:=[]
func clear_deco(c:Vector2,r:float)->void:
	for e in deco: if Vector2(e[2].x,e[2].z).distance_to(c)<r: e[0].set_instance_transform(e[1],Transform3D(Basis().scaled(Vector3.ONE*0.0001),Vector3(0,-30,0)))
func _scatter(m:Mesh,xs:Array,cen:Vector3,far:float,shadow:bool)->void:
	cen.y=ter.height(cen.x,cen.z); var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=m; mm.instance_count=xs.size()
	for i in xs.size(): mm.set_instance_transform(i,Transform3D(Basis(),-cen)*xs[i]); deco.append([mm,i,xs[i].origin])
	var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.position=cen; mi.visibility_range_end=far; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
## Reine Dekoration ohne Kollision, mit eigenem Zufall: Jungfichten, Straeucher, umgestuerzte Staemme, Steine, Schneebuckel
func _undergrowth(low:bool)->void:
	var r:=RandomNumberGenerator.new(); r.seed=2024; var ms:=[]
	ms.append(spruce(71,2.0,0.85,true)); ms.append(spruce(72,1.3,0.75,true))
	var tw:=SurfaceTool.new(); tw.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16: var a:=r.randf()*TAU; var d:=Vector3(cos(a)*0.7,1.0,sin(a)*0.7).normalized(); var l:=r.randf_range(0.5,1.15); trunk(tw,l,0.013,0.004,0.06,3,2,Vector3(cos(a)*0.06,-0.05,sin(a)*0.06),d); trunk(tw,l*0.5,0.007,0.002,0.03,3,2,d*l*0.5,(d+Vector3(r.randf_range(-.8,.8),0.2,r.randf_range(-.8,.8))).normalized())
	var bush:=tw.commit(); bush.surface_set_material(0,Mats.get_m("bark")); ms.append(bush)
	var lg:=Geo.new(9); lg.cyl("bark",Vector3(0,0.17,0),0.13,0.21,5.2,Vector3(PI/2,0,0.0),false,10); for i in 7: lg.cyl("bark",Vector3(r.randf_range(-.1,.1),0.35,-1.9+i*0.62),0.012,0.03,0.5,Vector3(r.randf_range(-.6,.6),0,r.randf_range(-1.1,1.1)),false,5)
	lg.blob("snowroof",Vector3(0,0.24,0.3),Vector3(0.40,0.34,4.6)); lg.blob("snowroof",Vector3(0.05,-0.02,-0.4),Vector3(1.2,0.3,4.4)); ms.append(lg.mesh())
	ms.append(rock_mesh(61)); var hp:=Geo.new(3); hp.blob("snowroof",Vector3.ZERO,Vector3(1,1,1)); ms.append(hp.mesh())
	var cnt:=[520,520,650,90,420,520]; var gr:={}
	for t in ms.size():
		for i in (cnt[t]/2 if low else cnt[t]):
			var p:=Vector2(r.randf_range(-175,175),r.randf_range(-175,175)); var ro:=r.randf()*TAU; var s:=r.randf_range(0.6,1.35)
			if not free_spot(p,-1.0) or ter.normal(p.x,p.y).y<0.82 or p.distance_to(Vector2(0,20))<11.0: continue
			var sz:=Vector3.ONE*s; var dy:=-0.05
			if t==4: sz*=r.randf_range(0.12,0.32)
			elif t==5: sz=Vector3(r.randf_range(1.0,3.0),r.randf_range(0.25,0.6),r.randf_range(0.8,2.2))
			var b:=Basis(Quaternion(Vector3.UP,ter.normal(p.x,p.y)) if t>=3 else Quaternion.IDENTITY)*Basis(Vector3.UP,ro); var k:=Vector3i(floori(p.x/CH/2),floori(p.y/CH/2),t)
			if not gr.has(k): gr[k]=[]
			gr[k].append(Transform3D(b.scaled_local(sz),ter.at(p.x,p.y,dy)))
	for k in gr: _scatter(ms[k.z],gr[k],Vector3((k.x+0.5)*CH*2,0,(k.y+0.5)*CH*2),[70.0,95.0,130.0][Game.cfg.quality],k.z in [0,1,3])

func xf(i:int)->Transform3D: var t=trees[i]; return Transform3D(Basis(Vector3.UP,t[1]).scaled(Vector3.ONE*t[2]),t[0])
func _body(i:int)->void: var b:=StaticBody3D.new(); b.collision_layer=1; b.collision_mask=0; b.set_meta("tree",i); var cs:=CollisionShape3D.new(); cs.shape=cap; cs.position.y=2.9; b.add_child(cs); b.position=trees[i][0]; add_child(b); bodies[i]=b
## Gefaellter Baum waechst nach
func grow(i:int)->void:
	if not gone.has(i): return
	gone.erase(i); if stumps.has(i): stumps[i].queue_free(); stumps.erase(i)
	for s in slot[i]: s[0].set_instance_transform(s[1],Transform3D(Basis(),-s[2])*xf(i))
	_body(i)
func fell(i:int,dir:Vector3,anim:=true)->void:
	if gone.has(i): return
	gone[i]=true
	for s in slot[i]: s[0].set_instance_transform(s[1],Transform3D(Basis().scaled(Vector3.ONE*0.0001),trees[i][0]-s[2]-Vector3(0,30,0)))
	bodies[i].queue_free(); bodies.erase(i)
	var st:=MeshInstance3D.new(); stumps[i]=st; var c:=CylinderMesh.new(); c.top_radius=0.2*trees[i][2]; c.bottom_radius=0.27*trees[i][2]; c.height=0.7; st.mesh=c; st.material_override=Mats.get_m("bark"); st.position=trees[i][0]+Vector3(0,0.15,0); add_child(st)
	if not anim: return
	var piv:=Node3D.new(); piv.position=trees[i][0]+Vector3(0,0.5,0); add_child(piv); var mi:=MeshInstance3D.new(); mi.mesh=meshes[trees[i][3]][0]; mi.transform=Transform3D(Basis(Vector3.UP,trees[i][1]).scaled(Vector3.ONE*trees[i][2]),Vector3(0,-0.5,0)); piv.add_child(mi)
	dir.y=0; if dir.length()<0.1: dir=Vector3.FORWARD
	var ax:=Vector3.UP.cross(dir.normalized()); var tw:=create_tween()
	tw.tween_method(func(a:float)->void: piv.basis=Basis(ax,a),0.0,1.50,1.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	tw.tween_method(func(a:float)->void: piv.basis=Basis(ax,a),1.50,1.46,0.12); tw.tween_interval(5.0); tw.tween_property(piv,"position:y",piv.position.y-3.0,3.0); tw.tween_callback(piv.queue_free)
	Sfx.at("treefall",trees[i][0],4.0,60.0)
