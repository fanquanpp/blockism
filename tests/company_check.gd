extends SceneTree
## Exercise every starting composition against all six identity keys.
func _initialize() -> void:
	check_company.call_deferred()

func check_company() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	var path := "user://.company_%d.cfg"%OS.get_process_id()
	g.save_path = path
	root.add_child(g)
	g.play()
	var bad := 0
	var count := 0
	for n in Main.itinerary():
		g.enter(n,false)
		for i in [4,1,2,5,0,3]:
			var before := g.roster.leader().index
			g.controls.press("test","slot"+str(i))
			g.controls.release("test")
			await physics_frame
			await physics_frame
			count += 1
			if g.roster.leader().index!=(i if i in g.section.cast else before) or g.players.size()!=g.section.cast.size():
				print("FAIL selection ",n+1," ",i)
				bad += 1
		for k in 24:
			await physics_frame
		for p in g.players:
			if p.dying or not p.is_on_floor() or absf(p.position.y-p.spawn_pos.y)>0.15:
				print("FAIL landing ",n+1," id ",p.index," ",p.position-g.section.position)
				bad += 1
		if g.players.size()!=g.section.cast.size() or g.players.any(func(p): return p.index not in g.section.cast):
			bad += 1
	g.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp",".profile"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("COMPANY ",count," switches, ",bad," failures")
	quit(1 if bad else 0)
