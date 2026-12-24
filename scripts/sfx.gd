extends Node
## Geraeusche (alle selbst synthetisiert, siehe tools/sfx.py)
var cache:={}
func s(n:String)->AudioStream:
	if not cache.has(n): cache[n]=load("res://assets/sfx/%s.wav"%n)
	return cache[n]
func loop(n:String)->AudioStreamWAV:
	var w:AudioStreamWAV=s(n).duplicate(); w.loop_mode=AudioStreamWAV.LOOP_FORWARD; w.loop_begin=0; w.loop_end=int(w.get_length()*w.mix_rate); return w
func at(n:String,pos:Vector3,db:=0.0,dist:=35.0,pitch:=1.0)->void:
	if not World.running: return
	var p:=AudioStreamPlayer3D.new(); p.stream=s(n); p.volume_db=db; p.max_distance=dist*2.5; p.unit_size=dist/6.0; p.pitch_scale=pitch*randf_range(0.94,1.06); p.attenuation_filter_cutoff_hz=9000; World.add_child(p); p.global_position=pos; p.play(); p.finished.connect(p.queue_free)
func ui(n:String,db:=0.0,pitch:=1.0)->void:
	var p:=AudioStreamPlayer.new(); p.stream=s(n); p.volume_db=db; p.pitch_scale=pitch; add_child(p); p.play(); p.finished.connect(p.queue_free)
