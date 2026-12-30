extends "res://tests/traverse.gd"
var errors := 0
func verify(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		print("FAIL ",label)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	var xp := g.expedition
	var ui = g.overlay
	xp.link.host = true
	for i in 8:
		xp.handoffs.append(3000+i)
		xp.link.splits.append(5000-i)
	verify(xp.team_score()==31996,"host odd and guest even legs")
	xp.link.host = false
	xp.handoffs.assign(xp.link.splits)
	for i in 8:
		xp.link.splits[i]=3000+i
	verify(xp.team_score()==31996,"both peers agree on team score")
	xp.link.sent_aid=5
	xp.link.incoming_aid=6
	xp.in_race=true
	xp.receive_aid()
	xp.receive_aid()
	verify(xp.reserves==2 and xp.matched()==1 and xp.team_score()==29996,"count each leg once")
	xp.falls=1
	xp.update_bonuses()
	xp.update_bonuses()
	verify(xp.reserves==1 and xp.covered==1 and xp.bonus==2000,"a single fall consumes one page")
	xp.link.sent_aid=0
	xp.link.incoming_aid=0
	xp.in_race=false
	xp.link.splits.clear()
	await pause_frames(12)
	g.settings.advance(9)
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = PackedStringArray(["118502","724344","20261227"])
	for i in 1000:
		var route := xp.courses(i)
		for j in 8:
			verify((route[j]>=34)==(j%2==1),"sprint and expedition alternate")
			var room := g.streets[route[j]]
			verify(not room.cast.is_empty() and room.length>0,"spawn and exit")
			for role in room.cast: verify(role in range(6),"valid cast")
			verify(ROUTES[route[j]].ends_with(" end"),"traversal recipe")
		verify(route==xp.courses(i) and route.size()==8 and route.all(func(id): return route.count(id)==1),"stable, no repeats")
	ui.trigger("expedition")
	await frames(5)
	ui.trigger("xp_files")
	ui.trigger("xp_save1")
	verify(g.settings.checkpoint()==0 and xp.slot==1,"independent file")
	xp.use_slot(0)
	verify(g.settings.checkpoint()==9,"resume original")
	for arg in args:
		var number := arg.to_int()
		ui.trigger("expedition")
		ui.trigger("xp_seed")
		for c in "%08d"%number:
			ui.trigger("xp_"+c)
		ui.trigger("xp_run")
		verify(xp.active and xp.course==number,"enter with code")
		print("ROUTE ",number," ",xp.route)
		for i in 8:
			var id := xp.route[i]
			start = g.section.position.x
			expected = id
			verify(g.index==id,"segment")
			await frames(14)
			for token in ROUTES[id].split(" "):
				await step(token)
				if failed:
					print("FAIL step ",i," id=",id+1," ",token," x=",actor.position.x-start," y=",actor.position.y," ",g.section.circuits)
					errors+=1
					break
			g.controls.clear()
			if failed: break
			if i in [1,3,5]:
				verify(xp.phase=="draft" and paused,"draft")
				await pause_frames(3)
				verify(xp.picks.size()==3,"three cards")
				ui.trigger("xp_gift0")
		verify(xp.handoffs.size()==8 and xp.goals_met<=8,"one contract per leg")
		verify(xp.phase=="result" and xp.score>0 and xp.perks.size()==3,"result")
		var history := preload("res://scripts/journey/personal_best.gd").new()
		history.load_best(g.settings.path,number,number==xp.daily())
		verify(history.previous.size()>0 and history.best>0 and history.best<=xp.score,"saved shadow")
		await pause_frames(2)
		g.to_title()
		failed = false
		await pause_frames(4)
		verify(g.settings.checkpoint()==9,"unmodified progress")
		for i in Main.itinerary():
			verify(g.city.get_child(i).position==xp.original[i],"restore city")
	# Simulate an earlier start day without changing the system clock.
	const DAY := 20001231
	var cfg := g.settings.cfg
	cfg.set_value("relay95","date",str(DAY))
	cfg.set_value("relay95","daily",1)
	xp.launch(DAY,false,DAY)
	xp.elapsed = 42.0
	xp.finish()
	verify(xp.record==42000 and xp.ghost.read_record(cfg,DAY,"daily")==42000,"midnight and legacy edition")
	verify(xp.ghost.read_record(cfg,DAY,"solo")==0 and xp.ghost.read_record(cfg,DAY,"race")==0,"mode separation")
	g.to_title()
	xp.launch(DAY,false,DAY+1)
	xp.elapsed = 51.0
	xp.finish()
	verify(xp.record==51000 and xp.ghost.read_record(cfg,DAY,"daily")==42000,"same code on another day")
	verify(xp.ghost.read_record(cfg,DAY+1,"solo")==0,"different route")
	var ledger := xp.library
	var first := xp.ghost.record_key(int(args[0]),"solo")
	var shadow := ledger.read(cfg,first)
	verify(not shadow.is_empty() and shadow.legs.size()==8 and shadow.shadow.length()==64,"eight split archive")
	g.to_title()
	xp.launch(int(args[0]),false,-1)
	verify(not xp.ghost.previous.is_empty() and ledger.prior.size()==8,"A B A restore")
	g.to_title()
	var legacy := FileAccess.open(path+".last",FileAccess.WRITE)
	for word in [991,DAY,123,0]: legacy.store_32(word)
	legacy.close()
	var ghost := xp.ghost
	ghost.load_best(path,DAY,false)
	verify(ghost.best==0 and ghost.previous.is_empty(),"foreign shadow ignored")
	var archive := ghost.archive
	ghost.samples.resize(4)
	ghost.save_best(DAY,456)
	ghost.load_best(path,DAY,false)
	verify(FileAccess.file_exists(archive) and ghost.best==456,"archive and replace")
	if FileAccess.file_exists(archive): DirAccess.remove_absolute(archive)
	for i in 3:
		for ext in ["",".bak",".tmp",".profile",".last",".today",".preferences",".preferences.bak"]:
			var f: String = xp.slot_file(i)+ext
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(f)
	g.queue_free()
	await process_frame
	print("RELAY ",errors," failed")
	quit(int(errors>0))

func pause_frames(n: int) -> void:
	for i in n:
		await physics_frame
