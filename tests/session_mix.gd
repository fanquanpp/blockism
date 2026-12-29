extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.mix_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur=false
	g.overlay.opening.finish()
	var rng=RandomNumberGenerator.new()
	rng.seed=81921
	for i in 1000:
		var old=g.arrival
		if not g.expedition.use_slot(rng.randi_range(0,2)):
			print("slot fail ",i)
			quit(1)
			return
		var kind=rng.randi_range(1,3)
		match kind:
			1:
				g.play()
				g.enter(rng.randi_range(0,107),false)
			2:
				g.overlay.trigger("expedition")
				g.overlay.trigger("xp_network")
				g.overlay.trigger("xp_pair_local")
			3:
				g.expedition.launch(21706825)
		assert(g.session.session_type==kind and g.running and not g.session.changing)
		assert(not g.session.submit(g,old,g.to_title))
		if i%2==0: g.roster.leader().die()
		g.overlay.open("pause")
		assert(paused)
		g.overlay.open("play")
		assert(not paused)
		if i%10==0: await physics_frame
		g.to_title()
		assert(not g.running and g.players.is_empty() and g.city.resident.is_empty() and not paused)
		if i%100==0: print("mix ",i)
	print("MIX 1000 PASS")
	var base := g.save_path
	g.free()
	for slot in ["",".1",".2",".preferences",".profile"]:
		for ext in ["",".bak",".tmp"]:
			if FileAccess.file_exists(base+slot+ext): DirAccess.remove_absolute(base+slot+ext)
	quit()
