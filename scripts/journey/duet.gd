extends RefCounted
## Three volumes of co-op sheets. The host alone advances mechanisms and collisions.
const Records = preload("res://scripts/journey/workshop_records.gd")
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
var first := 0
var last := 5
var seconds := 0.0
var falls := 0
var receipts := []
var rules := PackedStringArray()
var marks := {}
const ACTIONS := ["boost","dash","ink","swing","double","fix"]
var remote_anchor := 0
var remote_origin := 0.0
var title: String:
	get: return TITLES[index] if index<6 else Protocol.ROOMS.data[index].title
var hint: String:
	get: return TASKS[index] if index<6 else Protocol.ROOMS.data[index].hint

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

func start(g: Main, same_screen := false, room_id := 0, single := false) -> void:
	if room_id<0 or room_id>=Protocol.ROOMS.data.size(): return
	if g.running: g.to_title()
	first = room_id if single else room_id-room_id%6
	last = first if single else first+5
	receipts.clear()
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
	enter(g,first)

func enter(g: Main, n: int) -> void:
	if n<0 or n>=Protocol.ROOMS.data.size() or not active: return
	state.submit(g,g.arrival,_enter.bind(g,n))

func _enter(g: Main,n: int) -> void:
	index = n
	seconds = 0
	falls = 0
	marks.clear()
	remote_anchor = 0
	rules = str(Protocol.ROOMS.data[n].get("rule","")).split(" ",false)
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
	if ch.game.expedition.workshop.live:
		ch.game.expedition.workshop.build_pair(ch)
		return
	var room: CitySection = ch.room
	var definition: Dictionary = Protocol.ROOMS.data[index]
	room.position.x = definition.x
	room.length = definition.length
	var ids: Array = definition.cast
	room.cast = PackedInt32Array(ids)
	room.landmark = title
	room.hint = hint
	if index>=6:
		build_advanced(ch,definition)
		return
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

func build_advanced(ch,d: Dictionary) -> void:
	var gap := "rope" in rules or "swing" in rules
	var left := (9.6 if "wall" in rules else 7.6) if gap else 13.0
	var right := float(d.spots[1][0])-0.6 if "rope" in rules else float(d.spots[0][0])-0.6 if gap else 16.0
	ch.piece("floor",-2,0,left+2,1.3)
	ch.piece("floor",right,0,22-right,1.3)
	ch.piece("lift",left,0,right-left,0.22,"A")
	ch.piece("floor",-1,7,24,0.5)
	for x in [-1,21]: ch.piece("floor",x,7,1,7)
	if "wall" in rules:
		ch.piece("wall",5,6.5,0.4,6.5,"B")
		ch.piece("ghost",6,0,1.5,1.3,"B",3)
	if "boost" in rules: ch.piece("thin",float(d.spots[1][0])-2,4,4.8)
	if "steps" in rules or "ink" in rules:
		ch.piece("thin",3,1,2.1)
		ch.piece("thin",5.3,2,2.5)
		if "ink" in rules: ch.piece("trace",7.8,2,5.1)
		else: ch.piece("thin",7.9,3,3.3)
	if "knot" in rules:
		ch.piece("knot",11,4,0.6,0.6,"pull")
		ch.piece("lift",9,1,4,0.24,"pull")
	if "rope" in rules: ch.piece("rope",right,0,0.55,0.5)
	if "swing" in rules:
		ch.piece("swing",9,5,0.55,0.55)
		if "double" in rules: ch.piece("swing",11.45,5.6,0.55,0.55)
	for i in 2:
		var blue: bool = d.cast[i]==2
		ch.pads.append(ch.piece("gravity" if blue else "pad",d.spots[i][0],5.65 if blue else d.spots[i][1],1.65,0.95 if blue else 0.2,"",d.cast[i]))

func ready_pair(g: Main) -> bool:
	var a := g.abilities
	var pads = g.chapter.pads
	var both: bool = pads[0].occupants!=0 and pads[1].occupants!=0
	if index in [2,4] or "wall" in rules:
		if not g.section.opened("B"): return false
	if g.section.opened("boost"): marks.boost = true
	if "dash" in rules and g.roster.member(0).dash>0: marks.dash = true
	if "swing" in rules and a.anchor and a.anchor.kind=="swing" and not a.owner.is_on_floor():
		if not "sky" in rules or pads[1].occupants:
			if a.anchor.position.x<11: marks.swing = true
			elif marks.has("swing") and marks.has("transfer"): marks.double = true
	if "ink" in rules or index==5:
		for p in g.section.pieces:
			if p.kind=="trace" and p.enabled: marks.ink = true
		if not marks.has("ink"): return false
	if "boost" in rules and not g.section.opened("boost"): return false
	if "knot" in rules and not g.section.opened("pull"): return false
	if "rope" in rules and not marks.has("fix") and (not a.line or not a.line.enabled): return false
	for key in ["fix","dash","swing","double"]:
		if key in rules and not marks.has(key): return false
	return both

func record_room(g: Main,n: int,ms: int,miss: int) -> bool:
	if not active or g.expedition.workshop.live or finished or n!=first+receipts.size() or n!=index or n>last or ms<1 or ms>86400000 or miss<0 or miss>65535: return false
	receipts.append([n,ms,miss])
	var cfg := g.expedition.workshop.config(g)
	var room: Dictionary = Protocol.ROOMS.data[n]
	var key := Records.key(room,"best")
	cfg.set_value("workshop",Records.key(room,"done"),1)
	var prior := Records.value(cfg,key)
	if not prior is int or prior<=0 or ms<prior: cfg.set_value("workshop",key,ms)
	if miss==0: cfg.set_value("workshop",Records.key(room,"clean"),1)
	if not local and link.host: link.receipt(n,ms,miss)
	if n==last: complete(g)
	else: g.settings.save_progress()
	return true

func complete(g: Main) -> void:
	if finished or receipts.size()!=last-first+1: return
	finished = true
	g.settings.cfg.set_value("together","duets",int(g.settings.cfg.get_value("together","duets",0))+1)
	g.settings.save_progress()
	Sfx.play("complete",-6)
	g.expedition.workshop.show(g,"duet_end")

func step(g: Main, dt: float) -> void:
	if guest or finished: return
	if g.expedition.workshop.live:
		g.expedition.workshop.pair_step(g)
		return
	if not g.section.opened("A"):
		if ready_pair(g):
			charge = minf(1,charge+dt*2.6)
		else:
			charge = maxf(0,charge-dt*3)
		if charge>=1:
			g.section.seal("A")
			g.helpers.connect_pair(g.players[0],g.players[1])
		return
	for p in g.players:
		if p.dying or p.position.x-g.section.position.x<18 or p.gravity_dir<0 or p.hidden_body() or not p.is_on_floor(): return
	if record_room(g,index,clampi(roundi(seconds*1000),1,86400000),mini(falls,65535)) and not finished:
		enter(g,index+1)

func instruction(g: Main) -> String:
	if g.section.opened("A"):
		if 2 in g.section.cast and g.roster.member(2).gravity_dir<0: return "蓝翻回地面，和同伴一起走到出口右侧。"
		if 3 in g.section.cast and g.roster.member(3).hidden_body(): return "紫解除隐身，和同伴一起走到出口右侧。"
		return "两人并肩在出口右侧落地。"
	if charge>0 and g.chapter.pads[0].occupants and g.chapter.pads[1].occupants: return "两枚印记亮起，稍等片刻。"
	if ("wall" in rules or index in [2,4]) and not g.section.opened("B"): return "紫隐身穿墙，在墙后暗记处停留。"
	if "double" in rules and marks.has("swing") and not marks.has("double"): return "橙越过第一环时按跳跃换环，在右岸松绳。"
	if "fix" in rules and marks.has("fix"): return "线桥已固定，白过桥，橙守住左印。"
	if "boost" in rules and marks.has("boost"): return "上台后守住右印，黄在低处接应。"
	if "knot" in rules and g.section.opened("pull"): return "牵引台已升起，红冲刺上台，橙守左印。"
	if "swing" in rules and marks.has("swing") and not "double" in rules: return "橙向右摆，上岸后松绳，双方守住同色印。"
	return hint

func hud(ui) -> void:
	var g: Main = ui.game
	var center: Vector2 = ui.bounds.get_center()
	var y: float = ui.bounds.position.y+38
	if g.expedition.workshop.live:
		g.expedition.workshop.View.hud(ui,true)
		return
	if guest and remote_anchor:
		for item in g.section.pieces:
			if item.kind not in ["rope","swing","knot"]: continue
			if (remote_anchor==2)!=(item.kind=="swing" and item.position.x>11): continue
			var end: Vector2 = g.paper.screen(item.midpoint())
			var origin: Vector2 = g.paper.screen(g.players[0].position)
			if item.kind=="rope":
				end = g.paper.screen(item.global_position)
				origin = g.paper.screen(Vector3(g.section.position.x+remote_origin,0,0))
			ui.draw_line(origin,end,Color("ff9038"),5,true)
			ui.draw_circle(end,5,Ink.GOLD)
	var caption := title
	if g.section.opened("A"): caption = "一起到达右岸"
	if away: caption = "等待同伴"
	if finished: caption = "六折完成"
	var who := "P1 · P2" if local else ("P2" if guest else "P1")
	Ink.center(ui,Vector2(center.x,y),who+"   "+str(index-first+1)+" / "+str(last-first+1)+"    "+Ui.Lang.text(caption),20,Ink.PAPER,true,315)
	ui.draw_rect(Rect2(center.x-72,y+19,144,4),Color(Ink.PAPER,0.25))
	ui.draw_rect(Rect2(center.x-72,y+19,144*charge,4),Ink.GOLD)
	var settle := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.32,g.clock)
	for i in 2:
		var pos := Vector2(center.x+(1-2*i)*(-100-34*(1-settle)+20*charge),y+21)
		var lit:bool = g.chapter.pads[i].occupants!=0 or g.section.opened("A")
		ui.draw_rect(Rect2(pos-Vector2(6,6),Vector2(12,12)),Ink.MINT if lit else Ink.PAPER,lit,-1 if lit else 2)
	if not finished and g.settings.option("notes"):
		Ink.center(ui,Vector2(center.x,y+42),instruction(g),18,Ink.PAPER,true,620)
	if finished:
		ui.chip(Rect2(center-Vector2(130,32),Vector2(260,64)),"返回标题","team_exit",true)

func poll(g: Main, dt: float) -> void:
	if local: return
	link.poll(g,dt)
	if not link.error: return
	var msg := link.error
	link.close()
	if active:
		if finished:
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
	remote_anchor = data.anchor
	remote_origin = data.origin
	for i in ACTIONS.size():
		if data.actions & (1<<i): marks[ACTIONS[i]] = true
	away = bool(data.flags&8)
	if away: g.controls.clear()
	if data.flags&4 and not finished: return
	if data.flags&16: g.section.seal("pull")
	if data.flags&1: g.section.seal("A")
	if data.flags&2: g.section.seal("B")
	for i in 2:
		g.players[i].apply_replica(data.actors[i])
		g.chapter.pads[i].occupants = data.actors[i].occupants
	for part in g.section.pieces:
		if part.kind=="trace" and part.enabled!=data.trace: part.set_solid(data.trace)
