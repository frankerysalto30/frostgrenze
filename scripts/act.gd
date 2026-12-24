class_name Act
extends StaticBody3D
## Etwas, das man anschauen und mit E benutzen kann. hold>0: Taste halten.
var label:Callable=func()->String: return ""
var use:Callable=func()->void: pass
var held:Callable   # held(bool) fuer Dauerhalten (Kurbel, Taster)
var hold:=0.0
var rep:=false		## Taste gedrueckt halten wiederholt
func _init()->void: collision_layer=8; collision_mask=0
static func make(size:Vector3,pos:Vector3,lbl:Callable,fn:Callable,hold_t:=0.0)->Act:
	var a:=Act.new(); var cs:=CollisionShape3D.new(); var b:=BoxShape3D.new(); b.size=size; cs.shape=b; a.add_child(cs)
	a.position=pos; a.label=lbl; a.use=fn; a.hold=hold_t; return a
