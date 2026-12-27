extends "res://tests/traverse.gd"
## Load a work-in-progress strip before it is assembled into City.
## Usage: godot --headless --fixed-fps 12 --script tests/suite_trial.gd -- first 1 3
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/"+args[0]+".json"))
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path=path
	root.add_child(g)
	g.running=true
	g.overlay.open("play")
	var bad := 0
	var total := 0
	var first_tick := 0
	var idx := 27
	var exit_strip: CitySection = g.city.get_child(Main.following(idx))
	for i in entries.size():
		if args.size()>1 and not args.has(str(i+1)):
			continue
		var row: Dictionary = entries[i]
		var level: CitySection = load("res://scenes/world/suites/"+row.file).instantiate()
		g.controls.clear()
		g.abilities.reset()
		var old := g.city.get_child(idx)
		for player in g.players:
			for other in player.get_collision_exceptions():
				if is_instance_valid(other):
					player.remove_collision_exception_with(other)
		g.city.remove_child(old)
		old.free()
		start = 64.0
		for j in g.city.get_child_count():
			g.city.get_child(j).position.x = -1000-j*150
		level.position.x = start
		g.city.add_child(level)
		g.city.move_child(level,idx)
		exit_strip.position.x=start+level.length
		g.enter(idx,false)
		expected=idx
		failed=false
		total+=1
		first_tick=tick
		await frames(14)
		for token in row.route.split(" ",false):
			if verbose: print("ACTION ",token)
			await step(token)
			if failed:
				print("FAIL ",i+1," ",row.file," ",token," x=",snappedf(actor.position.x-start,0.01)," y=",snappedf(actor.position.y,0.01)," id=",actor.index," circuits=",g.section.circuits)
				break
		if failed or g.index==idx:
			bad+=1
		else:
			print("PASS ",i+1," ",row.file," ticks ",tick-first_tick)
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("TRIAL ",args[0]," ",total," routes, ",bad," failed")
	quit(int(bad!=0 or total==0))
