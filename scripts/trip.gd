class_name Trip
extends Node3D
## Das Finale: Raupe fahren, Stationen am Pass, Hafen halten, Abfahrt, naechster Winter.
## Wer lenkt, rechnet die Fahrt und schickt sie den anderen (World.p_raupe). Alles andere entscheidet der Host.
const VMAX:=7.5
const HOLD:=270.0		## so lange braucht der Kessel der NORDSTERN
const HOLD_SOLO:=200.0
const WAVE:=36.0
const AVA_V:=7.0
const SEATS:=[Vector3(-0.5,0.62,-0.15),Vector3(0.5,0.62,-0.15),Vector3(-0.85,1.12,0.85),Vector3(0.85,1.12,0.85)]
const FRESH:={"trip":0,"hp":100.0,"rp":[],"cargo":0,"log":[false,false,false],"ice":0,"heat":0.0,"ava":0,"dig":0,"gate":false,"lines":[false,false],"hold":0.0,"wave":0,"ev":{},"seats":{},"aboard":[],"t":0.0,"kills":0,"downs":0}
const WAVES:=[["husk","husk"],["wolf","wolf","husk"],["howler","husk","husk"],["wolf","wolf","husk","howler"],["brute","husk","husk"],["wolf","husk","howler","husk","wolf"]]
const PORT_RADIO:=["NORDSTERN: Wir sehen eure Lichter! Ihr seid wirklich gekommen.","Der Kessel ist kalt. Wir brauchen ein paar Minuten, bis die Schraube dreht.","In der Lagerhalle steht eine Kiste für euch. Haltet den Kai, sie haben euch gehört."]
const STEAM_RADIO:=["NORDSTERN: Dampf ist da! Die Leinen sind festgefroren.","Schlagt beide Poller frei, dann kommt an Bord. Alle!"]
const END_RADIO2:=["Leinen los. Langsam voraus.","Unter Deck kocht Marta. Karl zeigt allen das Licht über dem Pass.","Ilse schläft zum ersten Mal seit Wochen durch.","Und irgendwo im Tal rauscht noch immer ein Funkgerät."]
const END_RADIO:=["Leinen los. Langsam voraus.","Hinter euch wird der Kai kleiner, und das Heulen auch.","Fünf Tage später seht ihr zum ersten Mal wieder grünes Land.","Und irgendwo im Tal rauscht noch immer ein Funkgerät."]
var S:Story
var pas:Passage
var x:=0.0
var z:=0.0
var ry:=0.0
var v:=0.0
var net_x:=0.0
var net_z:=0.0
var net_ry:=0.0
var ava_z:=999.0
var auto:=false			## Selbstfahrer fuer die Tests
var ask_t:=0.0
var send_t:=0.0
var push_t:=0.0
var tick_t:=0.0
var idle_t:=0.0
var seat_was:=-1
var hint_t:=0.0
var ending:=0.0
var spray:GPUParticles3D
var cam:Camera3D

func st()->Dictionary: return S.state
func away()->bool: return S.state.get("trip",0)>0
func raupe()->Raupe: return S.raupe
func driver()->int:
	for k in st().get("seats",{}): if st().seats[k]==0: return k
	return 0
func can_drive()->bool: var s:=st(); return s.trip in [1,2] and s.hp>0 and s.ice!=1 and s.dig==0
func can_line(i:int)->bool: var s:=st(); return s.trip==2 and s.hold<=0 and not s.lines[i]
func can_board()->bool: var s:=st(); return s.trip==2 and s.hold<=0 and not s.lines.has(false) and not s.aboard.has(multiplayer.get_unique_id())

# ---------- Alle: Karte, Fahrzeug, Mitfahren ----------
func refresh()->void:
	var s:=st()
	if s.trip>0 and pas==null:
		var ms:=Time.get_ticks_msec(); pas=Passage.new(); add_child(pas); pas.build(); S.ter.far=pas; if Game.args.has("test"): print("INFO Pass gebaut in %d ms"%(Time.get_ticks_msec()-ms))
		if s.rp.size()==3: put(s.rp[0],s.rp[1],s.rp[2])
		else: put(Passage.cx(0),0.0,Passage.dir(0))
	elif s.trip==0 and pas:
		S.ter.far=null; pas.queue_free(); pas=null; v=0.0; ava_z=999.0; ending=0.0; if cam: cam.queue_free(); cam=null
	if pas: pas.refresh(s)
func put(px:float,pz:float,r:float)->void: x=px; z=pz; ry=r; net_x=x; net_z=z; net_ry=ry; v=0.0; raupe().stand(S.ter,x,z,ry)
func net(by:int,px:float,pz:float,r:float,sp:float)->void:
	if by==driver() and pas and is_finite(px+pz+r+sp): net_x=px; net_z=pz; net_ry=r; v=clampf(sp,-VMAX,VMAX)
func _process(d:float)->void:
	if not World.running or World.local==null or S.state.is_empty(): return
	var s:=st(); var me:=multiplayer.get_unique_id(); var oldr:=ry; ask_t-=d; hint_t-=d
	for p in World.players.values(): p.seat=s.seats.get(p.pid,-1)
	if pas and s.trip<3:
		var ov:=v
		if driver()==me:
			_drive(d); send_t-=d; if send_t<=0: send_t=0.066; World.p_raupe.rpc(x,z,ry,v)
			net_x=x; net_z=z; net_ry=ry
		else:
			if driver()==0 or not can_drive(): v=0.0
			net_x-=sin(net_ry)*v*d; net_z-=cos(net_ry)*v*d; var k:=minf(1,d*8); x=lerpf(x,net_x,k); z=lerpf(z,net_z,k); ry=lerp_angle(ry,net_ry,k)
		if absf(v)>0.01 or absf(ov)>0.01 or absf(ry-oldr)>0.0001:
			var b:=raupe().basis; raupe().stand(S.ter,x,z,ry); raupe().basis=b.slerp(raupe().basis,minf(1,d*7)).orthonormalized(); var tn:=wrapf(ry-oldr,-PI,PI)*1.1; raupe().drive_tracks(-v*d-tn,-v*d+tn)
		_spray(absf(v)>1.5)
		if ava_z<900.0: ava_z-=AVA_V*d; pas.show_ava(ava_z); if ava_z<Passage.AVA_END-40.0: ava_z=999.0; pas.show_ava(999.0)
		if s.trip==2 and s.hold>0 and not World.is_host(): s.hold=maxf(0.0,s.hold-d)
	S.hum.pitch_scale=0.92+absf(v)*0.055; var on:bool=s.running and s.hp>0 and s.ice!=1 and s.dig==0; S.hum.stream_paused=not on
	var c:Structure=World.structs.get(s.cargo)
	if c: c.collision_layer=0; c.transform=raupe().transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.12,1.72))
	_ride(wrapf(ry-oldr,-PI,PI) if pas else 0.0); if ending>0: _end(d)
func _drive(d:float)->void:
	var i:=Vector2.ZERO; if not World.local.lock: i=Vector2(Input.get_axis("left","right"),Input.get_axis("back","fwd"))
	if auto: var t:=-13.0; i=Vector2(clampf(-wrapf(atan2(-(Passage.cx(z+t)-x),-t)-ry,-PI,PI)*3.0,-1,1),1)
	var tv:=(i.y*VMAX if i.y>0 else i.y*3.0) if can_drive() else 0.0; v=move_toward(v,tv,d*(2.6 if absf(tv)>absf(v) else 6.0)); if not can_drive(): return
	var o:=pas.pen(x,z,ry,st()); var nr:=ry-i.x*d*lerpf(0.42,0.75,clampf(absf(v)/4.0,0,1))*(-1.0 if v<-0.2 else 1.0)
	if pas.pen(x,z,nr,st())<=o+0.0005: ry=nr
	var nx:=x-sin(ry)*v*d; var nz:=z-cos(ry)*v*d; var pn:=pas.pen(nx,nz,ry,st())
	if pn<=o+0.0005: x=nx; z=nz
	else:
		if not st().gate and v>4.0 and absf(z-Passage.GATE_Z)<5.0 and ask_t<0: ask_t=0.5; World.c_story.rpc_id(1,"ram")
		if absf(v)>3.0: Sfx.at("hit",raupe().position,2,40,0.6)
		v*=0.2
func _spray(on:bool)->void:
	if spray==null:
		spray=GPUParticles3D.new(); var pm:=ParticleProcessMaterial.new(); pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents=Vector3(1.4,0.1,0.3); pm.direction=Vector3(0,0.6,1); pm.spread=28; pm.initial_velocity_min=1.2; pm.initial_velocity_max=3.2; pm.gravity=Vector3(0,-3.2,0); pm.scale_min=0.5; pm.scale_max=1.4; pm.color=Color(0.88,0.91,0.96,0.4); var q:=QuadMesh.new(); q.size=Vector2(0.6,0.6); q.material=Passage._puffm(); spray.process_material=pm; spray.draw_pass_1=q; spray.amount=40; spray.lifetime=1.1; spray.local_coords=false; spray.position=Vector3(0,0.3,1.9); spray.emitting=false; raupe().add_child(spray)
	if spray.emitting!=on: spray.emitting=on
func _ride(dr:float)->void:
	var p:=World.local
	if st().aboard.has(p.pid) and pas and st().trip==2 and p.position.y<Passage.SEA+4.6: p.position=Vector3(Passage.OX-1.0+st().aboard.find(p.pid)*1.2,Passage.SEA+5.6,Passage.QUAY-6.6); p.velocity=Vector3.ZERO
	if p.seat>=0:
		if p.downed: if ask_t<0: ask_t=1.0; World.c_story.rpc_id(1,"unseat"); return
		if seat_was<0: p.yaw=raupe().rotation.y; p.pitch=0.0; p.set_build(-1); hint_t=12.0; Sfx.ui("wood1",-10)
		p.yaw+=dr; p.velocity=Vector3.ZERO; p.position=raupe().transform*SEATS[p.seat]
		if st().trip==0 and p.seat==0 and Input.is_action_pressed("fwd") and not p.lock and ask_t<0: ask_t=2.0; World.c_story.rpc_id(1,"depart")
	elif seat_was>=0 and not p.downed and not st().aboard.has(p.pid): p.position=beside(1.0 if seat_was%2 else -1.0)
	if p.seat!=seat_was: p.vmr.visible=not p.seat in [0,1]
	seat_was=p.seat
func beside(sd:=0.0)->Vector3:
	if sd==0.0: sd=1.0 if randf()<0.5 else -1.0
	var best:=raupe().position+Vector3(0,3,0)
	for o in [Vector3(sd*2.4,0,0.2),Vector3(-sd*2.4,0,0.2),Vector3(0,0,3.9),Vector3(sd*2.4,0,-2.2)]:
		var q:Vector3=raupe().transform*o; q=S.ter.at(q.x,q.z,0.15); var pq:=PhysicsShapeQueryParameters3D.new(); var cp:=CapsuleShape3D.new(); cp.radius=0.3; cp.height=1.6; pq.shape=cp; pq.transform.origin=q+Vector3(0,1.05,0); pq.collision_mask=1
		if get_world_3d().direct_space_state.intersect_shape(pq,1).is_empty(): return q
	return best
## Text, waehrend man sitzt
func hint(p:Player)->String:
	if hint_t<0 and st().trip>0: return ""
	if st().trip==0: return "[W] Losfahren, wenn alle sitzen    [E] Aussteigen" if p.seat==0 else "Warten, bis alle sitzen    [E] Aussteigen"
	return "[W/S] fahren   [A/D] lenken   [E] Aussteigen" if p.seat==0 else "[E] Aussteigen"

# ---------- Beschriftungen am Fahrzeug ----------
func board_label()->String:
	if World.local.seat>=0 or st().trip>2: return ""
	return "Einsteigen (%s)"%(["Fahrersitz","Beifahrersitz","Ladefläche","Ladefläche","voll"][_free()])
func _free()->int:
	for i in 4: if not st().seats.values().has(i): return i
	return 4
func hood_label()->String:
	var s:=st(); if s.trip==0 or World.local.seat>=0: return ""
	if s.dig>0: return "Schnee wegschaufeln (noch %d)"%s.dig
	if s.ice==1: return "Motor freikratzen (%d %%), Feuer daneben hilft"%int(s.heat)
	if s.hp<90: return "Raupe flicken (%d %%, %s)"%[int(s.hp),"2 Schrott" if World.local.has({"scrap":2}) else "ohne Schrott mühsam"]
	return ""
func hood_use()->void:
	var s:=st(); var w:="dig" if s.dig>0 else ("scrape" if s.ice==1 else "fix"); var good:=true
	if w=="fix": good=World.local.has({"scrap":2}); if good: World.local.pay({"scrap":2})
	World.c_story.rpc_id(1,w,good); Sfx.ui("chop1" if w!="fix" else "build",-12)

# ---------- Host: Bitten ----------
func ask(w:String,a:Variant,by:int)->bool:
	var s:=st()
	match w:
		"seat":
			var f:=_free(); if s.running and s.heard>2 and s.trip<3 and f<4 and not s.seats.has(by): s.seats[by]=f; S.push("",null)
		"unseat": if s.seats.erase(by): S.push("",null)
		"depart":
			if s.trip!=0 or s.seats.get(by,-1)!=0: return true
			if World.players.values().any(func(p:Player)->bool: return not s.seats.has(p.pid)): World.s_msg.rpc("Abfahrt erst, wenn alle in der Raupe sitzen.",3); return true
			depart()
		"log": if a is int and a>=0 and a<3 and s.trip==1 and not s.log[a]: s.log[a]=true; World.s_give.rpc_id(by,{"wood":3}); World.s_sound.rpc("treefall",pas.at_.log); S.push("",null)
		"scrape": if s.ice==1: heat_up(16.0); S.push("",null)
		"dig": if s.dig>0: s.dig-=1; S.push("free" if s.dig==0 else "",null)
		"fix": if s.trip>0 and s.hp<100: s.hp=minf(100,s.hp+(34.0 if a==true else 9.0)); S.push("",null)
		"gate": if not s.gate and s.trip==1: s.gate=true; World.s_sound.rpc("door",pas.at_.gate); S.push("",null)
		"ram": if not s.gate and s.seats.get(by,-1)==0 and absf(z-Passage.GATE_Z)<12.0: s.gate=true; hurt(25.0); World.s_sound.rpc("treefall",pas.at_.gate); World.s_msg.rpc("Das Tor ist offen. Die Raupe hat etwas abbekommen.",4); S.push("",null)
		"line":
			if a is int and a>=0 and a<2 and can_line(a): s.lines[a]=true; World.s_sound.rpc("chop1",pas.at_["line%d"%a]); World.s_msg.rpc("Beide Leinen sind los. Alle an Bord!" if not s.lines.has(false) else "Eine Leine ist los.",5); S.push("",null)
		"board":
			if s.trip!=2 or s.hold>0 or s.lines.has(false) or s.aboard.has(by): return true
			s.seats.erase(by); s.aboard.append(by); var n:int=World.players.size()-s.aboard.size(); S.push("",null)
			if n<=0: _finish()
			else: World.s_msg.rpc("%s ist an Bord. Es fehlen noch %d."%[World.names.get(by,"?"),n],4)
		"downed": s.downs+=1
		"again": if by==1 and s.trip==3: _next_winter()
		_: return false
	return true
func left(id:int)->void:
	var s:=st(); s.seats.erase(id); s.aboard.erase(id); S.push("",null)
	if s.trip==2 and s.aboard.size()>0 and World.players.values().all(func(p:Player)->bool: return s.aboard.has(p.pid) or p.pid==id): _finish()
func depart()->void:
	var s:=st(); for id in World.enemies.keys(): World.s_egone.rpc(id)
	World.day+=1; World._new_day(); World.wx.hour=9.2; World.storm_left=0; World.wx.storm_t=0.3; World.wx.temp=-20.0; World.s_time.rpc(World.wx.hour,0.3,-20.0,World.day)
	s.trip=1; s.t=0.0; s.rp=[]; s.hp=100.0; S.push("depart",null)
func hurt(a:float)->void:
	var s:=st(); if s.trip==0 or s.hp<=0: return
	s.hp=maxf(0,s.hp-a); push_t=minf(push_t,0.3); if s.hp<=0: World.s_msg.rpc("Der Motor ist aus. Flickt die Raupe vorne an der Haube!",6)
func heat_up(a:float)->void:
	var s:=st(); s.heat+=a
	if s.heat>=100: s.ice=2; S.push("engine",null)
	elif s.heat>45 and not s.ev.has("ice2"): s.ev.ice2=true; _pack(["husk","husk"]+_extra("husk"),z,"Noch mehr Schritte im Schnee …")
func _extra(k:String)->Array:
	var a:=[]; for i in World.players.size()-1+st().winter: a.append(k)
	return a
## Schwierigkeit der Welt: weniger oder mehr Gegner, besondere Arten bleiben erhalten
static func sized(k:Array)->Array:
	var o:=k.duplicate(); var n:=maxi(1,roundi(k.size()*World.lv().num))
	while o.size()<n: o.append("husk")
	while o.size()>n:
		var i:=o.rfind("husk")
		if i>=0: o.remove_at(i)
		else: o.pop_back()
	return o
## Ab der dritten Welle kommt je weiterem Spieler noch einer dazu, allein bleibt es milder
func _more(n:int)->Array:
	var a:=[]; if n>=3: for i in World.players.size()-1: a.append(["wolf","husk"][(n+i)%2])
	return a
## Gegner links und rechts der Strasse, nach einer hoerbaren Ankuendigung
func _pack(k:Array,pz:float,t:String,wait:=4.0)->void:
	k=sized(k)
	var sd:=1.0 if randf()<0.5 else -1.0; World.s_msg.rpc(t,5); World.s_far.rpc(S.ter.at(Passage.cx(pz)+sd*30.0,pz)); await get_tree().create_timer(wait).timeout
	if not World.is_host() or st().trip!=1: return
	for i in k.size():
		if World.alive()>16: return
		var q:=pz+randf_range(-24,24); var w:=sd if k[i]!="wolf" or i%2 else -sd; var e:=World.spawn_enemy(Vector3(Passage.cx(q)+w*randf_range(13,19),0,q),Vector3.ZERO,k[i]); e.alert(raupe().position,999)

# ---------- Host: Takt ----------
func climate(d:float)->void:
	var s:=st(); var wx:=World.wx; tick_t-=d; if tick_t>0: return
	tick_t=1.0; if s.trip==1: wx.storm_t=lerpf(0.30,0.92,smoothstep(-120.0,-430.0,z))*(1.0-0.65*smoothstep(-500.0,-680.0,z))
	else: wx.storm_t=0.22
	wx.temp=lerpf(-20.0,-31.0,smoothstep(-60.0,-430.0,z))+(9.0*smoothstep(-650.0,-930.0,z))-2.0*s.winter; World.s_time.rpc(wx.hour,wx.storm_t,wx.temp,World.day)
func tick(d:float)->void:
	var s:=st(); push_t-=d
	if s.trip==0:
		if s.running and not World.structs.has(s.cargo): s.cargo=World.next_id; World.s_build.rpc({"id":s.cargo,"type":"chest","xf":raupe().transform,"items":[],"label":"Ladefläche"}); S.push("",null)
		return
	if s.trip==3 or pas==null: return
	s.t+=d; if push_t<=0: push_t=5.0; s.rp=[x,z,ry]; S.push("",null)
	for e in World.enemies.values():
		if e.dead: continue
		if s.trip==1 and e.position.z>z+95.0: World.s_egone.rpc(e.id); continue
		# ueberfahren
		if absf(v)>2.5:
			var l:Vector3=raupe().transform.affine_inverse()*e.position; if absf(l.x)<1.9 and absf(l.y)<2.0 and (l.z*signf(v)<-2.2 and l.z*signf(v)>-3.9):
				if e.kind=="brute": e.take(60.0,Vector3.ZERO,e.tgt); hurt(8.0); e.position+=raupe().basis*Vector3(signf(l.x)*2.2,0,0)
				else: e.take(45.0+absf(v)*14.0,-raupe().basis.z*2.0,e.tgt)
	if Game.args.has("nospawn") and not Game.args.has("story") and s.trip==1: _stations(d,false)
	elif s.trip==1: _stations(d,true)
	else: _port(d)
func _stations(d:float,foes:bool)->void:
	var s:=st(); var ev:Dictionary=s.ev
	if z<Passage.LOG_Z+48.0 and not ev.has("log"): ev.log=true; if foes: _pack(["wolf","wolf"]+_extra("wolf"),Passage.LOG_Z,"Umgestürzte Bäume versperren die Straße. Und da heult etwas.",7.0)
	if z<Passage.ICE_Z and s.ice==0: s.ice=1; S.push("frozen",null); if foes: _pack(["howler","husk"]+_extra("husk"),z,"Der Motor friert ein! Kratzt ihn frei oder macht Feuer daneben.",9.0)
	if s.ice==1 and World.fire_near(raupe().position+Vector3(0,0.5,0),7.0)!=Vector3.ZERO: heat_up(6.0*d); push_t=minf(push_t,1.0)
	if z<Passage.AVA_Z and s.ava==0: s.ava=1; S.push("ava",z+46.0)
	if s.ava==1:
		for p in World.players.values(): if p.seat<0 and not p.downed and p.position.z>ava_z-2.0 and p.position.z<ava_z+14.0 and not ev.has("hit%d"%p.pid): ev["hit%d"%p.pid]=true; World.s_hurt.rpc_id(p.pid,45.0,Vector3(p.position.x,p.position.y,ava_z+5.0))
		if z>ava_z-5.0 and z>Passage.AVA_END: s.ava=2; s.dig=4; s.hp=maxf(10.0,s.hp-30.0); S.push("buried",null)
		elif z<Passage.AVA_END or ava_z>900.0: s.ava=2; S.push("safe2",null)
	if z<Passage.GATE_Z+70.0 and not ev.has("gate"): ev.gate=true; if foes: _pack(["brute"]+_extra("husk")+(["husk"] if World.players.size()>1 else []),Passage.GATE_Z+16.0,"Das Hafentor. Davor bewegt sich etwas Großes im Eispanzer. Feuer hilft.",3.0)
	if z<Passage.PORT_Z:
		s.trip=2; s.hold=HOLD if World.players.size()>1 else HOLD_SOLO; s.wave=0; ev.full=s.hold; for i in 3: s.log[i]=true
		World.s_build.rpc({"id":World.next_id,"type":"chest","xf":Transform3D(Basis(Vector3.UP,PI/2),pas.at_.hall),"items":{"ammo":30,"wood":24,"scrap":12,"bandage":3,"food":3,"molotov":3,"flare":2},"label":"Für euch. NORDSTERN"}); S.push("port",null)
## Der Kessel heizt nur, solange jemand am Kai steht: weglaufen und abwarten zaehlt nicht
func at_quay(p:Player)->bool: return absf(p.position.x-Passage.OX)<70.0 and p.position.z<Passage.PORT_Z+30.0 and p.position.z>Passage.QUAY-45.0
func _port(d:float)->void:
	var s:=st()
	if s.hold>0:
		if World.players.values().any(func(p:Player)->bool: return not p.downed and at_quay(p)): s.hold-=d
		if int((s.ev.get("full",HOLD)-s.hold)/WAVE)>=s.wave and s.hold>12.0: s.wave+=1; _wave(WAVES[mini(s.wave-1,WAVES.size()-1)]+_extra("husk")+_more(s.wave))
		if s.hold<=0: s.hold=0.0; S.push("steam",null); _wave(["wolf","husk","husk"]+_extra("husk")); idle_t=40.0
	else:
		idle_t-=d; if idle_t<=0: idle_t=40.0; _wave(["husk","wolf"]+_extra("husk"))
func _wave(k:Array)->void:
	k=sized(k)
	if Game.args.has("nospawn") and not Game.args.has("story"): return
	var i:=randi()%3; var o:Vector3=[Vector3(Passage.OX,0,-930),Vector3(Passage.OX-66.0,0,-972),Vector3(Passage.OX+66.0,0,-978)][i]
	World.s_msg.rpc("Sie kommen %s."%["durch das Tor","vom Westhang","vom Osthang"][i],6); World.s_far.rpc(S.ter.at(o.x,o.z)); await get_tree().create_timer(5.0).timeout
	if not World.is_host() or st().trip!=2: return
	for t in k:
		if World.alive()>18: return
		var e:=World.spawn_enemy(o+Vector3(randf_range(-5,5),0,randf_range(-5,5)),Vector3.ZERO,t); var ps:=World.players.values(); e.alert(ps[randi()%ps.size()].position,999)
func _finish()->void:
	var s:=st(); s.trip=3; for id in World.enemies.keys(): World.s_egone.rpc(id)
	S.push("end",{"day":World.day,"kills":s.kills,"downs":s.downs,"t":s.t,"winter":s.winter,"saved":S.rescue.saved()})

# ---------- Alle: Ereignisse ----------
func event(ev:String,a:Variant)->void:
	var hud:=World.hud
	match ev:
		"depart": hud.fade(1.6); hud.msg("Der Pass nach Kaltenfjord. Folgt den Stangen am Straßenrand.",7); Sfx.ui("power",-12,0.6)
		"frozen": Sfx.at("breaker",raupe().position,0,40,0.6)
		"ava": ava_z=a; Sfx.at("treefall",S.ter.at(Passage.cx(a),a),4,220,0.5); hud.msg("LAWINE! Gebt Gas!",6)
		"buried": ava_z=999.0; pas.show_ava(999.0); v=0.0; hud.fade(1.2,Color(0.85,0.88,0.93)); hud.msg("Verschüttet. Steigt aus und schaufelt die Haube frei.",7)
		"safe2": hud.msg("Geschafft. Die Lawine bleibt hinter euch.",5)
		"free": hud.msg("Die Raupe ist frei.",4)
		"port": Sfx.at("horn",pas.at_.ship,8,320); S.journal.say(PORT_RADIO)
		"steam": Sfx.at("horn",pas.at_.ship,8,320); S.journal.say(STEAM_RADIO)
		"end": ending=0.001; S.journal.stats=a; hud.fade(2.0); Sfx.at("horn",pas.at_.ship,8,320); S.journal.say(Heart.END if S.heart.on() else Dawn.END if S.dawn.on() else END_RADIO2 if S.rescue.on() and S.rescue.saved()==3 else END_RADIO)
		"home":
			var p:=World.local; hud.close(); hud.root.visible=true; p.cam.current=true; p.vmr.visible=true; p.position=World.spawn_pos(); p.velocity=Vector3.ZERO; p.hp=100; p.body=37.0; p.downed=false; p.wet=0; seat_was=-1; hud.fade(2.5); hud.msg("Ein neuer Winter. Eure Basis steht noch, und das Funkgerät rauscht wieder.",9)
## Schlussbild: Das Schiff legt ab, danach die Uebersicht
func _end(d:float)->void:
	if pas==null: return
	var t0:=ending; ending+=d; var p:=World.local; p.lock=true; p.velocity=Vector3.ZERO
	if cam==null: cam=Camera3D.new(); cam.far=900; cam.fov=52; add_child(cam); cam.current=true; p.vmr.visible=false; pas.gang.visible=false
	pas.ship.position.x=Passage.OX+pow(ending,1.7)*0.16; p.position=pas.ship.position+Vector3(-1.0,6.3,6.4)
	cam.position=Vector3(Passage.OX-58.0+ending*0.35,11.0+ending*0.12,Passage.QUAY+26.0); cam.look_at(pas.ship.position+Vector3(4,8,0))
	p.vmr.visible=false; World.hud.root.visible=false
	if ending>=19.0 and (t0<19.0 or World.hud.mode==""): S.journal.finale()
func _next_winter()->void:
	var old:=st().duplicate(true); var keep:=Bag.empty(Bag.BOX)
	if World.structs.has(old.cargo): keep=World.structs[old.cargo].items.duplicate(true)
	for id in World.structs.keys(): if id==old.cargo or World.structs[id].position.x>1000.0: World.s_remove.rpc(id)
	for id in World.enemies.keys(): World.s_egone.rpc(id)
	S.state=Story.fresh(); var s:=S.state; s.seed=randi_range(1,999999); s.winter=old.winter+1; s.notes=old.notes; s.tapes=old.tapes; for k in ["coins","jobs","ups","dog","chron","omenlast"]: s[k]=old[k]
	s.leg.done=old.leg.done; s.leg.n=old.leg.n; s.leg.day=World.day
	s.spot=S.pick_spot(); S.boss_id=0
	# Die Raupe ist repariert und braucht nur Diesel, Tresor und Silo stehen offen
	for k in Story.PARTS: s.parts[k]=true; s.inst[k]=true
	s.safe=true; s.silo=true; s.map=true; s.boss=2; if S.rescue.on(): S.rescue.choose()
	World.pz={"gate":0.0,"gate_open":false,"cr":[false,false],"pattern":0,"brk":0,"show":false,"powered":false,"alarm":0.0}; World.new_pattern(); World._pz()
	for i in World.looted.keys(): if not World.kept.has(i): World.s_looted.rpc(i,false)
	World.orte.next_winter()
	World.day+=1; World._new_day(); World.wx.hour=8.6; World.storm_in=540.0; World.storm_left=0.0; World.warned=false; World.night_wave=false; World.wx.storm_t=0.0; World.s_time.rpc(8.6,0.0,-14.0,World.day)
	S.push("home",null); var o:=S.ter.at(0.6,24.6,0.05)
	if not Bag.is_empty(keep): World._sack(keep,o+Vector3(1.2,0,0),"Ladefläche")
	var g:=Bag.empty(Bag.BOX); for e in [["ammo",40],["steel",8],["bandage",5],["molotov",4],["flare",4],["food",6]]: Bag.add(g,e[0],e[1])
	World._sack(g,o,"Dank der NORDSTERN")
