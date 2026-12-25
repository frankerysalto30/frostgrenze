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
var inv:InvUI
var karte:Karte
## Markierungen auf Kompass und Bildschirm: Schluessel -> {"pos":Vector3,"color":Color,"text":String}, mit "left" (Sekunden) verschwinden sie von selbst
var marks:={}
var screen:Control
var vit:Control
var team:VBoxContainer
var feedb:VBoxContainer
var feeds:={}	# Gegenstand -> [Zeile, Menge, Restzeit]
var hits:=[]	# [Richtung zum Angreifer, Restzeit]
var l_fps:Label
var parts:Parts
var peekc:Control
var peeked:=[]
var tip_p:PanelContainer
var tip_l:Label
var tip_t:=0.0
var tick:=0.0
var low:={}		# Feuer, vor deren Ende schon gewarnt wurde
var chat_v:VBoxContainer
var chat_e:LineEdit
var hidden:=false
var photo:Photo
const DIM:=Color(0.80,0.82,0.82,0.92)
static func style(c:Color,pad:=0)->StyleBoxFlat: var s:=StyleBoxFlat.new(); s.bg_color=c; s.set_content_margin_all(pad); s.set_corner_radius_all(2); return s
func lab(sz:int,col:=DIM)->Label: var l:=Label.new(); l.add_theme_font_size_override("font_size",sz); l.add_theme_color_override("font_color",col); l.add_theme_color_override("font_outline_color",Color(0.02,0.03,0.04,0.55)); l.add_theme_constant_override("outline_size",5); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; return l
func bar(c:Color)->ProgressBar: var b:=ProgressBar.new(); b.show_percentage=false; b.custom_minimum_size=Vector2(230,7); b.size_flags_vertical=Control.SIZE_SHRINK_CENTER; b.add_theme_stylebox_override("background",style(Color(0,0,0,0.5))); b.add_theme_stylebox_override("fill",style(c)); b.mouse_filter=Control.MOUSE_FILTER_IGNORE; return b
func place(c:Control,preset:int,off:Rect2)->Control: root.add_child(c); c.set_anchors_preset(preset); c.offset_left=off.position.x; c.offset_top=off.position.y; c.offset_right=off.end.x; c.offset_bottom=off.end.y; return c
func _ready()->void:
	layer=5; process_mode=Node.PROCESS_MODE_ALWAYS; var pl:=CanvasLayer.new(); pl.layer=1; add_child(pl); var r:=ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter=Control.MOUSE_FILTER_IGNORE; post=ShaderMaterial.new(); post.shader=preload("res://shaders/post.gdshader"); post.set_shader_parameter("t_frost",load("res://assets/tex/frost.png")); r.material=post; pl.add_child(r)
	scopec=Control.new(); scopec.set_anchors_preset(Control.PRESET_FULL_RECT); scopec.mouse_filter=Control.MOUSE_FILTER_IGNORE; scopec.visible=false; scopec.draw.connect(_draw_scope); add_child(scopec)
	root=Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(root)
	screen=Control.new(); screen.mouse_filter=Control.MOUSE_FILTER_IGNORE; root.add_child(screen); screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); screen.draw.connect(_draw_marks)
	var v:=VBoxContainer.new(); v.grow_vertical=Control.GROW_DIRECTION_BEGIN; v.alignment=BoxContainer.ALIGNMENT_END; v.add_theme_constant_override("separation",6); v.mouse_filter=Control.MOUSE_FILTER_IGNORE; place(v,Control.PRESET_BOTTOM_LEFT,Rect2(36,-190,420,164))
	l_temp=lab(38); l_temp.add_theme_font_override("font",Ui.head); v.add_child(l_temp); l_feel=lab(15,Color(0.72,0.76,0.80,0.9)); v.add_child(l_feel)
	b_body=bar(Color(0.92,0.55,0.22)); b_hp=bar(Color(0.68,0.16,0.13)); b_st=bar(Color(0.72,0.72,0.68)); b_wet=bar(Color(0.28,0.48,0.68)); b_body.min_value=30; b_body.max_value=37; b_body.step=0.01
	for e in [["thermo",b_body],["herz",b_hp],["blitz",b_st],["tropfen",b_wet]]:
		var h:=HBoxContainer.new(); h.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation",10); var c:=Control.new(); c.custom_minimum_size=Vector2(16,17); c.mouse_filter=Control.MOUSE_FILTER_IGNORE; var col:Color=(e[1].get_theme_stylebox("fill") as StyleBoxFlat).bg_color.lightened(0.25)
		c.draw.connect(func()->void: Ui.sign(c,e[0],Vector2(9,10),Color(0,0,0,0.6)); Ui.sign(c,e[0],Vector2(8,9),col)); h.add_child(c); h.add_child(e[1]); v.add_child(h)
	l_ammo=lab(40); l_ammo.add_theme_font_override("font",Ui.head); l_ammo.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; place(l_ammo,Control.PRESET_BOTTOM_RIGHT,Rect2(-340,-84,304,54)); l_inv=lab(15); l_inv.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; place(l_inv,Control.PRESET_BOTTOM_RIGHT,Rect2(-640,-112,604,24))
	l_clock=lab(20); l_clock.add_theme_font_override("font",Ui.head); place(l_clock,Control.PRESET_TOP_LEFT,Rect2(36,28,420,24)); l_goal=lab(15); place(l_goal,Control.PRESET_TOP_LEFT,Rect2(36,56,420,120))
	team=VBoxContainer.new(); team.mouse_filter=Control.MOUSE_FILTER_IGNORE; team.add_theme_constant_override("separation",10); place(team,Control.PRESET_CENTER_LEFT,Rect2(36,-60,230,200))
	feedb=VBoxContainer.new(); feedb.mouse_filter=Control.MOUSE_FILTER_IGNORE; feedb.alignment=BoxContainer.ALIGNMENT_END; feedb.add_theme_constant_override("separation",4); place(feedb,Control.PRESET_BOTTOM_RIGHT,Rect2(-300,-420,264,290))
	l_fps=lab(14); l_fps.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; place(l_fps,Control.PRESET_TOP_RIGHT,Rect2(-336,24,300,22))
	l_prompt=lab(19,Color(0.95,0.95,0.92)); l_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; place(l_prompt,Control.PRESET_CENTER,Rect2(-320,62,640,28)); p_bar=bar(Color(0.9,0.9,0.85)); place(p_bar,Control.PRESET_CENTER,Rect2(-90,96,180,5)); p_bar.max_value=1; p_bar.step=0.001
	l_msg=lab(24,Color(0.95,0.93,0.88)); l_msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l_msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; place(l_msg,Control.PRESET_CENTER_TOP,Rect2(-440,120,880,70)); l_toast=lab(18,Color(0.86,0.90,0.78)); l_toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; place(l_toast,Control.PRESET_CENTER_BOTTOM,Rect2(-400,-152,800,26))
	l_build=lab(18); l_build.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; place(l_build,Control.PRESET_CENTER_BOTTOM,Rect2(-480,-262,960,100)); l_build.visible=false
	cross=Control.new(); cross.mouse_filter=Control.MOUSE_FILTER_IGNORE; place(cross,Control.PRESET_CENTER,Rect2(0,0,0,0)); cross.draw.connect(_draw_cross); compass=Control.new(); compass.mouse_filter=Control.MOUSE_FILTER_IGNORE; compass.clip_contents=true; place(compass,Control.PRESET_CENTER_TOP,Rect2(-260,22,520,40)); compass.draw.connect(_draw_compass)
	panel=PanelContainer.new(); panel.add_theme_stylebox_override("panel",Ui.window(26)); root.add_child(panel); panel.visible=false; pbox=VBoxContainer.new(); pbox.add_theme_constant_override("separation",8); panel.add_child(pbox)
	inv=InvUI.new(self); root.add_child(inv); root.move_child(inv,panel.get_index()); karte=Karte.new(self); root.add_child(karte); parts=Parts.new(self); root.add_child(parts)
	peekc=Control.new(); peekc.mouse_filter=Control.MOUSE_FILTER_IGNORE; place(peekc,Control.PRESET_CENTER,Rect2(-300,104,600,60)); peekc.draw.connect(_draw_peek)
	tip_p=PanelContainer.new(); tip_p.add_theme_stylebox_override("panel",Ui.box(Color(0.03,0.036,0.042,0.82),0.0,14)); tip_p.mouse_filter=Control.MOUSE_FILTER_IGNORE; tip_p.modulate.a=0.0; place(tip_p,Control.PRESET_TOP_RIGHT,Rect2(-372,70,336,10)); tip_l=lab(16,Color(0.90,0.90,0.86)); tip_l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; tip_l.custom_minimum_size.x=308; tip_p.add_child(tip_l)
	chat_v=VBoxContainer.new(); chat_v.mouse_filter=Control.MOUSE_FILTER_IGNORE; chat_v.alignment=BoxContainer.ALIGNMENT_END; place(chat_v,Control.PRESET_BOTTOM_LEFT,Rect2(36,-430,430,180)); chat_e=LineEdit.new(); chat_e.max_length=160; chat_e.visible=false; chat_e.placeholder_text="Nachricht an alle, Eingabe sendet"; place(chat_e,Control.PRESET_BOTTOM_LEFT,Rect2(36,-242,430,36)); chat_e.text_submitted.connect(func(t:String)->void: close(); if t.strip_edges()!="": World.p_chat.rpc(t))
	photo=Photo.new(); photo.hud=self; add_child(photo)
	Game.net_info.connect(func(_i:String)->void: if mode=="menu": open_menu())
func chat_line(who:String,t:String)->void:
	if t=="": return
	var l:=lab(16,Color(0.93,0.93,0.90)); l.text="%s: %s"%[who,t]; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x=430; chat_v.add_child(l); if chat_v.get_child_count()>7: chat_v.get_child(0).queue_free()
	var tw:=create_tween(); tw.tween_interval(14.0); tw.tween_property(l,"modulate:a",0.0,1.5); tw.tween_callback(l.queue_free); if who!=World.local.pname: Sfx.ui("empty",-14,1.2)
func write_sign(s:Structure)->void:
	_open("sign","Schild beschriften"); var e:=LineEdit.new(); e.max_length=24; e.text=s.label; e.custom_minimum_size.x=360; e.placeholder_text="z. B. Zum See"; pbox.add_child(e); e.grab_focus.call_deferred(); var f:=func(_t:="")->void: World.c_label.rpc_id(1,s.id,e.text); close()
	e.text_submitted.connect(f); pbox.add_child(btn("Fertig",f))
## Inhalt einer Truhe im Vorbeigehen: Symbole mit Mengen unter dem Hinweis
## Blick durch Zielfernrohr (1) oder Fernglas (2): runder Ausschnitt, dazu das Absehen
var scopec:Control
var scope_k:=0
func _draw_scope()->void:
	var s:=scopec.size; var c:=s/2; var r:=s.y*(0.47 if scope_k==1 else 0.44); var mid:=[c] if scope_k==1 else [c-Vector2(r*0.42,0),c+Vector2(r*0.42,0)]
	# Aussen schwarz: Streifen zwischen Bildrand und Kreis, Zeile fuer Zeile
	var st:=3.0; var y:=0.0
	while y<s.y:
		var h:=absf(y+st/2-c.y); var w:=sqrt(maxf(0.0,r*r-h*h)); var a:float=mid[0].x-w; var b:float=mid[-1].x+w
		if w<=0.0: scopec.draw_rect(Rect2(0,y,s.x,st+0.5),Color.BLACK)
		else: scopec.draw_rect(Rect2(0,y,a,st+0.5),Color.BLACK); scopec.draw_rect(Rect2(b,y,s.x-b,st+0.5),Color.BLACK)
		if scope_k==2:
			var g0:float=mid[0].x+w; var g1:float=mid[1].x-w
			if g1>g0: scopec.draw_rect(Rect2(g0,y,g1-g0,st+0.5),Color.BLACK)
		y+=st
	if scope_k==1:
		for i in 14: scopec.draw_arc(c,r-i*2.2,0,TAU,128,Color(0,0,0,0.75-i*0.055),2.6,true)
		var ink:=Color(0.02,0.02,0.02,0.95); var g:=r*0.13
		scopec.draw_line(c-Vector2(r,0),c-Vector2(g,0),ink,5.0); scopec.draw_line(c+Vector2(g,0),c+Vector2(r,0),ink,5.0); scopec.draw_line(c+Vector2(0,g),c+Vector2(0,r),ink,5.0)
		scopec.draw_line(c-Vector2(g,0),c+Vector2(g,0),ink,1.2,true); scopec.draw_line(c-Vector2(0,g),c+Vector2(0,g),ink,1.2,true)
func peek(items:Array)->void:
	var a:=[]; if items.size(): var t:=Bag.totals(items); for k in t: a.append([k,t[k]])
	if items.size() and a.is_empty(): a=[["",0]]
	if a!=peeked: peeked=a; peekc.queue_redraw()
func _draw_peek()->void:
	if peeked.is_empty(): return
	if peeked[0][0]=="": peekc.draw_string(Ui.font,Vector2(0,16),"leer",HORIZONTAL_ALIGNMENT_CENTER,600,15,Color(0.75,0.78,0.78,0.8)); return
	var n:=mini(peeked.size(),9); var x:=300-n*29.0; peekc.draw_rect(Rect2(x-8,-2,n*58+16,50),Color(0.03,0.036,0.042,0.62))
	for i in n: peekc.draw_texture_rect(Bag.icon(peeked[i][0]),Rect2(x+i*58+12,0,34,34),false); peekc.draw_string_outline(Ui.font,Vector2(x+i*58,44),str(peeked[i][1]),HORIZONTAL_ALIGNMENT_CENTER,58,14,4,Color(0,0,0,0.8)); peekc.draw_string(Ui.font,Vector2(x+i*58,44),str(peeked[i][1]),HORIZONTAL_ALIGNMENT_CENTER,58,14,Color(0.95,0.95,0.92))
	if peeked.size()>9: peekc.draw_string(Ui.font,Vector2(x+n*58+12,26),"+%d"%(peeked.size()-9),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(1,1,1,0.8))
func tip(t:String)->void: tip_l.text="Tipp: "+Game.txt(t); tip_t=11.0; tip_p.reset_size()
## Einmal pro Sekunde: Tipps und Warnung vor ausgehenden Feuern
func _second(p:Player)->void:
	if p.count("lamp")>0 and p.light.spot_range<40.0: p.show_weapon()
	if tip_t<=0 and Game.cfg.tips and not Game.args.has("test") and not p.downed and not World.story.trip.away():
		var k:=Tips.check(p,self); if k!="": Game.cfg.told.append(k); Game.save_cfg(); tip(Tips.T[k])
	for s in World.structs.values():
		if not s.type in ["campfire","stove"] or s.position.distance_to(p.position)>40.0: continue
		if s.fuel>0 and s.fuel<45.0 and not low.has(s.id): low[s.id]=true; toast("%s geht gleich aus."%("Der Ofen" if s.type=="stove" else "Das Lagerfeuer"))
		elif s.fuel>60.0: low.erase(s.id)
## Pfeile am Rand der Bildmitte zeigen, woher ein Treffer kam
func hit_from(from:Vector3)->void: if from!=Vector3.ZERO: hits.append([from,1.4])
var subs:=[]		## [Text, Ort, Restzeit]
func heard(t:String,at:Vector3,dist:float)->void:
	var p:=World.local; if p==null: return
	var d:=p.position.distance_to(at); if d<3.0 or d>dist*1.6: return
	for s in subs: if s[0]==t and s[1].distance_to(at)<14.0: s[1]=at; s[2]=2.6; return
	subs.append([t,at,2.6]); if subs.size()>4: subs.pop_front()
func _draw_subs()->void:
	var p:=World.local; var y:=screen.size.y-200.0
	for s in subs:
		var v:Vector3=s[1]-p.position; var a:=wrapf(atan2(-v.x,-v.z)-p.yaw,-PI,PI); var t:String=s[0]; t=t+" (hinten)" if absf(a)>2.4 else ("◄ "+t if a>0.45 else (t+" ►" if a<-0.45 else t)); var c:=Color(0.95,0.93,0.85,clampf(s[2],0,1))
		var w:=Ui.font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+20; screen.draw_rect(Rect2(screen.size.x/2-w/2,y-19,w,26),Color(0,0,0,c.a*0.55)); screen.draw_string(Ui.font,Vector2(screen.size.x/2-300,y),t,HORIZONTAL_ALIGNMENT_CENTER,600,18,c); y-=30
func _draw_cross()->void:
	var p:=World.local; if p==null or mode!="": return
	for h in hits:
		var v:Vector3=h[0]-p.position; var a:=-wrapf(atan2(-v.x,-v.z)-p.yaw,-PI,PI); var c:=Color(0.85,0.12,0.07,clampf(h[1],0,1)*0.8); cross.draw_arc(Vector2.ZERO,118,a-PI/2-0.32,a-PI/2+0.32,18,c,7.0,true); cross.draw_arc(Vector2.ZERO,126,a-PI/2-0.16,a-PI/2+0.16,12,c,6.0,true)
	if p.downed: return
	if p.aim<0.5 and p.build_i<0:
		var c:=Color(1,1,1,0.65)
		if Game.cfg.cross==1: cross.draw_circle(Vector2.ZERO,3.2,Color(0,0,0,0.5)); cross.draw_circle(Vector2.ZERO,2.0,c)
		for v in ([Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)] if Game.cfg.cross==0 else []):
			cross.draw_line(v*5,v*10,Color(0,0,0,0.5),3.0); cross.draw_line(v*5,v*10,c,1.5)
	elif p.build_i>=0:
		cross.draw_circle(Vector2.ZERO,2.5,Color(1,1,1,0.7))
	if hm_t>0 and Game.cfg.hits: var c2:=Color(1,0.25,0.2) if hm_head else Color(1,1,1); c2.a=hm_t*4; for v in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]: cross.draw_line(v*7,v*13,c2,2.0)
func _draw_compass()->void:
	var p:=World.local; if p==null: return
	var f:=Ui.head; var deg:=fposmod(-rad_to_deg(p.yaw),360.0)
	for i in 24:
		var a:=i*15.0; var x:=260+wrapf(a-deg,-180,180)*4.2
		if x<0 or x>520:
			continue
		var al:=1.0-pow(absf(x-260)/260,2.0); var t:String={0:"N",6:"O",12:"S",18:"W"}.get(i,"")
		compass.draw_line(Vector2(x,0),Vector2(x,8 if t=="" else 12),Color(1,1,1,al*0.7),1.5)
		if t!="": compass.draw_string(f,Vector2(x-20,30),t,HORIZONTAL_ALIGNMENT_CENTER,40,17,Color(1,1,1,al))
	for m in all_marks(): var v:Vector3=m[0]-p.position; var a2:=fposmod(rad_to_deg(atan2(v.x,-v.z)),360.0); var x2:=clampf(260+wrapf(a2-deg,-180,180)*4.2,6,514); compass.draw_colored_polygon(PackedVector2Array([Vector2(x2-5,0),Vector2(x2+5,0),Vector2(x2,8)]),m[1])
## Alles, was der Kompass zeigt: [Ort, Farbe, Text, auch auf dem Bildschirm]
func all_marks()->Array:
	var p:=World.local; var a:=[]; if not World.story.trip.away(): a.append([Vector3(0,World.ter.pad_y["cabin"]+1.0,20),Color(1,0.75,0.35),"Hütte",false])
	for q in World.players.values(): if q!=p: a.append([q.position+Vector3(0,1.2,0),Color(0.5,0.9,1.0) if not q.downed else Color(1,0.3,0.2),q.pname,q.downed])
	if p.has_bed(): a.append([p.bed+Vector3(0,1,0),Color(0.72,0.85,0.62),"Dein Bett",false])
	for s in World.structs.values(): if s.type=="sack" and s.label==p.pname: a.append([s.position+Vector3(0,0.5,0),Color(0.80,0.62,1.0),"Deine Vorräte",true])
	for k in marks: a.append([marks[k].pos,marks[k].color,marks[k].text,true])
	var st=World.get("story"); if st: for m in st.marks(): a.append([m[0],m[1],m[2],true])
	return a
func _draw_marks()->void:
	var p:=World.local; var c:=get_viewport().get_camera_3d(); if p==null or c==null or mode!="": return
	_draw_subs()
	for m in (all_marks() if Game.cfg.marks else []):
		if not m[3] or c.is_position_behind(m[0]): continue
		var s:Vector2=c.unproject_position(m[0]); if not Rect2(Vector2(20,20),(screen.size-Vector2(40,40)).max(Vector2.ONE)).has_point(s): continue
		var dist:float=p.position.distance_to(m[0]); if dist<1.8: continue
		var col:Color=m[1]; col.a=lerpf(0.9,0.35,clampf(1.0-s.distance_to(screen.size/2)/60.0,0,1)); var r:=6.0; screen.draw_colored_polygon(PackedVector2Array([s+Vector2(0,-r-2),s+Vector2(r+2,0),s+Vector2(0,r+2),s+Vector2(-r-2,0)]),Color(0,0,0,col.a*0.55)); screen.draw_colored_polygon(PackedVector2Array([s+Vector2(0,-r),s+Vector2(r,0),s+Vector2(0,r),s+Vector2(-r,0)]),col)
		var t:="%s  %d m"%[m[2],roundi(dist)]; screen.draw_string_outline(Ui.font,s+Vector2(-150,-14),t,HORIZONTAL_ALIGNMENT_CENTER,300,14,4,Color(0,0,0,col.a*0.7)); screen.draw_string(Ui.font,s+Vector2(-150,-14),t,HORIZONTAL_ALIGNMENT_CENTER,300,14,col)
## Meldung rechts: aufgenommene Gegenstaende, gleiche werden zusammengezaehlt
func feed(id:String,n:int)->void:
	if n<=0: return
	if not feeds.has(id):
		var h:=HBoxContainer.new(); h.alignment=BoxContainer.ALIGNMENT_END; h.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_child(lab(17)); var t:=TextureRect.new(); t.texture=Bag.icon(id); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size=Vector2(30,30); t.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_child(t); feedb.add_child(h); feeds[id]=[h,0,0.0]
	feeds[id][1]+=n; feeds[id][2]=4.0; feeds[id][0].get_child(0).text="+%d  %s"%[feeds[id][1],Bag.title(id)]
func _team()->void:
	var ps:=World.players.values().filter(func(q:Player)->bool: return q!=World.local); while team.get_child_count()<ps.size(): var c:=Control.new(); c.custom_minimum_size=Vector2(220,40); c.mouse_filter=Control.MOUSE_FILTER_IGNORE; c.draw.connect(_draw_mate.bind(c)); team.add_child(c)
	for i in team.get_child_count(): var c:=team.get_child(i) as Control; c.visible=i<ps.size(); if c.visible: c.set_meta("id",ps[i].pid); c.queue_redraw()
func _draw_mate(c:Control)->void:
	var q:Player=World.players.get(c.get_meta("id",0)); if q==null: return
	var col:=Color(1,0.4,0.3) if q.downed else DIM; var t:=q.pname+("  am Boden!" if q.downed else ""); c.draw_string_outline(Ui.font,Vector2(0,14),t,HORIZONTAL_ALIGNMENT_LEFT,-1,15,4,Color(0,0,0,0.6)); c.draw_string(Ui.font,Vector2(0,14),t,HORIZONTAL_ALIGNMENT_LEFT,-1,15,col)
	c.draw_rect(Rect2(0,21,130,5),Color(0,0,0,0.5)); c.draw_rect(Rect2(0,21,130*clampf(q.hp/100.0,0,1),5),Color(0.72,0.18,0.14)); var bt:=("%.1f °C"%q.body).replace(".",","); c.draw_string_outline(Ui.font,Vector2(140,28),bt,HORIZONTAL_ALIGNMENT_LEFT,-1,13,4,Color(0,0,0,0.6)); c.draw_string(Ui.font,Vector2(140,28),bt,HORIZONTAL_ALIGNMENT_LEFT,-1,13,DIM if q.body>35.0 else Color(0.5,0.72,1.0))
func msg(t:String,s:float)->void: l_msg.text=Game.txt(t); msg_t=s
## Kurz abblenden, etwa bei der Abfahrt
func fade(sec:float,c:=Color.BLACK)->void:
	var r:=ColorRect.new(); r.color=c; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(r); var tw:=create_tween(); tw.tween_interval(0.35); tw.tween_property(r,"modulate:a",0.0,sec); tw.tween_callback(r.queue_free)
func toast(t:String)->void: l_toast.text=Game.txt(t); toast_t=3.0
func hitmark(h:bool)->void: hm_t=0.25; hm_head=h
func prompt(t:String,k:float)->void: l_prompt.text=Game.txt(t); p_bar.visible=k>0.001; p_bar.value=k
func build_changed(i:int)->void: l_build.visible=i>=0
func _process(d:float)->void:
	var p:=World.local; if p==null: return
	tick-=d; if tick<=0: tick=1.0; _second(p)
	tip_t-=d; tip_p.modulate.a=move_toward(tip_p.modulate.a,1.0 if tip_t>0 and mode=="" else 0.0,d*3.0); peekc.visible=mode==""; root.visible=(not hidden or mode!="") and mode!="photo"; compass.visible=Game.cfg.compass; l_goal.visible=Game.cfg.goals; root.modulate.a=Game.cfg.hud_a if mode=="" else 1.0; for q in subs.duplicate(): q[2]-=d; if q[2]<=0: subs.erase(q)
	msg_t-=d; toast_t-=d; hm_t=maxf(0,hm_t-d); l_msg.modulate.a=clampf(msg_t,0,1); l_toast.modulate.a=clampf(toast_t,0,1); cross.queue_redraw(); compass.queue_redraw(); screen.queue_redraw(); _team()
	for h in hits.duplicate(): h[1]-=d; if h[1]<=0: hits.erase(h)
	for k in marks.keys(): if marks[k].has("left"): marks[k].left-=d; if marks[k].left<=0: marks.erase(k)
	for k in feeds.keys():
		feeds[k][2]-=d; feeds[k][0].modulate.a=clampf(feeds[k][2],0,1)
		if feeds[k][2]<=0: feeds[k][0].queue_free(); feeds.erase(k)
	l_fps.visible=Game.cfg.fps; if l_fps.visible: l_fps.text="%d Bilder/s%s"%[Engine.get_frames_per_second(),_ping()]
	b_st.get_parent().modulate.a=move_toward(b_st.get_parent().modulate.a,1.0 if p.stamina<98 else 0.0,d*2.0); b_wet.get_parent().modulate.a=move_toward(b_wet.get_parent().modulate.a,1.0 if p.wet>4 else 0.0,d*2.0)
	var tr:="▲" if p.feels>9.0-p.insul()*2.45+p.wet*0.13 and p.body<36.95 else ("▼" if p.feels<9.0-p.insul()*2.45+p.wet*0.13 else "")
	l_temp.text=("%.1f °C %s"%[p.body,tr]).replace(".",","); l_temp.add_theme_color_override("font_color",Color(0.90,0.90,0.87) if p.body>35.5 else (Color(0.62,0.80,1.0) if p.body>33 else Color(0.45,0.62,1.0)))
	l_feel.text="Gefühlt %d °C   Außen %d °C%s"%[roundi(p.feels),roundi(World.wx.temp),"   Windgeschützt" if p.shelter>0.8 else ("   Sturm!" if World.wx.storm>0.5 else "")]; if p.cool<-0.0004 and p.body>32.5 and (p.body-32.5)/-p.cool<900: l_feel.text+="\nUnterkühlt in etwa %d min"%ceili((p.body-32.5)/-p.cool/60.0)
	b_body.value=p.body; b_hp.value=p.hp; b_st.value=p.stamina; b_wet.value=p.wet
	l_ammo.text="%d / %d"%[p.mag,p.count("ammo")] if p.wpn==1 else ""; l_inv.visible=p.build_i>=0; if l_inv.visible: l_inv.text="Holz %d   Schrott %d%s"%[p.have("wood"),p.have("scrap"),"   (mit nahen Truhen)" if World.near_chests(p.position).size() else ""]
	l_clock.text="Tag %d   %02d:%02d Uhr"%[World.day,int(World.wx.hour),int(fmod(World.wx.hour,1.0)*60)]; l_goal.text=Game.txt(_goals(p))
	var sc:=2 if p.aim>0.9 and p.in_hand()=="binoc" else (1 if p.aim>0.93 and p.wpn==1 and p.in_hand()=="rifle2" else 0)
	if sc!=scope_k: scope_k=sc; scopec.visible=sc>0; scopec.queue_redraw(); p.arms.visible=sc==0
	post.set_shader_parameter("frost",clampf((36.0-p.body)/4.0,0,1)); post.set_shader_parameter("hurt",maxf(p.hurt_fx,clampf((30-p.hp)/60.0,0,0.5))); post.set_shader_parameter("grey",clampf((35-p.hp)/50.0,0,0.6) if not p.downed else 0.9)
	if p.downed and mode=="inv": close()
	if p.downed: l_prompt.text="Am Boden. Du kommst in %d s wieder zu dir"%ceili(p.down_t); p_bar.visible=false
	if p.build_i>=0:
		var t:String=Build.ORDER[p.build_i]; var df=Build.DEFS[t]; l_build.text=Game.txt("◄  %s  ►\n%s   |   %s\nMausrad wechseln   {rotate} drehen   {undo} zurücknehmen   {mark}: Teil übernehmen   {reload} ausbessern   {demolish} abreißen   {inv} Baumenü%s"%[df.name,Build.cost_text(df.cost),df.info,"\n"+p.ghost_msg if p.ghost_msg!="" else ""]); var ls:=p.looked(); if ls and ls.type!="sack" and ls.hp<Build.DEFS[ls.type].hp: l_build.text+="\n%s beschädigt: %d %%"%[Build.DEFS[ls.type].name,roundi(100.0*ls.hp/Build.DEFS[ls.type].hp)]; l_build.add_theme_color_override("font_color",DIM if p.ghost_ok else Color(1.0,0.6,0.5))
func _ping()->String:
	if multiplayer.is_server(): return ""
	var e:=multiplayer.multiplayer_peer as ENetMultiplayerPeer; var q:=e.get_peer(1) if e else null; return "   Ping %d ms"%roundi(q.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if q else ""
func _goals(p:Player)->String:
	var has_f:=false; var o:=""; for s in World.structs.values(): if s.type=="foundation": has_f=true
	var g:=World.story.goals(); if World.story.trip.away(): for x in g: o+=("✓ " if x[1] else "○ ")+x[0]+"\n"
	if World.story.trip.away(): return o
	if World.day<3 and not has_f: g.append(["Eigene Basis bauen ({build})",false])
	if World.day<4 and p.insul()<5: g.append(["Warme Kleidung nähen (Werkbank)",false])
	for x in g: o+=("✓ " if x[1] else "○ ")+x[0]+"\n"
	return o+"Tagebuch: {journal}" if World.story.state.get("heard",0)>0 else o
# ---------- Fenster ----------
func _unhandled_input(e:InputEvent)->void:
	if World.local==null: return
	if mode=="photo":
		if e.is_action_pressed("menu") or e.is_action_pressed("photo"): close()
		else: photo.input(e)
		get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("menu"):
		if mode!="": close()
		else: open_menu()
	elif e.is_action_pressed("hide"): hidden=not hidden
	elif e.is_action_pressed("photo") and mode=="": photo.start()
	elif e.is_action_pressed("chat") and mode=="" and World.players.size()>1: _lock("chat"); chat_e.text=""; chat_e.visible=true; chat_e.grab_focus()
	elif e.is_action_pressed("use") and mode in ["inv","map"]: close()
	elif e.is_action_pressed("map"):
		var tr=World.story.get("trip"); if mode in ["","map"]: if tr and tr.away(): msg("Die Karte zeigt nur das Tal.",3)
		else: karte.toggle()
	elif e.is_action_pressed("inv"):
		if mode!="": close()
		elif World.local.build_i>=0: World.local.set_build(-1); parts.toggle()
		else: open_inv(false)
	else: return
	get_viewport().set_input_as_handled()
func close()->void:
	mode=""; chat_e.visible=false; chat_e.release_focus(); get_tree().paused=false; inv.shut(); panel.visible=false; World.local.lock=false; Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
## Allein haelt das Spiel an, solange Menue, Karte oder Tagebuch offen sind
var auto_pause:=not Game.args.has("test")
func _lock(m:String)->void:
	mode=m; if auto_pause and Game.cfg.pause and World.players.size()==1 and multiplayer.is_server() and m in ["menu","map","journal","note","sign","photo"]: get_tree().paused=true
	World.local.lock=true; World.local.release(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _open(m:String,title:String)->void:
	_lock(m); inv.shut()
	for c in pbox.get_children(): pbox.remove_child(c); c.queue_free()
	var t:=lab(30); t.add_theme_font_override("font",Ui.head); t.text=title; pbox.add_child(t); panel.visible=true; _center.call_deferred()
func _center()->void: panel.reset_size(); panel.position=(root.size-panel.size)/2
func btn(t:String,f:Callable,en:=true)->Button:
	var b:=Button.new(); b.text=Game.txt(t); b.disabled=not en; b.add_theme_font_size_override("font_size",16); b.focus_mode=Control.FOCUS_NONE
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
func open_inv(b:bool)->void: _window(); inv.show_open("",b)
func open_box(k:String)->void: if mode in ["","inv"]: _window(); inv.show_open(k,false)
func _window()->void: _lock("inv"); panel.visible=false
func box_changed(k:String)->void:
	if mode!="inv" or inv.box!=k: return
	if World.box(k).is_empty(): close()
	else: inv.refresh()
func bag_changed()->void: if inv: inv.refresh()
func show_name(t:String)->void: inv.show_name(t)
func open_menu()->void:
	_open("menu","Pause" if get_tree().paused else "Menü (das Spiel läuft weiter)")
	if multiplayer.is_server():
		var ips:=Game.local_ips(); var l:=lab(16); l.text="Mitspieler im selben Netzwerk oder VPN geben ein: %s\n%s"%["  oder  ".join(ips),"Über das Internet: "+Game.ext_ip if Game.ext_ip!="" else "Internet: Port %d (UDP) nicht automatisch geöffnet, siehe Anleitung"%Game.PORT]; pbox.add_child(l)
		var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",8); pbox.add_child(h); for q in ([["Internet-Adresse kopieren",Game.ext_ip]] if Game.ext_ip!="" else [])+Array(ips).slice(0,3).map(func(x:String)->Array: return [x+" kopieren",x]): h.add_child(btn(q[0],func()->void: DisplayServer.clipboard_set(q[1]); toast("Kopiert: "+q[1])))
		var g:=HBoxContainer.new(); g.add_theme_constant_override("separation",8); pbox.add_child(g); var gl:=lab(16); gl.text="Schwierigkeit"; g.add_child(gl); var ob:=OptionButton.new(); for x in World.LV: ob.add_item(x.name)
		var rb:=btn("Regeln ändern",func()->void: _open("rules","Eigene Regeln"); var ru:Dictionary=World.rules.duplicate(); Settings.rules(pbox,ru); pbox.add_child(btn("Übernehmen",func()->void: World.set_level(3,ru); close())))
		ob.selected=World.lvl; rb.visible=World.lvl==3; ob.item_selected.connect(func(i:int)->void: World.set_level(i,World.rules if World.rules.size() else Game.cfg.rules); rb.visible=i==3); g.add_child(ob); g.add_child(rb)
	else: var l:=lab(16); l.text="Schwierigkeit: %s"%World.lv().name; pbox.add_child(l)
	Settings.add(pbox)
	pbox.add_child(btn("Fotomodus ({photo})",func()->void: close(); photo.start())); pbox.add_child(btn("Weiter (Esc)",close)); pbox.add_child(btn("Speichern und zum Hauptmenü" if multiplayer.is_server() else "Zum Hauptmenü",func()->void: get_tree().paused=false; World.c_save_me.rpc_id(1,World.local.data()); await get_tree().create_timer(0.2).timeout; Game.leave()))
