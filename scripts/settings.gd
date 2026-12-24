class_name Settings
extends RefCounted
static func add(b:Container)->void:
	var g:=GridContainer.new(); g.columns=2; g.add_theme_constant_override("h_separation",20); g.add_theme_constant_override("v_separation",6); b.add_child(g)
	var q:=OptionButton.new(); for t in ["Niedrig","Mittel","Hoch"]: q.add_item(t)
	q.selected=Game.cfg.quality; q.item_selected.connect(func(i:int)->void: Game.cfg.quality=i; Game.save_cfg()); _r(g,"Grafik",q)
	for e in [["Mausempfindlichkeit","sens",0.2,3.0],["Lautstärke","vol",0.0,1.0],["Sichtfeld","fov",60.0,100.0]]:
		var s:=HSlider.new(); s.min_value=e[2]; s.max_value=e[3]; s.step=(e[3]-e[2])/40.0; s.value=Game.cfg[e[1]]; s.custom_minimum_size=Vector2(260,24); s.value_changed.connect(func(v:float)->void: Game.cfg[e[1]]=v; Game.save_cfg()); _r(g,e[0],s)
	var li:=OptionButton.new(); for t in ["Keine","60","90","120","144"]: li.add_item(t)
	li.selected=Game.cfg.limit; li.item_selected.connect(func(i:int)->void: Game.cfg.limit=i; Game.save_cfg()); _r(g,"Höchstens Bilder pro Sekunde",li)
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",8)
	for e in [["Vollbild","full"],["VSync","vsync"],["Bildrate zeigen","fps"]]: h.add_child(_toggle(e[0],e[1]))
	_r(g,"Anzeige",h)
static func _toggle(t:String,k:String)->Button:
	var c:=Button.new(); c.toggle_mode=true; c.focus_mode=Control.FOCUS_NONE; c.button_pressed=Game.cfg[k]; var f:=func(v:bool)->void: c.text=t+(": an" if v else ": aus")
	f.call(Game.cfg[k]); c.toggled.connect(func(v:bool)->void: f.call(v); Game.cfg[k]=v; Game.save_cfg()); return c
static func _r(g:Container,t:String,c:Control)->void: var l:=Label.new(); l.text=t; g.add_child(l); g.add_child(c)
