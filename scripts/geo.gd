class_name Geo
extends RefCounted
## Sammelt einfache Koerper, fasst sie pro Material zu einem Mesh zusammen und erzeugt die Kollision
var tools:={}
var shapes:=[]
static var _box:=BoxMesh.new()
var rng:=RandomNumberGenerator.new()
func _init(s:=1)->void: rng.seed=s
func st(m:String)->SurfaceTool:
	if not tools.has(m): var t:=SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); tools[m]=t
	return tools[m]
func box(m:String,pos:Vector3,size:Vector3,rot:=Vector3.ZERO,solid:=true)->Geo:
	var b:=Transform3D(Basis.from_euler(rot),pos)
	st(m).append_from(_box,0,Transform3D(b.basis.scaled_local(size),pos))
	if solid: shapes.append([size,b])
	return self
func cyl(m:String,pos:Vector3,r1:float,r2:float,h:float,rot:=Vector3.ZERO,solid:=false,seg:=14)->Geo:
	var c:=CylinderMesh.new(); c.top_radius=r1; c.bottom_radius=r2; c.height=h; c.radial_segments=seg; c.rings=1
	var b:=Transform3D(Basis.from_euler(rot),pos); st(m).append_from(c,0,b)
	if solid: shapes.append([Vector3(r2*1.8,h,r2*1.8),b])
	return self
static var _ball:SphereMesh
func blob(m:String,pos:Vector3,size:Vector3,rot:=0.0)->Geo:
	if _ball==null: _ball=SphereMesh.new(); _ball.radial_segments=14; _ball.rings=7
	if m.begins_with("rock"): st(m).append_from(stone(int(absf(pos.x*7.3+pos.y*3.1+pos.z*5.7))%5),0,Transform3D(Basis(Vector3.UP,rot).scaled_local(size),pos)); return self
	st(m).append_from(_ball,0,Transform3D(Basis(Vector3.UP,rot).scaled_local(size),pos)); return self
## Kantiger Felsbrocken: Kugel, von der ebene Stuecke abgeschlagen sind
static var _stones:=[]
static func stone(k:int)->ArrayMesh:
	if _stones.is_empty():
		var q:=RandomNumberGenerator.new(); q.seed=77
		for i in 5:
			var cuts:=[]
			for j in 15: cuts.append([Vector3(q.randfn(),q.randfn(),q.randfn()).normalized(),q.randf_range(0.33,0.46)])
			var sm:=SphereMesh.new(); sm.radial_segments=16; sm.rings=9; var a:=sm.get_mesh_arrays(); var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			for n in vs.size():
				var v:=vs[n]
				for c in cuts: var o:float=v.dot(c[0])-c[1]; if o>0: v-=c[0]*o
				vs[n]=v*1.12
			var t:=SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(-1); var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]; var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
			for n in ix: t.set_uv(uv[n]); t.add_vertex(vs[n])
			t.generate_normals(); t.index(); _stones.append(t.commit())
	return _stones[k]
## Gescannter Gegenstand (Ursprung unten Mitte). snow: steht draussen
static var _props:={}
static func prop_mesh(n:String)->Mesh:
	if _props.is_empty():
		var s:Node=load("res://assets/models/props.glb").instantiate()
		for c in s.find_children("K_*","MeshInstance3D",true,false): _props[String(c.name).trim_prefix("K_")]=(c as MeshInstance3D).mesh
		s.free()
	return _props[n]
func prop(n:String,pos:Vector3,ry:=0.0,snow:=false,solid_:=true,k:=1.0,tilt:=Vector3.ZERO)->Geo:
	return prop_x(n,Transform3D(Basis.from_euler(Vector3(tilt.x,ry,tilt.z)).scaled(Vector3.ONE*k),pos),snow,solid_)
func prop_x(n:String,x:Transform3D,snow:=false,solid_:=true)->Geo:
	var m:=prop_mesh(n)
	for i in m.get_surface_count(): st(m.surface_get_material(i).resource_name.replace("ph:","phs:") if snow else m.surface_get_material(i).resource_name).append_from(m,i,x)
	if solid_: var a:=m.get_aabb(); shapes.append([a.size*x.basis.get_scale(),Transform3D(x.basis.orthonormalized(),x*a.get_center())])
	return self
func solid(pos:Vector3,size:Vector3,rot:=Vector3.ZERO)->Geo:
	shapes.append([size,Transform3D(Basis.from_euler(rot),pos)]); return self
## Bretterflaeche: Ebene w x h, Bretter senkrecht (vert) oder waagerecht, Loch optional (Rect2 in lokalen Koordinaten, Ursprung Mitte unten)
func planks(m:String,xf:Transform3D,w:float,h:float,vert:=true,bw:=0.2,th:=0.035,hole:=Rect2(),gap:=0.0,snow_m:="")->void:
	var span:=w if vert else h; var n:=int(round(span/bw)); var pw:=span/n
	for i in n:
		if gap>0.0 and rng.randf()<gap: continue
		var c:=-span/2+pw*(i+0.5) if vert else pw*(i+0.5)
		var ln:=h if vert else w; var a0:=0.0 if vert else -w/2
		var segs:=[[a0,a0+ln]]
		if hole.size.x>0.0:
			var lo:=hole.position.x if vert else hole.position.y; var hi:=lo+(hole.size.x if vert else hole.size.y)
			if c>lo and c<hi:
				var p0:=hole.position.y if vert else hole.position.x; var p1:=p0+(hole.size.y if vert else hole.size.x)
				segs=[[a0,p0],[p1,a0+ln]]
		for s in segs:
			var l:float=s[1]-s[0]
			if l<0.03: continue
			var mid:float=(s[0]+s[1])/2; var j:=rng.randf_range(-0.008,0.008); var tl:=rng.randf_range(-0.006,0.006)
			var loc:=Vector3(c,mid,j) if vert else Vector3(mid,c,j); var sz:=Vector3(pw-0.012,l+rng.randf_range(-0.02,0.0),th) if vert else Vector3(l,pw-0.012,th)
			var t:=xf*Transform3D(Basis.from_euler(Vector3(0,0,tl)),loc)
			st(m).append_from(_box,0,Transform3D(t.basis.scaled_local(sz),t.origin))
func mesh()->ArrayMesh:
	var am:ArrayMesh=null; var mats:=[]
	for m in tools: am=(tools[m] as SurfaceTool).commit(am); mats.append(m)
	if am==null: am=ArrayMesh.new()
	for i in mats.size(): am.surface_set_material(i,Mats.get_m(mats[i]))
	return am
## Wie mesh(), aber nach Orten aufgeteilt, damit nur gezeichnet wird, was in der Naehe ist
func split(par:Node3D,cell:=48.0)->void:
	var full:=mesh()
	for i in full.get_surface_count():
		var arr:=full.surface_get_arrays(i); var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]; var ix:PackedInt32Array=arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size())); var parts:={}
		for t in range(0,ix.size(),3):
			var k:=Vector2i(floori(v[ix[t]].x/cell),floori(v[ix[t]].z/cell)); if not parts.has(k): parts[k]=PackedInt32Array()
			parts[k].append(ix[t]); parts[k].append(ix[t+1]); parts[k].append(ix[t+2])
		for k in parts:
			var src:=SurfaceTool.new(); var one:=ArrayMesh.new(); arr[Mesh.ARRAY_INDEX]=parts[k]; one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr); src.create_from(one,0); src.deindex(); src.index(); var mi:=MeshInstance3D.new(); mi.mesh=src.commit(); mi.mesh.surface_set_material(0,full.surface_get_material(i)); par.add_child(mi)
func body(layer:=1)->StaticBody3D:
	var b:=StaticBody3D.new(); b.collision_layer=layer; b.collision_mask=0
	add_shapes(b); var mi:=MeshInstance3D.new(); mi.name="M"; mi.mesh=mesh(); b.add_child(mi); return b
func add_shapes(b:CollisionObject3D)->void:
	for s in shapes:
		var cs:=CollisionShape3D.new(); var bs:=BoxShape3D.new(); bs.size=s[0]; cs.shape=bs; cs.transform=s[1]; b.add_child(cs)
