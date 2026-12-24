class_name Ui
extends RefCounted
## Schrift und Aussehen aller Bedienelemente, wird einmal beim Start in das Standardthema geschrieben
const BG:=Color(0.040,0.047,0.053,0.94)
const ACC:=Color(0.95,0.74,0.42)
const LINE:=Color(0.62,0.68,0.70)
static var font:Font
static var head:Font
static func install()->void:
	var old:=ThemeDB.fallback_font; var f:=load("res://assets/fonts/barlow.woff2") as FontFile; var h:=load("res://assets/fonts/barlow_condensed.woff2") as FontFile
	for x in [f,h]: x.fallbacks=[old] as Array[Font]
	font=f; head=h; ThemeDB.fallback_font=f; var t:=ThemeDB.get_default_theme(); t.default_font=f
	for c in ["Button","OptionButton"]:
		for s in [["normal",Color(0.12,0.14,0.15,0.95),0.18],["hover",Color(0.20,0.23,0.24,0.97),0.5],["pressed",Color(0.30,0.27,0.21,0.97),0.7],["disabled",Color(0.07,0.08,0.085,0.8),0.07],["focus",Color(0,0,0,0),0.0]]: t.set_stylebox(s[0],c,box(s[1],s[2]))
		t.set_color("font_color",c,Color(0.88,0.89,0.87)); t.set_color("font_hover_color",c,Color(1,0.96,0.88)); t.set_color("font_pressed_color",c,ACC); t.set_color("font_disabled_color",c,Color(0.6,0.62,0.62,0.45))
	t.set_stylebox("normal","LineEdit",box(Color(0.02,0.025,0.03,0.9),0.22)); t.set_stylebox("focus","LineEdit",box(Color(0,0,0,0),0.7))
	var g:=box(Color(0.02,0.025,0.03,0.95),0.15,0); g.content_margin_top=3; g.content_margin_bottom=3; t.set_stylebox("slider","HSlider",g); var ga:=box(Color(ACC,0.75),0.0,0); t.set_stylebox("grabber_area","HSlider",ga); t.set_stylebox("grabber_area_highlight","HSlider",ga)
	t.set_stylebox("panel","PopupMenu",box(BG,0.3)); var sp:=StyleBoxLine.new(); sp.color=Color(LINE,0.25); t.set_stylebox("separator","HSeparator",sp)
static func box(c:Color,edge:=0.0,pad:=9)->StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=c; s.set_content_margin_all(pad); if pad>0: s.content_margin_left=14; s.content_margin_right=14
	s.set_corner_radius_all(3); if edge>0: s.set_border_width_all(1); s.border_color=Color(LINE,edge)
	return s
## Fensterhintergrund mit duenner heller Kante oben
static func window(pad:=24)->StyleBoxFlat:
	var s:=box(BG,0.22,0); s.set_content_margin_all(pad); s.border_width_top=2; s.border_color=Color(LINE,0.28); s.shadow_color=Color(0,0,0,0.45); s.shadow_size=14; return s
## Kleine gezeichnete Symbole: herz, wind, tropfen, blitz, thermo
static func sign(ci:CanvasItem,k:String,o:Vector2,c:Color,z:=1.0)->void:
	match k:
		"herz": ci.draw_circle(o+Vector2(-3,-2)*z,3.6*z,c); ci.draw_circle(o+Vector2(3,-2)*z,3.6*z,c); ci.draw_colored_polygon(PackedVector2Array([o+Vector2(-6.3,-0.2)*z,o+Vector2(6.3,-0.2)*z,o+Vector2(0,7)*z]),c)
		"tropfen": ci.draw_circle(o+Vector2(0,2.2)*z,4.4*z,c); ci.draw_colored_polygon(PackedVector2Array([o+Vector2(-4.0,0.6)*z,o+Vector2(0,-7)*z,o+Vector2(4.0,0.6)*z]),c)
		"blitz": ci.draw_colored_polygon(PackedVector2Array([o+Vector2(1.5,-7)*z,o+Vector2(-4.5,1.2)*z,o+Vector2(-0.6,1.2)*z]),c); ci.draw_colored_polygon(PackedVector2Array([o+Vector2(-1.5,7)*z,o+Vector2(4.5,-1.2)*z,o+Vector2(0.6,-1.2)*z]),c)
		"thermo": ci.draw_circle(o+Vector2(0,4)*z,3.6*z,c); ci.draw_line(o+Vector2(0,4)*z,o+Vector2(0,-6)*z,c,3.4*z)
