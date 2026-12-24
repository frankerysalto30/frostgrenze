class_name Karte
extends Control
## Wanderkarte (M): Gelaende, entdeckte Orte, Mitspieler, eigene Bauten, Wegpunkte
const CROP:=0.86
var hud:Hud
var sheet:ColorRect
var over:Control
var side:VBoxContainer
var info:Label
func _init(h:Hud)->void: hud=h; visible=false; mouse_filter=Control.MOUSE_FILTER_STOP
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var bg:=ColorRect.new(); bg.color=Color(0.02,0.025,0.03,0.72); bg.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(bg); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t:=World.ter; var im:=Image.create_from_data(Terrain.N,Terrain.N,false,Image.FORMAT_RF,t.H.to_byte_array()); var ci:=Image.create(Terrain.N,Terrain.N,false,Image.FORMAT_RGB8)
	for j in Terrain.N: for i in Terrain.N: ci.set_pixel(i,j,t.col[j*Terrain.N+i])
	var tm:=Image.create(384,384,false,Image.FORMAT_L8)
	for tr in World.forest.trees:
		var x:=int((tr[0].x+Terrain.HALF)/512.0*384.0); var y:=int((tr[0].z+Terrain.HALF)/512.0*384.0)
		for o in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1)]: var q:Vector2i=Vector2i(x,y)+o; if q.x>=0 and q.y>=0 and q.x<384 and q.y<384: tm.set_pixelv(q,Color.WHITE*minf(1.0,tm.get_pixelv(q).r+(0.55 if o==Vector2i.ZERO else 0.28)))
	sheet=ColorRect.new(); var m:=ShaderMaterial.new(); m.shader=preload("res://shaders/karte.gdshader"); m.set_shader_parameter("t_h",ImageTexture.create_from_image(im)); m.set_shader_parameter("t_c",ImageTexture.create_from_image(ci)); m.set_shader_parameter("t_tree",ImageTexture.create_from_image(tm)); m.set_shader_parameter("t_noise",Mats.noise()); m.set_shader_parameter("crop",CROP); sheet.material=m; sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(sheet)
	over=Control.new(); over.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(over); over.draw.connect(_draw_over)
	side=VBoxContainer.new(); side.add_theme_constant_override("separation",8); add_child(side); var h:=hud.lab(30); h.add_theme_font_override("font",Ui.head); h.text="Karte"; side.add_child(h); info=hud.lab(16); info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; info.custom_minimum_size.x=250; side.add_child(info); side.add_child(hud.btn("Schließen (M)",hud.close))
func toggle()->void:
	if hud.mode=="map": hud.close(); return
	if hud.mode!="": return
	hud._lock("map"); visible=true; _layout()
func _layout()->void:
	var s:=minf(size.y-60,size.x-340); sheet.size=Vector2(s,s); sheet.position=Vector2((size.x-s-290)/2,(size.y-s)/2); over.position=sheet.position; over.size=sheet.size; side.position=sheet.position+Vector2(s+28,6)
func to_map(p:Vector3)->Vector2: return (Vector2(p.x,p.z)/(Terrain.HALF*2.0*CROP)+Vector2(0.5,0.5))*sheet.size
func to_world(m:Vector2)->Vector3: var q:=(m/sheet.size-Vector2(0.5,0.5))*Terrain.HALF*2.0*CROP; return World.ter.at(q.x,q.y)
func _process(_d:float)->void:
	if not visible: return
	if hud.mode!="map": visible=false; return
	_layout(); over.queue_redraw(); var o:=World.orte; var n:=0; for k in Orte.NAMES: if not o.state.off.has(k): n+=1
	info.text="Entdeckte Orte: %d von %d\n\nLinksklick setzt einen Wegpunkt für alle.\nRechtsklick nimmt ihn weg.\n\nNeue Orte erscheinen, sobald jemand nahe genug war. Vom Wachturm sieht man alle auf einmal."%[o.state.seen.size(),n]
func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed:
		var m:Vector2=e.position-sheet.position
		if e.button_index==MOUSE_BUTTON_LEFT and Rect2(Vector2.ZERO,sheet.size).has_point(m): World.p_way.rpc(to_world(m)+Vector3(0,1.5,0),true)
		elif e.button_index==MOUSE_BUTTON_RIGHT: World.p_way.rpc(Vector3.ZERO,false)
func _txt(p:Vector2,t:String,c:Color,sz:=14)->void: over.draw_string_outline(Ui.font,p,t,HORIZONTAL_ALIGNMENT_CENTER,240,sz,5,Color(0.88,0.85,0.76,0.85)); over.draw_string(Ui.font,p,t,HORIZONTAL_ALIGNMENT_CENTER,240,sz,c)
func _draw_over()->void:
	var ink:=Color(0.17,0.12,0.09); var s:=sheet.size.x; over.draw_rect(Rect2(Vector2.ZERO,sheet.size),Color(0.12,0.09,0.07),false,2.0)
	# Kompassrose und Massstab
	var c:=Vector2(s-44,50); over.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-24),c+Vector2(7,4),c+Vector2(-7,4)]),ink); over.draw_line(c,c+Vector2(0,18),ink,2.0); _txt(c+Vector2(-120,-27),"N",ink,16)
	var u:=100.0/(Terrain.HALF*2.0*CROP)*s; var b:=Vector2(22,s-24); over.draw_line(b,b+Vector2(u,0),ink,2.0); for x in [0.0,u]: over.draw_line(b+Vector2(x,-5),b+Vector2(x,5),ink,2.0)
	_txt(b+Vector2(u/2-120,-9),"100 m",ink,13)
	for q in World.structs.values(): if q.type in ["foundation","palisade","gate"]: var m:=to_map(q.position); over.draw_rect(Rect2(m-Vector2(2.5,2.5),Vector2(5,5)),Color(0.35,0.16,0.08))
	var o:=World.orte
	for k in o.state.seen: if o.pos.has(k): var m:=to_map(o.pos[k]); over.draw_circle(m,5.5,Color(0.88,0.85,0.76)); over.draw_circle(m,4.0,Color(0.45,0.10,0.07)); _txt(m+Vector2(-120,20),Orte.NAMES[k],ink)
	for m in hud.all_marks():
		if m[2]=="Hütte": continue
		var q:=to_map(m[0]); if not Rect2(Vector2.ZERO,sheet.size).has_point(q): continue
		var mate:=World.players.values().any(func(z:Player)->bool: return z!=World.local and z.pname==m[2]); if mate: continue
		var col:Color=m[1]; over.draw_colored_polygon(PackedVector2Array([q+Vector2(0,-9),q+Vector2(8,0),q+Vector2(0,9),q+Vector2(-8,0)]),ink); over.draw_colored_polygon(PackedVector2Array([q+Vector2(0,-6),q+Vector2(5,0),q+Vector2(0,6),q+Vector2(-5,0)]),col); _txt(q+Vector2(-120,-13),m[2],ink,13)
	for z in World.players.values():
		var q:=to_map(z.position); var f:=Vector2(0,-1).rotated(-z.yaw); var r:=f.orthogonal(); var col:=Color(0.75,0.13,0.06) if z==World.local else Color(0.07,0.33,0.55)
		for k in [[13.0,Color(0.95,0.93,0.86)],[10.0,col]]: over.draw_colored_polygon(PackedVector2Array([q+f*k[0],q-f*k[0]*0.7+r*k[0]*0.65,q-f*k[0]*0.35,q-f*k[0]*0.7-r*k[0]*0.65]),k[1])
		if z!=World.local: _txt(q+Vector2(-120,-15),z.pname,col)
