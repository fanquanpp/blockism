extends RefCounted
## Each lamina has its own pawn. z = back face, seal, phase/ink.
const ACTIONS := ["up","right","down","left","fold","seam"]
const DIR := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const RULES := [
	["红自动跨过一格裁口，落点必须有纸。","Red jumps one cut onto paper.","赤は穴を一つ飛び越える。"],
	["黄在三角弹台上弹射到另一座弹台。","Launch Yellow between triangle pads.","黄は三角台から別の台に跳ぶ。"],
	["蓝原地翻面，虚线是另一面的路。","Flip Blue in place. Dashes show the reverse.","青は点線の道へ裏返る。"],
	["紫隐身穿过条纹薄墙，取印或抵达前先显形。","Phase through stripes. Reveal before seals or goals.","紫は縞をすり抜け、印と出口で姿を戻す。"],
	["白在虚框旁描边，补出永久落脚点。","Ink beside a dotted tile to restore it.","白は点線枠の隣で道を描く。"],
	["橙站在圆环上牵引，到达另一枚圆环。","Pull Orange between rings.","橙は輪の上で別の輪に移る。"]]
const WATCH := [
	["找隔着一格空白的落点。","Look across a single gap.","一マス先の足場を見る。"],
	["找同一行或同一列的三角弹台。","Find the two aligned triangles.","一直線の三角台を探す。"],
	["找实心与虚线重合的格子。","Find a solid tile with a dashed rim.","実線と点線の重なりを探す。"],
	["条纹墙内不能显形。","You cannot reveal inside stripes.","縞の中では姿を戻せない。"],
	["观察断路中的虚线方框。","Find the missing dotted square.","道の切れ目の点線枠を見る。"],
	["圆环连接不在同一行的两岸。","Rings join the separated banks.","離れた二つの輪を探す。"]]
var layers := []
var cast := []
var layer := 0
var pawns:Array[Vector3i] = []
var marks := []
var width := 5
var steps := 0
var history := []
var hints := 0
var tip := ""
var gold_target := false
var previous := Vector3i.ZERO
var previous_layer := 0
var previous_role := 0
var last := ""
var age := 1.0
var failure := false
var state:Vector3i:
	get: return pawns[layer]
	set(value): pawns[layer]=value
var role:int:
	get: return cast[layer]
var faces:Array:
	get: return layers[layer].faces

func reset(row:Dictionary) -> void:
	layers = row.layers if row.has("layers") else [row]
	cast = row.cast
	width = layers[0].faces[0].size()
	layer=0
	steps=0
	pawns.clear()
	marks.clear()
	history.clear()
	hints=0
	tip=""
	gold_target=false
	last=""
	failure=false
	age=1
	for part in layers:
		var map := {}
		for y in width:
			for x in width:
				var key:String = part.faces[0][y][x]
				if key in ["#","."]: continue
				if not map.has(key): map[key]=[]
				map[key].append(Vector2i(x,y))
		marks.append(map)
		var p:Vector2i=map.S[0]
		pawns.append(Vector3i(p.x,p.y,0))

func cell(p:Vector2i,side:int) -> String:
	if not Rect2i(0,0,width,width).has_point(p): return "#"
	return faces[side&1][p.y][p.x]

func held(i:int) -> bool:
	var s:=pawns[i]
	return layers[i].faces[s.z&1][s.y][s.x]=="E"

func unlocked(i:int) -> bool:
	for j in i:
		if not held(j): return false
	return true

func won(s:Vector3i) -> bool:
	return layer==layers.size()-1 and cell(Vector2i(s.x,s.y),s.z)=="E" and unlocked(layer)

func after(s:Vector3i,action:String,open_gate:=false) -> Vector3i:
	var p:=Vector2i(s.x,s.y)
	var z:=s.z
	var i:=ACTIONS.find(action)
	if i<0 or won(s): return s
	var tile:=cell(p,z)
	if i<4:
		p+=DIR[i]
		if role==0 and cell(p,z)=="#": p+=DIR[i]
	elif action=="seam" or role in [1,5]:
		var key:="@" if action=="seam" else "J" if role==1 else "O"
		if tile!=key: return s
		var pair:Array=marks[layer][key]
		p=pair[1-pair.find(p)]
	elif role==2: z^=1
	elif role==3 and tile!="|": z^=4
	elif role==4 and not z&4:
		for delta in DIR:
			if cell(p+delta,z)=="+": z|=4
	else: return s
	var to:=cell(p,z)
	if to=="#" or (to in ["+","|"] and not z&4): return s
	if to in ["L","E"] and not open_gate and not unlocked(layer): return s
	if role==3 and z&4 and to in ["E","*"]: return s
	if to=="*": z|=2
	if to=="E" and gold_target and not open_gate and layer==layers.size()-1 and not z&2: return s
	return Vector3i(p.x,p.y,z)

func move(action:String) -> void:
	tip=""
	previous=state
	previous_role=role
	previous_layer=layer
	last=action
	age=0
	failure=false
	if action=="undo":
		if history:
			var item:Array=history.pop_back()
			layer=item[0]
			state=item[1]
			steps=item[2]
		else: failure=true
		return
	if action=="swap":
		history.append([layer,state,steps])
		layer=(layer+1)%layers.size()
		return
	var next:=after(state,action)
	if next==state:
		failure=true
		return
	history.append([layer,state,steps])
	state=next
	steps+=1

# Downstream locks depend only on earlier goals. Solve in order with
# predecessors parked. Switching sheets costs no moves.
func local_path(gold:bool) -> Array:
	var queue:=[state]
	var paths:={state:[]}
	for s:Vector3i in queue:
		if cell(Vector2i(s.x,s.y),s.z)=="E":
			if not gold or s.z&2: return paths[s]
			continue
		for action in ACTIONS:
			var next:=after(s,action,true)
			if not paths.has(next):
				paths[next]=paths[s]+[action]
				queue.append(next)
	return []

func solution(gold:=false) -> Array:
	gold = gold or gold_target
	var original:=layer
	var cursor:=layer
	var path:=[]
	for i in layers.size():
		if held(i): continue
		layer=i
		var part:=local_path(gold and i==layers.size()-1)
		if not part:
			layer=original
			return []
		while cursor!=i:
			path.append("swap")
			cursor=(cursor+1)%layers.size()
		path.append_array(part)
	layer=original
	return path
