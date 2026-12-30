extends Node2D
const RunLibrary = preload("res://scripts/journey/run_library.gd")
const Resonance = preload("res://scripts/journey/resonance.gd")
var library := preload("res://scripts/journey/run_library.gd").new()
var album := preload("res://scripts/journey/resonance.gd").new()
var workshop := preload("res://scripts/journey/workshop.gd").new()
const GameTime = preload("res://scripts/core/game_time.gd")
## A run is a temporary ordering of the same editable city. No alternate physics.
const Race = preload("res://scripts/journey/race_link.gd")
const RouteBook = preload("res://scripts/ui/route_book.gd")
const POOLS := [[0,1,5,9,12],[3,4,7,13,16,19],[20,22,23,25,26],[8,15,24,27,28,30,31]]
const Effects = preload("res://scripts/journey/run_effects.gd")
const GIFTS := Effects.GIFTS
var effects := Effects.new()
var received := 0
var reserves := 0
var covered := 0
var local_guard := 0
var recorded_falls := 0
var opened := {}
var notice := ""
var notice_time := 0.0
var handoffs: Array[int] = []
var split_start := 0
var helpers_used := {}
var abilities_used := {}
var ceiling := false
var airborne := false
var swaps := 0
var recalls := 0
var used := {}
var goal := 0
var goals_met := 0
var clean_start := 0
var streak := 0
var game: Main
var book := RouteBook.new()
var link := Race.new()
var active: bool:
	get: return game!=null and game.session.session_type==game.session.Type.RELAY
var in_race := false
var standard: bool:
	get: return in_race and link.standard
var route: Array[int] = []
var ghost := preload("res://scripts/journey/personal_best.gd").new()
var original := PackedVector3Array()
var course := 0
var team_best := 0
var record_mode := "solo"
var cursor := 0
var elapsed := 0.0
var epoch := 0
var bonus := 0
var score := 0
var record := 0
var falls := 0
var seals := {}
var perks: Array[int]:
	get: return effects.picked
var picks: Array[int] = []
var phase := "home"
var message := ""
var slots:
	get: return game.journeys
var slot: int:
	get: return slots.slot
var base_path: String:
	get: return slots.base_path
var speed_chain := 0
var best_chain := 0
var last_landing := -100.0
var furthest := -10.0
var flow_label := 0.0
var ready_time := 0.0

func setup(owner_game: Main) -> void:
	game = owner_game
	process_mode = Node.PROCESS_MODE_ALWAYS
	book.setup(self)
	for s in game.streets:
		original.append(s.position)

func slot_file(i: int) -> String:
	return slots.slot_file(i)

func has_journey(c: ConfigFile, i: int) -> bool:
	return slots.has_journey(c,i)

func use_slot(i: int, keep := true) -> bool:
	return slots.use_slot(i,keep)

func clear_slot(i: int) -> bool:
	return slots.clear_slot(i)

func linked(pair: int) -> bool:
	return album.active and effects.paired(pair)

func modified(id: int,base: float) -> float:
	return effects.modify(id,base,reserves) if active and not standard else base

func has(id: int) -> bool:
	return active and not standard and effects.enabled(id,reserves)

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
	return maxi(1,roundi(elapsed*1000)-(0 if standard else bonus))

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

func launch(number: int, race := false, start_day := daily(),edition := "") -> void:
	if game.running:
		game.to_title()
	if not race:
		link.close()
	course = number
	# The code itself is the UTC date for a daily run, even after midnight.
	record_mode = ("standard" if link.standard else "baton") if race else ("daily" if number==start_day else "solo")
	album.active = not race and edition in album.FORMATS
	if album.active:
		record_mode = edition
		album.compact = edition=="mini"
		album.seed_code = number
		route = Resonance.sequence(number,album.compact)
	else: route = courses(number)
	game.session.start(game.session.Type.RELAY)
	in_race = race
	team_best = 0
	phase = "home"
	seals.clear()
	effects.reset()
	handoffs.clear()
	received = 0
	reserves = 0
	covered = 0
	recorded_falls = 0
	notice_time = 0.0
	split_start = 0
	goals_met = 0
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
	ghost.previous.clear()
	ghost.samples.clear()
	ghost.best = 0
	if album.active:
		library.begin(workshop.config(game),ghost,ghost.record_key(course,record_mode),game.overlay)
		album.enter(self)
		if album.compact: album.draft(self,true)
		Sfx.play("start",-7)
		return
	if not race:
		game.settings.drain()
		RunLibrary.import_pair(workshop.config(game),game.settings.path)
		ghost.load_best(game.settings.path,course,record_mode=="daily")
	library.begin(game.settings.cfg,ghost,ghost.record_key(course,record_mode),game.overlay)
	var x := 0.0
	for id in route:
		var strip: CitySection = game.street(id)
		strip.position.x = x
		strip.reset()
		x+=strip.length
	game.overlay.open("play")
	game.enter(route.front(),false)
	begin_goal()
	game.toast(("标准竞速" if standard else "娱乐接力" if race else "八折共鸣")+"    /    %08d"%course)
	Sfx.play("start",-7)

func neighbors() -> Array:
	if album.active: return [game.index]
	return route.slice(maxi(0,cursor-1),cursor+2)

func restore() -> void:
	if active:
		queue_redraw()
		if album.active:
			album.close(game)
			route.clear()
		for i in route:
			game.street(i).position = original[i]
			game.street(i).reset()
		game.paper.current_act = -1
		game.session.end_mode(game.session.Type.RELAY)
	link.close()
	phase = "home"
	book.focus = 0
	in_race = false
	ready_time = 0

func pickup() -> void:
	if seals.has(game.index):
		return
	seals[game.index] = true
	if workshop.live or standard:
		game.toast("拾到刻印")
		return
	var seconds := 5 if has(Effects.Id.MAGNET) else 3
	bonus += effects.adjust("seal",seconds*1000)
	game.toast("刻印   -%d 秒"%seconds)
	Sfx.play("arrive",-5)
	if in_race and link.offer(cursor):
		announce("送出护页   ·   拾取刻印")

func landed(p: Player) -> void:
	if workshop.live: return
	if not active or p!=game.roster.leader() or ready_time>0 or absf(p.velocity.x)<1.6:
		return
	if elapsed-last_landing<0.24 or p.position.x<furthest+0.45:
		return
	speed_chain = speed_chain+1 if elapsed-last_landing<=(2.5 if has(Effects.Id.RHYTHM) else 1.85) else 1
	last_landing = elapsed
	furthest = p.position.x
	streak = maxi(streak,speed_chain)
	best_chain = maxi(speed_chain,best_chain)
	if speed_chain>=3 and not standard:
		bonus += effects.adjust("chain",500 if has(Effects.Id.RHYTHM) else 300)
		flow_label = 1.1

func announce(text: String) -> void:
	notice = text
	notice_time = 2.1

func matched() -> int:
	var count := 0
	for i in 8:
		if (1<<i) & link.sent_aid & link.incoming_aid:
			count += 1
	return count

func receive_aid() -> void:
	if standard or not in_race or received==link.incoming_aid:
		return
	for i in 8:
		if link.incoming_aid & (1<<i) and not received & (1<<i):
			reserves+=1
	received = link.incoming_aid
	announce("收到护页   ·   隐桥显形，抵消一次罚时")
	Sfx.play("paper",-7)

func update_bonuses() -> void:
	if recorded_falls<falls:
		var count := falls-recorded_falls
		recorded_falls = falls
		var spent := mini(count,local_guard+reserves)
		if spent>0:
			covered+=spent
			bonus+=effects.adjust("guard",2000*spent)
			reserves-=maxi(spent-local_guard,0)
			local_guard=maxi(local_guard-spent,0)
			announce("护页生效   ·   免除罚时")
	if has(Effects.Id.CIRCUIT) and opened.size()<3:
		for id in game.section.circuits:
			if not opened.has(id):
				opened[id]=true
				bonus+=effects.adjust("circuit",500)
				announce("合页   %d / 3    −0.5 秒"%opened.size())
				if opened.size()==3:
					break

func goal_bonus() -> int:
	return 1500 + (1500+1000*int(seals.has(game.index)) if has(Effects.Id.DOUBLE_STAMP) else 0)

func begin_goal() -> void:
	local_guard = int(has(Effects.Id.GUARD))
	opened.clear()
	clean_start = falls
	streak = 0
	speed_chain = 0
	swaps = 0
	recalls = 0
	used = {game.roster.leader().index:true}
	helpers_used.clear()
	abilities_used.clear()
	ceiling = false
	airborne = false
	goal = (course+cursor)%10
	if goal==6 and game.players.size()<3:
		goal = 4
	if goal==7 and 2 not in game.section.cast:
		goal = 3
	if goal==8 and 0 not in game.section.cast:
		goal = 0
	if goal in [4,5,6,9] and game.players.size()<2:
		goal = 3
	if goal==2:
		var runner := false
		for id in game.section.cast:
			if id in [0,1,3]:
				runner = true
		if not runner:
			goal = 0

func observe() -> void:
	var p := game.roster.leader()
	if not active or not p or p.dying or goal not in [7,8,9]:
		return
	if p.index==2 and p.gravity_dir<0 and p.is_on_floor():
		ceiling = true
	if p.index==0 and p.dash>0 and not p.is_on_floor():
		airborne = true
	if goal!=9 or not helpers_used.is_empty():
		return
	if p.rider_of:
		helpers_used[p.rider_of.index] = true
	if game.abilities.line and game.abilities.line.enabled and p!=game.abilities.owner and game.abilities.line.touches(p):
		helpers_used[5] = true
	for item in game.section.pieces:
		if item.occupants and item.kind in ["relay","pad","gravity","pigment","ghost","scale","trace","keys","stamp"]:
			for member in game.players:
				if item.occupants & (1<<member.index):
					helpers_used[member.index] = true

func met_goal() -> bool:
	match goal:
		0: return clean_start==falls
		1: return seals.has(game.index)
		2: return streak>=3
		3: return recalls==0
		4: return used.size()==game.players.size()
		5: return swaps<=game.players.size()*3
		6: return abilities_used.size()>=3
		7: return ceiling
		8: return airborne
		9: return not helpers_used.is_empty()
	return false

func baton() -> bool:
	return (cursor%2==0)==link.host

func team_score() -> int:
	if standard: return 0
	if link.splits.size()!=8 or handoffs.size()!=8:
		return 0
	var total := 0
	for i in 8:
		total+=handoffs[i] if (i%2==0)==link.host else link.splits[i]
	return maxi(1,total-2000*matched())

func advance() -> void:
	if not active or phase in ["draft","result"]: return
	if workshop.live:
		workshop.finish(game)
		return
	receive_aid()
	update_bonuses()
	if not standard and met_goal():
		goals_met+=1
		bonus+=effects.adjust("goal",goal_bonus())
		announce("目标达成   −%.1f 秒"%(goal_bonus()*0.001))
	var now := milliseconds()
	var split := maxi(1,now-split_start)
	handoffs.append(split)
	library.mark(roundi(elapsed*1000))
	split_start = now
	if in_race:
		link.send(Race.SPLIT,Vector2.ZERO,0,cursor,split)
	if cursor==route.size()-1:
		finish()
		return
	if not standard and cursor in [1,3,5]:
		if album.active:
			album.draft(self)
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = course*31+cursor
		picks.clear()
		var pool := [1,6,8,9,10,11]
		var extra := []
		for n in route.slice(cursor+1):
			var future: CitySection = game.street(n)
			for id in future.cast:
				match id:
					0:
						pool.append(0)
						extra.append(13)
					3: extra.append(14)
					1:
						pool.append(3)
						extra.append(18)
					2: extra.append(16)
					5: pool.append(4)
			for kind in future.definition.kinds:
				if kind in future.definition.devices and kind in ["lift","pad","door","fold","ghost","stamp","bellows","chime","relay","scale"]: pool.append(12)
				if kind=="rope": extra.append(15)
				if kind=="trace": extra.append(17)
				if kind in ["timed","eye"]: pool.append(2)
				if kind in ["memory","veil"]: pool.append(5)
				if kind in ["trace","negative"]: pool.append(7)
		var unique := []
		for item in pool:
			if item not in unique and item not in perks:
				unique.append(item)
		if unique.size()<3:
			for i in GIFTS.size():
				if i not in unique and i not in perks:
					unique.append(i)
		# Keep the first two seeded choices stable for existing routes.
		while picks.size()<3:
			if picks.size()==2:
				for id in extra:
					if id not in unique and id not in perks and id not in picks:
						unique.append(id)
			picks.append(unique.pop_at(rng.randi_range(0,unique.size()-1)))
		phase = "draft"
		book.focus = 0
		game.overlay.open("expedition")
	else:
		roll()

func roll() -> void:
	if album.active:
		phase = "home"
		if album.opening:
			album.opening = false
			game.overlay.open("play")
		else:
			cursor += 1
			album.enter(self)
		return
	cursor+=1
	phase = "home"
	game.overlay.open("play")
	game.enter(route[cursor],true)
	begin_goal()
	game.toast(game.section.landmark)

func finish() -> void:
	if not active or workshop.live or library.saved: return
	score = milliseconds()
	record = score
	phase = "result"
	var cfg := game.settings.cfg
	var records := "relay95"
	var prior := ghost.read_record(cfg,course,record_mode)
	if prior>0: record = mini(record,prior)
	if not in_race and ghost.best>0: record = mini(record,ghost.best)
	cfg.set_value(records,ghost.record_key(course,record_mode),record)
	cfg.set_value(records,"count",int(cfg.get_value(records,"count",0))+1)
	if not album.active: cfg.set_value(records,"last",course)
	game.settings.drain()
	library.store(cfg,ghost,record_mode,course,score,perks,"",false,effects)
	game.settings.commit()
	if not album.active and not in_race and score==record:
		ghost.save_best(course,score)
	if in_race:
		link.send(Race.DONE,Vector2.ZERO,0,cursor,score)
	book.focus = 0
	Sfx.play("complete",-6)
	game.overlay.open("expedition")

func settle_baton() -> void:
	if team_best or not in_race or standard or phase!="result" or not link.end_remote: return
	var value := team_score()
	if not value: return
	var cfg := workshop.config(game)
	var prior := ghost.read_record(cfg,course,"team")
	team_best = mini(prior,value) if prior>0 else value
	if team_best!=prior:
		cfg.set_value("relay95",ghost.record_key(course,"team"),team_best)
		game.settings.save_progress()

func _process(dt: float) -> void:
	if workshop.live:
		if workshop.instance: queue_redraw()
		return
	if not game:
		return
	if game.duet.active or game.duet.link.peer or game.duet.link.server:
		var started := Time.get_ticks_usec() if game.samples else 0
		game.duet.poll(game,GameTime.realtime(dt))
		if game.samples: game.samples.network.append(Time.get_ticks_usec()-started)
	if link.peer:
		var started := Time.get_ticks_usec() if game.samples else 0
		link.poll(dt)
		if game.samples: game.samples.network.append(Time.get_ticks_usec()-started)
		if link.started:
			link.started = false
			launch(link.course,true)
		elif not link.error.is_empty():
			message = link.error
			if active:
				game.toast(message)
	if not active:
		return
	settle_baton()
	receive_aid()
	notice_time = maxf(0,notice_time-dt)
	if phase!="result":
		update_bonuses()
		if in_race:
			var wall := (Time.get_ticks_msec()-epoch)/1000.0-3.0
			ready_time = maxf(-wall,0)
			elapsed = maxf(wall,0)
		elif not get_tree().paused:
			elapsed+=GameTime.realtime(dt) if album.active else dt
			album.age += dt
			if album.age>0.24: album.fresh_pick = false
			library.flash = maxf(0,library.flash-dt)
			if not game.players.is_empty():
				ghost.sample(game.roster.leader(),game.section.position.x,cursor,elapsed)
		if link.connected and not game.players.is_empty():
			link.interval -=dt
			if link.interval<=0:
				link.interval = 0.05
				var p := game.roster.leader()
				link.send(Race.STATE,Vector2(p.position.x-game.section.position.x,p.position.y),p.index,cursor,milliseconds())
	flow_label = maxf(0,flow_label-dt)
	queue_redraw()

func _draw() -> void:
	if workshop.live:
		if workshop.instance and game.overlay.screen=="play" and game.settings.option("echo"):
			ghost.paint(self,game,0,workshop.elapsed)
		return
	if not game or game.overlay.screen!="play" or not active:
		return
	var area: Rect2 = game.overlay.bounds
	# Keep the central caption and encounter tip clear. The cut corner is
	# anchored below the roster on both touchscreen and desktop layouts.
	var at := area.position+Vector2(26,109 if game.overlay.touch() else 161)
	var col := Ink.MINT if not in_race or link.connected else Ink.MUTED
	var width := 211.0 if not in_race else 231.0
	var edge := at+Vector2(width,67)
	PrintArt.face(self,[at.x,at.y,edge.x,at.y,edge.x,edge.y-12,edge.x-12,edge.y,at.x,edge.y],Color(Ink.NIGHT,0.90))
	draw_line(at,at+Vector2(0,67),col,3)
	Ink.text(self,at+Vector2(12,24),"%d/%d   %s"%[cursor+1,route.size(),time_text(milliseconds())],18,Ink.PAPER,true)
	Ink.stamp(self,"mark",at+Vector2(width-43,18),19,Ink.GOLD)
	Ink.text(self,at+Vector2(width-29,24),str(seals.size()),16,Ink.GOLD,true)
	if ready_time>0:
		Ink.center(self,area.get_center(),str(ceili(ready_time)),78,Ink.GOLD,true)
	var mission: String = ["零失足","取刻印","三连跳","不召回","全员接力 %d/%d"%[used.size(),game.players.size()],"换人 %d/%d"%[swaps,game.players.size()*3],"三色能力 %d/3"%abilities_used.size(),"倒挂触顶","空中横冲","协助同伴"][goal]
	if goal>=6 and met_goal():
		mission += "  ·  达成"
	if goal==0 and clean_start!=falls:
		mission = "已失足"
	if goal==3 and recalls>0:
		mission = "已召回"
	if in_race:
		if standard: mission = "标准竞速"
		mission += ("   对方 %d/8"%(link.part+1) if link.connected else "   离线")
		if not standard and link.connected and baton():
			mission += "  接棒"
	if reserves+local_guard>0:
		mission += "   盾 %d"%(reserves+local_guard)
	Ink.text(self,at+Vector2(12,49),mission,16,col,true,width-24)
	for i in route.size():
		var pitch := 176.0/route.size()
		if album.active and i==cursor and not SettingsManager.reduced_motion:
			var scale_up := 1.0-smoothstep(0,0.18,album.age)
			draw_rect(Rect2(at+Vector2(11+pitch*i,57-3*scale_up),Vector2(pitch-4,3+6*scale_up)),Ink.GOLD)
		draw_rect(Rect2(at+Vector2(11+pitch*i,57),Vector2(pitch-4,3)),col if i<=cursor else Color(Ink.PAPER,0.18))
	var status := notice if notice_time>0 else ""
	if library.flash>0 and library.legs and not in_race:
		var split_id := library.legs.size()-1
		status = "%02d   %s   %s"%[split_id+1,time_text(library.legs[split_id]),library.delta(split_id)]
	if perks:
		for j in perks.size():
			var pos := at+Vector2(16+69*j,125)
			if album.active and album.fresh_pick and perks[j]==album.last_gift and not SettingsManager.reduced_motion:
				pos += Vector2(25,-13)*(1-smoothstep(0,0.20,album.age))
			Ink.stamp(self,workshop.View.Folio.STAMPS[perks[j]],pos,22,Ink.GOLD)
			Ink.text(self,pos+Vector2(13,6),GIFTS[perks[j]][0],14,Ink.PAPER,true,48)
	if album.active:
		var badges := PackedStringArray()
		for n in Effects.PAIRS.size():
			if linked(n): badges.append(book.ResonanceView.BONDS[n][Ui.Lang.language])
		if badges:
			draw_rect(Rect2(at+Vector2(0,145),Vector2(213,28)),Color(Ink.NIGHT,0.88))
			Ink.text(self,at+Vector2(10,165)," + ".join(badges),16,Ink.MINT,true,196)
	if not status and flow_label>0:
		status="%d 连跳   −%.1f 秒"%[speed_chain,0.5 if has(Effects.Id.RHYTHM) else 0.3]
	if status:
		draw_rect(Rect2(at+Vector2(0,72),Vector2(248,30)),Color(Ink.NIGHT,0.88))
		Ink.text(self,at+Vector2(9,93),status,16,Ink.GOLD,true,232)
	if not in_race and game.settings.option("echo"):
		ghost.paint(self,game,cursor,elapsed)
	if link.connected and link.part==cursor and link.end_remote==0:
		var p := Vector3(game.section.position.x+link.rival.x,link.rival.y,0)
		var loc: Vector2 = game.paper.screen(p)
		Ink.actor(self,link.actor_id,loc,Geometries.get_def(link.actor_id).height_units()*game.paper.scale_px,Color(Ink.MINT,0.58*(1-smoothstep(0.45,2.0,link.age))))
		Ink.center(self,loc-Vector2(0,47),"等待同步" if link.age>0.55 else "对方",16,Ink.MINT,true,106)
