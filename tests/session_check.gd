extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.session_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.overlay.opening.finish()
	g.overlay.open("play")
	assert(not g.running and g.overlay.screen=="title")
	g.city.move_child(g.street(0),7)
	g.play()
	assert(g.section==g.street(0) and g.section.name==Main.STREET_IDS.data[0])
	g.enter(-1,false)
	assert(g.index==0)
	g.enter(108,false)
	assert(g.index==0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 724344
	for i in 1000:
		var epoch := g.arrival
		g.enter(rng.randi_range(0,107),false)
		assert(g.arrival==epoch+1)
		assert(g.city.resident.size()<=3 and not g.section.pieces.is_empty())
		var leader := g.roster.leader()
		g.roster.rotate(1)
		g.helpers.remember()
		if i%5==0: leader.die()
		g.wells.request()
		if i%3==0: g.recall()
		assert(g.roster.pool.size()<=6 and g.roster.leader().is_active)
		var active := 0
		for p: Player in g.roster.pool.values():
			if p.is_active: active+=1
			if p not in g.players:
				assert(not p.visible and not p.is_active and not p.dying)
				assert(p.collision_layer==0 and p.collision_mask==0 and p.rider_of==null)
		assert(active==1)
		if i%25==0: await process_frame
	g.to_title()
	assert(g.roster.players.is_empty() and not g.session.can_use_port(g))
	print("SESSION 1000 transitions, ",g.roster.pool.size()," pooled actors")
	g.free()
	quit()
