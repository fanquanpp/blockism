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
	["纸翼","离开边缘后有更长的起跳宽限。"],
	["护页","每段路首次失足免罚时。零失足目标仍会中断。"],
	["长拍","连跳可间隔两秒半。从第三跳起，每跳减时半秒。"],
	["双印","达成目标多减一秒半。同段也取得刻印，再多减一秒。"],
	["合页","第一次打开每组机关减时半秒。每段至多三组，召回不会刷新。"],
	["余迹","红冲刺留下两秒可站立的纸带。"],
	["浮墨","紫隐没时为同行者留下短暂的桥面。"],
	["长线","橙松手后，绳桥继续保持四秒。"],
	["反折","蓝每次离开地面后，可在空中再翻转一次。"],
	["弹墨","在白描出的桥上起跳，获得额外弹力。"],
	["震纸","黄落地反弹时，让身旁站稳的同伴一同跃起。"]
]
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

func has_journey(c: ConfigFile, i: int) -> bool:
	return c.has_section("chapter1") or c.has_section("seen") or c.has_section("marks") or c.has_section("relay95") \
		or c.get_value("story","next",0)!=0 or c.get_value("story","complete",false) \
		or FileAccess.file_exists(slot_file(i)+".today") or FileAccess.file_exists(slot_file(i)+".last")

func clear_slot(i: int) -> bool:
	if active or game.running or i not in [0,1,2]:
		return false
	game.settings.drain()
	var file := slot_file(i)
	var old := ConfigFile.new()
	var save := SettingsManager.Save.new()
	save.restore(old,file)
	if save.protected:
		return false
	if i==slot:
		old = game.settings.cfg
	if not has_journey(old,i):
		return false
	# A clean primary also prevents re-importing the legacy single-slot save.
	var clean := ConfigFile.new()
	for group in ["access","layout","bindings"]:
		if old.has_section(group):
			for k in old.get_section_keys(group):
				clean.set_value(group,k,old.get_value(group,k))
	clean.set_value("story","next",0)
	clean.set_value("version","schema",SettingsManager.Save.SCHEMA)
	var staged := file+".reset"
	if clean.save(staged)!=OK or not SettingsManager.Save.read(ConfigFile.new(),staged):
		return false
	# Keep the original primary until the last rename. Roll back sidecars on failure.
	var ready := true
	var moved: Array[String] = []
	for ext in [".bak",".tmp",".bak.new",".today",".last",".today.tmp",".last.tmp"]:
		var src := file+str(ext)
		if not FileAccess.file_exists(src):
			continue
		if DirAccess.rename_absolute(src,src+".discard")!=OK:
			ready = false
			break
		moved.append(src)
	# Only publish after every recovery source has been taken out of rotation.
	if ready and DirAccess.rename_absolute(staged,file)==OK:
		for src in moved:
			DirAccess.remove_absolute(src+".discard")
		if i==slot:
			game.settings.cfg = clean
			game.overlay.reset_collection()
			game.settings.last_saved = clean.encode_to_text()
			game.settings.progress = SettingsManager.Save.new()
			game.settings.failed = false
			ghost = preload("res://scripts/journey/personal_best.gd").new()
		return true
	for src in moved:
		DirAccess.rename_absolute(src+".discard",src)
	DirAccess.remove_absolute(staged)
	return false

func use_slot(i: int, keep := true) -> bool:
	if active or game.running or i<0 or i>=3:
		return false
	var prev := game.settings.cfg
	game.settings.drain()
	var file := slot_file(i)
	var test := ConfigFile.new()
	var save := SettingsManager.Save.new()
	save.restore(test,file)
	if save.protected:
		message = "此存档需要恢复或更新版本，未覆盖文件"
		return false
	if keep and i==slot:
		return true
	if keep:
		for group in ["access","layout","bindings"]:
			if test.has_section(group):
				test.erase_section(group)
			if prev.has_section(group):
				for k in prev.get_section_keys(group):
					test.set_value(group,k,prev.get_value(group,k))
		if not test.has_section("story"):
			test.set_value("story","next",0)
		if not save.commit(test,file):
			message = "无法写入旅程，仍使用原存档"
			return false
		var pref := ConfigFile.new()
		pref.set_value("paper","last",i)
		if pref.save(base_path+".profile.tmp")!=OK or DirAccess.rename_absolute(base_path+".profile.tmp",base_path+".profile")!=OK:
			message = "切换失败，仍使用原存档"
			return false
	game.settings.cfg = test
	game.settings.last_saved = test.encode_to_text() if not save.recovered else ""
	game.settings.progress = save
	game.settings.path = file
	game.settings.failed = false
	game.settings.apply()
	slot = i
	game.overlay.reset_collection()
	message = "已选用旅程 %d"%[slot+1]
	return true

func has(id: int) -> bool:
	return active and (perks.has(id) or (id==5 and reserves>0))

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
	if in_race and link.offer(cursor):
		announce("送出护页   ·   拾取刻印")

func landed(p: Player) -> void:
	if not active or p!=game.roster.leader() or ready_time>0 or absf(p.velocity.x)<1.6:
		return
	if elapsed-last_landing<0.24 or p.position.x<furthest+0.45:
		return
	speed_chain = speed_chain+1 if elapsed-last_landing<=(2.5 if has(10) else 1.85) else 1
	last_landing = elapsed
	furthest = p.position.x
	streak = maxi(streak,speed_chain)
	best_chain = maxi(speed_chain,best_chain)
	if speed_chain>=3:
		bonus += 500 if has(10) else 300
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
	if not in_race or received==link.incoming_aid:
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
		var used := mini(count,local_guard+reserves)
		if used>0:
			covered+=used
			bonus+=2000*used
			reserves-=maxi(used-local_guard,0)
			local_guard=maxi(local_guard-used,0)
			announce("护页生效   ·   免除罚时")
	if has(12) and opened.size()<3:
		for id in game.section.circuits:
			if not opened.has(id):
				opened[id]=true
				bonus+=500
				announce("合页   %d / 3    −0.5 秒"%opened.size())
				if opened.size()==3:
					break

func goal_bonus() -> int:
	return 1500 + (1500+1000*int(seals.has(game.index)) if has(11) else 0)

func begin_goal() -> void:
	local_guard = int(has(9))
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
	if link.splits.size()!=8 or handoffs.size()!=8:
		return 0
	var total := 0
	for i in 8:
		total+=handoffs[i] if (i%2==0)==link.host else link.splits[i]
	return maxi(1,total-2000*matched())

func advance() -> void:
	receive_aid()
	update_bonuses()
	if met_goal():
		goals_met+=1
		bonus+=goal_bonus()
		announce("目标达成   −%.1f 秒"%(goal_bonus()*0.001))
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
		var pool := [1,6,8,9,10,11]
		var extra := []
		for n in route.slice(cursor+1):
			var future: CitySection = game.city.get_child(n)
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
			for obj in future.pieces:
				if obj.circuit and obj.kind in ["lift","pad","door","fold","ghost","stamp","bellows","chime","relay","scale"]: pool.append(12)
				if obj.kind=="rope": extra.append(15)
				if obj.kind=="trace": extra.append(17)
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
	var records := "relay95"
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
	if game.duet.active or game.duet.link.peer or game.duet.link.server:
		game.duet.poll(game,dt/maxf(Engine.time_scale,0.01))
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
	receive_aid()
	notice_time = maxf(0,notice_time-dt)
	if phase!="result":
		update_bonuses()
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
	flow_label = maxf(0,flow_label-dt)
	queue_redraw()

func _draw() -> void:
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
	Ink.text(self,at+Vector2(12,24),"%d/8   %s"%[cursor+1,time_text(milliseconds())],18,Ink.PAPER,true)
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
		mission += ("   对方 %d/8"%(link.part+1) if link.connected else "   离线")
		if link.connected and baton():
			mission += "  接棒"
	if reserves+local_guard>0:
		mission += "   盾 %d"%(reserves+local_guard)
	Ink.text(self,at+Vector2(12,49),mission,16,col,true,width-24)
	for i in 8:
		draw_rect(Rect2(at+Vector2(11+22*i,57),Vector2(18,3)),col if i<=cursor else Color(Ink.PAPER,0.18))
	var status := notice if notice_time>0 else ""
	if not status and flow_label>0:
		status="%d 连跳   −%.1f 秒"%[speed_chain,0.5 if has(10) else 0.3]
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
