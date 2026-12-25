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
	if a.has("host"): await get_tree().process_frame; _host(a.has("load"),int(a.get("lv","1")))
	elif a.has("join"): Game.join(a.join)
func _ui()->void:
	ui=Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(ui); var bg:=TextureRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/menu.jpg"): bg.texture=load("res://assets/menu.jpg")
	ui.add_child(bg); var sh:=ColorRect.new(); sh.color=Color(0.02,0.025,0.03,0.45); sh.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(sh)
	var v:=_panel(Control.PRESET_CENTER_LEFT,470)
	var t:=Label.new(); t.text="FROSTGRENZE"; t.add_theme_font_size_override("font_size",68); t.add_theme_font_override("font",Ui.head); v.add_child(t); var s:=Label.new(); s.text="Koop-Winter-Survival, Prototyp %s (Arbeitstitel)"%ProjectSettings.get_setting("application/config/version"); s.modulate.a=0.7; v.add_child(s)
	var n:=LineEdit.new(); n.text=Game.cfg.name; n.max_length=20; n.text_changed.connect(func(x:String)->void: Game.cfg.name=x); _f(v,"Dein Name (der Spielstand merkt sich dich darüber)",n)
	worlds=VBoxContainer.new(); worlds.add_theme_constant_override("separation",6); var wl:=Label.new(); wl.text="Selbst hosten, allein oder mit anderen"; wl.add_theme_font_size_override("font_size",14); wl.modulate.a=0.75; v.add_child(wl); v.add_child(worlds); _worlds()
	v.add_child(HSeparator.new()); var ip:=LineEdit.new(); ip.text=Game.cfg.ip; ip.placeholder_text="z. B. 192.168.178.20"; _f(v,"Adresse des Hosts",ip); v.add_child(_b("Beitreten",func()->void: Game.cfg.ip=ip.text.strip_edges(); Game.save_cfg(); Game.join(ip.text); stat.text=Game.status))
	if Game.cfg.ips.size()>1:
		var h:=HFlowContainer.new(); v.add_child(h); for x in Game.cfg.ips: var b:=Button.new(); b.text=x; b.add_theme_font_size_override("font_size",14); b.tooltip_text="Zuletzt benutzt"; b.pressed.connect(func()->void: ip.text=x); h.add_child(b)
	v.add_child(HSeparator.new()); v.add_child(_b("Einstellungen",func()->void: side("Einstellungen",func(q:VBoxContainer)->void: Settings.add(q)))); v.add_child(_b("Beenden",func()->void: Game.save_cfg(); get_tree().quit())); stat=Label.new(); stat.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; stat.modulate=Color(1,0.8,0.55); stat.text=Game.status; v.add_child(stat); Game.status=""
var worlds:VBoxContainer
var right:Control
func _panel(pre:int,w:float)->VBoxContainer:
	var p:=PanelContainer.new(); p.add_theme_stylebox_override("panel",Ui.window(30)); p.set_anchors_preset(pre); p.grow_vertical=Control.GROW_DIRECTION_BOTH; ui.add_child(p)
	if pre==Control.PRESET_CENTER_LEFT: p.offset_left=90
	else: p.grow_horizontal=Control.GROW_DIRECTION_BEGIN; p.offset_right=-90; right=p
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); v.custom_minimum_size.x=w; p.add_child(v); return v
## Fenster rechts: Einstellungen, neue Welt, Sicherungen. Nochmal derselbe Knopf schliesst es.
func side(title:String,fill:Callable)->void:
	var same:bool=right!=null and is_instance_valid(right) and right.get_meta("t","")==title; if right!=null and is_instance_valid(right): right.queue_free(); right=null
	if same: return
	var v:=_panel(Control.PRESET_CENTER_RIGHT,560); right.set_meta("t",title); var t:=Label.new(); t.text=title; t.add_theme_font_size_override("font_size",32); t.add_theme_font_override("font",Ui.head); v.add_child(t); fill.call(v)
static func about(d:Dictionary)->String:
	if d.has("bad"): return "nicht lesbar"
	return "Tag %d%s, %s, %s"%[d.day,"" if d.winter<1 else " (Winter %d)"%(d.winter+1),World.LV[d.lv].name,d.when]
func _worlds()->void:
	for c in worlds.get_children(): c.queue_free()
	for i in range(1,Game.WORLDS+1):
		var d:=Game.peek(Game.save_path(i)); var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",6); worlds.add_child(h)
		var b:=_b("Welt %d: %s"%[i,"neu beginnen" if d.is_empty() else about(d)],_pick.bind(i,d.is_empty())); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; b.alignment=HORIZONTAL_ALIGNMENT_LEFT; h.add_child(b)
		if not d.is_empty(): h.add_child(_b("Mehr",func()->void: _more(i)))
func _pick(i:int,fresh:bool)->void:
	Game.cfg.slot=i
	if fresh: _ask_new(i)
	else: _host(true)
func _more(i:int)->void:
	side("Welt %d"%i,func(v:VBoxContainer)->void:
		var l:=Label.new(); l.text="Sicherungen (die laufende Welt wird vorher selbst gesichert)"; l.modulate.a=0.75; v.add_child(l); var n:=0
		for k in range(1,Game.BACKUPS+1):
			var d:=Game.peek(Game.backup_path(i,k)); if d.is_empty() or d.has("bad"): continue
			n+=1; v.add_child(_b(about(d)+" laden",func()->void: Game.cfg.slot=i; _host(true,1,Game.backup_path(i,k))))
		if n==0: var e:=Label.new(); e.text="Noch keine. Das Spiel sichert beim Laden und alle zehn Minuten."; v.add_child(e)
		v.add_child(HSeparator.new()); v.add_child(_b("Diese Welt neu beginnen …",func()->void: _ask_new(i))))
func _f(v:Container,l:String,c:Control)->void: var x:=Label.new(); x.text=l; x.add_theme_font_size_override("font_size",14); x.modulate.a=0.75; v.add_child(x); v.add_child(c)
func _b(t:String,f:Callable)->Button: var b:=Button.new(); b.text=t; b.custom_minimum_size.y=42; b.pressed.connect(f); return b
func _ask_new(i:int)->void:
	side("Neue Welt %d"%i,func(v:VBoxContainer)->void:
		if FileAccess.file_exists(Game.save_path(i)): var w:=Label.new(); w.text="Die bisherige Welt %d wird ersetzt. Ihr letzter Stand bleibt als Sicherung liegen."%i; w.modulate=Color(1,0.8,0.55); v.add_child(w)
		var q:=Label.new(); q.text="Schwierigkeit (später im Pausenmenü änderbar)"; q.modulate.a=0.75; v.add_child(q)
		v.add_child(_b("Eigene Regeln …",func()->void: _ask_rules(i))); var rl:=Label.new(); rl.text="Gegner, Kälte, Stürme, Tageslänge, Funde und Verluste selbst einstellen."; rl.add_theme_font_size_override("font_size",15); rl.modulate.a=0.8
		v.add_child(rl); var top:=v.get_child_count()-2
		for k in 3:
			v.add_child(_b(World.LV[k].name+(" (empfohlen)" if k==1 else ""),func()->void: Game.cfg.slot=i; _host(false,k))); var l:=Label.new(); l.text=World.LV[k].info; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x=540; l.add_theme_font_size_override("font_size",15); l.modulate.a=0.8; v.add_child(l)
		var own:=v.get_child(top); v.move_child(own,-1); v.move_child(rl,-1))
func _ask_rules(i:int)->void:
	side("Eigene Regeln",func(v:VBoxContainer)->void:
		var d:Dictionary=Settings.clean_rules(Game.cfg.rules); Settings.rules(v,d); v.add_child(_b("Welt %d mit diesen Regeln beginnen"%i,func()->void: Game.cfg.slot=i; Game.cfg.rules=d; _host(false,3))))
func _host(l:bool,lv:=1,from:="")->void:
	Game.save_cfg(); stat.text="Welt wird aufgebaut …"; await get_tree().process_frame; await get_tree().process_frame
	if Game.host(l,lv,from): queue_free()
	else: stat.text=Game.status; _worlds()
