class_name Settings
extends RefCounted
## Einstellungen mit Reitern, im Hauptmenue und im Pausenmenue gleich
static func add(b:Container)->void:
	var t:=TabContainer.new(); t.custom_minimum_size=Vector2(620,312); t.add_theme_stylebox_override("panel",Ui.box(Color(0,0,0,0.18),0.12,14)); t.add_theme_stylebox_override("tab_selected",Ui.box(Color(0.20,0.19,0.16,0.97),0.5,7)); t.add_theme_stylebox_override("tab_unselected",Ui.box(Color(0.09,0.10,0.11,0.9),0.1,7)); t.add_theme_stylebox_override("tab_hovered",Ui.box(Color(0.16,0.18,0.19,0.95),0.3,7)); t.add_theme_stylebox_override("tab_focus",StyleBoxEmpty.new()); t.focus_mode=Control.FOCUS_NONE; b.add_child(t)
	var g:=_tab(t,"Spiel")
	_slider(g,"Mausempfindlichkeit","sens",0.2,3.0); _slider(g,"Sichtfeld","fov",60.0,100.0); _slider(g,"Größe der Anzeigen","ui",0.7,1.4)
	_row(g,"Bedienung",[["Rennen umschalten","run_toggle"],["Zielen umschalten","aim_toggle"]]); _row(g,"Kamera",[["Wippen beim Gehen","bob"],["Zittern bei Kälte","shake"]]); _row(g,"Hilfen",[["Pause, wenn allein","pause"],["Tipps","tips"]])
	g=_tab(t,"Grafik"); _pick(g,"Grafik","quality",["Niedrig","Mittel","Hoch"]); _pick(g,"Höchstens Bilder pro Sekunde","limit",["Keine Grenze","60","90","120","144"]); _row(g,"Anzeige",[["Vollbild","full"],["VSync","vsync"]]); _row(g,"",[["Bildrate und Ping zeigen","fps"]])
	g=_tab(t,"Ton"); _slider(g,"Gesamt","vol",0.0,1.0); _slider(g,"Schritte, Schüsse, Werkzeug","fx",0.0,1.0); _slider(g,"Wind und Sturm","wind",0.0,1.0)
	var sc:=ScrollContainer.new(); sc.name="Tasten"; sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; t.add_child(sc); var v:=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; sc.add_child(v); g=GridContainer.new(); g.columns=4; g.add_theme_constant_override("h_separation",12); v.add_child(g); var bs:=[]
	var show:=func()->void: for i in bs.size(): bs[i].text=Game.key(Game.KEYS[i][0])
	for k in Game.KEYS: var c:=KeyBtn.new(); c.action=k[0]; c.custom_minimum_size.x=128; c.done=show; bs.append(c); var l:=Label.new(); l.text=k[2]; l.add_theme_font_size_override("font_size",14); l.custom_minimum_size.x=150; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; g.add_child(l); g.add_child(c)
	show.call(); var z:=Button.new(); z.text="Alle Tasten zurücksetzen"; z.focus_mode=Control.FOCUS_NONE; z.pressed.connect(func()->void: Game.reset_keys(); show.call()); v.add_child(z)
## Knopf, der nach dem Anklicken auf die neue Taste wartet. Esc bricht ab.
class KeyBtn extends Button:
	var action:=""
	var wait:=false
	var done:Callable
	func _init()->void: focus_mode=Control.FOCUS_NONE; pressed.connect(func()->void: wait=true; text="Taste drücken")
	func _input(e:InputEvent)->void:
		if not wait or not e.is_pressed(): return
		if e is InputEventKey:
			if e.physical_keycode!=KEY_ESCAPE and not e.physical_keycode in range(KEY_0,KEY_9+1): Game.rebind(action,e.physical_keycode)
		elif e is InputEventMouseButton and not e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: Game.rebind(action,-e.button_index)
		else: return
		get_viewport().set_input_as_handled(); done.call(); set_deferred("wait",false)
static func _tab(t:TabContainer,n:String)->GridContainer: var g:=GridContainer.new(); g.name=n; g.columns=2; g.add_theme_constant_override("h_separation",20); g.add_theme_constant_override("v_separation",8); t.add_child(g); return g
static func _slider(g:Container,t:String,k:String,a:float,b:float)->void:
	var s:=HSlider.new(); s.min_value=a; s.max_value=b; s.step=(b-a)/40.0; s.value=Game.cfg[k]; s.custom_minimum_size=Vector2(260,24); s.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	# Die Anzeigengroesse erst beim Loslassen aendern, sonst wandert der Regler unter der Maus weg
	if k=="ui": s.drag_ended.connect(func(_c:bool)->void: Game.cfg[k]=s.value; Game.save_cfg())
	else: s.value_changed.connect(func(v:float)->void: Game.cfg[k]=v; Game.save_cfg())
	_r(g,t,s)
static func _pick(g:Container,t:String,k:String,o:Array)->void:
	var q:=OptionButton.new(); for x in o: q.add_item(x)
	q.selected=Game.cfg[k]; q.item_selected.connect(func(i:int)->void: Game.cfg[k]=i; Game.save_cfg()); _r(g,t,q)
static func _row(g:Container,t:String,a:Array)->void:
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",8); for e in a: h.add_child(_toggle(e[0],e[1]))
	_r(g,t,h)
static func _toggle(t:String,k:String)->Button:
	var c:=Button.new(); c.toggle_mode=true; c.focus_mode=Control.FOCUS_NONE; c.button_pressed=Game.cfg[k]; var f:=func(v:bool)->void: c.text=t+(": an" if v else ": aus")
	f.call(Game.cfg[k]); c.toggled.connect(func(v:bool)->void: f.call(v); Game.cfg[k]=v; Game.save_cfg()); return c
static func _r(g:Container,t:String,c:Control)->void: var l:=Label.new(); l.text=t; g.add_child(l); g.add_child(c)
