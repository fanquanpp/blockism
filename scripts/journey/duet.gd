extends RefCounted
## Six short co-op sheets. The host alone advances mechanisms and collisions.
const Link = preload("res://scripts/journey/team_link.gd")
const Protocol = preload("res://scripts/journey/lan_protocol.gd")
const TITLES := ["双印","倒影","穿页","高低台","上下两面","合页"]
const TASKS := [
	"同时踩住两枚同色印记，等桥展开。",
	"蓝翻到顶面，红在地面回应。",
	"紫穿过薄墙点亮暗记，再与红对齐。",
	"黄登上高台，白在低处接应。",
	"紫打开薄墙，蓝从上方对齐。",
	"白先描出断路。两人站稳，等最后一折展开。"]
var link := Link.new()
var state
var active: bool:
	get: return state!=null and state.session_type==state.Type.DUET
var local := false
var index := 0
var charge := 0.0
var finished := false
var away := false
var saved_stage := 0
var guest: bool:
	get: return active and not local and not link.host

static func supports_local() -> bool:
	return not OS.has_feature("mobile")

func start(g: Main, same_screen := false) -> void:
	if same_screen and not supports_local(): return
	local = same_screen
	g.helpers.release_pads()
	if local and g.overlay.pad: g.helpers.pad1 = g.overlay.controller.owner
	saved_stage = g.chapter.stage
	state.start(state.Type.DUET)
	finished = false
	away = false
	state.locate(state.Place.PAGE)
	g.chapter.dialogue.clear()
	g.helpers.coop = true
	enter(g,0)

func enter(g: Main, n: int) -> void:
	if n<0 or n>=Protocol.ROOMS.data.size() or not active: return
	state.submit(g,g.arrival,_enter.bind(g,n))

func _enter(g: Main,n: int) -> void:
	index = n
	charge = 0
	g.chapter.stage = 1
	g.chapter.collected = false
	g.controls.clear()
	g.overlay.pair_deck.clear()
	if link.host and not local: link.epoch = (link.epoch+1)&0xffff
	g.chapter._build()
	g.roster.assign_leader(g.players[1 if guest else 0].index)
	g.helpers.partner = g.players[0 if guest else 1]
	g.follow.reset()

func close(g: Main) -> void:
	link.close()
	if active:
		g.chapter.stage = saved_stage
		g.helpers.coop = false
		g.helpers.release_pads()
	if active: state.end_mode(state.Type.DUET)
	local = false
	away = false

func build(ch) -> void:
	var room: CitySection = ch.room
	var definition: Dictionary = Protocol.ROOMS.data[index]
	room.position.x = definition.x
	room.length = definition.length
	var ids: Array = definition.cast
	room.cast = PackedInt32Array(ids)
	room.landmark = TITLES[index]
	room.hint = TASKS[index]
	var split := 13.0 if index!=5 else 14.0
	ch.piece("floor",-2,0,split+2,1.3)
	ch.piece("floor",16,0,6,1.3)
	ch.piece("lift",split,0,16-split,0.22,"A")
	ch.piece("floor",-1,7,24,0.5)
	ch.piece("floor",21,7,1,7)
	ch.piece("floor",-1,7,1,7)
	if index in [2,4]:
		ch.piece("wall",5,6.5,0.4,6.5,"B")
		ch.piece("ghost",6,0,1.5,1.3,"B",3)
	if index in [3,5]:
		ch.piece("thin",3,1.0,2.2)
		ch.piece("thin",5.5,2.0,2.5)
	if index==5:
		ch.piece("trace",7.9,2.0,4.5)
	for i in 2:
		var x := [4.1,9.6][i] as float
		if index==2: x = 8.1+i*2.6
		if index==3 and i==0: x = 6.0
		if index==4: x = 9.5
		if index==5: x = 6.0+i*4.3
		var y := 2.0 if (index==3 and i==0) or index==5 else 0.0
		var blue: bool = ids[i]==2
		ch.pads.append(ch.piece("gravity" if blue else "pad",x,5.65 if blue else y,1.65,0.95 if blue else 0.2,"",ids[i]))

func complete(g: Main) -> void:
	if finished: return
	finished = true
	g.settings.cfg.set_value("together","duets",int(g.settings.cfg.get_value("together","duets",0))+1)
	g.settings.save_progress()
	Sfx.play("complete",-6)

func step(g: Main, dt: float) -> void:
	if guest or finished: return
	var ch = g.chapter
	if not g.section.opened("A"):
		var aligned: bool = ch.pads[0].occupants!=0 and ch.pads[1].occupants!=0
		if index in [2,4] and not g.section.opened("B"): aligned = false
		if aligned:
			charge = minf(1,charge+dt*2.6)
		else:
			charge = maxf(0,charge-dt*3)
		if charge>=1:
			g.section.seal("A")
			g.helpers.connect_pair(g.players[0],g.players[1])
		return
	for p in g.players:
		if p.dying or p.position.x-g.section.position.x<18 or p.gravity_dir<0 or p.hidden_body() or not p.is_on_floor(): return
	if index==5:
		complete(g)
	else:
		enter(g,index+1)

func hud(ui) -> void:
	var g: Main = ui.game
	var center: Vector2 = ui.bounds.get_center()
	var y: float = ui.bounds.position.y+38
	var caption: String = TITLES[index]
	if g.section.opened("A"): caption = "一起到达右岸"
	if away: caption = "等待同伴"
	if finished: caption = "六折完成"
	var who := "P1 · P2" if local else ("P2" if guest else "P1")
	Ink.center(ui,Vector2(center.x,y),who+"   "+str(index+1)+" / 6    "+Ui.Lang.text(caption),20,Ink.PAPER,true,315)
	ui.draw_rect(Rect2(center.x-72,y+19,144,4),Color(Ink.PAPER,0.25))
	ui.draw_rect(Rect2(center.x-72,y+19,144*charge,4),Ink.GOLD)
	if local and ui.touch() and not finished and g.settings.option("notes"):
		Ink.center(ui,Vector2(center.x,y+42),TASKS[index] if not g.section.opened("A") else "一起到达右岸",18,Ink.PAPER,true,620)
	if finished:
		ui.chip(Rect2(center-Vector2(130,32),Vector2(260,64)),"返回标题","team_exit",true)

func poll(g: Main, dt: float) -> void:
	if local: return
	link.poll(g,dt)
	if not link.error: return
	var msg := link.error
	link.close()
	if active:
		if finished and supports_local():
			local = true
			return
		if not guest and supports_local():
			local = true
			away = false
			g.helpers.second.clear()
			g.toast("同伴已离开，已转为本地双人")
			return
		g.to_title()
		g.overlay.open("expedition")
	g.expedition.book.page(g.overlay,"network")
	g.expedition.message = msg

# Only validated frames reach the simulation owner.
func apply_authority(g: Main,data: Protocol.TeamFrame,rebuild: bool) -> void:
	if rebuild: enter(g,data.stage)
	charge = data.charge
	away = bool(data.flags&8)
	if away: g.controls.clear()
	if data.flags&4 and not finished: complete(g)
	finished = bool(data.flags&4)
	if data.flags&1: g.section.seal("A")
	if data.flags&2: g.section.seal("B")
	for i in 2:
		g.players[i].apply_replica(data.actors[i])
		g.chapter.pads[i].occupants = data.actors[i].occupants
	for part in g.section.pieces:
		if part.kind=="trace" and part.enabled!=data.trace: part.set_solid(data.trace)
