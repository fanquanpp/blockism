extends SceneTree

var game: Main
func _initialize() -> void:
	start.call_deferred()

func start() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://.review_%d.cfg" % OS.get_process_id()
	game.settings.cfg = ConfigFile.new()
	root.add_child(game)
	game.settings.cfg.clear()
	while game.overlay.opening.active():
		await process_frame
	await shot("title")
	game.overlay.open("book")
	await shot("crew")
	game.overlay.guide.switch(1)
	for i in FieldGuide.ITEMS.size():
		game.overlay.guide.page = i
		await process_frame
		if i in [7,10,16,17,20,21]:
			await shot("devices"+str(i))
	game.overlay.open("settings")
	await shot("preferences")
	game.overlay.open("title")
	game.play()
	for i in [0,2,4,9,16,23,24,25,30,32,33]:
		game.enter(i,false)
		game.overlay.detected = i in [2,9,23,24]
		if i == 24:
			root.size = Vector2i(1600,720)
		elif i == 25:
			root.size = Vector2i(1280,720)
		if i == 23:
			game.players[0].position.x += 5.6
			game.abilities.activate(game.players[0])
		await shot("city"+str(i))
	game.overlay.open("pause")
	await shot("pause")
	game.overlay.open("layout")
	await shot("layout")
	game.to_title()
	var path := game.save_path
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	OS.delay_msec(160)
	quit()

func shot(file: String) -> void:
	for frame in 16:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://.shots/review-"+file+".png"
	var err := root.get_texture().get_image().save_png(path)
	print("Shot ", file, " ", err)
