class_name InvUI
extends Control
## Schnellleiste (immer sichtbar) und Inventarfenster: Kleidung, Rucksack, rechts Kiste oder Herstellung.
## Bedienung: ziehen oder anklicken und ablegen, Rechtsklick nimmt die halbe Menge, Umschalt+Klick schiebt schnell hinueber.
const S:=60.0
const LINE:=Color(0.62,0.68,0.70)
class Slot extends Control:
	var src:=""			# bag, box, eq
	var i:=0
	var key:=""			# bei eq: head, body, hands, feet
	var ui:InvUI
	func _init(u:InvUI,s:String,n:int,k:="")->void: ui=u; src=s; i=n; key=k; custom_minimum_size=Vector2(S,S); mouse_filter=Control.MOUSE_FILTER_IGNORE
	func item()->Dictionary:
		var p:=World.local; if p==null: return {}
		match src:
			"bag": return p.bag[i]
			"box": var a:=World.box(ui.box); return a[i] if i<a.size() else {}
		return {"id":"%s%d"%[key,p.cloth[key]],"n":1} if key!="head" or p.cloth[key]>0 else {}
	func _draw()->void:
		var p:=World.local; if p==null: return
		var hot:=src=="bag" and i<Bag.HOT; var on:=hot and i==p.sel; var hov:bool=ui.open and ui.hover==self
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.16,0.19,0.20,0.92) if hov else (Color(0.10,0.12,0.13,0.88) if on else Color(0.045,0.052,0.058,0.66 if hot else 0.9)))
		draw_rect(Rect2(Vector2(0.5,0.5),size-Vector2.ONE),Color(0.95,0.80,0.52,0.95) if on else Color(LINE,0.45 if hov else 0.26),false,2.0 if on else 1.0)
		if src=="bag" and p.fixed.has(i): draw_colored_polygon(PackedVector2Array([Vector2(size.x-13,1),Vector2(size.x-1,1),Vector2(size.x-1,13)]),Color(Ui.ACC,0.85))
		var it:=item(); var f:=ThemeDB.fallback_font
		if hot: draw_string(f,Vector2(5,14),str((i+1)%10),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(1,1,1,0.45))
		if it.is_empty(): return
		var n:int=it.n; if ui.held.get("slot")==self: n-=ui.held.n
		var ghost:=n<=0; draw_texture_rect(Bag.icon(it.id),Rect2(Vector2(4,4),size-Vector2(8,8)),false,Color(1,1,1,0.25 if ghost else 1.0))
		if n>1: var t:=str(n); var w:=f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x; draw_string_outline(f,Vector2(size.x-w-5,size.y-6),t,HORIZONTAL_ALIGNMENT_LEFT,-1,15,5,Color(0,0,0,0.85)); draw_string(f,Vector2(size.x-w-5,size.y-6),t,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(0.96,0.96,0.93))
var hud:Hud
var open:=false
var box:=""			# Schluessel der offenen Kiste, leer: Herstellung
var bench:=false
var slots:=[]		# alle bedienbaren Faecher
var hover:Slot
var held:={}		# {"slot":Slot,"n":int,"id":String}
var pressed:Slot
var want_wear:=""
var hotbar:HBoxContainer
var panel:PanelContainer
var right:VBoxContainer
var info:Label
var stats:Label
var name_l:Label
var name_t:=0.0
var cur:Control
func _init(h:Hud)->void: hud=h; mouse_filter=Control.MOUSE_FILTER_IGNORE
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hotbar=HBoxContainer.new(); hotbar.mouse_filter=Control.MOUSE_FILTER_IGNORE; hotbar.add_theme_constant_override("separation",5); add_child(hotbar)
	for i in Bag.HOT: var s:=Slot.new(self,"bag",i); hotbar.add_child(s); slots.append(s)
	var w:=S*10+45; hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); hotbar.offset_left=-w/2; hotbar.offset_right=w/2; hotbar.offset_top=-S-22; hotbar.offset_bottom=-22
	name_l=hud.lab(17); name_l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; add_child(name_l); name_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); name_l.offset_left=-300; name_l.offset_right=300; name_l.offset_top=-S-52; name_l.offset_bottom=-S-28
	panel=PanelContainer.new(); panel.add_theme_stylebox_override("panel",Ui.window(24)); panel.visible=false; add_child(panel)
	var all:=VBoxContainer.new(); all.add_theme_constant_override("separation",14); panel.add_child(all); var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",30); all.add_child(h)
	var e:=_col(h,"Kleidung"); e.custom_minimum_size.x=190
	for k in Game.SLOTS:
		var r:=HBoxContainer.new(); r.add_theme_constant_override("separation",10); var s:=Slot.new(self,"eq",0,k); slots.append(s); r.add_child(s); var l:=hud.lab(14,Color(0.7,0.73,0.73)); l.name="L"; l.size_flags_vertical=Control.SIZE_SHRINK_CENTER; r.add_child(l); s.set_meta("l",l); e.add_child(r)
	stats=hud.lab(14); e.add_child(stats); set_process_input(true)
	var b:=_col(h,"Rucksack"); b.add_child(_grid("bag",Bag.HOT,Bag.SIZE,6)); var hb:=HBoxContainer.new(); hb.add_theme_constant_override("separation",8); b.add_child(hb); hb.add_child(hud.btn("Sortieren",_sort)); hb.add_child(hud.btn("Auffüllen ({fill})",func()->void: World.local.fill())); hb.add_child(hud.btn("Einlagern ({stash})",func()->void: World.local.stash()))
	right=_col(h,""); right.custom_minimum_size.x=S*5+20
	info=hud.lab(14,Color(0.7,0.73,0.73)); all.add_child(info)
	cur=Control.new(); cur.mouse_filter=Control.MOUSE_FILTER_IGNORE; cur.z_index=10; add_child(cur); cur.draw.connect(_draw_cur)
func _col(p:Container,t:String)->VBoxContainer:
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); p.add_child(v); if t!="": var l:=hud.lab(22); l.text=t; v.add_child(l)
	return v
func _grid(src:String,a:int,b:int,cols:int)->GridContainer:
	var g:=GridContainer.new(); g.columns=cols; g.add_theme_constant_override("h_separation",5); g.add_theme_constant_override("v_separation",5)
	for i in range(a,b): var s:=Slot.new(self,src,i); g.add_child(s); slots.append(s)
	return g
func show_open(k:String,b:bool)->void:
	# Eine Werkbank in Reichweite zaehlt auch, wenn man nur das Inventar oeffnet
	open=true; box=k; bench=b or World.structs.values().any(func(s:Structure)->bool: return s.type=="bench" and s.position.distance_to(World.local.position)<5.0); held={}; panel.visible=true; name_t=0; _fill_right(); refresh()
func shut()->void:
	if open and get_viewport().gui_get_focus_owner(): get_viewport().gui_get_focus_owner().release_focus()
	open=false; panel.visible=false; held={}; hover=null; pressed=null; box=""; cur.queue_redraw(); refresh()
func refresh()->void:
	var p:=World.local; if p==null: return
	if held and (held.slot.item().get("id","")!=held.id or held.slot.item().n<held.n): held={}; cur.queue_redraw()
	if want_wear!="":
		var ww:=want_wear; want_wear=""; for i in p.bag.size(): if p.bag[i].get("id","")==ww: p.wear(i); break
	for s in slots: s.queue_redraw()
	if not open: return
	for s in slots: if s.src=="eq": s.get_meta("l").text="%s\n%s"%[Game.SLOTS[s.key],Game.CLOTHES[s.key][p.cloth[s.key]]]
	stats.text="\nWärmeschutz %s\nLeben %d   Nässe %d %%"%[("%.1f"%p.insul()).replace(".",","),p.hp,p.wet]
	if box=="": _fill_right()
	_center.call_deferred()
func _center()->void: panel.reset_size(); panel.position=((size-Vector2(0,S+40)-panel.size)/2).max(Vector2.ZERO)
func _fill_right()->void:
	for s in slots.duplicate(): if s.src=="box": slots.erase(s)
	hover=null; for c in right.get_children(): right.remove_child(c); c.queue_free()
	var p:=World.local; var l:=hud.lab(22); right.add_child(l)
	if box!="":
		l.text=_box_title(); right.add_child(_grid("box",0,Bag.BOX,5)); var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",8); right.add_child(h)
		h.add_child(hud.btn("Alles nehmen (R)",take_all)); h.add_child(hud.btn("Gleiches hinein",store_same)); h.add_child(hud.btn("Sortieren",func()->void: World.c_sort.rpc_id(1,box)))
		var id:=int(box.substr(1))
		if box.begins_with("s") and World.structs.has(id) and World.structs[id].type=="chest":
			l.text="Truhe"; var e:=LineEdit.new(); e.name="Name"; e.max_length=24; e.text=World.structs[id].label; e.placeholder_text="Truhe beschriften, z. B. Holz"; right.add_child(e); right.move_child(e,1)
			var send:=func()->void: if World.structs.has(id) and e.text.strip_edges()!=World.structs[id].label: World.c_label.rpc_id(1,id,e.text)
			e.text_submitted.connect(func(_t:String)->void: send.call(); e.release_focus()); e.focus_exited.connect(send)
		return
	l.text="Werkbank" if bench else "Herstellen"; recipes.clear()
	var rs:=[]
	for s in Game.SLOTS: var lv:int=p.cloth[s]; if lv<Game.CRAFT_CLOTH[s].size(): rs.append(["%s%d"%[s,lv+1],1,Game.CRAFT_CLOTH[s][lv],true,func()->void: p.cloth[s]+=1; p.bag_changed()])
	rs.append(["ammo",6,{"scrap":3},true,func()->void: p.put("ammo",6)]); rs.append(["bandage",1,{"cloth":2},false,func()->void: p.put("bandage",1)])
	for c in Game.CRAFT_MORE: if c[0]!="lure" or World.story.tapes.all(): rs.append([c[0],c[1],c[2],c[3],func()->void: p.put(c[0],c[1])])
	for r in rs:
		var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",10); var t:=TextureRect.new(); t.texture=Bag.icon(r[0]); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size=Vector2(42,42); h.add_child(t)
		var x:=hud.lab(14); x.text="%s%s\n%s"%["" if r[1]==1 else "%d "%r[1],Bag.title(r[0]),Build.cost_have(r[2],p)]; x.custom_minimum_size.x=205; h.add_child(x); var en:bool=p.has(r[2]) and (bench or not r[3])
		var idx:=recipes.size(); recipes.append(r); var b:=hud.btn("Herstellen",func()->void: pass,en); b.button_down.connect(func()->void: rep_i=idx; rep_id=r[0]; rep_t=0.45; craft(idx,5 if Input.is_key_pressed(KEY_SHIFT) else 1)); b.size_flags_vertical=Control.SIZE_SHRINK_CENTER; h.add_child(b); right.add_child(h)
	if not bench: var n:=hud.lab(13,Color(0.7,0.73,0.73)); n.text="Kleidung und Patronen nur an der Werkbank."; right.add_child(n)
var recipes:=[]		## was rechts gerade zur Wahl steht: [Gegenstand, Menge, Kosten, Werkbank noetig, Ausgabe]
var rep_i:=-1
var rep_id:=""
var rep_t:=0.0
## n-mal herstellen, soweit das Material reicht
func craft(i:int,n:int)->int:
	if i<0 or i>=recipes.size(): return 0
	var p:=World.local; var r:Array=recipes[i]; var done:=0; if r[3] and not bench: return 0
	if Bag.wear(r[0]): n=1
	var more:=0
	while done<n and p.has(r[2]):
		p.pay(r[2]); r[4].call(); done+=1; p.skill.up("hand",1.0)
		if r[0] in ["ammo","bandage","flare","molotov"] and randf()<p.skill.f("hand"): more+=2 if r[0]=="ammo" else 1
	if more>0: p.put(r[0],more); hud.toast("Geschickt gearbeitet: %d mehr"%more)
	if done>0: Sfx.ui("build",-12)
	return done
func _box_title()->String:
	var i:=int(box.substr(1))
	match box.left(1):
		"s": return "Truhe" if World.structs.has(i) and World.structs[i].type=="chest" else ("Vorräte von %s"%World.structs[i].label if World.structs.has(i) and World.structs[i].label!="" else "Beutel")
		"e": return "Erfrorener"
	return {"locker":"Schließfach","sack":"Rucksack im Schnee","vault":"Lagerkiste"}.get(World.loot_acts[i].get_meta("kind"),"Kiste")
func _sort()->void:
	var p:=World.local; var free:=range(Bag.HOT,Bag.SIZE).filter(func(i:int)->bool: return not p.fixed.has(i)); var b:=Bag.sorted(free.map(func(i:int)->Dictionary: return p.bag[i])); for k in free.size(): p.bag[free[k]]=b[k]
	p.bag_changed()
func take_all()->void:
	var a:=World.box(box); for i in a.size(): if a[i]: World.c_take.rpc_id(1,box,i,a[i].id,a[i].n,-1)
func store_same()->void:
	var p:=World.local; var d:=Bag.totals(World.box(box))
	for i in range(Bag.HOT,Bag.SIZE): if p.bag[i] and not p.fixed.has(i) and d.has(p.bag[i].id): _to_box(i,p.bag[i].n,-1)
	p.bag_changed()
func _to_box(f:int,n:int,to:int)->void:
	var p:=World.local; var id:String=p.bag[f].id; var g:=Bag.take_at(p.bag,f,n); World.c_put.rpc_id(1,box,to,id,g,f if p.bag[f].is_empty() else -1)
func show_name(t:String)->void: name_l.text=t; name_t=1.8
func _process(d:float)->void:
	name_t-=d; name_l.modulate.a=clampf(name_t*2,0,1) if not open else 0.0
	if not open: return
	if rep_i>=0:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): rep_i=-1
		else:
			rep_t-=d
			if rep_t<=0:
				rep_t=0.14; if rep_i>=recipes.size() or recipes[rep_i][0]!=rep_id or craft(rep_i,1)<1: rep_i=-1
	var h:=slot_at(get_global_mouse_position())
	if h!=hover: hover=h; for s in slots: s.queue_redraw()
	var it:Dictionary=hover.item() if hover else {}
	if it.is_empty(): info.text="Ziehen oder anklicken: verschieben     Rechtsklick: halbe Menge     Umschalt+Klick: schnell verschieben     Mittlere Maustaste: Fach sperren"
	else: info.text=Game.txt(describe(it.id,hover.src=="eq"))
	cur.queue_redraw()
## Zeile unter dem Rucksack: was es ist, was es bringt, wie viel davon in nahen Truhen liegt
func describe(id:String,on:=false)->String:
	if not Game.INFO.has(id): return Game.CLOTHES[hover.key][0]
	var p:=World.local; var t:="%s     %s"%[Bag.title(id),Game.INFO[id][2]]; var w:=Bag.wear(id)
	if w:
		var a:float=Game.INSUL[w[0]][w[1]]; var b:float=Game.INSUL[w[0]][p.cloth[w[0]]]; t="%s     Wärmeschutz %s"%[Bag.title(id),("%.1f"%a).replace(".",",")]
		if not on: t+=", getragen %s (%s%s)     Rechtsklick zieht an"%[("%.1f"%b).replace(".",","),"+" if a>=b else "",("%.1f"%(a-b)).replace(".",",")]
	var n:=World.near_count(p.position,id); if n>0: t+="     In nahen Truhen: %d"%n
	return t
func _draw_cur()->void:
	if held.is_empty(): return
	var m:=cur.get_local_mouse_position(); cur.draw_texture_rect(Bag.icon(held.id),Rect2(m-Vector2(26,26),Vector2(52,52)),false)
	if held.n>1: var f:=ThemeDB.fallback_font; cur.draw_string_outline(f,m+Vector2(8,26),str(held.n),HORIZONTAL_ALIGNMENT_LEFT,-1,15,5,Color(0,0,0,0.85)); cur.draw_string(f,m+Vector2(8,26),str(held.n),HORIZONTAL_ALIGNMENT_LEFT,-1,15)
func slot_at(m:Vector2)->Slot:
	for s in slots: if s.is_visible_in_tree() and s.get_global_rect().grow(2).has_point(m): return s
	return null
func _input(e:InputEvent)->void:
	if not open: return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_MIDDLE:
		var q:=slot_at(e.position); if e.pressed and q and q.src=="bag":
			var fx:=World.local.fixed; if fx.has(q.i): fx.erase(q.i)
			else: fx[q.i]=true
			q.queue_redraw(); Sfx.ui("empty",-16)
		get_viewport().set_input_as_handled(); return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var s:=slot_at(e.position)
		if e.pressed and get_viewport().gui_get_focus_owner() is LineEdit: get_viewport().gui_get_focus_owner().release_focus()
		if s==null and held.is_empty(): return	# Knoepfe usw.
		if e.pressed: _press(s,e)
		else: _release(s,e)
		refresh(); cur.queue_redraw(); get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and not get_viewport().gui_get_focus_owner() is LineEdit:
		if e.is_action("stash"): World.local.stash(); get_viewport().set_input_as_handled()
		if e.is_action("fill"): World.local.fill(); get_viewport().set_input_as_handled()
		if e.is_action("reload") and box!="": take_all(); get_viewport().set_input_as_handled()
		for i in Bag.HOT:
			if e.is_action("slot%d"%i):
				if hover and hover.item() and held.is_empty(): held={"slot":hover,"id":hover.item().id,"n":hover.item().n}; drop_on(slots[i]); held={}; refresh()
				get_viewport().set_input_as_handled()
func _press(s:Slot,e:InputEventMouseButton)->void:
	var rightb:=e.button_index==MOUSE_BUTTON_RIGHT
	if held:
		if s==null:
			if not panel.get_global_rect().has_point(e.position):
				_throw()
			held={}
		elif s==held.slot: held={}
		elif rightb:
			# ein Stueck ablegen, der Rest bleibt am Mauszeiger
			var n:int=held.n; held.n=1; drop_on(s); held.n=n-1
			if n<=1: held={}
		else:
			drop_on(s); held={}
		return
	var it:=s.item(); pressed=null
	if it.is_empty() or not Game.INFO.has(it.id): return
	if e.shift_pressed: quick(s); return
	if rightb and s.src=="bag" and Bag.wear(it.id): World.local.wear(s.i); return
	held={"slot":s,"id":it.id,"n":ceili(it.n/2.0) if rightb else it.n}; pressed=s
func _release(s:Slot,e:InputEventMouseButton)->void:
	if held.is_empty() or pressed==null: return
	pressed_done(s,e)
func pressed_done(s:Slot,e:InputEventMouseButton)->void:
	if s==pressed: pressed=null; return		# nur angeklickt: bleibt am Mauszeiger
	pressed=null
	if s: drop_on(s)
	elif not panel.get_global_rect().has_point(e.position): _throw()
	held={}
func _throw()->void:
	var p:=World.local; var s:Slot=held.slot; var g:=0
	if s.src=="bag": g=Bag.take_at(p.bag,s.i,held.n)
	elif s.src=="eq": p.cloth[s.key]=0; g=1
	if g>0: World.c_drop.rpc_id(1,held.id,g,p.drop_pos()); p.bag_changed()
## Legt das Gehaltene in Fach t ab
func drop_on(t:Slot)->void:
	var p:=World.local; var s:Slot=held.slot; var n:int=held.n; var id:String=held.id; var there:=t.item()
	match s.src+">"+t.src:
		"bag>bag": Bag.move(p.bag,s.i,t.i,n); p.bag_changed()
		"bag>box": _to_box(s.i,n,t.i); p.bag_changed()
		"box>box": World.c_shift.rpc_id(1,box,s.i,t.i,id,n)
		"box>bag":
			if there and there.id!=id:
				if n==s.item().n: Bag.take_at(p.bag,t.i,there.n); World.c_put.rpc_id(1,box,s.i,there.id,there.n,t.i); p.bag_changed()
			else: World.c_take.rpc_id(1,box,s.i,id,n,t.i)
		"bag>eq": if Bag.wear(id) and Bag.wear(id)[0]==t.key: p.wear(s.i)
		"box>eq": if Bag.wear(id) and Bag.wear(id)[0]==t.key: want_wear=id; World.c_take.rpc_id(1,box,s.i,id,1,-1)
		"eq>bag":
			if there.is_empty(): p.take_off(s.key,t.i)
			elif Bag.wear(there.id) and Bag.wear(there.id)[0]==s.key: p.wear(t.i)
		"eq>box": p.cloth[s.key]=0; World.c_put.rpc_id(1,box,t.i,id,1,-1); p.bag_changed()
	if s.src!="box" and t.src!="box": Sfx.ui("pickup",-14)
func quick(s:Slot)->void:
	var p:=World.local; var it:=s.item()
	if s.src=="box": World.c_take.rpc_id(1,box,s.i,it.id,it.n,-1)
	elif s.src=="eq":
		for i in range(Bag.HOT,Bag.SIZE):
			if p.bag[i].is_empty(): p.take_off(s.key,i); return
	elif box!="": _to_box(s.i,it.n,-1); p.bag_changed()
	elif Bag.wear(it.id): p.wear(s.i)
	else:
		var g:=Bag.take_at(p.bag,s.i,it.n); var a:=0 if s.i>=Bag.HOT else Bag.HOT; var part:=p.bag.slice(a,Bag.HOT if a==0 else Bag.SIZE); var r:=Bag.add(part,it.id,g)
		for k in part.size(): p.bag[a+k]=part[k]
		if r>0: Bag.add(p.bag,it.id,r,s.i)
		p.bag_changed()
