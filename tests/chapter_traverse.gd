extends "res://tests/traverse.gd"
## Only movement and ability inputs inside each room.
func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	var ch := g.chapter
	g.play()
	var errors := 0
	var indices := OS.get_cmdline_user_args()
	if indices.is_empty():
		for i in 10: indices.append(str(i))
	for value in indices:
		var i := int(value)
		g.enter(ch.STREETS[i],false)
		ch.cross(g.index)
		expected = g.index
		start = g.section.position.x
		failed = false
		await frames(18)
		for token in PATHS[i].split(" "):
			if token=="gate":
				g.controls.axis=1
				for j in 300:
					await frames(1)
					if failed or not ch.active: break
				failed = failed or (ch.active or g.index!=Main.following(ch.STREETS[i]))
			elif token=="forward":
				g.controls.axis=1
				for j in 60:
					await frames(1)
					if ch.folded: break
				g.controls.axis=0
			else:
				await step(token)
			if failed:
				print("FAIL ",i," ",token," ",actor.position.x-start," ",actor.position.y," ",g.section.circuits)
				errors+=1
				break
		g.controls.clear()
		if not failed: print("PASS ",i)
	g.queue_free()
	await process_frame
	print("CHAPTER TRAVERSE errors=",errors)
	quit(errors)
