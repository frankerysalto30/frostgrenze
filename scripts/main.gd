extends Node
## Hauptmenue
var ui:Control
var stat:Label
var load_l:Label
func _ready()->void:
	print("Frostgrenze ",Start.own()," im Menue. ",Game.status)
	add_to_group("menu"); _ui(); Start.mark_good()
	var a:Dictionary=Game.args.duplicate();
	if Game.started: return
	Game.started=true
	if a.has("test"): var t:Node=(load("res://tests/%s.gd"%a.test) as GDScript).new(); get_tree().root.add_child.call_deferred(t)
	if a.has("host"): await get_tree().process_frame; _host(a.has("load"))
	elif a.has("join"): Game.join(a.join)
func _ui()->void:
	ui=Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(ui); var bg:=TextureRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/menu.jpg"): bg.texture=load("res://assets/menu.jpg")
	ui.add_child(bg); var sh:=ColorRect.new(); sh.color=Color(0.02,0.025,0.03,0.45); sh.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(sh)
	var p:=PanelContainer.new(); p.add_theme_stylebox_override("panel",Ui.window(30)); p.set_anchors_preset(Control.PRESET_CENTER_LEFT); p.grow_vertical=Control.GROW_DIRECTION_BOTH; p.offset_left=90; ui.add_child(p); var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); v.custom_minimum_size.x=460; p.add_child(v)
	var t:=Label.new(); t.text="FROSTGRENZE"; t.add_theme_font_size_override("font_size",68); t.add_theme_font_override("font",Ui.head); v.add_child(t); var s:=Label.new(); s.text="Koop-Winter-Survival, Prototyp %s (Arbeitstitel)"%ProjectSettings.get_setting("application/config/version"); s.modulate.a=0.7; v.add_child(s)
	var n:=LineEdit.new(); n.text=Game.cfg.name; n.max_length=20; n.text_changed.connect(func(x:String)->void: Game.cfg.name=x); _f(v,"Dein Name (der Spielstand merkt sich dich darüber)",n)
	v.add_child(_b("Neues Spiel hosten",func()->void: _ask_new())); if FileAccess.file_exists(Game.save_path()): v.add_child(_b("Gespeicherte Welt hosten",func()->void: _host(true)))
	v.add_child(HSeparator.new()); var ip:=LineEdit.new(); ip.text=Game.cfg.ip; ip.placeholder_text="z. B. 192.168.178.20"; _f(v,"Adresse des Hosts",ip); v.add_child(_b("Beitreten",func()->void: Game.cfg.ip=ip.text; Game.save_cfg(); Game.join(ip.text); stat.text=Game.status))
	v.add_child(HSeparator.new()); Settings.add(v); v.add_child(_b("Beenden",func()->void: Game.save_cfg(); get_tree().quit())); stat=Label.new(); stat.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; stat.modulate=Color(1,0.8,0.55); stat.text=Game.status; v.add_child(stat); Game.status=""
func _f(v:Container,l:String,c:Control)->void: var x:=Label.new(); x.text=l; x.add_theme_font_size_override("font_size",14); x.modulate.a=0.75; v.add_child(x); v.add_child(c)
func _b(t:String,f:Callable)->Button: var b:=Button.new(); b.text=t; b.custom_minimum_size.y=42; b.pressed.connect(f); return b
func _ask_new()->void:
	if not FileAccess.file_exists(Game.save_path()): _host(false); return
	var d:=ConfirmationDialog.new(); d.title="Neues Spiel"; d.dialog_text="Es gibt schon eine gespeicherte Welt. Sie wird überschrieben."; d.ok_button_text="Neu beginnen"; d.cancel_button_text="Abbrechen"; d.confirmed.connect(func()->void: _host(false)); add_child(d); d.popup_centered()
func _host(l:bool)->void:
	Game.save_cfg(); stat.text="Welt wird aufgebaut …"; await get_tree().process_frame; await get_tree().process_frame
	if Game.host(l): queue_free()
	else:
		stat.text=Game.status
