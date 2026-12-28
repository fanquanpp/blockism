extends "res://tests/traverse.gd"

var errors := 0

func verify(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ",label," ",actor.position.x-g.section.position.x)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()
	verify(g.previous_strip()==-1,"entrance boundary")
	var route := Main.itinerary()
	for rank in range(1,route.size()):
		g.controls.clear()
		g.enter(route[rank],false)
		await frames(10)
		g.controls.axis = -1
		for i in 155:
			await physics_frame
			if g.index!=route[rank]:
				break
		g.controls.clear()
		verify(g.index==route[rank-1] and g.returning,"walk left at rank "+str(rank))
		await frames(8)
		verify(g.index==route[rank-1] and actor.is_on_floor() and not actor.dying,"settle at "+str(rank))
		for piece in g.section.pieces:
			if piece.circuit and piece.kind in ["lift","trace","cinder","fold"]:
				verify(piece.enabled and g.section.opened(piece.circuit),"return passage "+str(rank))
			if piece.pigment>=0:
				verify(piece.role()==piece.pigment,"role "+str(rank))
		verify(g.frontier()==route[rank],"frontier "+str(rank))
		g.controls.axis = 1
		for i in 155:
			await physics_frame
			if g.index==route[rank]:
				break
		g.controls.clear()
		verify(g.index==route[rank] and not g.returning,"walk back at "+str(rank))
	g.enter(2,true,true)
	verify(g.section.opened("boost") and g.section.opened("A"),"return locks")
	g.recall()
	verify(not g.section.opened("boost") and not g.returning,"replay")
	g.overlay.open("pause")
	verify("frontier" in g.overlay.actions(),"frontier shortcut")
	g.overlay.trigger("frontier")
	verify(g.index==route.back() and g.overlay.screen=="play","resume frontier")
	g.enter(102,false)
	var tested_fold := false
	for item in g.section.pieces:
		if item.kind=="fold" and not item.circuit:
			tested_fold = true
			var exit := item.midpoint()+Vector3(item.travel.x,item.travel.y,0)
			actor.recall_to(exit+Vector3.UP*(actor.def.height_units()/2+0.018))
			await frames(10)
			g.controls.axis = -1
			await frames(8)
			verify(absf(actor.position.x-item.midpoint().x)<0.7,"reverse fold without bounce")
			g.controls.clear()
			break
	verify(tested_fold,"fold fixture")
	g.to_title()
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".bak.new"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("BACKTRACK ",route.size()-1," seams, ",errors," failures")
	quit(1 if errors else 0)
