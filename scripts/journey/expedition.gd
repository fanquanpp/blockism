extends Node2D
## A run is a temporary ordering of the same editable city. No alternate physics.
const Race = preload("res://scripts/journey/race_link.gd")
const RouteBook = preload("res://scripts/ui/route_book.gd")
const POOLS := [[0,1,5,9,12],[3,4,7,13,16,19],[20,22,23,25,26],[8,15,24,27,28,30,31]]
const GIFTS := [
	["续风","离开地面后，红可多冲刺一次。"],
	["回折","可跳跃的同伴多一次空中起跳。"],
	["借时","节拍桥亮起更久，巡查灯锁定更慢。"],
	["余温","黄的待命蓄力与恢复时间减半。"],
	["牵丝","橙的系线范围增加两格。"],
	["照夜","隐桥常亮，遗忘幕不再遮住梁面。"],
	["拾光","刻印吸附范围扩大，额外减时两秒。"],
	["余白","白的描边距离增加，持续时间翻倍。"],
	["纸翼","离开边缘后有更长的起跳宽限。"]
]
var handoffs: Array[int] = []
var split_start := 0
var goal := 0
var goals_met := 0
var clean_start := 0
var streak := 0
var goal_time := 0.0
var game: Main
var book := RouteBook.new()
var link := Race.new()
var active := false
var in_race := false
var route: Array[int] = []
var ghost := preload("res://scripts/journey/personal_best.gd").new()
var original := PackedVector3Array()
var course := 0
var cursor := 0
var elapsed := 0.0
var epoch := 0
var bonus := 0
var score := 0
var record := 0
var falls := 0
var seals := {}
var perks: Array[int] = []
var picks: Array[int] = []
var phase := "home"
var message := ""
var slot := 0
var base_path := ""
var speed_chain := 0
var best_chain := 0
var last_landing := -100.0
var furthest := -10.0
var flow_label := 0.0
var ready_time := 0.0

func setup(owner_game: Main) -> void:
	game = owner_game
	base_path = game.save_path
	process_mode = Node.PROCESS_MODE_ALWAYS
	book.setup(self)
	var pref := ConfigFile.new()
	if pref.load(base_path+".profile")==OK:
		var n = pref.get_value("paper","last",0)
		if n is int and n in [1,2]:
			use_slot(n,false)
	for s in game.city.get_children():
		original.append(s.position)

func slot_file(i: int) -> String:
	return base_path if i==0 else base_path+".%d"%i

func use_slot(i: int, keep := true) -> void:
	if active or game.running or i<0 or i>=3:
		return
	var prev := game.settings.cfg
	var file := slot_file(i)
	var test := ConfigFile.new()
	var save := SettingsManager.Save.new()
	save.restore(test,file)
	if save.protected:
		message = "此存档需要恢复或更新版本，未覆盖文件"
		return
	game.settings.cfg = ConfigFile.new()
	game.settings.restore(file)
	if keep:
		for group in ["access","layout","bindings"]:
			if game.settings.cfg.has_section(group):
				game.settings.cfg.erase_section(group)
			if prev.has_section(group):
				for k in prev.get_section_keys(group):
					game.settings.cfg.set_value(group,k,prev.get_value(group,k))
		game.settings.apply()
		game.settings.commit()
		var pref := ConfigFile.new()
		pref.set_value("paper","last",i)
		pref.save(base_path+".profile")
	slot = i
	message = "已选用旅程 %d"%[slot+1]

func has(id: int) -> bool:
	return active and perks.has(id)

func draw(ui) -> void:
	book.draw(ui)

func key(ui,k: int) -> void:
	book.key(ui,k)

func trigger(ui,action: String) -> void:
	book.trigger(ui,action)

func back(ui) -> void:
	book.back(ui)

static func daily() -> int:
	return int(Time.get_date_string_from_system(true).replace("-",""))

static func random_code() -> int:
	return randi_range(10000000,99999999)

static func time_text(ms: int) -> String:
	return "%02d:%02d.%02d"%[floori(ms/60000.0),floori(ms/1000.0)%60,floori(ms/10.0)%100]

func milliseconds() -> int:
	return maxi(1,roundi(elapsed*1000)-bonus)

func courses(number: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var selected: Array[int] = []
	# Each pair alternates a sprint and a longer ensemble passage.
	for tier in POOLS.size():
		var long_routes := []
		for n in range(34,Main.Chapters.data.size()):
			var after := int(Main.Chapters.data[n].after)
			if int(after>=5)+int(after>=13)+int(after>=20)==tier:
				long_routes.append(n)
		var pool: Array = POOLS[tier]
		selected.append(pool[rng.randi_range(0,pool.size()-1)])
		selected.append(long_routes[rng.randi_range(0,long_routes.size()-1)])
	return selected

func launch(number: int, race := false) -> void:
	if game.running:
		game.to_title()
	if not race:
		link.close()
	course = number
	route = courses(number)
	active = true
	in_race = race
	phase = "home"
	seals.clear()
	perks.clear()
	handoffs.clear()
	split_start = 0
	goals_met = 0
	goal_time = 0
	falls = 0
	elapsed = 0
	furthest = -10
	flow_label = 0
	speed_chain = 0
	best_chain = 0
	last_landing = -100
	bonus = 0
	cursor = 0
	message = ""
	score = 0
	epoch = Time.get_ticks_msec()
	ready_time = 3.0 if race else 0.0
	if not race:
		ghost.load_best(game.settings.path,course,course==daily())
	var x := 0.0
	for s in game.city.get_children():
		s.position.x = -5000.0-original[s.get_index()].x
	for id in route:
		var strip: CitySection = game.city.get_child(id)
		strip.position.x = x
		strip.reset()
		x+=strip.length
	game.running = true
	game.overlay.open("play")
	game.enter(route.front(),false)
	begin_goal()
	game.toast("八折共鸣    /    %08d"%course)
	Sfx.play("start",-7)

func neighbors() -> Array:
	return route.slice(maxi(0,cursor-1),cursor+2)

func restore() -> void:
	if active:
		queue_redraw()
		for i in original.size():
			game.city.get_child(i).position = original[i]
			game.city.get_child(i).reset()
		game.paper.current_act = -1
		active = false
	link.close()
	phase = "home"
	book.focus = 0
	in_race = false
	ready_time = 0

func pickup() -> void:
	if seals.has(game.index):
		return
	seals[game.index] = true
	var seconds := 5 if has(6) else 3
	bonus += seconds*1000
	game.toast("刻印   -%d 秒"%seconds)
	Sfx.play("arrive",-5)

func landed(p: Player) -> void:
	if not active or p!=game.roster.leader() or ready_time>0 or absf(p.velocity.x)<1.6:
		return
	if elapsed-last_landing<0.24 or p.position.x<furthest+0.45:
		return
	speed_chain = speed_chain+1 if elapsed-last_landing<=1.85 else 1
	last_landing = elapsed
	furthest = p.position.x
	streak = maxi(streak,speed_chain)
	best_chain = maxi(speed_chain,best_chain)
	if speed_chain>=3:
		bonus += 300
		flow_label = 1.1

func begin_goal() -> void:
	clean_start = falls
	streak = 0
	speed_chain = 0
	goal = (course+cursor)%3
	if goal==2:
		var runner := false
		for id in game.section.cast:
			if id in [0,1,3]:
				runner = true
		if not runner:
			goal = 0

func baton() -> bool:
	return (cursor%2==0)==link.host

func team_score() -> int:
	if link.splits.size()!=8 or handoffs.size()!=8:
		return 0
	var total := 0
	for i in 8:
		total+=handoffs[i] if (i%2==0)==link.host else link.splits[i]
	return total

func advance() -> void:
	if [clean_start==falls,seals.has(game.index),streak>=3][goal]:
		goals_met+=1
		bonus+=1500
		goal_time=1.6
	var now := milliseconds()
	var split := maxi(1,now-split_start)
	handoffs.append(split)
	split_start = now
	if in_race:
		link.send(Race.SPLIT,Vector2.ZERO,0,cursor,split)
	if cursor==route.size()-1:
		finish()
		return
	if cursor in [1,3,5]:
		var rng := RandomNumberGenerator.new()
		rng.seed = course*31+cursor
		picks.clear()
		var pool := [1,6,8]
		for n in route.slice(cursor+1):
			var future: CitySection = game.city.get_child(n)
			for id in future.cast:
				match id:
					0: pool.append(0)
					1: pool.append(3)
					5: pool.append(4)
			for obj in future.pieces:
				if obj.kind in ["timed","eye"]: pool.append(2)
				if obj.kind in ["memory","veil"]: pool.append(5)
				if obj.kind in ["trace","negative"]: pool.append(7)
		var unique := []
		for item in pool:
			if item not in unique and item not in perks:
				unique.append(item)
		if unique.size()<3:
			for i in GIFTS.size():
				if i not in unique and i not in perks:
					unique.append(i)
		while picks.size()<3:
			picks.append(unique.pop_at(rng.randi_range(0,unique.size()-1)))
		phase = "draft"
		book.focus = 0
		game.overlay.open("expedition")
	else:
		roll()

func roll() -> void:
	cursor+=1
	phase = "home"
	game.overlay.open("play")
	game.enter(route[cursor],true)
	begin_goal()
	game.toast(game.section.landmark)

func finish() -> void:
	score = milliseconds()
	record = score
	phase = "result"
	var cfg := game.settings.cfg
	var records := "relay94"
	var daily_key := str(daily())
	if course==daily() and cfg.get_value(records,"date","")==daily_key:
		record = mini(record,int(cfg.get_value(records,"daily",score)))
	elif course!=daily():
		record = mini(record,int(cfg.get_value(records,"best",score)))
	if course==daily():
		cfg.set_value(records,"date",daily_key)
		cfg.set_value(records,"daily",record)
	else:
		cfg.set_value(records,"best",record)
	cfg.set_value(records,"count",int(cfg.get_value(records,"count",0))+1)
	cfg.set_value(records,"last",course)
	game.settings.commit()
	if not in_race:
		ghost.save_best(course,score)
		record = mini(score,ghost.best) if ghost.best>0 else score
	if in_race:
		link.send(Race.DONE,Vector2.ZERO,0,cursor,score)
	book.focus = 0
	Sfx.play("complete",-6)
	game.overlay.open("expedition")

func _process(dt: float) -> void:
	if not game:
		return
	if link.peer:
		link.poll(dt)
		if link.started:
			link.started = false
			launch(link.course,true)
		elif not link.error.is_empty():
			message = link.error
			if active:
				game.toast(message)
	if not active:
		return
	if phase!="result":
		if in_race:
			var wall := (Time.get_ticks_msec()-epoch)/1000.0-3.0
			ready_time = maxf(-wall,0)
			elapsed = maxf(wall,0)
		elif not get_tree().paused:
			elapsed+=dt
			if not game.players.is_empty():
				ghost.sample(game.roster.leader(),game.section.position.x,cursor,elapsed)
		if link.connected and not game.players.is_empty():
			link.interval -=dt
			if link.interval<=0:
				link.interval = 0.05
				var p := game.roster.leader()
				link.send(Race.STATE,Vector2(p.position.x-game.section.position.x,p.position.y),p.index,cursor,milliseconds())
	goal_time = maxf(0,goal_time-dt)
	flow_label = maxf(0,flow_label-dt)
	queue_redraw()

func _draw() -> void:
	if not game or game.overlay.screen!="play" or not active:
		return
	var area: Rect2 = game.overlay.bounds
	var at := Vector2(area.get_center().x,area.position.y+30)
	if game.caption_time>0 or game.clock<4.6:
		at.y+=64
	var label := "%02d / 08     %s     刻印 %d"%[cursor+1,time_text(milliseconds()),seals.size()]
	if in_race:
		label+="    ·    "+("对方 %d / 08"%(link.part+1) if link.connected else "离线")
	draw_rect(Rect2(at-Vector2(198,18),Vector2(396,36)),Color(Ink.NIGHT,0.88))
	Ink.center(self,at,label,19,Ink.PAPER,true,378)
	if ready_time>0:
		Ink.center(self,area.get_center(),str(ceili(ready_time)),78,Ink.GOLD,true)
	var mission: String = ["零失足","取刻印","三连跳"][goal]
	if goal_time>0:
		mission = "达成   −1.5 秒"
	elif goal==0 and clean_start!=falls:
		mission = "已失足"
	if in_race and link.connected:
		mission = ("我方接棒    " if baton() else "对方接棒    ")+mission
	if game.caption_time<=0 or goal_time>0:
		Ink.center(self,at+Vector2(0,38),mission,17,Ink.MINT,true,330)
	if flow_label>0:
		Ink.center(self,at+Vector2(0,62),"%d 连跳   -0.3 秒"%speed_chain,19,Ink.GOLD,true,320)
	if not in_race and game.settings.option("echo"):
		ghost.paint(self,game,cursor,elapsed)
	if link.connected and link.part==cursor and link.end_remote==0:
		var p := Vector3(game.section.position.x+link.rival.x,link.rival.y,0)
		var loc: Vector2 = game.paper.screen(p)
		Ink.actor(self,link.actor_id,loc,Geometries.get_def(link.actor_id).height_units()*game.paper.scale_px,Color(Ink.MINT,0.58))
		Ink.center(self,loc-Vector2(0,47),"对方",16,Ink.MINT,true,80)
