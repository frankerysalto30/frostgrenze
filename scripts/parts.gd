class_name Parts
extends Control
## Baumenue (B): alle Bauteile mit Bild, nach Gruppen. Noch einmal B nimmt das zuletzt gebaute Teil.
class Tile extends Button:
	var ty:=""
	var need:Array=[]
	func _draw()->void:
		var f:=Ui.font; var tex:=Parts.icon(ty); if tex: draw_texture_rect(tex,Rect2(14,6,84,84),false,Color(1,1,1,1.0 if not disabled else 0.45))
		draw_string(f,Vector2(0,103),Build.DEFS[ty].name,HORIZONTAL_ALIGNMENT_CENTER,112,14,Color(0.93,0.93,0.90)); var x:=0.0; var w:=need.size()*52.0; x=(112-w)/2
		for n in need: draw_texture_rect(Bag.icon(n[0]),Rect2(x,108,20,20),false); draw_string(f,Vector2(x+22,123),str(n[1]),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(0.80,0.88,0.76) if n[2] else Color(1.0,0.52,0.42)); x+=52
var hud:Hud
var panel:PanelContainer
var info:Label
var tiles:=[]
static var icons:={}
static func icon(t:String)->Texture2D:
	if not icons.has(t): var p:="res://assets/icons/b_%s.png"%t; icons[t]=load(p) if ResourceLoader.exists(p) else null
	return icons[t]
func _init(h:Hud)->void: hud=h; visible=false; mouse_filter=Control.MOUSE_FILTER_IGNORE
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); panel=PanelContainer.new(); panel.add_theme_stylebox_override("panel",Ui.window(24)); add_child(panel); var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); panel.add_child(v)
	var t:=hud.lab(30); t.add_theme_font_override("font",Ui.head); t.text="Bauen"; v.add_child(t); var g:=GridContainer.new(); g.columns=2; g.add_theme_constant_override("h_separation",34); g.add_theme_constant_override("v_separation",10); v.add_child(g)
	for gr in Build.GROUPS:
		var c:=VBoxContainer.new(); g.add_child(c); var l:=hud.lab(17,Color(0.95,0.80,0.52)); l.text=gr[0]; c.add_child(l); var h:=GridContainer.new(); h.columns=4; c.add_child(h)
		for ty in gr[1]:
			var b:=Tile.new(); b.ty=ty; b.custom_minimum_size=Vector2(112,132); b.focus_mode=Control.FOCUS_NONE; b.pressed.connect(func()->void: choose(ty)); b.mouse_entered.connect(func()->void: info.text="%s: %s"%[Build.DEFS[ty].name,Build.DEFS[ty].info]); h.add_child(b); tiles.append(b)
	info=hud.lab(16,Color(0.82,0.85,0.84)); info.custom_minimum_size.y=24; v.add_child(info)
	var k:=hud.lab(14,Color(0.66,0.70,0.70)); k.name="K"; v.add_child(k)
func toggle()->void:
	if hud.mode=="parts": choose(Build.ORDER[World.local.build_last]); return
	if hud.mode!="": return
	var p:=World.local; hud._lock("parts"); visible=true; info.text="Noch einmal {build}: %s".format({"build":Game.key("build")})%Build.DEFS[Build.ORDER[p.build_last]].name
	(panel.find_child("K",true,false) as Label).text=Game.txt("Beim Bauen: Mausrad wechselt, {rotate} dreht, {mark} übernimmt ein angeschautes Teil, {undo} nimmt das letzte zurück (volle Rückgabe).\n{reload} bessert aus, mit Umschalt alles im Umkreis. {demolish} reißt ab. {build} beendet den Baumodus.")
	for b in tiles:
		var c:Dictionary=Build.DEFS[b.ty].cost; b.need=[]; for k in c: b.need.append([k,c[k],p.have(k)>=c[k]])
		b.queue_redraw()
	_center.call_deferred()
func _center()->void: panel.reset_size(); panel.position=((size-panel.size)/2).max(Vector2.ZERO)
func choose(ty:String)->void: hud.close(); World.local.set_build(Build.ORDER.find(ty)); Sfx.ui("pickup",-14)
func _process(_d:float)->void: if visible and hud.mode!="parts": visible=false
func _unhandled_input(e:InputEvent)->void:
	if visible and e.is_action_pressed("build"): toggle(); get_viewport().set_input_as_handled()
