extends RefCounted
const RunLibrary = preload("res://scripts/journey/run_library.gd")
const ExpeditionRules = preload("res://scripts/journey/expedition.gd")
const Records = preload("res://scripts/journey/workshop_records.gd")
const CATALOG = preload("res://data/workshop.json")
const CREASES = preload("res://data/creases.json")
const Calendar = preload("res://scripts/journey/fold_calendar.gd")
var calendar := Calendar.new()
const Board = preload("res://scripts/journey/puzzle_board.gd")
const View = preload("res://scripts/ui/workshop_view.gd")
const Overview=preload("res://scripts/ui/overview_catalog.gd")
const PAGES := ["studio","board","proof","skills","pairs","puzzles","library","cabinet","resonance","details","gifts","links","duet_end"]
const GROUPS := [
	["ridge","spring","gravity","veil","trace","cable"],
	["brake","charge","tide","patrol","solid","swing"],
	["returnstep","welllift","overpass","memory","outline","tow"]
]
var volume := 0
var group := 0
var shelf := 0
var ids := []
var entry := ""
var origin := "studio"
var portal := 0
var assisted := false
var gates := PackedFloat32Array()
var skill_clock := true

func lookup(id: String) -> int:
	for n in CATALOG.data.size():
		if CATALOG.data[n].id==id: return n
	for n in CREASES.data.size():
		if CREASES.data[n].id==id: return CATALOG.data.size()+n
	return -1

func item_at(n:int) -> Dictionary:
	return CATALOG.data[n] if n<CATALOG.data.size() else CREASES.data[n-CATALOG.data.size()]

func skill_key(xp) -> String:
	return "skill_%08x_"%xp.ghost.edition("skill")+"%s_v%d_"%[row.id,row.revision]

func tick(g: Main,dt: float) -> void:
	elapsed += dt
	if not instance: return
	var xp := g.expedition
	var p := g.roster.leader()
	if not p: return
	xp.ghost.sample(p,instance.position.x,0,elapsed)
	xp.library.flash = maxf(0,xp.library.flash-dt)
	while xp.library.legs.size()<gates.size() and p.position.x-instance.position.x>=gates[xp.library.legs.size()]:
		xp.library.mark(roundi(elapsed*1000))

func config(g: Main) -> ConfigFile:
	return g.settings.cfg

var board := Board.new()
var selected := 8
var live := false
var instance: CitySection
var elapsed := 0.0
var faults := 0
var value := 0
var previous := 0
var gold := false
var settled := false
var par := 0
var guidance := 0
var row: Dictionary:
	get: return item_at(selected)

func prefix_for(item: Dictionary) -> String:
	return Records.prefix(item)

func instruction() -> String:
	var lang := Ui.Lang.language
	return row.hints[guidance-1][lang] if guidance else row.task[lang]

func solo_instruction(g: Main) -> String:
	if row.get("medal")=="clean": return instruction()
	if g.expedition.seals.has(g.index) and g.section.opened("A"):
		return View.local("金印已收好，向右到达出口。","Seal secured. Head right to the exit.","印を取った。右の出口へ。")
	if g.section.opened("A"): return row.bonus[Ui.Lang.language]
	return instruction()

func record(cfg: ConfigFile, item: Dictionary, field := "best") -> int:
	return Records.value(cfg,Records.key(item,field))

func options(phase: String) -> Array:
	if phase=="proof":
		if row.kind=="board": return ["again","puzzle_list","bookmark","studio"]
		return ["again","guide","studio"] if instance else ["again","studio"]
	if phase=="board":
		var actions := ["up","right","down","left","undo","hint","again"]
		if board.role!=0: actions.push_front("fold")
		if board.layers.size()>1: actions.append("swap")
		if board.marks[board.layer].has("@"): actions.append("seam")
		if row.has("layers"): actions.append("goal")
		return actions
	match phase:
		"studio": return Overview.STUDIO.keys()
		"skills": return GROUPS[group]+["prev","clock","next"]
		"pairs": return ["room0","room1","room2","room3","room4","room5","prev","series","network","next"]
		"duet_end": return ["repeat_pair","pairs"]
		"puzzles": return calendar.options()
		"resonance": return ["bind","length","branch","shuffle","links","gifts","library","albumcode","thousand"]
		"links": return ["prev","next"]
		"gifts": return ["prev","next"]
		"cabinet": return Overview.ARCHIVE.keys()
		"library": return ids.slice(shelf*5,shelf*5+5)+["prev","next"]
		"details": return ["challenge","pin"]
	return []

var gift_page := 0
var link_page := 0
var direct_files := false
var route_parent := ""
var return_page := "skills"

func show(g: Main, page: String) -> void:
	var xp := g.expedition
	if page=="puzzles": calendar.refresh(config(g),CREASES.data)
	if page=="library":
		g.settings.drain()
		RunLibrary.import_pair(config(g),g.settings.path)
		ids = RunLibrary.entries(config(g))
		shelf = clampi(shelf,0,maxi(0,ceili(ids.size()/5.0)-1))
	xp.book.page(g.overlay,page)
	if page=="studio": xp.book.focus = portal
	if page in ["skills","puzzles"]:
		xp.book.focus = maxi(0,options(page).find(calendar.last_key if page=="puzzles" else row.id))
	if page=="library": xp.book.focus = maxi(0,options(page).find(entry))
	if g.overlay.screen!="expedition": g.overlay.open("expedition")

func return_to(g: Main, parent: String, action: String) -> void:
	show(g,parent)
	var idx := options(parent).find(action)
	if idx>=0: g.expedition.book.focus = idx

func back(g: Main) -> void:
	var phase: String = g.expedition.phase
	if phase in ["studio","cabinet"]:
		g.expedition.book.page(g.overlay,"home")
		g.overlay.open("title")
		return
	if g.running: g.to_title()
	match phase:
		"duet_end": show(g,"pairs")
		"board","proof": show(g,return_page)
		"library": return_to(g,origin,"library")
		"details": show(g,"library")
		"gifts","links": return_to(g,"resonance",phase)
		_: show(g,"studio")

func choose(g: Main, action: String) -> void:
	var xp := g.expedition
	var phase := xp.phase
	if phase in ["studio","resonance"] and action in ["thousand","battle"]:
		if phase=="studio": portal=options(phase).find(action)
		var story=g.chapter
		story.trail.enter(g,config(g))
		story.trail.workshop_entry=action
		if action=="battle":
			story.trail.battle.open(config(g))
			story.trail.panel="battle"
		else:
			story.trail.realm.restore(config(g))
			story.trail.panel="realm"
		story.show("trail")
		g.overlay.focus=1
		return
	if phase=="puzzles":
		if action.begins_with("volume_"):
			calendar.page=1+int(action.right(1))*2
			calendar.last_key=""
			show(g,"puzzles")
		elif action in Calendar.TABS:
			calendar.navigate(action)
			show(g,"puzzles")
			xp.book.focus = maxi(0,options("puzzles").find(action))
		else:
			calendar.last_key = action
			return_page = phase
			start(g,lookup(calendar.entries[action]))
		return
	if phase=="proof" and action=="guide":
		g.overlay.open("book")
		return
	if phase=="proof" and row.kind=="board":
		if action=="bookmark":
			var cfg := config(g)
			var key := Records.key(row,"pin")
			cfg.set_value("workshop",key,1-int(record(cfg,row,"pin")>0))
			g.settings.commit()
			return
		if action=="puzzle_list":
			show(g,"puzzles")
			return
	if phase=="studio": portal = options(phase).find(action)
	if phase=="duet_end":
		var n := g.duet.first
		var single := g.duet.first==g.duet.last
		volume = floori(n/6.0)
		g.to_title()
		if action=="repeat_pair": g.duet.start(g,true,n,single)
		else:
			show(g,"pairs")
			xp.book.focus = n%6
		return
	if phase=="pairs" and (action.begins_with("room") or action=="series"):
		g.duet.start(g,true,volume*6+int(action.right(1)) if action!="series" else volume*6,action!="series")
		return
	if action=="studio":
		if g.running: g.to_title()
		show(g,"studio")
	elif action=="library":
		origin = phase
		shelf = 0
		entry = ""
		show(g,"library")
	elif action=="bind":
		xp.launch(xp.album.seed_code,false,-1,"mini" if xp.album.compact else "album")
	elif action in ["length","branch","shuffle"]:
		if action=="length": xp.album.compact = not xp.album.compact
		if action=="branch": xp.album.seed_code = (xp.album.seed_code^1) if xp.album.seed_code>1 else 2
		if action=="shuffle": xp.album.seed_code = ExpeditionRules.random_code()
		g.overlay.age = 0
	elif action=="albumcode":
		route_parent = "resonance"
		xp.book.page(g.overlay,"seed")
	elif action in ["skills","pairs","puzzles","resonance","gifts","links"]:
		if action=="resonance" and not xp.album.seed_code: xp.album.prepare(xp)
		show(g,action)
	elif action in ["network","seed"]:
		route_parent = phase
		xp.book.page(g.overlay,action)
	elif action in ["daily","random"]:
		xp.launch(ExpeditionRules.daily() if action=="daily" else ExpeditionRules.random_code())
	elif action in ["prev","next"]:
		var d := 1 if action=="next" else -1
		if phase=="pairs": volume = posmod(volume+d,3)
		if phase=="skills": group = posmod(group+d,GROUPS.size())
		if phase=="links": link_page = posmod(link_page+d,2)
		if phase=="gifts": gift_page = posmod(gift_page+d,ceili(xp.GIFTS.size()/5.0))
		if phase=="library": shelf = posmod(shelf+d,maxi(1,ceili(ids.size()/5.0)))
		show(g,phase)
		xp.book.focus = options(phase).find(action)
	elif action=="clock":
		skill_clock = not skill_clock
	elif phase=="cabinet":
		xp.book.focus = options(phase).find(action)
		if action=="story": g.chapter.menu()
		else:
			if action in ["cities","portraits","prints"]:
				var guide=g.overlay.guide
				guide.open_series(["cities","portraits","prints"].find(action))
			else: g.overlay.guide.choose({"people":0,"world":1,"gallery":3,"music":4}[action])
			g.overlay.open("book")
			if action in ["cities","people","portraits"]: g.overlay.guide.show_index(g.overlay)
	elif phase=="library":
		entry = action
		show(g,"details")
	elif phase=="details":
		var data := RunLibrary.read(config(g),entry)
		if not data: return
		if action=="pin":
			if RunLibrary.toggle(config(g),entry): g.settings.commit()
			else: xp.message = View.local("收藏已满","Pin limit reached","保存上限")
		elif data.edition!=xp.ghost.edition(data.mode):
			xp.message = View.local("旧版记录，仅供查阅","Previous edition · read only","旧版の記録")
		elif data.mode=="skill":
			var idx := lookup(data.item)
			if idx>=0 and idx<CATALOG.data.size() and CATALOG.data[idx].kind=="solo":
				if not entry.ends_with("%s_v%d_"%[data.item,CATALOG.data[idx].revision]):
					xp.message = View.local("旧版记录，仅供查阅","Previous edition · read only","旧版の記録")
					return
				return_page = "details"
				start(g,idx)
		else: xp.launch(data.code,false,data.code if data.mode=="daily" else -1,data.mode)
	elif action=="again":
		start(g,selected)
	elif phase=="skills":
		var idx := lookup(action)
		if idx>=0:
			return_page = phase
			start(g,idx)
	elif xp.phase=="board":
		if action=="goal":
			board.failure=false
			board.gold_target = not board.gold_target
			board.tip = ""
		elif action=="hint":
			board.failure = false
			board.hints = mini(3,board.hints+1)
			if board.hints==3:
				var path := board.solution(board.gold_target)
				board.tip = path.front() if path else "undo"
		else:
			board.move(action)
			if board.layers.size()>1:
				xp.book.focus = maxi(0,options("board").find(action))
				g.overlay.widgets.clear()
				g.overlay.held.clear()
			if board.won(board.state):
				gold = bool(board.state.z&2)
				finish(g)

func start(g: Main, idx: int) -> void:
	if g.running: g.to_title()
	selected = idx
	guidance = 0
	assisted = false
	settled = false
	gold = false
	faults = 0
	elapsed = 0
	var xp := g.expedition
	xp.book.page(g.overlay,"home")
	if row.kind=="board":
		board.reset(row)
		par = int(row.par) if row.has("par") else board.solution().size()
		show(g,"board")
		return
	live = true
	g.controls.clear()
	if row.kind=="pair":
		g.duet.start(g,true)
		return
	# Instance the authored scene separately. Never move a journey header.
	var id := Main.content_id(row.street)
	instance = load(g.streets[id].definition.path).instantiate() as CitySection
	if row.has("stamp"):
		for part in instance.get_children():
			if part is CityPiece and part.kind=="mark":
				part.position = Vector3(row.stamp[0],row.stamp[1],0)
	# Two streets originally land on the following street. Give the local copy a runout.
	if row.has("runout"):
		var pad := CityPiece.new()
		pad.kind = "floor"
		pad.position = Vector3(instance.length,0,0)
		pad.width = row.runout
		pad.height = 0.53
		instance.add_child(pad)
	g.add_child(instance)
	g.session.start(g.session.Type.RELAY)
	xp.route.assign([id])
	xp.seals.clear()
	xp.effects.reset()
	xp.in_race = false
	xp.cursor = 0
	xp.ready_time = 0
	xp.bonus = 0
	xp.elapsed = 0
	xp.falls = 0
	xp.reserves = 0
	xp.ghost.previous.clear()
	xp.ghost.samples.clear()
	xp.ghost.best = 0
	xp.library.begin(config(g),xp.ghost,skill_key(xp),g.overlay)
	gates = PackedFloat32Array([instance.length*0.33,instance.length*0.67])
	g.session.submit(g,g.arrival,enter_solo.bind(g,id))

func enter_solo(g: Main, id: int) -> void:
	g.index = id
	g.window_ids = [id]
	g.reset_room(instance)
	g.roster.assemble(instance.cast,instance.position,false)
	g.helpers.reset()
	g.follow.reset()
	g.camera.position = Vector3(5.6,2.15,16)
	g.camera.reset_physics_interpolation()
	g.paper.refresh()
	g.music.set_motif("relay")
	g.overlay.open("play")
	g.expedition.begin_goal()

func close(g: Main) -> void:
	if not live: return
	if instance:
		instance.queue_free()
		instance = null
		g.section = null
		g.index = g.settings.checkpoint()
		g.paper.current_act = -1
		g.session.end_mode(g.session.Type.RELAY)
		g.expedition.route.clear()
	live = false

func build_pair(ch) -> void:
	var room: CitySection = ch.room
	room.cast = PackedInt32Array(row.cast)
	room.landmark = row.title[Ui.Lang.language]
	room.hint = row.task[Ui.Lang.language]
	ch.piece("floor",-1,7,1,7)
	ch.piece("floor",21,7,1,7)
	ch.piece("floor",-1,7,23,0.5)
	if row.id=="relay":
		ch.piece("floor",0,0,12,1)
		ch.piece("thin",6,4.0,5.5)
		ch.piece("pad",8,4.0,2,0.2,"seal",0)
		ch.piece("lift",12,0,4,0.25,"A")
		ch.piece("floor",16,0,6,1)
	else:
		ch.piece("floor",0,0,7.5,1)
		ch.piece("rope",14,0,0.55,0.5)
		ch.piece("floor",14,0,8,1)
		ch.piece("pad",15,0,1.6,0.2,"seal",4)
		ch.piece("lift",7.5,0,6.5,0.24,"A")

func supported(g: Main) -> bool:
	return g.section.opened("boost") if row.id=="relay" else (g.abilities.line!=null and g.abilities.line.enabled)

func pair_step(g: Main) -> void:
	if not g.section.opened("A"):
		var support := supported(g)
		g.duet.charge = 0.5 if support or g.section.opened("seal") else 0.0
		if support and g.section.opened("seal"):
			g.section.seal("A")
			g.duet.charge = 1
		return
	for p in g.players:
		if p.dying or not p.is_on_floor() or p.position.x-g.section.position.x<18: return
	finish(g)

func finish(g: Main) -> void:
	if settled or (not live and g.expedition.phase!="board"): return
	settled = true
	var puzzle: bool = row.kind=="board"
	if instance: gold = faults==0 if row.get("medal")=="clean" else g.expedition.seals.has(g.index)
	if row.kind=="pair": gold = faults==0
	value = board.steps if puzzle else maxi(1,roundi(elapsed*1000))
	var cfg := config(g)
	if instance:
		var xp := g.expedition
		xp.library.mark(value)
		g.settings.drain()
		xp.library.store(cfg,xp.ghost,"skill",0,value,[],row.id,assisted)
	previous = record(cfg,row)
	var prefix := prefix_for(row)
	cfg.set_value("workshop",Records.key(row,"done"),1)
	cfg.set_value("workshop",prefix+"last",value)
	cfg.set_value("workshop",prefix+"last_hints",board.hints if puzzle else guidance)
	if not puzzle:
		cfg.set_value("workshop",prefix+"last_falls",faults)
		if faults==0: cfg.set_value("workshop",Records.key(row,"clean"),1)
	if not previous or value<previous: cfg.set_value("workshop",prefix+"best",value)
	if gold: cfg.set_value("workshop",Records.key(row,"gold"),1)
	if puzzle:
		if board.hints==0: cfg.set_value("workshop",Records.key(row,"clean"),1)
		if gold and (not record(cfg,row,"gold_best") or value<record(cfg,row,"gold_best")):
			cfg.set_value("workshop",prefix+"gold_best",value)
		calendar.record(cfg,row,value,gold)
	if not puzzle and (not previous or faults<record(cfg,row,"falls")):
		cfg.set_value("workshop",prefix+"falls",faults)
	cfg.set_value("workshop",prefix+"runs",record(cfg,row,"runs")+1)
	g.settings.commit()
	show(g,"proof")
	Sfx.play("complete",-6)
