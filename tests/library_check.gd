extends SceneTree
var g: Main
var ui
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors+=1

func shot(label: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 34: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/"+label+".jpg",0.91)

func tap(at: Vector2, drift := Vector2.ZERO) -> void:
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 2
		e.position = ui.to_global(at if down else at+drift)
		e.pressed = down
		ui._input(e)
	for frame in 3: await process_frame

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.library_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ui.pause_on_blur = false
	ui.opening.finish()

	g.settings.cfg.set_value("story","complete",true)
	g.settings.cfg.set_value("wells","legacy",107)
	g.play()
	g.enter(32,false)
	ui.detected = true
	for i in 16: await physics_frame
	await shot("tool-hud")
	if DisplayServer.get_name()=="headless":
		ui.trigger("quick")
	else:
		check(ui.widgets.has("quick"),"shortcut registered")
		await tap(ui.widgets.quick.get_center())
	check(ui.screen=="quick","quick menu")
	await shot("tool-page")
	ui.trigger("music")
	for i in 4: await process_frame
	check(ui.screen=="book" and ui.guide.tab==4,"music entry")
	ui.trigger("music_toggle")
	for i in 9:
		ui.guide.pick(i)
		for tick in 300:
			await process_frame
			if ui.music_book.selected==i and ui.music_book.motif: break
		check(ui.music_book.motif!=null and ui.music_book.motif.id==ui.music_book.TRACKS[i],"track "+str(i))
		if i in [0,4,8]:
			Ui.use_language(i/4)
			await shot("record-"+str(i))
		check(g.music.previewing,"no layered playback")
	ui.music_book.seek(0.5)
	ui.trigger("music_toggle")
	check(not ui.music_book.playing and not g.music.previewing,"pause restores mix")
	ui.trigger("music_toggle")
	ui.trigger("music_next")
	for i in 3: await process_frame
	ui.back()
	check(ui.screen=="quick" and not g.music.previewing,"return to drawer")
	ui.back()
	check(ui.screen=="play" and not paused,"resume")
	ui.trigger("quick")
	ui.trigger("atlas")
	check(ui.screen=="atlas","quick map")
	ui.back()
	ui.back()
	check(ui.screen=="play","return from map")
	for i in 7:
		g.enter([0,3,10,17,24,32,33][i],false)
		for j in 4: await process_frame
	g.free()
	print("LIBRARY errors=",errors)
	quit(errors)
