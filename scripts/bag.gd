class_name Bag
extends RefCounted
## Rechnet mit Fachreihen (Rucksack, Kisten). Ein Fach ist {} oder {"id":String,"n":int}.
const HOT:=10		## Schnellleiste: Faecher 0 bis 9 des Rucksacks
const SIZE:=40
const BOX:=20
static func empty(n:int)->Array:
	var a:=[]
	for i in n: a.append({})
	return a
static func top(id:String)->int: return Game.INFO[id][1] if Game.INFO.has(id) else 1
static func title(id:String)->String: return Game.INFO[id][0] if Game.INFO.has(id) else id
static var icons:={}
static func icon(id:String)->Texture2D:
	if not icons.has(id): icons[id]=load("res://assets/icons/%s.png"%id)
	return icons[id]
static func count(a:Array,id:String)->int:
	var n:=0
	for s in a: if s.get("id","")==id: n+=s.n
	return n
static func is_empty(a:Array)->bool:
	for s in a: if s: return false
	return true
## Legt n Stueck ab, zuerst im Wunschfach, dann auf angefangene Stapel, dann in freie Faecher. Liefert den Rest.
static func add(a:Array,id:String,n:int,want:=-1,from:=0)->int:
	if n<=0 or not Game.INFO.has(id): return 0
	if want>=0 and want<a.size(): n=_fill(a,want,id,n)
	for i in a.size(): if n>0 and a[i].get("id","")==id: n=_fill(a,i,id,n)
	for k in a.size(): var i:=(k+from)%a.size(); if n>0 and a[i].is_empty(): n=_fill(a,i,id,n)
	return n
static func _fill(a:Array,i:int,id:String,n:int)->int:
	if a[i].is_empty(): var m:=mini(n,top(id)); a[i]={"id":id,"n":m}; return n-m
	if a[i].id!=id: return n
	var k:=mini(n,top(id)-a[i].n); if k>0: a[i]={"id":id,"n":a[i].n+k}
	return n-maxi(k,0)
## Nimmt bis zu n Stueck, kleine Stapel und hintere Faecher zuerst. Liefert, wie viele es waren.
static func take(a:Array,id:String,n:int)->int:
	var got:=0
	for i in range(a.size()-1,-1,-1): if got<n and a[i].get("id","")==id: got+=take_at(a,i,n-got)
	return got
static func take_at(a:Array,i:int,n:int)->int:
	if i<0 or i>=a.size() or a[i].is_empty(): return 0
	var k:=clampi(n,0,a[i].n); a[i]={} if k==a[i].n else {"id":a[i].id,"n":a[i].n-k}; return k
## Verschiebt innerhalb einer Fachreihe: stapeln, tauschen oder teilen
static func move(a:Array,f:int,t:int,n:int)->void:
	if f==t or f<0 or t<0 or f>=a.size() or t>=a.size() or a[f].is_empty(): return
	n=clampi(n,1,a[f].n); var id:String=a[f].id
	if a[t].is_empty() or a[t].id==id: var rest:=_fill(a,t,id,n); take_at(a,f,n-rest)
	elif n==a[f].n:
		var x=a[t]; a[t]=a[f]; a[f]=x
## Gleiche Mengen, nach Art geordnet und gestapelt
static func sorted(a:Array)->Array:
	var d:=totals(a); var b:=empty(a.size()); for id in Game.INFO: if d.has(id): add(b,id,d[id])
	return b
static func from_dict(d:Dictionary,n:int)->Array:
	var a:=empty(n); for k in d: add(a,k,int(d[k]))
	return a
static func totals(a:Array)->Dictionary:
	var d:={}; for s in a: if s: d[s.id]=d.get(s.id,0)+s.n
	return d
## Fremde Daten (Netzwerk, Spielstand) auf gueltige Faecher zuruechtstutzen
static func clean(a:Array,n:int)->Array:
	var o:=empty(n)
	for i in mini(n,a.size()): if a[i] is Dictionary and Game.INFO.has(a[i].get("id","")) and int(a[i].get("n",0))>0: o[i]={"id":a[i].id,"n":mini(int(a[i].n),top(a[i].id))}
	return o
## Kleidung: "body2" gehoert an die Stelle "body", Stufe 2
static func wear(id:String)->Array:
	for s in Game.SLOTS: if id.begins_with(s): return [s,int(id.substr(s.length()))]
	return []
