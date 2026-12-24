class_name Hud
extends CanvasLayer
var root:Control
var post:ShaderMaterial
var l_prompt:Label
var p_bar:ProgressBar
var l_msg:Label
var l_toast:Label
var l_ammo:Label
var l_inv:Label
var l_temp:Label
var l_feel:Label
var l_clock:Label
var l_goal:Label
var l_build:Label
var l_keys:Label
var b_hp:ProgressBar
var b_st:ProgressBar
var b_wet:ProgressBar
var b_body:ProgressBar
var cross:Control
var compass:Control
var panel:PanelContainer
var pbox:VBoxContainer
var msg_t:=0.0
var toast_t:=0.0
var hm_t:=0.0
var hm_head:=false
var mode:=""
var chest_id:=0
var bench:=false
const DIM:=Color(0.80,0.82,0.82,0.92)
static func style(c:Color,pad:=0)->StyleBoxFlat: var s:=StyleBoxFlat.new(); s.bg_color=c; s.set_content_margin_all(pad); s.set_corner_radius_all(2); return s
func lab(sz:int,col:=DIM)->Label: var l:=Label.new(); l.add_theme_font_size_override("font_size",sz); l.add_theme_color_override("font_color",col); l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.75)); l.add_theme_constant_override("shadow_offset_x",1); l.add_theme_constant_override("shadow_offset_y",1); l.add_theme_constant_override("shadow_outline_size",4); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; return l
func bar(c:Color)->ProgressBar: var b:=ProgressBar.new(); b.show_percentage=false; b.custom_minimum_size=Vector2(230,7); b.size_flags_vertical=Control.SIZE_SHRINK_CENTER; b.add_theme_stylebox_override("background",style(Color(0,0,0,0.5))); b.add_theme_stylebox_override("fill",style(c)); b.mouse_filter=Control.MOUSE_FILTER_IGNORE; return b
func place(c:Control,preset:int,off:Rect2)->Control: root.add_child(c); c.set_anchors_preset(preset); c.offset_left=off.position.x; c.offset_top=off.position.y; c.offset_right=off.end.x; c.offset_bottom=off.end.y; return c
func _ready()->void:
	layer=5; var pl:=CanvasLayer.new(); pl.layer=1; add_child(pl); var r:=ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter=Control.MOUSE_FILTER_IGNORE; post=ShaderMaterial.new(); post.shader=preload("res://shaders/post.gdshader"); post.set_shader_parameter("t_frost",load("res://assets/tex/frost.png")); r.material=post; pl.add_child(r)
	root=Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(root)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",5); v.mouse_filter=Control.MOUSE_FILTER_IGNORE; place(v,Control.PRESET_BOTTOM_LEFT,Rect2(36,-178,420,150))
	l_temp=lab(30); v.add_child(l_temp); l_feel=lab(15,Color(0.72,0.76,0.80,0.9)); v.add_child(l_feel)
	b_body=bar(Color(0.92,0.55,0.22)); b_hp=bar(Color(0.68,0.16,0.13)); b_st=bar(Color(0.72,0.72,0.68)); b_wet=bar(Color(0.28,0.48,0.68)); b_body.min_value=30; b_body.max_value=37; b_body.step=0.01
	for e in [["Körper",b_body],["Leben",b_hp],["Ausdauer",b_st],["Nässe",b_wet]]: var h:=HBoxContainer.new(); h.mouse_filter=Control.MOUSE_FILTER_IGNORE; var l:=lab(14); l.text=e[0]; l.custom_minimum_size.x=74; h.add_child(l); h.add_child(e[1]); v.add_child(h)
	l_ammo=lab(34); l_ammo.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; place(l_ammo,Control.PRESET_BOTTOM_RIGHT,Rect2(-340,-110,304,44)); l_inv=lab(15); l_inv.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; place(l_inv,Control.PRESET_BOTTOM_RIGHT,Rect2(-640,-60,604,24))
	l_clock=lab(15); place(l_clock,Control.PRESET_TOP_LEFT,Rect2(36,28,420,24)); l_goal=lab(15); place(l_goal,Control.PRESET_TOP_LEFT,Rect2(36,56,420,120))
	l_prompt=lab(19,Color(0.95,0.95,0.92)); l_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; place(l_prompt,Control.PRESET_CENTER,Rect2(-320,62,640,28)); p_bar=bar(Color(0.9,0.9,0.85)); place(p_bar,Control.PRESET_CENTER,Rect2(-90,96,180,5)); p_bar.max_value=1; p_bar.step=0.001
	l_msg=lab(24,Color(0.95,0.93,0.88)); l_msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l_msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; place(l_msg,Control.PRESET_CENTER_TOP,Rect2(-440,120,880,70)); l_toast=lab(18,Color(0.86,0.90,0.78)); l_toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; place(l_toast,Control.PRESET_CENTER_BOTTOM,Rect2(-400,-170,800,26))
	l_build=lab(18); l_build.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; place(l_build,Control.PRESET_CENTER_BOTTOM,Rect2(-480,-132,960,100)); l_build.visible=false
	cross=Control.new(); cross.mouse_filter=Control.MOUSE_FILTER_IGNORE; place(cross,Control.PRESET_CENTER,Rect2(0,0,0,0)); cross.draw.connect(_draw_cross); compass=Control.new(); compass.mouse_filter=Control.MOUSE_FILTER_IGNORE; compass.clip_contents=true; place(compass,Control.PRESET_CENTER_TOP,Rect2(-260,22,520,40)); compass.draw.connect(_draw_compass)
	panel=PanelContainer.new(); panel.add_theme_stylebox_override("panel",style(Color(0.045,0.052,0.058,0.94),26)); root.add_child(panel); panel.visible=false; pbox=VBoxContainer.new(); pbox.add_theme_constant_override("separation",8); panel.add_child(pbox)
	Game.net_info.connect(func(_i:String)->void: if mode=="menu": open_menu())
func _draw_cross()->void:
	var p:=World.local; if p==null or mode!="": return
	if p.downed: return
	if p.aim<0.5 and p.build_i<0:
		var c:=Color(1,1,1,0.65)
		for v in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
			cross.draw_line(v*5,v*10,Color(0,0,0,0.5),3.0); cross.draw_line(v*5,v*10,c,1.5)
	elif p.build_i>=0:
		cross.draw_circle(Vector2.ZERO,2.5,Color(1,1,1,0.7))
	if hm_t>0: var c2:=Color(1,0.25,0.2) if hm_head else Color(1,1,1); c2.a=hm_t*4; for v in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]: cross.draw_line(v*7,v*13,c2,2.0)
func _draw_compass()->void:
	var p:=World.local; if p==null: return
	var f:=ThemeDB.fallback_font; var deg:=fposmod(-rad_to_deg(p.yaw),360.0)
	for i in 24:
		var a:=i*15.0; var x:=260+wrapf(a-deg,-180,180)*4.2
		if x<0 or x>520:
			continue
		var al:=1.0-pow(absf(x-260)/260,2.0); var t:String={0:"N",6:"O",12:"S",18:"W"}.get(i,"")
		compass.draw_line(Vector2(x,0),Vector2(x,8 if t=="" else 12),Color(1,1,1,al*0.7),1.5)
		if t!="": compass.draw_string(f,Vector2(x-20,30),t,HORIZONTAL_ALIGNMENT_CENTER,40,17,Color(1,1,1,al))
	var marks:=[[Vector3(0,0,20),Color(1,0.75,0.35),"Hütte"]]; for q in World.players.values(): if q!=p: marks.append([q.position,Color(0.5,0.9,1.0) if not q.downed else Color(1,0.3,0.2),q.pname])
	for m in marks: var v:Vector3=m[0]-p.position; var a2:=fposmod(rad_to_deg(atan2(v.x,-v.z)),360.0); var x2:=clampf(260+wrapf(a2-deg,-180,180)*4.2,6,514); compass.draw_colored_polygon(PackedVector2Array([Vector2(x2-5,0),Vector2(x2+5,0),Vector2(x2,8)]),m[1])
func msg(t:String,s:float)->void: l_msg.text=t; msg_t=s
func toast(t:String)->void: l_toast.text=t; toast_t=3.0
func hitmark(h:bool)->void: hm_t=0.25; hm_head=h
func prompt(t:String,k:float)->void: l_prompt.text=t; p_bar.visible=k>0.001; p_bar.value=k
func build_changed(i:int)->void: l_build.visible=i>=0
func _process(d:float)->void:
	var p:=World.local; if p==null: return
	msg_t-=d; toast_t-=d; hm_t=maxf(0,hm_t-d); l_msg.modulate.a=clampf(msg_t,0,1); l_toast.modulate.a=clampf(toast_t,0,1); cross.queue_redraw(); compass.queue_redraw()
	var tr:="▲" if p.feels>9.0-p.insul()*2.45+p.wet*0.13 and p.body<36.95 else ("▼" if p.feels<9.0-p.insul()*2.45+p.wet*0.13 else "")
	l_temp.text=("%.1f °C %s"%[p.body,tr]).replace(".",","); l_temp.add_theme_color_override("font_color",Color(0.90,0.90,0.87) if p.body>35.5 else (Color(0.62,0.80,1.0) if p.body>33 else Color(0.45,0.62,1.0)))
	l_feel.text="Gefühlt %d °C   Außen %d °C%s"%[roundi(p.feels),roundi(World.wx.temp),"   Windgeschützt" if p.shelter>0.8 else ("   Sturm!" if World.wx.storm>0.5 else "")]
	b_body.value=p.body; b_hp.value=p.hp; b_st.value=p.stamina; b_wet.value=p.wet
	l_ammo.text="%d / %d"%[p.mag,p.inv.ammo] if p.wpn==1 else "Axt"; l_inv.text="Holz %d   Schrott %d   Stoff %d   Konserven %d [G]   Verbände %d [H]"%[p.inv.wood,p.inv.scrap,p.inv.cloth,p.inv.food,p.inv.bandage]
	l_clock.text="Tag %d   %02d:%02d Uhr"%[World.day,int(World.wx.hour),int(fmod(World.wx.hour,1.0)*60)]; l_goal.text=_goals(p)
	post.set_shader_parameter("frost",clampf((36.0-p.body)/4.0,0,1)); post.set_shader_parameter("hurt",maxf(p.hurt_fx,clampf((30-p.hp)/60.0,0,0.5))); post.set_shader_parameter("grey",clampf((35-p.hp)/50.0,0,0.6) if not p.downed else 0.9)
	if p.downed: l_prompt.text="Am Boden. Erwachen in der Hütte in %d s"%ceili(p.down_t); p_bar.visible=false
	if p.build_i>=0:
		var t:String=Build.ORDER[p.build_i]; var df=Build.DEFS[t]; l_build.text="◄  %s  ►\n%s   |   %s\nLinksklick bauen   Mausrad wechseln   Q drehen   X abreißen   B schließen%s"%[df.name,Build.cost_text(df.cost),df.info,"\n"+p.ghost_msg if p.ghost_msg!="" else ""]; l_build.add_theme_color_override("font_color",DIM if p.ghost_ok else Color(1.0,0.6,0.5))
func _goals(p:Player)->String:
	var has_b:=false; var has_f:=false
	for s in World.structs.values(): if s.type=="bench": has_b=true
	for s in World.structs.values(): if s.type=="foundation": has_f=true
	var g:=[["Schließfach in der Hütte durchsuchen",World.looted.has(0) or World.day>1],["Eigene Basis bauen (B)",has_f],["Werkbank bauen und warme Kleidung nähen",has_b and p.insul()>5],["Relaisstation 7 öffnen (rotes Mastlicht, Nordosten)",World.pz.powered]]; var o:=""
	for x in g: o+=("✓ " if x[1] else "○ ")+x[0]+"\n"
	return o
# ---------- Fenster ----------
func _unhandled_input(e:InputEvent)->void:
	if World.local==null: return
	if e.is_action_pressed("menu"):
		if mode!="": close()
		else: open_menu()
	elif e.is_action_pressed("inv"):
		if mode!="": close()
		else: open_inv(false)
	else: return
	get_viewport().set_input_as_handled()
func close()->void: mode=""; panel.visible=false; World.local.lock=false; Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
func _open(m:String,title:String)->void:
	mode=m; World.local.lock=true; World.local.release(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	for c in pbox.get_children(): pbox.remove_child(c); c.queue_free()
	var t:=lab(26); t.text=title; pbox.add_child(t); panel.visible=true; _center.call_deferred()
func _center()->void: panel.reset_size(); panel.position=(root.size-panel.size)/2
func btn(t:String,f:Callable,en:=true)->Button:
	var b:=Button.new(); b.text=t; b.disabled=not en; b.add_theme_font_size_override("font_size",16); b.focus_mode=Control.FOCUS_NONE
	for s in [["normal",Color(0.13,0.15,0.16)],["hover",Color(0.22,0.25,0.26)],["pressed",Color(0.30,0.33,0.33)],["disabled",Color(0.08,0.09,0.09)]]:
		b.add_theme_stylebox_override(s[0],style(s[1],9))
	b.pressed.connect(f); return b
func row(a:Array)->HBoxContainer:
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",12)
	for x in a:
		if x is String: var l:=lab(16); l.text=x; l.custom_minimum_size.x=250; h.add_child(l)
		else:
			h.add_child(x)
	pbox.add_child(h); return h
func craft(c:Dictionary,f:Callable)->void: var p:=World.local; if p.has(c): p.pay(c); f.call(); Sfx.ui("build",-8); open_inv(bench)
func open_inv(b:bool)->void:
	bench=b; _open("inv","Werkbank" if b else "Ausrüstung"); var p:=World.local
	for s in Game.SLOTS:
		var lv:int=p.cloth[s]; var a:Array=["%s: %s"%[Game.SLOTS[s],Game.CLOTHES[s][lv]]]
		if lv<Game.CRAFT_CLOTH[s].size(): var c:Dictionary=Game.CRAFT_CLOTH[s][lv]; a.append(btn("%s nähen (%s)"%[Game.CLOTHES[s][lv+1],Build.cost_text(c)],func()->void: craft(c,func()->void: p.cloth[s]+=1),b and p.has(c)))
		row(a)
	row(["Wärmeschutz gesamt: "+("%.1f"%p.insul()).replace(".",",")])
	row(["6 Patronen",btn("Herstellen (3 Schrott)",func()->void: craft({"scrap":3},func()->void: p.inv.ammo+=6),b and p.has({"scrap":3}))]); row(["1 Verband",btn("Herstellen (2 Stoff)",func()->void: craft({"cloth":2},func()->void: p.inv.bandage+=1),p.has({"cloth":2}))])
	if not b: row(["Kleidung und Patronen gehen nur an der Werkbank (B, dann Werkbank)."])
	pbox.add_child(btn("Schließen (Tab)",close))
func open_chest(s:Structure)->void:
	chest_id=s.id; _open("chest","Truhe"); var p:=World.local
	for k in Game.ITEMS:
		var c:int=s.items.get(k,0); var h:int=p.inv.get(k,0)
		row(["%s: %d dabei, %d in der Truhe"%[Game.ITEMS[k],h,c],btn("5 hinein",func()->void: _put(k,mini(5,h)),h>0),btn("Alles hinein",func()->void: _put(k,h),h>0),btn("5 heraus",func()->void: World.c_chest.rpc_id(1,chest_id,k,-5),c>0),btn("Alles heraus",func()->void: World.c_chest.rpc_id(1,chest_id,k,-c),c>0)])
	pbox.add_child(btn("Schließen (Tab)",close))
func _put(k:String,n:int)->void: if n>0: World.local.inv[k]-=n; World.c_chest.rpc_id(1,chest_id,k,n)
func chest_changed(id:int)->void: if mode=="chest" and id==chest_id: open_chest(World.structs[id])
func open_menu()->void:
	_open("menu","Pause (das Spiel läuft weiter)")
	if multiplayer.is_server():
		var l:=lab(16); l.text="Mitspieler im selben Netzwerk/VPN geben ein: %s\n%s"%["  oder  ".join(Game.local_ips()),"Über das Internet: "+Game.ext_ip if Game.ext_ip!="" else "Internet: Port %d (UDP) nicht automatisch geöffnet, siehe Anleitung"%Game.PORT]; pbox.add_child(l)
	Settings.add(pbox); var k:=lab(15,Color(0.7,0.73,0.73)); k.text="WASD laufen   Umschalt rennen   Leertaste springen   E benutzen   Linksklick angreifen   Rechtsklick zielen\nR nachladen   1/2 Waffe   F Lampe   B bauen   Tab Ausrüstung   G essen   H verbinden"; pbox.add_child(k)
	pbox.add_child(btn("Weiter (Esc)",close)); pbox.add_child(btn("Speichern und zum Hauptmenü" if multiplayer.is_server() else "Zum Hauptmenü",func()->void: World.c_save_me.rpc_id(1,World.local.data()); await get_tree().create_timer(0.2).timeout; Game.leave()))
