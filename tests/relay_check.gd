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
	for i in 300:
		var route := xp.courses(i)
		for j in 8:
			verify((route[j]>=34)==(j%2==1),"sprint and expedition alternate")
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
	for i in 3:
		for ext in ["",".bak",".tmp",".profile",".last",".today"]:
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
