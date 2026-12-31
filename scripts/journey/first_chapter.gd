extends RefCounted
const DuetRules = preload("res://scripts/journey/duet.gd")
## Each story fold is a continuation of one street. Save the street ID, never its rank.
const ROOMS = preload("res://data/story_rooms.json")
var trail := preload("res://scripts/journey/paper_trail.gd").new()
var preview := -1
const SCRIPT = preload("res://scripts/journey/chapter_one.json")
const Print = preload("res://scripts/art/story_print.gd")
const ShapeArt = preload("res://scripts/art/chapter_geometry.gd")
var STREETS: Array[int] = []

func _init() -> void:
	for sheet in ROOMS.data: STREETS.append(Main.content_id(sheet.entry))

func event() -> String:
	return EVENTS.data[ROOMS.data[stage].id].handler

const Quests = preload("res://scripts/journey/quest_log.gd")
const EVENTS = preload("res://data/story_events.json")
var game: Main
var active: bool:
	get: return game!=null and game.session.location==game.session.Place.PAGE
var stage := 0
var mode := ""
var dialogue := preload("res://scripts/ui/street_dialogue.gd").new()
var spoken := 0
var collected := false
var log_view := false
var page := 0
var flip := false
var pages: Array = []
var room: CitySection
var past: Array[Vector3] = []
var playback: Array[Vector3] = []
var last_actor := -1
var last_echo := 0
var frame := 0
var ghost := Vector3.ZERO
var folded := false
var fold_time := -1.0
var progress := 0
var pads: Array[CityPiece] = []

var from_menu := false
var cover_choice := 0
var poster_choice := 0
var puzzle := preload("res://scripts/journey/page_game.gd").new()
var seat_time := -1.0
var seat_armed := true

func menu() -> void:
	log_view = false
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true
	var profile := game.settings.cfg
	stage = clampi(int(profile.get_value("chapter1","stage",0)),0,ROOMS.data.size()-1)
	var saved = profile.get_value("chapter1","page_id","")
	for i in ROOMS.data.size():
		if ROOMS.data[i].id==saved:
			stage = i
			break
	show("menu")

func approach(n: int) -> void:
	dialogue.clear()
	preview = STREETS.find(n)
	if preview<0 or game.returning or game.wells.inside: return
	stage = preview
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true
	var opening: Dictionary = EVENTS.data[ROOMS.data[stage].id].cues.enter
	if opening.end>0:
		dialogue.enqueue(SCRIPT.data[int(ROOMS.data[stage].dialogue)].lines[0],stage,opening)
	else:
		preview = -1

func cross(n: int, resume := false) -> bool:
	var next := STREETS.find(n)
	if game.session.changing or game.duet.active or next<0 or game.expedition.active or game.wells.inside: return false
	return game.session.submit(game,game.arrival,_cross.bind(n,next,resume))

func _cross(n: int,next: int,resume: bool) -> void:
	stage = next
	game.settings.cfg.set_value("chapter1","street",n)
	var carry := not resume and preview==stage and not game.returning
	preview = -1
	game.wells.leave()
	game.session.start()
	game.session.locate(game.session.Place.PAGE)
	game.crossed_seam = false
	game.returning = false
	_begin(carry)

func start() -> void:
	cross(STREETS[stage],true)

func continue_street() -> void:
	var n := Main.following(STREETS[stage])
	var left := dialogue.pending.duplicate()
	if dialogue.words:
		left.push_front(dialogue.current)
	var before := game.arrival
	game.enter(n,false)
	if before==game.arrival: return
	game.controls.clear()
	dialogue.pending.assign(left)
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true

func show(kind: String) -> void:
	mode = kind
	game.overlay.open("chapter")
	if kind=="book": game.overlay.focus = 2 if pages.size()>1 else 0
	if kind=="puzzle": game.overlay.focus = 1

func begin(carry := false) -> void:
	game.session.submit(game,game.arrival,_begin.bind(carry))

func _begin(carry: bool) -> void:
	var cfg := game.settings.cfg
	cfg.set_value("chapter1","stage",stage)
	cfg.set_value("chapter1","page_id",ROOMS.data[stage].id)
	game.settings.commit()
	if not carry: dialogue.clear()
	dialogue.muted = cfg.get_value("access","quiet_story",false)==true
	spoken = 1 if carry else 0
	collected = false
	_build()
	perform("enter")

func perform(trigger: String) -> void:
	var cue: Dictionary = EVENTS.data[ROOMS.data[stage].id].cues[trigger]
	var end := int(cue.end)
	var script: Array = SCRIPT.data[int(ROOMS.data[stage].dialogue)].lines
	for i in range(spoken,mini(end,script.size())):
		dialogue.enqueue(script[i],stage,cue)
	spoken = maxi(spoken,mini(end,script.size()))

func stop() -> void:
	if not active:
		return
	game.session.locate(game.session.Place.STREET)
	dialogue.clear()
	pads.clear()
	if is_instance_valid(room):
		room.queue_free()
	room = null
	game.section = null
	game.paper.current_act = -1
	game.index = game.settings.checkpoint()

func piece(kind: String, x: float, y: float, width: float, height := 0.2, circuit := "", id := -1) -> CityPiece:
	var item := CityPiece.new()
	item.kind = kind
	item.position = Vector3(x,y,0)
	item.width = width
	item.height = height
	item.circuit = circuit
	item.pigment = id
	item.name = "part_%d"%room.get_child_count()
	room.add_child(item)
	return item

func build() -> void:
	game.session.submit(game,game.arrival,_build)

func _build() -> void:
	mode = "play"
	if is_instance_valid(room):
		room.queue_free()
	pads.clear()
	past.clear()
	playback.clear()
	last_actor = -1
	frame = 0
	folded = false
	fold_time = -1
	progress = 0
	seat_time = -1.0
	seat_armed = true

	room = CitySection.new()
	room.position.x = -65.0
	room.cast = PackedInt32Array(ROOMS.data[stage].cast)
	room.length = 20
	room.landmark = SCRIPT.data[int(ROOMS.data[stage].dialogue)].title
	room.hint = ROOMS.data[stage].hint
	if game.duet.active:
		game.duet.build(self)
	else:
		for row in ROOMS.data[stage].pieces:
			var part := piece(row.kind,row.x,row.y,row.width,row.height,row.circuit,int(row.role))
			if row.trigger: pads.append(part)
	piece("door",17.5,6.5,0.5,6.5,"A")
	game.add_child(room)
	game.index = int(game.duet.Protocol.ROOMS.data[game.duet.index].scenery) if game.duet.active else STREETS[stage]
	game.reset_room(room)
	game.roster.assemble(room.cast,room.position,false)
	# Keep the active shape in front. No parked teammate blocks the first step.
	for i in game.players.size():
		var mate := game.players[i]
		var rank := 5-mate.index if event()=="connection" else i
		var x := 1.45+maxi(0,game.players.size()-3)*0.66-rank*0.66
		if game.duet.active:
			var lead_right := "swing" in game.duet.rules and not "sky" in game.duet.rules
			x = 1.1+(1-i if lead_right else i)*1.25
		mate.spawn_pos.x = room.position.x+x
		mate.recall_to(mate.spawn_pos)
	game.helpers.reset()
	game.follow.reset()
	game.camera.position = Vector3(room.position.x+8,2.15,16)
	game.camera.reset_physics_interpolation()
	game.paper.refresh()
	game.music.set_motif(Main.SCORE[PrintArt.act(game.index)])
	if game.overlay.screen!="play":
		game.overlay.open("play")
	else:
		# Keep movement held across consecutive rooms, including a live touch stick.
		game.overlay.deck.subtitle_count = -1

func snapshot() -> Dictionary:
	if not active:
		return {}
	return {"past":past.duplicate(),"playback":playback.duplicate(),"last_actor":last_actor,"last_echo":last_echo,"frame":frame,"folded":folded,"fold_time":fold_time,"seat_armed":seat_armed,"seat_time":seat_time,"progress":progress,"ghost":ghost}

func restore(data: Dictionary) -> void:
	for k in data:
		set(k,data[k].duplicate() if data[k] is Array else data[k])

func step(_dt: float) -> void:
	var cfg := game.settings.cfg
	var p := game.roster.leader()
	var x := p.position.x-room.position.x
	var rule: Dictionary = EVENTS.data[ROOMS.data[stage].id]
	match rule.handler:
		"fold": _fold(p,x,rule)
		"echo": _echo(p)
		"layers": _layers()
		"connection": _connection(p,x,rule)
	if room.opened("A") and not game.helpers.checkpoint and p.is_on_floor():
		game.helpers.remember(true)
	if room.opened("A") and not collected:
		perform("clear")
		Quests.record(cfg,ROOMS.data[stage].id,"clear")
		collected = true
		cfg.set_value("chapter1","read",maxi(stage+1,int(cfg.get_value("chapter1","read",0))))
		game.settings.save_progress()
	if x>rule.exit_x and p.is_on_floor() and not p.hidden_body() and p.gravity_dir>0 and room.opened("A"):
		if event()=="connection":
			cfg.set_value("chapter1","seat",room.opened("seat"))
			cfg.set_value("chapter1","finished",true)
			Sfx.play("complete",-6)
		continue_street()

func _fold(p: Player,x: float,rule: Dictionary) -> void:
	if not room.opened("A"):
		if x>rule.fold_x and not folded:
			game.helpers.remember()
			p.recall_to(p.spawn_pos)
			game.follow.reset()
			folded = true
			perform("fold")
			game.toast("同一座门牌。检收记录写着「结构未稳定」。")
		elif folded and pads[0].occupants and fold_time<0:
			fold_time = game.clock
			Sfx.play("paper")
		if fold_time>=0 and (SettingsManager.reduced_motion or game.clock-fold_time>=0.55):
			room.seal("A")
			game.toast("纸层沿折痕合拢了。门牌背面有一道圆环印。")

func _echo(p: Player) -> void:
	if not room.opened("A"):
		if last_actor!=p.index:
			last_echo = maxi(0,last_actor)
			playback = past.duplicate()
			past.clear()
			frame = 0
			last_actor = p.index
		past.append(p.position)
		if past.size()>Engine.physics_ticks_per_second*5:
			past.pop_front()
		if frame<playback.size():
			ghost = playback[frame]
			frame += 1
			var on_left := absf(ghost.x-pads[0].midpoint().x)<0.86 and absf(ghost.y)<0.9
			if on_left and pads[1].occupants:
				room.seal("A")
				game.toast("这一页还有另一边。")
		if pads[0].occupants and pads[1].occupants:
			room.seal("A")

func _layers() -> void:
	if progress<3 and pads[progress].occupants:
		game.toast(["不同颜色的细纤维沉积下来。","工序模型把薄薄的纤维压成纸。","街道的剖面里，也是层层叠叠的纸。"][progress])
		progress += 1
		perform("step"+str(progress))
		if progress==3:
			room.seal("A")

func _connection(p: Player,x: float,rule: Dictionary) -> void:
	if progress<3:
		var i := progress*2
		if pads[i].occupants and pads[i+1].occupants:
			game.helpers.connect_pair(game.roster.member(i),game.roster.member(i+1))
			room.seal("layer"+str(progress))
			progress+=1
			perform("step"+str(progress))
			game.toast(["细丝在透光台上聚拢。","纤维交织，纸面有了厚度。","六种颜色汇进同一张原纸。"][progress-1])
			if progress==3:
				room.seal("A")
	if progress==3 and not room.opened("seat"):
		# The upper landing is optional. The lower exit remains open throughout.
		var on_fold: bool = x>rule.seat[0] and x<rule.seat[1] and p.is_on_floor() and p.gravity_dir>0 and absf(p.position.y-p.def.height_units()*0.5-float(rule.seat[2]))<0.25
		if not on_fold:
			seat_armed = true
		if seat_time<0 and seat_armed and on_fold:
			seat_armed = false
			game.helpers.remember()
			seat_time = game.clock
			Sfx.play("paper")
		if seat_time>=0 and (SettingsManager.reduced_motion or game.clock-seat_time>=0.55):
			room.seal("seat")
			if Quests.record(game.settings.cfg,ROOMS.data[stage].id,"seat"):
				game.settings.save_progress()
			game.toast("这里还可以站一位。")

var archive := preload("res://scripts/ui/archive_view.gd").new()
var bookmarks := [0,0]
var shelf := false
var quest_page := 0
var side_view := false
var side_counts := {}
var side_tasks: Array = Quests.SIDE.data.values()

func task_done(i: int) -> bool:
	if not side_view: return earned(i)
	return side_counts[side_tasks[i].source]>=side_tasks[i].goal

func earned(i: int, suffix := "") -> bool:
	return game.settings.cfg.get_value("quests",ROOMS.data[i].id+suffix,false)==true

func read_count() -> int:
	return clampi(int(game.settings.cfg.get_value("chapter1","read",0)),0,SCRIPT.data.size())

func finished() -> bool:
	return game.settings.cfg.get_value("chapter1","finished",false)

func section_start(n: int) -> int:
	var total := 0
	for i in n:
		total += SCRIPT.data[int(ROOMS.data[i].dialogue)].lines.size() if log_view else SCRIPT.data[int(ROOMS.data[i].dialogue)].notes.size()
	return total

func section_at(at: int) -> int:
	var end := 0
	for i in SCRIPT.data.size():
		end += SCRIPT.data[int(ROOMS.data[i].dialogue)].lines.size() if log_view else SCRIPT.data[int(ROOMS.data[i].dialogue)].notes.size()
		if at<end: return i
	return SCRIPT.data.size()-1

func read_book() -> void:
	from_poster = game.overlay.screen=="chapter" and mode=="poster"
	from_menu = game.overlay.screen=="pause"
	log_view = false
	bookmarks = [0,-1]
	load_pages()
	show("book")

func load_pages() -> void:
	pages = []
	for i in read_count():
		if log_view:
			pages.append_array(SCRIPT.data[int(ROOMS.data[i].dialogue)].lines)
		else:
			pages.append_array(SCRIPT.data[int(ROOMS.data[i].dialogue)].notes)
	if log_view and active and stage>=int(game.settings.cfg.get_value("chapter1","read",0)):
		pages.append_array(SCRIPT.data[int(ROOMS.data[stage].dialogue)].lines.slice(0,spoken))
	flip = false
	if pages.is_empty():
		page = 0
		return
	var saved: int = bookmarks[int(log_view)]
	page = pages.size()-1 if saved<0 and active else clampi(saved,0,pages.size()-1)

func empty_book() -> bool:
	return pages.is_empty()

func turn_page(delta: int) -> void:
	if mode=="trail":
		trail.turn(delta,game.settings.cfg)
		game.overlay.queue_redraw()
		return
	if mode!="book" or pages.size()<2: return
	page = posmod(page+delta,pages.size())
	flip = false
	Sfx.play("paper",-8)

func puzzle_id() -> int:
	# Later fragments revisit a related mechanic (tide, imprint, ticket, blank space).
	const LINKS := [0,1,2,3,4,5,2,5,2,4,3,0,5,4,1,3]
	return LINKS[clampi(page,0,LINKS.size()-1)]

func back(ui) -> void:
	if ui.screen=="assist" and game.helpers.report:
		game.helpers.report = false
		ui.focus = 6 if DuetRules.supports_local() else 5
		return
	if ui.screen=="assist":
		ui.open(ui.assist_from if ui.assist_from in ["quick","pause","play"] else "pause")
	elif mode=="menu":
		if ui.navigation.origin("title")=="expedition" and game.expedition.phase=="cabinet":
			ui.open("expedition")
		else:
			ui.open("title")
	elif mode=="puzzle":
		show("shelf" if shelf else "book")
		ui.focus = puzzle.id if shelf else 6
	elif mode=="trail":
		trail.leave(ui,self)
	elif mode=="quests":
		menu()
		ui.focus = options(ui).size()-1
	elif mode=="shelf":
		menu()
		ui.focus = 3
	elif mode=="index":
		show("book")
		ui.focus = options(ui).size()-1
	elif mode=="book" and from_poster:
		show("poster")
		ui.focus = poster_choice
	elif mode=="book" and not active:
		menu()
		ui.focus = clampi(cover_choice,0,options(ui).size()-1)
	elif mode=="book":
		mode = "play"
		ui.open("pause" if from_menu else "play")
	elif mode=="poster":
		if game.running: game.to_title()
		else:
			menu()
			ui.focus = 1
	else:
		ui.ask_leave(false)

func partner_legend() -> String:
	var s := game.settings
	return "P2   %s / %s 移动   %s 跳跃   %s 能力   %s 换人   %s 疾跑"%[s.binding("p2_left"),s.binding("p2_right"),s.binding("p2_jump"),s.binding("p2_skill"),s.binding("p2_next"),s.binding("p2_sprint")]

func options(ui) -> Array:
	if ui.screen=="assist":
		if game.helpers.report: return ["返回"]
		var tools := ["撤销上一步","单人复位","记录全队","返回记录点","关闭双人" if game.helpers.coop else "本地双人","提示","同行记录","返回"]
		if not DuetRules.supports_local(): tools.remove_at(4)
		return tools
	if mode=="puzzle":
		var moves: Array = puzzle.options()
		if not puzzle.done:
			moves[0] = "向左一步"
			moves[1] = "向右一步"
		if shelf: moves[0 if puzzle.done else 4] = "返回折页集"
		return moves
	match mode:
		"trail": return trail.labels()
		"menu":
			var entries := ["纸页收藏","查看纪念页" if finished() else "对话记录","返回"]
			if read_count()>0: entries.append("折页集")
			if finished() and read_count()>0: entries.append("对话记录")
			entries.append(["纸城长旅","Paper Trail · ZH","紙城の旅・中国語"][Ui.Lang.language])
			entries.append(["任务簿","Objectives","目標帳"][Ui.Lang.language])
			return entries
		"quests":
			var lang := Ui.Lang.language
			var tab: String = ["主线任务","Main goals","メイン目標"][lang] if side_view else ["旅程任务","Journey goals","旅の目標"][lang]
			return ["上一张","下一张","返回",tab]
		"shelf":
			var entries := Array(puzzle.TITLES).duplicate()
			entries.append("返回")
			return entries
		"index":
			var entries := []
			for i in section_at(pages.size()-1)+1:
				entries.append(SCRIPT.data[int(ROOMS.data[i].dialogue)].title)
			entries.append("返回")
			return entries
		"poster": return ["返回标题" if active else "返回","对话记录","错页册"]
	if empty_book(): return ["合上","错页册" if log_view else "对话记录","显示对白" if dialogue.muted else "隐藏对白"]
	var actions := ["上一张",("从头回看" if log_view else ("正面" if flip else "翻面")),"下一张","合上","错页册" if log_view else "对话记录","显示对白" if dialogue.muted else "隐藏对白"]
	if not log_view and read_count()>0:
		var id := puzzle_id()
		var play := "重玩折页" if game.settings.cfg.get_value("chapter1","fold%d"%id,false) else "玩折页"
		actions.append(play+"  ·  "+puzzle.TITLES[id])
	actions.append("分段目录")
	return actions

func navigate(ui, key: int) -> void:
	if ui.screen=="chapter" and mode=="trail" and (trail.panel=="play" or (trail.panel=="realm" and trail.realm.phase=="room" and not trail.realm.confirm)) and key in [KEY_W,KEY_D,KEY_S,KEY_A,KEY_F,KEY_Z,KEY_H,KEY_R]:
		choose(ui,1+[KEY_W,KEY_D,KEY_S,KEY_A,KEY_F,KEY_Z,KEY_H,KEY_R].find(key))
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		choose(ui,ui.focus)
	elif ui.screen=="chapter" and mode in ["book","trail"] and key in [KEY_Q,KEY_E,KEY_PAGEUP,KEY_PAGEDOWN]:
		turn_page(-1 if key in [KEY_Q,KEY_PAGEUP] else 1)
	elif ui.screen=="chapter" and mode=="puzzle" and not puzzle.done and key in [KEY_A,KEY_D,KEY_F]:
		choose(ui,[KEY_A,KEY_D,KEY_F].find(key))
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S,KEY_TAB]:
		if ui.screen=="chapter" and key==KEY_TAB and ui.widgets.size()>0:
			var ids: Array = ui.widgets.keys()
			var next: String = ids[(ids.find("sheet_"+str(ui.focus))+1)%ids.size()]
			ui.aim(int(next.trim_prefix("sheet_")))
			return
		if ui.screen=="chapter" and archive.move_focus(ui,key): return
		ui.aim(posmod(ui.focus+(-1 if key in [KEY_LEFT,KEY_UP,KEY_A,KEY_W] else 1),options(ui).size()))

func choose(ui, i: int) -> void:
	if i<0 or i>=options(ui).size(): return
	if ui.screen=="assist":
		var h := game.helpers
		if h.report:
			back(ui)
			return
		if not DuetRules.supports_local() and i>=4: i+=1
		if i==6:
			h.report = true
			ui.focus = 0
			ui.widgets.clear()
			return
		if i==7:
			back(ui)
			return
		ui.open("play")
		match i:
			0: h.restore()
			1: h.solo_reset()
			2:
				h.remember(true)
				game.toast("已记录全队" if h.checkpoint else "等待同伴归队后记录")
			3: h.restore(true)
			4:
				h.release_pads()
				h.coop = not h.coop
				h.partner = null
				h.second.clear()
				if h.coop:
					if ui.pad: h.pad1 = ui.controller.owner
					h.cycle()
					game.toast(partner_legend() if h.partner else "第二名同伴到场后开启双人")
			5: h.request_hint()
		return
	match mode:
		"trail": trail.choose(ui,self,i)
		"quests":
			if i==2: back(ui)
			elif i==3:
				side_view = not side_view
				quest_page = 0
			else:
				quest_page = posmod(quest_page+(1 if i==1 else -1),side_tasks.size() if side_view else ROOMS.data.size())
		"menu":
			cover_choice = i
			if i==options(ui).size()-2:
				trail.enter(game,game.settings.cfg)
				show("trail")
				ui.focus=3
			elif i==options(ui).size()-1:
				side_view = false
				side_counts = Quests.counters(game.settings.cfg)
				quest_page = clampi(stage,0,ROOMS.data.size()-1)
				show("quests")
				ui.focus = 1
			elif i==2: back(ui)
			elif i==1 and finished(): show("poster")
			elif i==3 and read_count()>0: show("shelf")
			else:
				read_book()
				if i!=0:
					log_view = true
					load_pages()
		"index":
			if i==options(ui).size()-1: back(ui)
			else:
				page = section_start(i)
				flip = false
				show("book")
				ui.focus = 2
		"shelf":
			if i==6: back(ui)
			else:
				shelf = true
				puzzle.reset(i)
				show("puzzle")
		"puzzle":
			if i==4 or (puzzle.done and i==0):
				back(ui)
			elif puzzle.done:
				puzzle.act(i)
				ui.focus = 1
				ui.widgets.clear()
			elif puzzle.act(i):
				ui.focus = 1
				ui.widgets.clear()
				game.settings.cfg.set_value("chapter1","fold%d"%puzzle.id,true)
				game.settings.commit()
				Sfx.play("paper")
		"book":
			if empty_book(): i += 3
			elif i==options(ui).size()-1:
				show("index")
				ui.focus = section_at(page)
				return
			if i==6:
				shelf = false
				puzzle.reset(puzzle_id())
				show("puzzle")
			elif i==5:
				dialogue.muted = not dialogue.muted
				game.settings.cfg.set_value("access","quiet_story",dialogue.muted)
				game.settings.commit()
			elif i==4:
				bookmarks[int(log_view)] = page
				log_view = not log_view
				load_pages()
				ui.widgets.clear()
				ui.focus = 1 if empty_book() else 4
			elif i==3:
				back(ui)
			elif i==1 and log_view:
				page = 0
			elif i==1:
				flip = not flip
			else:
				turn_page(-1 if i==0 else 1)
		"poster":
			if i==0:
				back(ui)
			else:
				poster_choice = i
				read_book()
				log_view = i==1
				load_pages()

var from_poster := false

func draw_room(ink) -> void:
	var unit: float = ink.scale_px
	var anchor: Vector2 = ink.screen(room.position)
	if event()=="intro":
		var flag := anchor+Vector2(10.5,-3.45)*unit
		ink.draw_line(flag,flag-Vector2(0,1.8)*unit,Ink.PAPER,3,true)
		ink.draw_set_transform(flag-Vector2(0,1.85)*unit,0,Vector2.ONE*unit)
		PrintArt.face(ink,[0,0,1.4,0.22,0,0.73],PrintArt.RED)
		PrintArt.face(ink,[0,0,0.54,0.37,0,0.73],PrintArt.RED.darkened(0.33))
		PrintArt.face(ink,[0.54,0.37,1.4,0.22,0,0.73],PrintArt.RED.lightened(0.13))
		ink.draw_set_transform(Vector2.ZERO)
	elif event()=="fold":
		var center := anchor+Vector2(11*unit,0)
		var t := 1.0 if room.opened("A") else (smoothstep(0,0.55,game.clock-fold_time) if fold_time>=0 else 0.0)
		var angle := (1-t)*1.18
		for side in [-1,1]:
			var a := center+Vector2(3*side*unit,0)
			var b := a+Vector2(-side*cos(angle),sin(angle))*3*unit
			var edge := Vector2(side*sin(angle),cos(angle))*unit*0.16
			ink.draw_colored_polygon(PackedVector2Array([a,b,b+edge,a+edge]),Ink.PAPER if side==1 else Ink.GOLD)
			ink.draw_circle(a,4,Ink.MINT)
		var sign_at := anchor+Vector2(6.5,-1.6)*unit
		ink.draw_rect(Rect2(sign_at-Vector2(45,19),Vector2(90,38)),Ink.NIGHT)
		Ink.center(ink,sign_at,"P-01",21,Ink.PAPER,true,87)
		if folded:
			ink.draw_arc(sign_at+Vector2(0,-44),14,0,TAU,32,Ink.MUTED,4,true)
	elif event() in ["layers","connection"]:
		for i in progress:
			for j in 9:
				var path := PackedVector2Array()
				for k in 17:
					var t := k/16.0
					var shift := 0.0 if SettingsManager.reduced_motion else game.clock*1.5
					var x := (4+i*2+t*7)*unit
					var y := (-2-i*0.9)*unit+sin(t*TAU+j+shift)*9*(1-t)+j*1.4
					path.append(anchor+Vector2(x,y))
				ink.draw_polyline(path,Color(ShapeArt.tint(i*2+j%2),0.65),1.4,true)
		if event()=="connection":
			var opened := room.opened("seat")
			var t := 1.0 if opened else (smoothstep(0,0.55,game.clock-seat_time) if seat_time>=0 else 0.0)
			if progress==3 and not opened:
				var pivot := anchor+Vector2(13.8,-3.49)*unit
				var end := pivot+Vector2.RIGHT.rotated((1-t)*1.26)*unit*3.2
				var edge := Vector2(0,0.22)*unit
				ink.draw_colored_polygon(PackedVector2Array([pivot,end,end+edge]),Ink.GOLD)
				ink.draw_colored_polygon(PackedVector2Array([pivot,pivot+edge,end+edge]),Ink.PAPER)
				ink.draw_colored_polygon(PackedVector2Array([pivot+Vector2(-0.9,-0.38)*unit,pivot+Vector2(-0.55,-0.08)*unit,pivot+Vector2(-0.2,-0.38)*unit]),Ink.GOLD)
			var ring := anchor+Vector2(16.1,-3.2-1.04*t)*unit
			ink.draw_arc(ring,unit*0.63,0,TAU,64,Color("797c83"),unit*0.23,true)
			ink.draw_arc(ring,unit*0.75,0,TAU,64,Ink.PAPER,1.5,true)

func hud(ui) -> void:
	if game.duet.active:
		game.duet.hud(ui)
		return
	var hub: Vector2 = ui.bounds.get_center()
	var msg := Quests.label(ROOMS.data[stage].id,folded,progress,room.opened("A"),room.opened("seat"))
	if event()=="echo" and not room.opened("A"):
		msg = "复写  %.1f s    /    5 s"%(past.size()/float(Engine.physics_ticks_per_second))
		if frame>0 and frame<playback.size():
			Ink.actor(ui,int(last_echo),game.camera.unproject_position(ghost),46,Color(Ink.MINT,0.7))
	Ink.center(ui,Vector2(hub.x,ui.bounds.position.y+42),msg,20,Ink.PAPER,true,340)

func draw(ui) -> void:
	ui.draw_rect(Rect2(-1800,-1000,5000,3000),Ink.NIGHT)
	PrintArt.face(ui,[-1400,740,1750,-150,2650,-150,2650,840,-1400,840],Color("21242c"))
	PrintArt.face(ui,[70,720,1700,86,1700,276,260,720],Color("2c2e34"))
	PrintArt.face(ui,[836,720,1600,190,1600,740],Color("171a21"))
	ui.paper_orbit(Vector2(1048,240),248,Ink.PAPER)
	Print.grain(ui,Rect2(0,0,1280,720),0.047)
	if ui.screen=="chapter":
		archive.draw(ui,self)
		return
	ui.draw_rect(Rect2(76,70,48,6),Ink.GOLD)
	Ink.text(ui,Vector2(76,128),"同行记录" if game.helpers.report else "同行工具",34,Ink.PAPER,true,980)
	if game.helpers.report:
		game.helpers.stats.draw(ui)
	else:
		Ink.text(ui,Vector2(76,205),"长按换人键或头像，指向同伴后松开。回到中心取消。",25)
		if DuetRules.supports_local(): Ink.text(ui,Vector2(76,274),partner_legend(),24,Ink.MINT,false,1090)
		Ink.text(ui,Vector2(76,340),"自动记录换人、使用能力前的状态。手动记录可重复返回，离开本段后清除。",21,Ink.MUTED)
		if DuetRules.supports_local(): Ink.text(ui,Vector2(76,475),"开启双人后，在另一只手柄上按 Start 加入。",21,Ink.MINT,false,1090)
		Ink.text(ui,Vector2(76,407),"打开操作提示后，停留或失足会逐步标出机关与对应同伴。",21,Ink.MUTED)
	var buttons := options(ui)
	var width := 1130.0/buttons.size()
	for i in buttons.size():
		ui.chip(Rect2(75+i*width,597,width-10,69),buttons[i],"sheet_"+str(i),ui.focus==i)
