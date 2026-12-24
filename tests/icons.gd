extends Node
## Erzeugt die Bilder der Bauteile und der Grubenlampe: --test=icons (nur mit Grafik)
func _ready()->void: run.call_deferred()
func lampe()->Geo:
	var g:=Geo.new(); g.cyl("yellow",Vector3(0,0.10,0),0.10,0.11,0.13,Vector3.ZERO,false,24); g.cyl("darksteel",Vector3(0,0.02,0),0.12,0.12,0.04,Vector3.ZERO,false,24); g.cyl("darksteel",Vector3(0,0.42,0),0.06,0.11,0.07,Vector3.ZERO,false,24); g.cyl("lamp_warm",Vector3(0,0.27,0),0.045,0.045,0.17,Vector3.ZERO,false,20)
	for i in 6: var a:=TAU*i/6; g.cyl("darksteel",Vector3(cos(a)*0.09,0.28,sin(a)*0.09),0.008,0.008,0.24)
	for i in 8: var a:=PI*(i+0.5)/8; g.box("darksteel",Vector3(cos(a)*0.10,0.46+sin(a)*0.12,0),Vector3(0.012,0.045,0.02),Vector3(0,0,a),false)
	return g
func run()->void:
	while not World.running: await get_tree().process_frame
	var v:=SubViewport.new(); v.size=Vector2i(256,256); v.transparent_bg=true; v.own_world_3d=true; v.msaa_3d=Viewport.MSAA_4X; v.render_target_update_mode=SubViewport.UPDATE_ALWAYS; add_child(v); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(0,0,0,0); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(0.75,0.82,0.95); e.ambient_light_energy=0.75; e.tonemap_mode=Environment.TONE_MAPPER_AGX; var we:=WorldEnvironment.new(); we.environment=e; v.add_child(we)
	var s:=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-38,42,0); s.light_energy=2.2; s.light_color=Color(1,0.93,0.82); v.add_child(s); var c:=Camera3D.new(); c.projection=Camera3D.PROJECTION_ORTHOGONAL; v.add_child(c); c.current=true
	for t in Build.ORDER+["lamp"]:
		var n:=Node3D.new(); v.add_child(n); var ms:=[]
		if t=="lamp": ms.append([lampe().mesh(),Transform3D()])
		else: ms.append([Build.get_mesh(t),Transform3D()])
		if t=="door": ms.append([Build.get_mesh("doorleaf"),Transform3D(Basis(Vector3.UP,0.5),Vector3(-0.51,0,0))])
		if t=="gate": ms.append([Build.get_mesh("gateleaf"),Transform3D(Basis(Vector3.UP,0.0),Vector3(-1.23,0,0))])
		if t=="slope": for x in [-1.47,1.47]: ms.append([Build.get_mesh("slopeside"),Transform3D(Basis(),Vector3(x,0,0))])
		if t=="trap": for k in 2: ms.append([Build.get_mesh("trapjaw"),Transform3D(Basis(Vector3.BACK,0.5*(1 if k else -1))*Basis(Vector3.UP,PI*k),Vector3(0,0.05,0))])
		var bb:=AABB(); var first:=true
		for m in ms: var i:=MeshInstance3D.new(); i.mesh=m[0]; i.transform=m[1]; n.add_child(i); var a:AABB=m[1]*m[0].get_aabb(); bb=a if first else bb.merge(a); first=false
		if t=="foundation": bb.position.y=-0.6; bb.size.y=0.7
		var d:=Vector3(0.62,0.42,1.0).normalized(); c.look_at_from_position(bb.get_center()+d*12.0,bb.get_center()); var mx:=0.0
		for k in 8: var q:=c.global_transform.affine_inverse()*bb.get_endpoint(k); mx=maxf(mx,maxf(absf(q.x),absf(q.y)))
		c.size=mx*2.08; if t in ["campfire","stove"]: var l:=OmniLight3D.new(); l.light_color=Color(1,0.5,0.2); l.light_energy=2.0; l.omni_range=2.0; l.position=Vector3(0,0.5,0.4); n.add_child(l)
		for k in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im:=v.get_texture().get_image(); im.resize(128,128,Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/icons/%s.png"%(t if t=="lamp" else "b_"+t)); n.queue_free()
	print("RESULT icons"); get_tree().quit()
