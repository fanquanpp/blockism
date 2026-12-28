extends SceneTree

var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Main = load("res://scenes/Main.tscn").instantiate()
	var path := "user://.scan_%d.cfg"%OS.get_process_id()
	game.save_path = path
	root.add_child(game)
	game.play()
	game.enter(11,false)
	var mark: CityPiece
	var eye: CityPiece
	for piece in game.section.pieces:
		if piece.kind=="mark":
			mark = piece
		if piece.kind=="eye":
			eye = piece
	for k in 49:
		await process_frame
	game.camera.position.x = eye.midpoint().x
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/scan.png")
	game.overlay.detected = true
	var pivot := eye.midpoint()
	var purple := game.roster.leader()
	purple.recall_to(pivot+Vector3(0,0.35,0))
	for k in 9:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/scan-touch.png")
	var deck: TouchDeck = game.overlay.deck
	for mirrored in [true,false]:
		game.settings.cfg.set_value("access","lefty",mirrored)
		deck.layout(game.overlay.bounds)
		var area := deck.subtitle_area(6)
		for action in ["jump","skill","stick"]:
			check(not area.grow(deck.radii[action]).has_point(deck.positions[action]),"subtitle overlaps "+action)
	game.roster.assemble(PackedInt32Array([0,1,2,3,4,5]),game.section.position,false)
	eye.exposure.clear()
	game.clock = 0
	for p in game.players:
		var half := p.def.size*0.005
		for sign_x in [-1,1]:
			eye.progress = sign_x
			p.position = pivot+Vector3(eye.sweep_offset(),0.35,0)
			check(eye.illuminated(p),"floor hit "+p.def.name)
			p.position = pivot+Vector3(eye.sweep_offset()+sign_x*1.1,eye.height-0.3,0)
			check(not eye.illuminated(p),"transparent beam corner "+p.def.name)
		for kind in ["chime","ghost","mark"]:
			mark.kind = kind
			p.position = mark.midpoint()+Vector3(0,mark.height/2,0)
			check(mark.inside(p),"center "+kind+p.def.name)
			p.position = mark.midpoint()+Vector3(mark.width*0.45+half.x,mark.height*0.95+half.y,0)
			check(not mark.inside(p),"empty corner "+kind+p.def.name)
		p.position = pivot+Vector3(0,0.5,0)
	game.devices.scan(eye,0.2)
	check(eye.occupants==63 and is_equal_approx(eye.timer,0.2),"simultaneous exposure")
	game.players[0].position.x+=5
	game.players[3].phase=true
	game.devices.scan(eye,0.1)
	for p in game.players:
		check(is_equal_approx(eye.exposure[p.index],0.0 if p.index in [0,3] else 0.3),"independent decay "+p.def.name)
	game.section.seal(eye.circuit)
	game.devices.scan(eye,0.1)
	check(eye.exposure.is_empty() and eye.occupants==0,"power off")
	for i in 55:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/scan-closed.png")
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp",".profile"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("SCAN ",failures," failures")
	quit(1 if failures else 0)
