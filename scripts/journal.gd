class_name Journal
extends CanvasLayer
## Tagebuch (J), Zettel, Funksprueche als Untertitel und das Zahlenschloss
var hud:Hud
var panel:PanelContainer
var box:VBoxContainer
var sub:PanelContainer
var sub_l:Label
var queue:=[]
var sub_t:=0.0
var tab:=0
var page:=""
var digits:=[0,0,0,0]
var note_id:=""
var stats:={}
func _init(h:Hud)->void: hud=h; layer=6
func _ready()->void:
	panel=PanelContainer.new(); panel.add_theme_stylebox_override("panel",Ui.window(26)); panel.visible=false; add_child(panel); box=VBoxContainer.new(); box.add_theme_constant_override("separation",12); panel.add_child(box)
	sub=PanelContainer.new(); sub.add_theme_stylebox_override("panel",Hud.style(Color(0.03,0.035,0.04,0.72),14)); sub.visible=false; sub.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(sub)
	sub_l=hud.lab(20,Color(0.88,0.91,0.84)); sub_l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; sub_l.custom_minimum_size.x=820; sub_l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; sub.add_child(sub_l)
## Funkspruch: jede Zeile bleibt so lange stehen, wie man zum Lesen braucht
func say(lines:Array)->void: queue=lines.duplicate(); sub_t=0.0
func _process(d:float)->void:
	if panel.visible and not hud.mode in ["journal","note","code","end"]: panel.visible=false
	sub_t-=d
	if sub_t<=0:
		if queue.is_empty(): sub.visible=false
		else:
			var t:String=Game.txt(queue.pop_front()); sub_l.text=t; sub_t=2.2+t.length()*0.055; sub.visible=true; sub.reset_size(); Sfx.ui("radio",-14,randf_range(0.95,1.05))
	if sub.visible: var v:=get_viewport().get_visible_rect().size; sub.position=Vector2((v.x-sub.size.x)/2,v.y-285)
func _unhandled_input(e:InputEvent)->void:
	if World.local==null: return
	if e.is_action_pressed("journal"):
		if hud.mode=="journal": hud.close()
		elif hud.mode in ["","note"]: open()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("use") and hud.mode in ["journal","note"]: hud.close(); get_viewport().set_input_as_handled()
func _start(mode:String,title:String)->void:
	page=""; if hud.mode!="" : hud.close()
	hud._lock(mode); for c in box.get_children(): box.remove_child(c); c.queue_free()
	var t:=hud.lab(30); t.add_theme_font_override("font",Ui.head); t.text=title; box.add_child(t); panel.visible=true; _center.call_deferred()
func _center()->void: panel.reset_size(); panel.position=(get_viewport().get_visible_rect().size-panel.size)/2
func _text(t:String,sz:=17,w:=620,c:=Hud.DIM)->Label: var l:=hud.lab(sz,c); l.text=Game.txt(t); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x=w; return l
func open()->void:
	_start("journal","Tagebuch"); var s:=World.story; var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",36); box.add_child(h)
	var a:=VBoxContainer.new(); a.add_theme_constant_override("separation",8); h.add_child(a); a.add_child(_text("Ziele",20,430))
	for g in s.goals(true): a.add_child(_text(("✓  " if g[1] else "○  ")+g[0],16,430,Color(0.58,0.64,0.60) if g[1] else Hud.DIM))
	if s.open_locks().size():
		a.add_child(_text("Verschlossen",20,430))
		for l in s.open_locks(): a.add_child(_text("•  "+l,16,430,Color(0.95,0.80,0.52)))
	var b:=VBoxContainer.new(); b.add_theme_constant_override("separation",8); h.add_child(b); b.add_child(_text("Gefunden und gehört",20,560)); var sc:=ScrollContainer.new(); sc.custom_minimum_size=Vector2(590,470); sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; b.add_child(sc); var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",14); sc.add_child(v)
	var ns:=s.entries(); if ns.is_empty(): v.add_child(_text("Noch nichts. In der Hütte rauscht ein Funkgerät.",16,560))
	for n in ns: v.add_child(_text(n[0],17,560,Color(0.95,0.80,0.52))); v.add_child(_text(n[1],15,560))
	var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",12); box.add_child(r); r.add_child(hud.btn("Fertigkeiten",skills)); r.add_child(hud.btn("Chronik",chron)); if s.state.omen.opts.size(): r.add_child(hud.btn("Zeichen des Winters"+("  (offen)" if s.omen.open() else ""),omen))
	r.add_child(hud.btn("Schließen (J)",hud.close))
## Zweite Seite: was man schon gut kann
func skills()->void:
	_start("journal","Fertigkeiten"); var sk:=World.local.skill; box.add_child(_text("Was ihr oft tut, geht euch leichter von der Hand. Jeder hat seine eigenen Stufen, und sie bleiben auch nach dem Tod.",15,760))
	for k in Skills.DEFS:
		var l:=sk.lvl(k); var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",18); box.add_child(h)
		var a:=VBoxContainer.new(); a.add_theme_constant_override("separation",0); h.add_child(a); a.add_child(_text(Skills.DEFS[k][0],19,230,Color(0.93,0.91,0.86))); a.add_child(_text(Skills.DEFS[k][1],13,230,Color(0.58,0.64,0.60)))
		var n:=_text(str(l),26,34,Color(0.95,0.80,0.52)); n.add_theme_font_override("font",Ui.head); n.size_flags_vertical=Control.SIZE_SHRINK_CENTER; h.add_child(n)
		var b:=hud.bar(Color(0.95,0.80,0.52)); b.min_value=0; b.max_value=1; b.step=0.001; b.value=sk.part(k); b.custom_minimum_size.x=150; h.add_child(b)
		var e:=_text(Skills.effect(k,l) if l>0 else "Noch keine Übung",14,340); e.size_flags_vertical=Control.SIZE_SHRINK_CENTER; h.add_child(e)
	var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",12); box.add_child(r); r.add_child(hud.btn("Zurück zum Tagebuch",open)); r.add_child(hud.btn("Schließen (J)",hud.close))
## Dritte Seite: Errungenschaften und die wichtigsten Tage
func chron()->void:
	_start("journal","Chronik"); page="chron"; var c:=World.story.chron; var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",30); box.add_child(h)
	var a:=_col(h,"Errungenschaften: %d von %d"%[c.st().ach.size(),Chron.DEFS.size()],640); var ids:=Chron.DEFS.keys(); ids.sort_custom(func(x:String,y:String)->bool: return _near(c,x)>_near(c,y))
	for id in ids:
		var d:Array=Chron.DEFS[id]; var on:=c.has(id); var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",14); a.add_child(r)
		var l:=VBoxContainer.new(); l.add_theme_constant_override("separation",0); r.add_child(l); l.add_child(_text(d[0],17,400,Color(0.95,0.80,0.52) if on else Color(0.93,0.91,0.86))); l.add_child(_text(d[1],13,400,Color(0.58,0.64,0.60)))
		var e:=_text("Tag %d"%c.st().ach[id] if on else "%d / %d\n%d %s"%[c.n(d[2]),d[3],d[4],"Marke" if d[4]==1 else "Marken"],14,130,Color(0.95,0.80,0.52) if on else Hud.DIM); e.size_flags_vertical=Control.SIZE_SHRINK_CENTER; r.add_child(e)
	var b:=_col(h,"Unsere Geschichte",400); var g:Array=c.st().log
	if g.is_empty(): b.add_child(_text("Noch leer. Das ändert sich schnell.",15,370))
	for i in range(g.size()-1,-1,-1): b.add_child(_text("Tag %d: %s"%g[i],15,370))
	_foot()
func _near(c:Chron,id:String)->float: return -1.0 if c.has(id) else minf(0.99,float(c.n(Chron.DEFS[id][2]))/Chron.DEFS[id][3])
func _col(h:Control,t:String,w:int)->VBoxContainer:
	var o:=VBoxContainer.new(); o.add_theme_constant_override("separation",8); h.add_child(o); o.add_child(_text(t,20,w-30)); var sc:=ScrollContainer.new(); sc.custom_minimum_size=Vector2(w,480); sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; o.add_child(sc); var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); sc.add_child(v); return v
func _foot()->void:
	var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",12); box.add_child(r); r.add_child(hud.btn("Zurück zum Tagebuch",open)); r.add_child(hud.btn("Schließen (J)",hud.close))
## Vierte Seite: Zeichen des Winters, einer waehlt fuer alle
func omen()->void:
	_start("journal","Zeichen des Winters"); page="omen"; var o:=World.story.omen; var s:=o.st(); box.add_child(_text("Drei Vorhersagen, eine davon wird wahr. Einer wählt für alle, und sie gilt, bis ihr mit der Raupe aufbrecht. Sprecht euch ab." if o.open() else "Dieser Winter steht fest. Nach der Abfahrt liegen drei neue Zeichen bereit.",15,900))
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",16); box.add_child(h)
	for k in s.opts:
		var d:Array=Omen.DEFS[k]; var on:bool=s.k==k; var pc:=PanelContainer.new(); pc.add_theme_stylebox_override("panel",Hud.style(Color(0.17,0.14,0.08,0.9) if on else Color(0.08,0.09,0.10,0.85),18)); h.add_child(pc); var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",12); pc.add_child(v)
		var t:=_text(d[0],24,260,Color(0.95,0.80,0.52)); t.add_theme_font_override("font",Ui.head); v.add_child(t); var x:=_text("Gut: "+d[1],16,260,Color(0.72,0.86,0.70)); x.custom_minimum_size.y=70; v.add_child(x); var y:=_text("Haken: "+d[2],16,260,Color(0.92,0.62,0.52)); y.custom_minimum_size.y=70; v.add_child(y)
		if o.open(): v.add_child(hud.btn("So soll es werden",func()->void: World.c_story.rpc_id(1,"omen",k)))
		else: v.add_child(_text("Gilt in diesem Winter" if on else "",16,260,Color(0.95,0.80,0.52)))
	_foot()
func note(title:String,t:String)->void: _start("note",title); box.add_child(_text(t,18)); box.add_child(hud.btn("Weglegen (E)",hud.close)); Sfx.ui("pickup",-12)
func code(title:String)->void:
	_start("code",title); var h:=HBoxContainer.new(); h.alignment=BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation",14); box.add_child(h)
	for i in 4:
		var v:=VBoxContainer.new(); h.add_child(v); var l:=hud.lab(46,Color(0.95,0.93,0.88)); l.add_theme_font_override("font",Ui.head); l.text=str(digits[i]); l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x=64
		for st in [1,-1]:
			var b:=hud.btn("▲" if st>0 else "▼",func()->void: digits[i]=posmod(digits[i]+st,10); l.text=str(digits[i]); Sfx.ui("empty",-16))
			if st<0: v.add_child(l)
			v.add_child(b)
	box.add_child(_text("Vier Ziffern. Wer hier rät, macht Lärm.",15,360)); var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",12); box.add_child(r)
	r.add_child(hud.btn("Griff drehen",func()->void: World.c_story.rpc_id(1,"code","%d%d%d%d"%digits); hud.close())); r.add_child(hud.btn("Zurück (Esc)",hud.close))
## Uebersicht nach der Abfahrt
func finale()->void:
	_start("end","Der letzte Eisbrecher"); var s:=stats; box.add_child(_text("Ihr seid an Bord der NORDSTERN. Tag %d%s."%[s.get("day",1),"" if s.get("winter",0)==0 else ", Winter %d"%(s.winter+1)],20,560))
	box.add_child(_text("Fahrt über den Pass und Kampf um den Kai: %d Minuten\nBesiegte Gegner: %d\nZu Boden gegangen: %d-mal%s"%[ceili(s.get("t",0)/60.0),s.get("kills",0),s.get("downs",0),"" if s.get("winter",0)==0 else (["","\nGerettet: %d von 3"%s.get("saved",0),"\nDer Ton im See ist verstummt."][s.winter%3] if s.winter%3 else "\nDie Heimkehrer haben ihren Weg gefunden.")],17,560))
	box.add_child(_text("Im nächsten Winter kommt ihr zurück, denn da draußen sind noch andere. Eure Basis und eure Sachen bleiben. Es wird kälter, und es werden mehr.",16,560))
	if multiplayer.is_server(): box.add_child(hud.btn("In den nächsten Winter",func()->void: World.c_story.rpc_id(1,"again")))
	else: box.add_child(_text("Der Host startet den nächsten Winter.",15,560))
