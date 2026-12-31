extends RefCounted
## Independent run checkpoints. The room, offers and costs are functions of the
## chosen seed and depth. Opening a menu never consumes a draw.
const Pool=preload("res://data/creases.json")
const Journey=preload("res://data/paper_trail.json")
const Board=preload("res://scripts/journey/puzzle_board.gd")
const NAMES=["红","黄","蓝","紫","白","橙"]
const ZONES=["起稿","套印","装订"]
const TRIAL=["滚筒校样","悬空运输","千折成册"]
const ECHO=["长步","托灯","倒读","隐迹","修边","回缆"]
const DETAILS=["每级多给两步","每级增加两格纸厚并补满","每级每房免费提示一次","每级抵消一次撤销磨损","每级过关修复一格","每级每房多收一张余纸"]
const RELICS=["薄金纸","复写轮","缝书针","藏书票","风向尺","旧锚"]
const POWERS=["金印额外修复三格","每房首个提示免费","超额步数的磨损减半","每房多得两张余纸","每房多给四步","试炼结算额外修复五格"]
const SECTION="thousand_26"
const TOPICS=["灯下书摊","雨夜驿站","纸窗来信"]
var state: Dictionary={}
var board:=Board.new()
var message:=""
var phase: String:
	get: return state.get("phase","home")
var depth: int:
	get: return state.get("depth",0)
var span: int:
	get: return 6 if state.get("length",24)==12 else 8
var act: int:
	get: return mini(2,floori(depth/float(span)))
var trial: bool:
	get: return (depth+1)%span==0
var cap: int:
	get: return 10+2*level(1)
var offers: Array=[]
var active_room: Dictionary={}
var allowed:=0
var preview: Array=[]
var record:=0
var confirm:=false

func level(i:int) -> int:
	return state.echo[i] if state.has("echo") else 0

func relic(i:int) -> int:
	return int(state.has("relics") and state.relics.has(i))

func roll(salt:int,n:int) -> int:
	var rng:=RandomNumberGenerator.new()
	rng.seed=state.seed+salt*104729+depth*14369
	return rng.randi_range(0,n-1)

func start(code:int,length:int,calm:bool) -> void:
	state={"phase":"fork","seed":code,"depth":0,"length":length,"calm":calm,"hp":10,"paper":4,"score":0,"crew":[code%6],"echo":[0,0,0,0,0,0],"relics":[],"visited":[],"room":-1,"branch":0,"spent":0,"tips":0,"undos":0,"stars":0,"rolls":0,"moves":[]}
	confirm=false
	message=""
	prepare()

func valid(s:Dictionary) -> bool:
	if s.is_empty(): return true
	for k in ["seed","depth","length","hp","paper","score","room","branch","spent","tips","undos","stars","rolls"]:
		if not s.get(k) is int or s[k]<(-1 if k=="room" else 0) or s[k]>2147483647:return false
	if not s.get("moves") is Array or s.moves.size()>2048:return false
	for code in s.moves:
		if not code is int or code not in [1,2,3,4,5,6,9]:return false
	if s.get("phase") not in ["fork","room","draft","shop","event","seal","lost","won"]: return false
	if not s.get("calm") is bool or s.length not in [12,24] or s.depth>s.length or s.branch>1: return false
	if s.depth==s.length and s.phase not in ["won","lost"]:return false
	if s.room>=58 or (s.phase=="room" and s.room<0):return false
	for k in ["crew","echo","relics","visited"]:
		if not s.get(k) is Array or s[k].size()>58:return false
		for z in s[k]:
			if not z is int or z<0 or z>int({"crew":5,"echo":3,"relics":5,"visited":57}[k]):return false
	return s.echo.size()==6 and s.crew.size() in [1,2,3] and s.visited.size()<=24

func restore(cfg: ConfigFile) -> void:
	var saved=cfg.get_value(SECTION,"run",{})
	state=saved.duplicate(true) if saved is Dictionary and valid(saved) else {}
	var old=cfg.get_value(SECTION,"best",0)
	record=old if old is int else 0
	confirm=false
	message=""
	prepare()

func save(cfg:ConfigFile) -> void:
	cfg.set_value(SECTION,"run",state.duplicate(true))
	if phase=="won" and not state.calm:
		record=maxi(record,state.score)
		cfg.set_value(SECTION,"best",record)

func row(n:int) -> Dictionary:
	var entry:Dictionary=Pool.data[n] if n<36 else Journey.data[n-36]
	return {"id":n,"title":entry.title[Ui.Lang.language] if n<36 else entry.title,"cast":entry.cast,"layers":entry.layers}

func layout(n:int) -> Dictionary:
	var out:=row(n).duplicate(true)
	var turn:=roll(103+n,8)
	# Apply one isometry to all faces, preserving seam pairs and reverse cells.
	for part in out.layers:
		for face in part.faces:
			var w:int=face.size()
			var origin:Array=face.duplicate()
			for y in w:
				var line:=""
				for x in w:
					var pt:=Vector2i(w-1-x if turn&4 else x,y)
					for j in (turn%4):pt=Vector2i(w-1-pt.y,pt.x)
					line+=origin[pt.y][pt.x]
				face[y]=line
	return out

func choices() -> Array:
	var pool:=[]
	for i in 58:
		if state.visited.has(i):continue
		var parts:int=row(i).cast.size()
		if trial:
			if parts==3:pool.append(i)
		elif parts<=act+1:pool.append(i)
	if pool.size()<2:
		for i in 58:
			if not state.visited.has(i) and not pool.has(i):pool.append(i)
	var first:int=pool.pop_at(roll(1,pool.size()))
	return [first,pool[roll(2,pool.size())]]

func prepare() -> void:
	offers.clear()
	preview.clear()
	match phase:
		"fork":
			for n in choices():preview.append(layout(n))
		"room":
			active_room=layout(state.room)
			board.reset(active_room)
			board.gold_target=trial and act>0
			var route:=board.solution()
			allowed=route.size()-active_room.cast.size()+1+level(0)*2+4*relic(4)+maxi(0,3-act-state.branch*2)
			for i in state.moves:
				if board.won(board.state):break
				board.move("undo" if i==6 else ("seam" if i==9 else Board.ACTIONS[i-1]))
				if board.held(board.layer) and board.layer<board.layers.size()-1:board.layer+=1
			for who in active_room.cast:
				if state.crew.has(who):allowed+=2
		"draft","shop","seal":
			var bag:=[]
			for i in 6:
				if phase=="draft" and level(i)<3:bag.append(i)
				if phase=="seal" and not state.relics.has(i):bag.append(i)
				if phase=="shop" and not state.crew.has(i):bag.append(i)
			for j in 3:offers.append(bag.pop_at(roll(15+j+state.rolls*3,bag.size())) if bag else -1)

func power() -> int:
	return level(2)+relic(1)+int(state.crew.has(2) and state.crew.has(3))

func status() -> String:
	var team:=""
	for member in state.crew:team+=NAMES[member]
	return Ui.Lang.text("%s  %02d / %d     纸厚 %s     余纸 %d     同行 %s")%[ZONES[act],mini(depth+1,state.length),state.length,"∞" if state.calm else str(state.hp),state.paper,team]

func adjust_hp(change:int) -> void:
	if state.calm and change<0:return
	state.hp=clampi(state.hp+change,0,cap)
	if state.hp==0:
		state.phase="lost"
		message="纸册耗尽，保留本局装订记录。"

func open_room(i:int) -> void:
	state.room=preview[i].id
	state.branch=i
	state.phase="room"
	state.moves=[]
	state.spent=0
	state.tips=0
	state.undos=0
	message=""
	prepare()

func finish() -> void:
	var star:=int(bool(board.state.z&2))
	var extra:=maxi(0,state.spent-allowed)
	var cost:=ceili(extra/float(1+relic(2)))
	if trial and act==0:cost+=int(state.undos>1)
	if trial and act==2:cost+=maxi(0,state.tips-power())
	adjust_hp(-cost)
	if phase=="lost":return
	var reward:int=2+state.branch*3+level(5)+star+2*relic(3)
	if state.crew.has(0) and state.crew.has(1) and extra==0:reward+=2
	adjust_hp(level(4)+star*(3*relic(0)+int(state.crew.has(4) and state.crew.has(5)))+int(trial)*(2+5*relic(5)))
	state.paper+=reward
	state.stars+=star
	state.score+=maxi(10,100+50*state.branch+40*star+100*int(trial)-cost*9-state.tips*4)
	state.visited.append(state.room)
	state.phase="seal" if trial else ("shop" if depth%span==2 else ("event" if depth%span==4 else "draft"))
	state.depth+=1
	if depth==state.length:state.phase="won"
	message=Ui.Lang.text("余纸 +%d   ·   磨损 %d   ·   本局 %d 分")%[reward,cost,state.score]
	prepare()

func move(i:int) -> void:
	message=""
	if i==7:
		var path:=board.solution()
		if not path:
			message="请撤销或重置这一房。"
			return
		if state.tips>=power():
			if state.paper<1:
				message="余纸不足。"
				return
			state.paper-=1
		state.tips+=1
		message="下一步  ·  "+str({"up":"向上","left":"向左","right":"向右","down":"向下","fold":"能力","seam":"折缝"}.get(path[0],"换层"))
		return
	if i==8:
		adjust_hp(-1)
		if phase=="room":
			state.moves=[]
			state.spent=0
			prepare()
		return
	if state.moves.size()>=2048:
		message="本房记录已满，请重置。"
		return
	if i==6:
		if board.history.is_empty():return
		state.moves.append(i)
		state.undos+=1
		if state.undos<=level(3):state.spent=maxi(0,state.spent-1)
		board.move("undo")
	else:
		var action:String="seam" if i==9 else Board.ACTIONS[i-1]
		board.move(action)
		if board.failure:
			message="这一步无法落脚。"
			return
		state.moves.append(i)
		state.spent+=1
		if board.won(board.state):finish()
		elif board.held(board.layer):board.layer+=1

func select(i:int) -> void:
	message=""
	if confirm:
		confirm=false
		if i==1:state={}
		return
	if phase=="home":
		start(randi_range(100001,999998),12 if i==2 else 24,i==3)
		return
	if phase in ["won","lost"]:
		if i==1:start(state.seed,state.length,state.calm)
		else:state={}
		return
	if i==10:
		confirm=true
		return
	if phase=="room":
		move(i)
		return
	if phase=="fork":
		open_room(i-1)
		return
	if phase=="event":
		match i:
			1: adjust_hp(3)
			2:
				if state.hp<=2 and not state.calm:
					message="纸厚不足，不能用最后两格交换。"
					return
				adjust_hp(-2)
				state.paper+=7
			3:
				state.crew.push_back(state.crew.pop_front())
				state.paper+=2
	elif i==5:
		if state.paper<2:
			message="重抽需要两张余纸。"
			return
		state.paper-=2
		state.rolls+=1
		prepare()
		return
	elif i==4:
		if phase=="shop":
			if state.paper<3:
				message="修复需要三张余纸。"
				return
			state.paper-=3
			adjust_hp(5)
		else:adjust_hp(3)
	elif i in [1,2,3]:
		var n:int=offers[i-1]
		if n<0:
			state.paper+=3
		elif phase=="draft":
			state.echo[n]+=1
			if n==1:adjust_hp(cap)
		elif phase=="seal":state.relics.append(n)
		else:
			if state.paper<4:
				message="招募需要四张余纸。"
				return
			state.paper-=4
			if state.crew.size()>=3:state.crew.pop_front()
			state.crew.append(n)
	state.phase="fork"
	prepare()

