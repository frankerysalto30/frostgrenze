extends Node
## Einstellungen, Namen, Gegenstaende, Verbindungsaufbau
const PORT:=24555
const MAXP:=4
const ITEMS:={"wood":"Holz","scrap":"Schrott","cloth":"Stoff","ammo":"Patronen","food":"Konserven","bandage":"Verbände","steel":"Stahl","axe":"Axt","rifle":"Gewehr"}
## Alle Gegenstaende: [Name, Stapelgroesse, Hinweis]
const INFO:={"wood":["Holz",50,"Zum Bauen und als Brennstoff"],"scrap":["Schrott",50,"Für Ofen, Werkbank und Patronen"],"cloth":["Stoff",50,"Für Kleidung und Verbände"],"ammo":["Patronen",60,"Munition für das Gewehr"],"food":["Konserve",10,"In der Hand mit Linksklick essen, oder G"],"bandage":["Verband",10,"In der Hand mit Linksklick anlegen, oder H"],
	"rifle":["Gewehr",1,"Laut. Lockt die Erfrorenen an"],"axe":["Axt",1,"Zum Bäumefällen und für den Nahkampf"],
	"head1":["Wollmütze",1,"Kleidung"],"head2":["Fellmütze",1,"Kleidung"],"body1":["Gefütterte Jacke",1,"Kleidung"],"body2":["Winterparka",1,"Kleidung"],"body3":["Polar-Parka",1,"Kleidung"],"hands1":["Wollhandschuhe",1,"Kleidung"],"hands2":["Fellfäustlinge",1,"Kleidung"],"feet1":["Gefütterte Stiefel",1,"Kleidung"],"feet2":["Schneestiefel",1,"Kleidung"],
	"meat":["Rohes Fleisch",10,"In die Hand nehmen und am brennenden Feuer braten"],"meal":["Gebratenes Fleisch",10,"Wärmt 5 Minuten lang von innen"],"fish":["Fisch",10,"In die Hand nehmen und am brennenden Feuer braten"],"thermos":["Thermoskanne, heißer Tee",1,"Linksklick: +1,5 °C und 4 Minuten lang weniger frieren"],"thermos0":["Thermoskanne, leer",1,"Mit der Kanne in der Hand am Feuer Schnee schmelzen"],"binoc":["Fernglas",1,"Rechtsklick halten: weit sehen"],
	"steel":["Stahl",20,"Selten. Für bessere Waffen, Fallen und das Schneefahrzeug"],
	"molotov":["Brandflasche",5,"Linksklick wirft. Taut Eispanzer und verjagt Wölfe"],"flare":["Leuchtfackel",10,"Linksklick wirft. Licht, etwas Wärme, Wölfe bleiben fern"],"lure":["Lockboje",5,"Linksklick wirft. Lockt Erfrorene, Heuler und Kolosse 50 Sekunden lang an, Wölfe nicht"],"axe2":["Stahlaxt",1,"Fällt doppelt so schnell und trifft härter"],"rifle2":["Jagdgewehr",1,"Zielfernrohr, 8 Schuss, mehr Durchschlag"]}
## Weitere Herstellung: [Gegenstand, Menge, Kosten, nur an der Werkbank]
const CRAFT_MORE:=[["flare",2,{"scrap":1,"cloth":1},false],["molotov",1,{"cloth":2,"scrap":2},false],["thermos0",1,{"scrap":4,"cloth":1},true],["lure",1,{"steel":1,"scrap":3,"cloth":1},true],["axe2",1,{"axe":1,"steel":2,"wood":4},true],["rifle2",1,{"rifle":1,"steel":4,"scrap":8},true]]
const SLOTS:={"head":"Mütze","body":"Jacke","hands":"Handschuhe","feet":"Stiefel"}
const CLOTHES:={"head":["Keine","Wollmütze","Fellmütze"],"body":["Dünne Jacke","Gefütterte Jacke","Winterparka","Polar-Parka"],"hands":["Fingerlose","Wollhandschuhe","Fellfäustlinge"],"feet":["Lederstiefel","Gefütterte Stiefel","Schneestiefel"]}
const INSUL:={"head":[0.0,1.2,2.2],"body":[1.5,3.2,4.8,7.0],"hands":[0.3,1.0,1.8],"feet":[0.5,1.4,2.3]}
const CRAFT_CLOTH:={"head":[{"cloth":2},{"cloth":5}],"body":[{"cloth":4},{"cloth":9,"scrap":2}],"hands":[{"cloth":2},{"cloth":4}],"feet":[{"cloth":3},{"cloth":5,"scrap":2}]}
var cfg:={"name":"","quality":1,"sens":1.0,"vol":0.8,"ip":"","fov":75.0,"full":false,"vsync":true,"limit":0,"fps":false}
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
	var keys:={"fwd":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"jump":KEY_SPACE,"sprint":KEY_SHIFT,"use":KEY_E,"reload":KEY_R,"light":KEY_F,"inv":KEY_TAB,"build":KEY_B,"heal":KEY_H,"eat":KEY_G,"demolish":KEY_X,"menu":KEY_ESCAPE,"rotate":KEY_Q,"stash":KEY_V,"journal":KEY_J,"map":KEY_M,"finder":KEY_T}
	for k in keys: InputMap.add_action(k); var e:=InputEventKey.new(); e.physical_keycode=keys[k]; InputMap.action_add_event(k,e)
	for i in 10: InputMap.add_action("slot%d"%i); var e:=InputEventKey.new(); e.physical_keycode=KEY_0+(i+1)%10; InputMap.action_add_event("slot%d"%i,e)
	for k in [["fire",MOUSE_BUTTON_LEFT],["aim",MOUSE_BUTTON_RIGHT],["mark",MOUSE_BUTTON_MIDDLE]]: InputMap.add_action(k[0]); var e:=InputEventMouseButton.new(); e.button_index=k[1]; InputMap.action_add_event(k[0],e)
	multiplayer.connected_to_server.connect(func()->void: World.c_hello.rpc_id(1,cfg.name,ProjectSettings.get_setting("application/config/version")))
	# Laedt ein langsamer Rechner ein paar Sekunden, soll die Verbindung nicht gleich abreissen
	multiplayer.peer_connected.connect(func(id:int)->void: var e:=multiplayer.multiplayer_peer as ENetMultiplayerPeer; if e and e.get_peer(id): e.get_peer(id).set_timeout(32,15000,45000))
	multiplayer.connection_failed.connect(func()->void: fail("Verbindung fehlgeschlagen. Läuft das Spiel beim Host, stimmt die Adresse und ist UDP-Port %d offen?"%PORT))
	multiplayer.server_disconnected.connect(func()->void: fail("Der Host hat das Spiel beendet."))
	multiplayer.peer_disconnected.connect(func(id:int)->void: if World.running and multiplayer.is_server(): World.drop_player(id))
func cfg_path()->String: return "user://einstellungen%s.dat"%args.get("profile","")
func save_path()->String: return "user://welt%s.sav"%args.get("profile","")
func save_cfg()->void: var f:=FileAccess.open(cfg_path(),FileAccess.WRITE); f.store_var(cfg); apply()
func apply()->void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,cfg.vol)))
	if DisplayServer.get_name()!="headless" and not args.has("test"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED)
	if DisplayServer.get_name()!="headless": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps=[0,60,90,120,144][clampi(cfg.limit,0,4)]
	var vp:=get_viewport(); vp.msaa_3d=Viewport.MSAA_DISABLED; vp.use_taa=cfg.quality>=2; vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if cfg.quality<2 else Viewport.SCREEN_SPACE_AA_DISABLED; vp.scaling_3d_scale=[0.77,1.0,1.0][cfg.quality]
	if World.wx: World.wx.apply_quality()
func fail(t:String)->void: status=t; leave()
func leave()->void:
	_close_port()
	if World.running and multiplayer.is_server(): World.save_game()
	World.stop(); if multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE; get_tree().change_scene_to_file("res://scenes/main.tscn")
func host(load_save:bool)->bool:
	var p:=ENetMultiplayerPeer.new(); var e:=p.create_server(int(args.get("port",PORT)),MAXP-1)
	if e!=OK: status="Port %d ist belegt. Läuft das Spiel schon?"%PORT; return false
	multiplayer.multiplayer_peer=p; World.start_host(load_save); if not args.has("test"): _upnp.call_deferred()
	return true
func join(ip:String)->bool:
	ip=ip.strip_edges(); if ip=="": status="Bitte die Adresse des Hosts eintragen."; return false
	var port:=int(args.get("port",PORT))
	if ip.count(":")==1: port=int(ip.get_slice(":",1)); ip=ip.get_slice(":",0)
	var p:=ENetMultiplayerPeer.new()
	if p.create_client(ip,port)!=OK: status="Adresse nicht verstanden: "+ip; return false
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
