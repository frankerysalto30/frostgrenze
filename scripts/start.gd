class_name Start
extends Control
## Erste Szene: sucht nach Updates, laedt sie und startet die neueste Version.
## Ablauf: Das heruntergeladene Spiel bleibt unveraendert. Neue Versionen kommen in zwei feste
## Ordner (user://version_a und _b, abwechselnd, damit die Firewall nicht jedes Mal neu fragt).
## Jede Version startet beim Oeffnen die neueste, die schon einmal vollstaendig geladen wurde.
const REPO:="frankerysalto30/frostgrenze"
const FILES:="https://github.com/%s/releases/latest/download/"%REPO
const SLOTS:=["user://version_a/","user://version_b/"]
const EXE:="Frostgrenze"
var info:Label
var bar:ProgressBar
var skip:Button
var http:HTTPRequest
var total:=0
var skipped:=false
static func own()->String: return ProjectSettings.get_setting("application/config/version")
static func newer(a:String,b:String)->bool:
	var x:=a.split("."); var y:=b.split(".")
	for i in maxi(x.size(),y.size()):
		var p:=int(x[i]) if i<x.size() else 0; var q:=int(y[i]) if i<y.size() else 0
		if p!=q: return p>q
	return false
static func engine()->String: var v:=Engine.get_version_info(); return "%d.%d.%d"%[v.major,v.minor,v.patch]
static func exe_name()->String: return EXE+"."+OS.get_executable_path().get_extension()
## Beschreibung der Version in einem Ordner, leer wenn unvollstaendig
static func slot(dir:String)->Dictionary:
	if not FileAccess.file_exists(dir+"info.json"): return {}
	var d=JSON.parse_string(FileAccess.get_file_as_string(dir+"info.json"))
	if not d is Dictionary or not FileAccess.file_exists(dir+exe_name()) or not FileAccess.file_exists(dir+EXE+".pck"): return {}
	return d
static func own_slot()->String:
	for s in SLOTS: if OS.get_executable_path().get_base_dir().simplify_path()==ProjectSettings.globalize_path(s).simplify_path(): return s
	return ""
## Merkt sich, dass diese Version laeuft. Ohne diese Marke wird eine Version nur einmal probiert.
static func mark_good()->void:
	var s:=own_slot()
	if s!="": var f:=FileAccess.open(s+"laeuft",FileAccess.WRITE); if f: f.store_string(own())

func _ready()->void:
	if OS.has_feature("editor") or not OS.has_feature("template") or Game.args.has("test") or Game.args.has("noupdate"): _menu.call_deferred(); return
	_ui(); await get_tree().process_frame; await get_tree().process_frame
	var best:=""; var best_v:=own()
	for s in SLOTS:
		var d:=slot(s)
		if d.is_empty() or s==own_slot() or not newer(d.version,best_v): continue
		if FileAccess.file_exists(s+"versuch") and not FileAccess.file_exists(s+"laeuft"): continue
		best=s; best_v=d.version
	if best!="" and _launch(best): return
	await _update()

func _update()->void:
	info.text="Suche nach Updates …"; http=HTTPRequest.new(); http.timeout=8.0; add_child(http)
	var base:String=Game.args.get("update-url",FILES); var r:=await _fetch(base+"version.json","")
	if skipped: return
	var d=JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0]==OK and r[1]==200 else null
	if not d is Dictionary or not d.has_all(["version","engine","size","sha256"]): _menu("Update-Suche nicht möglich (kein Internet?). Version %s läuft trotzdem."%own()); return
	if not newer(str(d.version),own()): _menu(); return
	if d.engine!=engine(): _menu("Version %s braucht einen neuen Download: github.com/%s/releases"%[d.version,REPO]); return
	var dir:String=SLOTS[1] if own_slot()==SLOTS[0] else SLOTS[0]
	if own_slot()=="" and not slot(SLOTS[0]).is_empty() and (slot(SLOTS[1]).is_empty() or newer(slot(SLOTS[0]).version,slot(SLOTS[1]).version)): dir=SLOTS[1]
	if slot(dir).get("version","")==d.version: _menu("Version %s ließ sich nicht starten. Es läuft weiter Version %s."%[d.version,own()]); return
	info.text="Update auf Version %s wird geladen …"%d.version; total=int(d.size); bar.max_value=total; bar.visible=true; http.timeout=0.0
	DirAccess.make_dir_recursive_absolute(dir)
	for n in ["info.json","versuch","laeuft"]: if FileAccess.file_exists(dir+n): DirAccess.remove_absolute(dir+n)
	r=await _fetch(base+EXE+".pck",dir+EXE+".neu")
	if skipped: return
	if r[0]!=OK or r[1]!=200 or FileAccess.get_sha256(dir+EXE+".neu")!=d.sha256: DirAccess.remove_absolute(dir+EXE+".neu"); _menu("Das Update auf %s konnte nicht geladen werden. Beim nächsten Start wird es erneut versucht."%d.version); return
	info.text="Update wird eingerichtet …"; skip.visible=false; await get_tree().process_frame
	if FileAccess.file_exists(dir+EXE+".pck"): DirAccess.remove_absolute(dir+EXE+".pck")
	var e:=DirAccess.rename_absolute(dir+EXE+".neu",dir+EXE+".pck")
	if e==OK: e=DirAccess.copy_absolute(OS.get_executable_path(),dir+exe_name(),493 if OS.get_name()!="Windows" else -1)
	if e==OK:
		var f:=FileAccess.open(dir+"info.json",FileAccess.WRITE)
		if f: f.store_string(JSON.stringify({"version":d.version})); f.close()
		else: e=FAILED
	if e!=OK or not _launch(dir): _menu("Das Update auf %s konnte nicht eingerichtet werden. Läuft das Spiel noch ein zweites Mal?"%d.version)

func _fetch(url:String,file:String)->Array:
	http.download_file=file
	if http.request(url,["Cache-Control: no-cache"])!=OK: return [FAILED,0,[],PackedByteArray()]
	return await http.request_completed
func _launch(dir:String)->bool:
	mark_good(); var f:=FileAccess.open(dir+"versuch",FileAccess.WRITE); if f: f.close()
	var a:=PackedStringArray(); if DisplayServer.get_name()=="headless": a.append("--headless")
	a.append("--"); a.append_array(OS.get_cmdline_user_args())
	info.text="Spiel startet …"
	if OS.create_process(ProjectSettings.globalize_path(dir+exe_name()),a)<=0: return false
	get_tree().quit(); return true
func _menu(t:="")->void: Game.status=t; get_tree().change_scene_to_file("res://scenes/main.tscn")
func _process(_d:float)->void:
	if bar and bar.visible and http: bar.value=http.get_downloaded_bytes()
func _ui()->void:
	set_anchors_preset(Control.PRESET_FULL_RECT); var bg:=TextureRect.new(); bg.texture=load("res://assets/menu.jpg"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.modulate=Color(0.55,0.55,0.55); add_child(bg)
	var v:=VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); v.grow_horizontal=Control.GROW_DIRECTION_BOTH; v.grow_vertical=Control.GROW_DIRECTION_BEGIN; v.offset_bottom=-70; v.custom_minimum_size.x=560; v.add_theme_constant_override("separation",12); add_child(v)
	info=Label.new(); info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; v.add_child(info)
	bar=ProgressBar.new(); bar.visible=false; bar.custom_minimum_size.y=22; v.add_child(bar)
	skip=Button.new(); skip.text="Ohne Update spielen"; skip.size_flags_horizontal=Control.SIZE_SHRINK_CENTER; skip.pressed.connect(_skip); v.add_child(skip)
func _skip()->void:
	skipped=true
	if http: http.cancel_request()
	_menu()
