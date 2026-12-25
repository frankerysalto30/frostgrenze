extends Node
## Einstellungen, Namen, Gegenstaende, Verbindungsaufbau
const PORT:=24555
const MAXP:=4
const ITEMS:={"wood":"Holz","scrap":"Schrott","cloth":"Stoff","ammo":"Patronen","food":"Konserven","bandage":"Verbände","steel":"Stahl","axe":"Axt","rifle":"Gewehr"}
## Alle Gegenstaende: [Name, Stapelgroesse, Hinweis]
const INFO:={"wood":["Holz",50,"Zum Bauen und als Brennstoff"],"scrap":["Schrott",50,"Für Ofen, Werkbank und Patronen"],"cloth":["Stoff",50,"Für Kleidung und Verbände"],"ammo":["Patronen",60,"Munition für das Gewehr"],"food":["Konserve",10,"In der Hand mit Linksklick essen, oder G"],"bandage":["Verband",10,"In der Hand mit Linksklick anlegen, oder H"],
	"rifle":["Gewehr",1,"Laut. Lockt die Erfrorenen an"],"axe":["Axt",1,"Zum Bäumefällen und für den Nahkampf"],
	"head1":["Wollmütze",1,"Kleidung"],"head2":["Fellmütze",1,"Kleidung"],"body1":["Gefütterte Jacke",1,"Kleidung"],"body2":["Winterparka",1,"Kleidung"],"body3":["Polar-Parka",1,"Kleidung"],"hands1":["Wollhandschuhe",1,"Kleidung"],"hands2":["Fellfäustlinge",1,"Kleidung"],"feet1":["Gefütterte Stiefel",1,"Kleidung"],"feet2":["Schneestiefel",1,"Kleidung"],
	"meat":["Rohes Fleisch",10,"In die Hand nehmen und am brennenden Feuer braten"],"meal":["Gebratenes Fleisch",10,"Wärmt 5 Minuten lang von innen"],"fish":["Fisch",10,"In die Hand nehmen und am brennenden Feuer braten"],"thermos":["Thermoskanne, heißer Tee",1,"Linksklick: +1,5 °C und 4 Minuten lang weniger frieren"],"thermos0":["Thermoskanne, leer",1,"Mit der Kanne in der Hand am Feuer Schnee schmelzen"],"lamp":["Grubenlampe",1,"Im Rucksack: Die Lampe ({light}) leuchtet weiter und breiter"],"binoc":["Fernglas",1,"Rechtsklick halten: weit sehen"],
	"steel":["Stahl",20,"Selten. Für bessere Waffen, Fallen und das Schneefahrzeug"],
	"rodel":["Rodel",1,"Linksklick draußen steigt auf. Bergab sehr schnell, Buran zieht ihn"],
	"molotov":["Brandflasche",5,"Linksklick wirft. Taut Eispanzer und verjagt Wölfe"],"flare":["Leuchtfackel",10,"Linksklick wirft. Licht, etwas Wärme, Wölfe bleiben fern"],"lure":["Lockboje",5,"Linksklick wirft. Lockt Erfrorene, Heuler und Kolosse 50 Sekunden lang an, Wölfe nicht"],"axe2":["Stahlaxt",1,"Fällt doppelt so schnell und trifft härter"],"rifle2":["Jagdgewehr",1,"Zielfernrohr, 8 Schuss, mehr Durchschlag"]}
## Weitere Herstellung: [Gegenstand, Menge, Kosten, nur an der Werkbank]
const CRAFT_MORE:=[["rodel",1,{"wood":10,"scrap":3},false],["flare",2,{"scrap":1,"cloth":1},false],["molotov",1,{"cloth":2,"scrap":2},false],["thermos0",1,{"scrap":4,"cloth":1},true],["lure",1,{"steel":1,"scrap":3,"cloth":1},true],["axe2",1,{"axe":1,"steel":2,"wood":4},true],["rifle2",1,{"rifle":1,"steel":4,"scrap":8},true]]
const SLOTS:={"head":"Mütze","body":"Jacke","hands":"Handschuhe","feet":"Stiefel"}
const CLOTHES:={"head":["Keine","Wollmütze","Fellmütze"],"body":["Dünne Jacke","Gefütterte Jacke","Winterparka","Polar-Parka"],"hands":["Fingerlose","Wollhandschuhe","Fellfäustlinge"],"feet":["Lederstiefel","Gefütterte Stiefel","Schneestiefel"]}
const INSUL:={"head":[0.0,1.2,2.2],"body":[1.5,3.2,4.8,7.0],"hands":[0.3,1.0,1.8],"feet":[0.5,1.4,2.3]}
const CRAFT_CLOTH:={"head":[{"cloth":2},{"cloth":5}],"body":[{"cloth":4},{"cloth":9,"scrap":2}],"hands":[{"cloth":2},{"cloth":4}],"feet":[{"cloth":3},{"cloth":5,"scrap":2}]}
var cfg:={"name":"","quality":1,"sens":1.0,"vol":0.8,"ip":"","fov":75.0,"full":false,"vsync":true,"limit":0,"fps":false,"keys":{},"run_toggle":false,"aim_toggle":false,"bob":true,"shake":true,"ui":1.0,"fx":1.0,"wind":1.0,"pause":true,"tips":true,"told":[],"slot":1,"ips":[],"scale":1.0,"dyn":2,"shadow":0,"aa":0,"flakes":1,"rays":true,"ssao":true,"bright":1.0,"inv_y":false,"aim_sens":1.0,"cross":0,"compass":true,"goals":true,"marks":true,"hits":true,"hud_a":1.0,"subs":false,"mute_bg":false,"rules":{}}
## Belegbare Tasten: [Aktion, Voreinstellung (Lage auf der Tastatur), Beschreibung]. Negative Werte sind Maustasten.
const KEYS:=[["fwd",KEY_W,"Vorwärts"],["back",KEY_S,"Rückwärts"],["left",KEY_A,"Links"],["right",KEY_D,"Rechts"],["jump",KEY_SPACE,"Springen"],["sprint",KEY_SHIFT,"Rennen"],["autorun",KEY_N,"Von selbst weiterlaufen"],["use",KEY_E,"Benutzen"],
	["fire",-MOUSE_BUTTON_LEFT,"Angreifen, bauen"],["aim",-MOUSE_BUTTON_RIGHT,"Zielen"],["reload",KEY_R,"Nachladen, ausbessern"],["last",KEY_Q,"Letzter Gegenstand"],["heal",KEY_H,"Verband anlegen"],["eat",KEY_G,"Essen"],["light",KEY_F,"Lampe"],["mark",-MOUSE_BUTTON_MIDDLE,"Stelle markieren, Bauteil übernehmen"],
	["inv",KEY_TAB,"Inventar"],["stash",KEY_V,"In nahe Truhen einlagern"],["fill",KEY_C,"Aus nahen Truhen auffüllen"],["build",KEY_B,"Bauen"],["rotate",KEY_Q,"Bauteil drehen"],["undo",KEY_Y,"Letztes Bauteil zurücknehmen"],["demolish",KEY_X,"Abreißen"],
	["map",KEY_M,"Karte"],["journal",KEY_J,"Tagebuch"],["finder",KEY_T,"Peilgerät"],["chat",KEY_ENTER,"Schreiben"],["hide",KEY_F10,"Anzeigen ausblenden"],["photo",KEY_P,"Fotomodus"]]
var args:={}
var status:=""
var started:=false
signal net_info(t:String)
func _ready()->void:
	Ui.install()
	for a in OS.get_cmdline_user_args(): var p:=a.trim_prefix("--").split("=",true,1); args[p[0]]=p[1] if p.size()>1 else "1"
	var f:=FileAccess.open(cfg_path(),FileAccess.READ)
	if f: var d=f.get_var(); if d is Dictionary: cfg.merge(d,true)
	if args.has("name"): cfg.name=args.name
	if args.has("q"): cfg.quality=int(args.q)
	if cfg.name=="": cfg.name="Überlebender %d"%randi_range(10,99)
	apply()
	for k in KEYS: InputMap.add_action(k[0]); bind(k[0],int(cfg.keys.get(k[0],k[1])))
	InputMap.add_action("menu"); _event("menu",KEY_ESCAPE)
	for i in 10: InputMap.add_action("slot%d"%i); _event("slot%d"%i,KEY_0+(i+1)%10)
	multiplayer.connected_to_server.connect(func()->void: World.c_hello.rpc_id(1,cfg.name,ProjectSettings.get_setting("application/config/version")))
	# Laedt ein langsamer Rechner ein paar Sekunden, soll die Verbindung nicht gleich abreissen
	multiplayer.peer_connected.connect(func(id:int)->void: var e:=multiplayer.multiplayer_peer as ENetMultiplayerPeer; if e and e.get_peer(id): e.get_peer(id).set_timeout(32,15000,45000))
	multiplayer.connection_failed.connect(func()->void: fail("Verbindung fehlgeschlagen. Läuft das Spiel beim Host, stimmt die Adresse und ist UDP-Port %d offen?"%PORT))
	multiplayer.server_disconnected.connect(func()->void: fail("Der Host hat das Spiel beendet."))
	multiplayer.peer_disconnected.connect(func(id:int)->void: if World.running and multiplayer.is_server(): World.drop_player(id))
func _event(a:String,code:int)->void:
	if code<0: var m:=InputEventMouseButton.new(); m.button_index=-code as MouseButton; InputMap.action_add_event(a,m)
	else: var e:=InputEventKey.new(); e.physical_keycode=code as Key; InputMap.action_add_event(a,e)
func bind(a:String,code:int)->void: InputMap.action_erase_events(a); _event(a,code)
func code(a:String)->int:
	for k in KEYS: if k[0]==a: return int(cfg.keys.get(a,k[1]))
	return KEY_ESCAPE
## Neu belegen. War die Taste schon vergeben, tauschen die beiden Aktionen.
func rebind(a:String,c:int)->void:
	var old:=code(a); if old==c: return
	for k in KEYS: if k[0]!=a and code(k[0])==c and not (a in ["rotate","last"] and k[0] in ["rotate","last"]): cfg.keys[k[0]]=old; bind(k[0],old)
	cfg.keys[a]=c; bind(a,c); save_cfg()
func reset_keys()->void: cfg.keys={}; for k in KEYS: bind(k[0],k[1]); save_cfg()
const KNAME:={"Space":"Leertaste","Shift":"Umschalt","Ctrl":"Strg","Escape":"Esc","Enter":"Eingabe","CapsLock":"Feststelltaste","Backspace":"Rücktaste","Up":"Pfeil hoch","Down":"Pfeil runter","Left":"Pfeil links","Right":"Pfeil rechts","Delete":"Entf","Insert":"Einfg","PageUp":"Bild hoch","PageDown":"Bild runter","Home":"Pos1","End":"Ende"}
static func code_name(c:int)->String:
	if c<0: return {1:"Linksklick",2:"Rechtsklick",3:"Mausrad drücken"}.get(-c,"Maustaste %d"%-c)
	var l:=c as Key; if DisplayServer.get_name()!="headless": var q:=DisplayServer.keyboard_get_label_from_physical(c as Key); if q!=KEY_NONE: l=q
	var n:=OS.get_keycode_string(l); return KNAME.get(n,n)
func key(a:String)->String: return code_name(code(a))
## Setzt die belegten Tasten in Texte ein: {use}, dazu die alten festen Angaben wie [E] oder (J)
const OLD_KEYS:=[["[E]","[{use}]"],["(E)","({use})"],["[W]","[{fwd}]"],["(J)","({journal})"],["mit J","mit {journal}"],["(T)","({finder})"],["Taste T","Taste {finder}"],["(M)","({map})"],["(B)","({build})"],["(V)","({stash})"],["(R)","({reload})"]]
func txt(t:String)->String:
	if cfg.keys.size(): for o in OLD_KEYS: t=t.replace(o[0],o[1])
	if t.contains("{"): for k in KEYS: if t.contains("{%s}"%k[0]): t=t.replace("{%s}"%k[0],key(k[0]))
	return t
func cfg_path()->String: return "user://einstellungen%s.dat"%args.get("profile","")
## Welt 1 behaelt den alten Dateinamen, damit bisherige Spielstaende weiterlaufen
const WORLDS:=4
const BACKUPS:=5
func save_path(n:=0)->String: n=n if n>0 else int(cfg.slot); return "user://welt%s%s.sav"%[args.get("profile",""),"" if n<=1 else "_%d"%n]
func backup_path(n:int,i:int)->String: return save_path(n)+".alt%d"%i
## Kurzbeschreibung eines Spielstands, leer: gibt es nicht, {"bad":true}: nicht lesbar
static func peek(path:String)->Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f:=FileAccess.open(path,FileAccess.READ); if f==null or f.get_length()<8: return {"bad":true}
	var d=read_save(path); if d.is_empty(): return {"bad":true}
	var t:=Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(path)+Time.get_time_zone_from_system().bias*60)
	return {"day":d.day,"lv":d.get("lv",1),"winter":d.get("story",{}).get("winter",0),"when":"%02d.%02d. %02d:%02d Uhr"%[t.day,t.month,t.hour,t.minute]}
static func read_save(path:String)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ); if f==null or f.get_length()<8: return {}
	var n:=f.get_32(); if n+4>f.get_length(): return {}	# abgebrochen geschrieben
	f.seek(0); var d=f.get_var(); return d if d is Dictionary and d.has_all(["v","day","structs","trees"]) else {}
## Bisherige Datei als juengste Sicherung ablegen, die aeltesten fallen weg
func backup()->void:
	var p:=save_path(); if read_save(p).is_empty(): return
	for i in range(BACKUPS-1,0,-1): if FileAccess.file_exists(backup_path(0,i)): DirAccess.rename_absolute(backup_path(0,i),backup_path(0,i+1))
	DirAccess.copy_absolute(p,backup_path(0,1))
func save_cfg()->void: var f:=FileAccess.open(cfg_path(),FileAccess.WRITE); f.store_var(cfg); apply()
func apply()->void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,cfg.vol)))
	for b in [["Effekte","fx",-5.0],["Wetter","wind",0.0]]: var bi:=AudioServer.get_bus_index(b[0]); if bi>0: AudioServer.set_bus_volume_db(bi,b[2]+linear_to_db(maxf(0.001,cfg[b[1]])))
	get_tree().root.content_scale_factor=clampf(cfg.ui,0.7,1.4)
	if DisplayServer.get_name()!="headless" and not args.has("test"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED)
	if DisplayServer.get_name()!="headless": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps=[0,60,90,120,144][clampi(cfg.limit,0,4)]
	var vp:=get_viewport(); vp.msaa_3d=Viewport.MSAA_DISABLED; var aa:int=cfg.aa if cfg.aa>0 else [2,2,3][cfg.quality]; vp.use_taa=aa==3; vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if aa==2 else Viewport.SCREEN_SPACE_AA_DISABLED; RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),dyn_on()); if not dyn_on(): dyn=1.0
	_res()
	if World.wx: World.wx.apply_quality()
## Haelt die gewuenschte Bildrate, indem die Welt bei Bedarf groeber gezeichnet wird. Anzeigen bleiben scharf.
var dyn:=1.0
var dyn_t:=0.0
var dyn_g:=0.0
var dyn_n:=0
func dyn_on()->bool: return cfg.dyn>0 and not args.has("test") and DisplayServer.get_name()!="headless"
func res_scale()->float: return clampf(cfg.scale*[0.77,1.0,1.0][cfg.quality]*dyn,0.4,1.0)
func _res()->void: var vp:=get_viewport(); var s:=res_scale(); vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if s<0.99 else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale=s
func _process(d:float)->void:
	if not dyn_on() or not World.running: return
	dyn_t+=d; dyn_n+=1; dyn_g+=RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if dyn_t<2.5: return
	var s:=dyn_next(dyn,dyn_g/dyn_n,dyn_n/dyn_t,[30.0,30.0,45.0,60.0][clampi(cfg.dyn,0,3)]); dyn_t=0; dyn_g=0; dyn_n=0
	if s!=dyn: dyn=s; _res()
## Naechster Faktor aus Zeit der Grafikkarte (ms), Bildrate und Ziel. Bremst der Prozessor, hilft weniger Aufloesung nicht.
static func dyn_next(s:float,gpu:float,fps:float,goal:float)->float:
	var ms:=1000.0/goal
	if fps<goal*0.95 and (gpu<=0.01 or gpu>ms*0.8): return maxf(0.5,s*(clampf(sqrt(ms*0.8/gpu),0.75,0.95) if gpu>0.01 else 0.9))
	if s<1.0 and gpu>0.01: var u:=minf(1.0,s+0.08); if gpu*pow(u/s,2)<ms*0.7: return u
	return s
func _notification(w:int)->void:
	if w==NOTIFICATION_APPLICATION_FOCUS_OUT and cfg.mute_bg: AudioServer.set_bus_mute(0,true)
	elif w==NOTIFICATION_APPLICATION_FOCUS_IN: AudioServer.set_bus_mute(0,false)
func fail(t:String)->void: status=t; leave()
func leave()->void:
	_close_port()
	if World.running and multiplayer.is_server(): World.save_game()
	World.stop(); if multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE; get_tree().change_scene_to_file("res://scenes/main.tscn")
## from: anderer Spielstand, etwa eine Sicherung
func host(load_save:bool,lv:=1,from:="")->bool:
	var d:={}
	if load_save: d=read_save(from if from!="" else save_path()); if d.is_empty() or d.v!=World.SAVE_V: status="Dieser Spielstand lässt sich nicht lesen. Es wurde nichts überschrieben. Unter „Sicherungen“ liegen ältere Stände."; return false
	var p:=ENetMultiplayerPeer.new(); var e:=p.create_server(int(args.get("port",PORT)),MAXP-1)
	if e!=OK: status="Port %d ist belegt. Läuft das Spiel schon?"%PORT; return false
	multiplayer.multiplayer_peer=p; backup(); World.start_host(d,lv); if not args.has("test"): _upnp.call_deferred()
	return true
func join(ip:String)->bool:
	ip=ip.strip_edges(); if ip=="": status="Bitte die Adresse des Hosts eintragen."; return false
	var port:=int(args.get("port",PORT))
	if ip.count(":")==1: port=int(ip.get_slice(":",1)); ip=ip.get_slice(":",0)
	var p:=ENetMultiplayerPeer.new()
	if p.create_client(ip,port)!=OK: status="Adresse nicht verstanden: "+ip; return false
	cfg.ips.erase(cfg.ip); cfg.ips.push_front(cfg.ip); cfg.ips=cfg.ips.slice(0,4); save_cfg()
	multiplayer.multiplayer_peer=p; status="Verbinde mit %s …"%ip; return true
var up_th:Thread
var ext_ip:=""
var router:UPNP	## nur gesetzt, solange wir am Router einen Port geoeffnet haben
func _upnp()->void:
	if up_th and up_th.is_started(): return
	up_th=Thread.new(); up_th.start(func()->void:
		var u:=UPNP.new(); var ok:=u.discover(2500)==UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway(); var ip:=""; var mapped:bool=ok and u.add_port_mapping(PORT,PORT,"Frostgrenze","UDP",0)==UPNP.UPNP_RESULT_SUCCESS
		if mapped: ip=u.query_external_address()
		(func()->void: router=u if ip!="" or mapped else null; ext_ip=ip; net_info.emit(ip); up_th.wait_to_finish()).call_deferred())
## Oeffnung am Router wieder schliessen, sobald nicht mehr gehostet wird
func _close_port()->void:
	if router: router.delete_port_mapping(PORT,"UDP"); router=null; ext_ip=""
func _exit_tree()->void:
	if up_th and up_th.is_started(): up_th.wait_to_finish()
	_close_port()
func local_ips()->PackedStringArray:
	var o:=PackedStringArray()
	for a in IP.get_local_addresses(): if a.count(".")==3 and not a.begins_with("127.") and not a.begins_with("169.254."): o.append(a)
	return o
