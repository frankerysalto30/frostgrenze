extends Node
## Geraeusche (alle selbst synthetisiert, siehe tools/sfx.py)
var cache:={}
## Alle Effekte laufen ueber einen eigenen Kanal: leiser, Hoehen gedaempft, Spitzen begrenzt
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	var i:=AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i,"Effekte"); AudioServer.set_bus_send(i,"Master"); AudioServer.set_bus_volume_db(i,-5.0)
	var lp:=AudioEffectLowPassFilter.new(); lp.cutoff_hz=5000; lp.resonance=0.3; AudioServer.add_bus_effect(i,lp)
	var li:=AudioEffectHardLimiter.new(); li.ceiling_db=-6.0; AudioServer.add_bus_effect(i,li)
	AudioServer.add_bus(i+1); AudioServer.set_bus_name(i+1,"Wetter"); AudioServer.set_bus_send(i+1,"Master"); Game.apply()
func s(n:String)->AudioStream:
	if not cache.has(n): cache[n]=load("res://assets/sfx/%s.wav"%n)
	return cache[n]
func loop(n:String)->AudioStreamWAV:
	var w:AudioStreamWAV=s(n).duplicate(); w.loop_mode=AudioStreamWAV.LOOP_FORWARD; w.loop_begin=0; w.loop_end=int(w.get_length()*w.mix_rate); return w
func at(n:String,pos:Vector3,db:=0.0,dist:=35.0,pitch:=1.0)->void:
	if not World.running: return
	var p:=AudioStreamPlayer3D.new(); p.stream=s(n); p.volume_db=db; p.max_distance=dist*2.5; p.unit_size=dist/6.0; p.pitch_scale=pitch*randf_range(0.94,1.06); p.attenuation_filter_cutoff_hz=5000; p.max_db=0.0; p.bus="Effekte"; World.add_child(p); p.global_position=pos; p.play(); p.finished.connect(p.queue_free)
func ui(n:String,db:=0.0,pitch:=1.0)->void:
	var p:=AudioStreamPlayer.new(); p.stream=s(n); p.volume_db=db; p.pitch_scale=pitch; p.bus="Effekte"; add_child(p); p.play(); p.finished.connect(p.queue_free)
