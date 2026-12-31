extends RefCounted
## A parallel story per journey slot. Reading never updates the platforming checkpoint.
const TRAIL = preload("res://data/paper_trail.json")
const BOOK = preload("res://data/paper_tales.json")
const Board = preload("res://scripts/journey/puzzle_board.gd")
const View = preload("res://scripts/ui/trail_view.gd")
const CHAPTERS := [1,3,5,6,7,8,9,11,14,15,16,17,18,19,20,22]
const CITIES := ["炽心","盼晴","静观","藏影","求全","牵念","孤寂","迟怀","余温","应声","微明","容缺","远念"]
const MOVES := ["向上","向右","向下","向左"]
const SKILLS := ["跨格","弹射","翻面","隐身","描边","牵引"]
const GROUP := "paper_trail"
const RealmUI=preload("res://scripts/ui/thousand_view.gd")
var battle:=preload("res://scripts/journey/fold_battle.gd").new()
var realm:=preload("res://scripts/journey/thousand_folds.gd").new()
var evidence:=preload("res://scripts/journey/paper_evidence.gd").new()
var board := Board.new()
var view := View.new()
var stop := 0
var solved := 0
var seen := 0
var gold_count := 0
var missing := ""
var panel := "route"
var message := ""
var volume := 0
var page := 0
var count := 1
var clock := 0.0
var autoplay := false
var cinema := false
var elapsed := 0.0
var anchor := -1
var large := false
var workshop_entry:=""

func tick(dt: float,source=null) -> void:
	if panel=="battle":
		battle.tick(dt)
		if source and not battle.arena.cue.is_empty():
			var effect:=battle.arena.cue
			source.sound.play(effect,source.camera.position.x+(battle.arena.p.x-530)/85.0,-19 if effect=="brush" else -12,0.8 if effect=="leaf" else 1.1)
			battle.arena.cue=""
		return
	if panel=="play" or (panel=="read" and cinema and not autoplay): return
	clock+=dt
	elapsed+=dt
	if panel=="read" and autoplay and elapsed>=view.duration:
		if page+1<count: turn(1,profile)
		else: autoplay=false

var row: Dictionary:
	get: return TRAIL.data[stop]

var profile: ConfigFile

func enter(game,slot: ConfigFile) -> void:
	profile=slot
	workshop_entry=""
	cinema=false
	clock=0
	autoplay=false
	panel = "route"
	seen = 0
	missing = ""
	for rank in Main.itinerary().size():
		if game.wells.reached(rank): seen += 1
		elif missing.is_empty(): missing = Main.STREET_IDS.data[Main.itinerary()[rank]].get_slice("_",1)
	solved = 0
	gold_count = 0
	for task in TRAIL.data:
		if not complete(profile,task.id): break
		solved += 1
		if profile.get_value(GROUP,task.id+"_gold",false)==true: gold_count+=1
	stop = mini(solved,TRAIL.data.size()-1)
	message = ""

func complete(cfg: ConfigFile,id: String) -> bool:
	var value = cfg.get_value(GROUP,id,0)
	return value is int and value>0

func unlocked() -> bool:
	return stop<solved or (stop==solved and seen>=int(row.need))

func limit(stories: bool) -> int:
	if stories: return floori(51.0*solved/TRAIL.data.size())
	var n := 0
	for threshold in CHAPTERS:
		if solved>=threshold: n+=1
	return n

func shelf() -> int:
	return 2 if volume>=67 else int(volume>=16)

func extras() -> int:
	return floori(32.0*gold_count/TRAIL.data.size())

func labels() -> Array:
	match panel:
		"battle":
			var actions:=battle.labels()
			if workshop_entry=="battle" and battle.page=="camp": actions[0]="返回"
			return actions
		"realm":return RealmUI.labels(self)+["平台战斗"]
		"evidence":return evidence.labels(self)
		"play":
			var ability: String = SKILLS[board.role]
			if board.role==3 and board.state.z&4: ability="显形"
			return ["返回"]+MOVES+[ability,"撤销","提示","重置"]
		"read": return ["返回","上一页","下一页","上一篇","下一篇","标准字" if large else "大字","暂停" if autoplay else "播放","图文" if cinema else "剧场"]
	return ["返回","上一站","下一站",("重玩" if stop<solved else "展开折页") if unlocked() else "查看条件","正文 · %02d"%limit(false),"短篇 · %02d"%limit(true),"金印册 · %02d"%extras(),"物证与忆写","千折纸境"]

func return_to_workshop(ui) -> void:
	panel="route"
	ui.open("expedition")
	ui.game.expedition.book.focus=ui.game.expedition.book.options().find(workshop_entry)
	workshop_entry=""

func leave(ui,ch) -> void:
	if panel=="battle":
		if not battle.back():
			if workshop_entry=="battle":
				return_to_workshop(ui)
				return
			panel="realm"
		ui.focus=1
		ui.widgets.clear()
		ui.queue_redraw()
		return
	if panel in ["realm","evidence"]:
		if panel=="realm":
			realm.save(profile)
			ui.game.settings.save_progress()
			if workshop_entry:
				return_to_workshop(ui)
				return
		ui.focus=8 if panel=="realm" else 7
		panel="route"
		ui.widgets.clear()
		ui.queue_redraw()
		return
	if panel=="route":
		ch.menu()
		ui.focus = ch.options(ui).size()-2
		return
	if panel=="read":
		mark(profile)
		autoplay=false
		ui.game.settings.save_progress()
	ui.focus = (4+shelf()) if panel=="read" else 3
	panel="route"
	message=""
	ui.widgets.clear()
	ui.queue_redraw()

func mark(cfg: ConfigFile) -> void:
	cfg.set_value(GROUP,"page_"+str(volume),page)
	cfg.set_value(GROUP,"offset_"+str(volume),view.offset(self) if anchor<0 else anchor)
	cfg.set_value(GROUP,"volume_"+str(shelf()),volume)

func read_volume(cfg: ConfigFile,index: int) -> void:
	clock=0
	volume=index
	elapsed=0
	anchor=-1
	var saved = cfg.get_value(GROUP,"page_"+str(index),0)
	page = maxi(0,saved) if saved is int else 0
	panel="read"
	var pos = cfg.get_value(GROUP,"offset_"+str(index),-1)
	if pos is int: anchor=pos
	view.layout_key=[]

func turn(delta: int,cfg: ConfigFile) -> void:
	elapsed=0
	if panel=="battle" and battle.page=="camp":
		battle.turn=wrapf(battle.turn+delta*PI/4,-PI,PI)
	elif panel=="evidence":evidence.advance(delta)
	elif panel=="read":
		page=clampi(page+delta,0,count-1)
		mark(cfg)
	elif panel=="route":
		stop=clampi(stop+delta,0,mini(solved,TRAIL.data.size()-1))
		message=""
	else: return
	Sfx.play("paper",-8)

func start() -> void:
	board.reset(row)
	panel="play"
	message=""

func play(game,i: int) -> void:
	if i==8:
		start()
		return
	if i==7:
		var path := board.solution()
		message = "试试撤销或重置" if path.is_empty() else "下一步  ·  "+str(labels()[1+Board.ACTIONS.find(path[0])])
		return
	if i==5 and board.role==0:
		message="朝断口移动，小红会自动跨格。"
		return
	board.move("undo" if i==6 else Board.ACTIONS[i-1])
	message="此处无法行动" if board.failure else ""
	if board.failure: return
	if not board.won(board.state):
		if board.held(board.layer):
			board.layer+=1
			message="印台已接通，轮到下一位同伴。"
		Sfx.play("paper",-10)
		return
	var cfg: ConfigFile=profile
	var best = cfg.get_value(GROUP,row.id,0)
	if not best is int or best<=0 or board.steps<best: cfg.set_value(GROUP,row.id,board.steps)
	if board.state.z&2 and cfg.get_value(GROUP,row.id+"_gold",false)!=true:
		cfg.set_value(GROUP,row.id+"_gold",true)
		gold_count+=1
	if stop==solved: solved+=1
	game.settings.save_progress()
	panel="route"
	message=Ui.Lang.text("已收录  ·  %d 步")%board.steps+("   ◆ 金印" if board.state.z&2 else "")
	Sfx.play("complete",-8)

func choose(ui,ch,i: int) -> void:
	if i==0:
		leave(ui,ch)
		return
	var cfg: ConfigFile=profile
	var old := panel
	if panel=="battle" or (panel=="realm" and i==RealmUI.labels(self).size()):
		if panel=="realm":
			battle.open(profile)
			panel="battle"
		else:battle.choose(i)
		ui.focus=0 if battle.page=="fight" else 1
		ui.widgets.clear()
		ui.held.clear()
		ui.queue_redraw()
		if battle.dirty:
			ui.game.settings.save_progress()
			battle.dirty=false
		return
	if panel=="realm":
		var prev:=realm.phase
		var asking:=realm.confirm
		realm.select(i)
		if prev!=realm.phase or asking!=realm.confirm:
			ui.focus=2 if realm.confirm else 1
			ui.widgets.clear()
		realm.save(profile)
		if realm.phase!="room" or prev!="room" or i in [7,8] or realm.state.moves.size()%8==0:ui.game.settings.save_progress()
	elif panel=="evidence":
		evidence.choose(self,ui,i)
		if i==3:ui.widgets.clear()
	elif panel=="play":
		play(ui.game,i)
		if panel=="route": ui.focus=2 if stop<21 else 4
	elif panel=="read":
		if i<=2: turn(-1 if i==1 else 1,cfg)
		elif i==6:
			autoplay=not autoplay
			elapsed=0
		elif i==7:
			anchor=view.offset(self)
			cinema=not cinema
			autoplay=cinema
			elapsed=0
		elif i==5:
			anchor=view.offset(self)
			large=not large
			view.reflow(self)
			mark(cfg)
		else:
			var base: int=[0,16,67][shelf()]
			read_volume(cfg,base+posmod(volume-base+(-1 if i==3 else 1),extras() if base==67 else limit(base>0)))
	elif i<=2:
		turn(-1 if i==1 else 1,cfg)
	elif i==3:
		if unlocked():
			start()
			ui.focus=1
		else: message="可前往未到访的街道  ·  "+missing
	elif i==7:
		evidence.open(self)
		panel="evidence"
		ui.focus=4
	elif i==8:
		realm.restore(profile)
		panel="realm"
		ui.focus=1
	else:
		var base: int=[0,16,67][i-4]
		var total := extras() if i==6 else limit(i==5)
		if total==0: message="在末层带回金印，收录画页与残稿。" if i==6 else "解开第一站的折页后收录。"
		else:
			var last = cfg.get_value(GROUP,"volume_"+str(i-4),base+total-1)
			read_volume(cfg,clampi(last,base,base+total-1) if last is int else base)
			ui.focus=2
	if panel!=old: ui.widgets.clear()
	ui.queue_redraw()

