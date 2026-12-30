extends SceneTree
var game: Main
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)

func snap(id: String, ticks := 22) -> void:
	for i in ticks:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/layout-"+id+".png")

func run() -> void:
	var path := "user://.layout_%d.cfg"%OS.get_process_id()
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	var ui = game.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	game.play()
	game.enter(23,false)
	var net := game.wells
	for i in 28:
		game.settings.cfg.set_value("seen",str(Main.itinerary()[i]),true)
	check(game.well_art.counts(net)[0]==6,"count districts reached on foot before entering wells")
	for i in 5:
		game.settings.cfg.set_value("wells","visit_"+str(i),true)
		game.settings.cfg.set_value("passages",net.latch(i),true)
	for i in 55:
		await process_frame
	ui.open("pause")
	check("book" not in ui.actions() and "atlas" not in ui.actions(),"pause scope")
	await snap("pause")
	ui.back()
	await snap("play")
	for action in ["atlas","help","book"]:
		ui.trigger(action)
		check(ui.screen==action and paused,"open "+action)
		if action=="atlas":
			ui.trigger("well_0")
			await snap("origin")
			ui.navigate(KEY_TAB)
			check(ui.room_view,"room plan")
			await snap("room")
			ui.navigate(KEY_TAB)
			check(not ui.room_view,"return to atlas")
			ui.trigger("locate")
			check(net.selected==net.district(),"map recenter")
		await snap(action)
		ui.back()
		check(ui.screen=="play" and not paused,"return from "+action)
	ui.open("pause")
	ui.trigger("settings")
	ui.navigate(KEY_UP)
	check(ui.actions()[ui.focus]=="credits","credits accessible by keyboard")
	ui.navigate(KEY_ENTER)
	await snap("credits",60)
	check(ui.screen=="credits" and paused,"credits keep journey paused")
	ui.back()
	check(ui.screen=="settings" and ui.actions()[ui.focus]=="credits","credits restore settings focus")
	ui.navigate(KEY_DOWN)
	var original: Rect2 = ui.bounds
	game.settings.change("ui_margin",0.08)
	ui.adjust()
	check(original.encloses(ui.bounds) and ui.bounds.size.y<original.size.y,"margin insets safe area")
	check(ui.prefs.grab(ui,"ui_margin",4,Vector2(ui.prefs.TRACK_X,176)),"drag margin")
	var stable: Rect2 = ui.bounds
	ui.adjust()
	check(ui.bounds==stable,"no slider drift")
	ui.prefs.release(ui,true)
	check(is_equal_approx(game.settings.option("ui_margin"),0.08),"cancel margin edit")
	for size in [0.8,1.05]:
		game.settings.cfg.set_value("access","ui_scale",size)
		await snap("settings"+str(size))
		if DisplayServer.get_name()!="headless":
			for r: Rect2 in ui.widgets.values():
				check(ui.bounds.encloses(Rect2(ui.to_global(r.position),r.size*ui.scale)),"safe "+str(r))
	game.settings.change("ui_margin",0.0)
	ui.adjust()
	check(ui.bounds==original,"zero restores safe area")
	ui.back()
	ui.back()
	for size in [Vector2(1280,720),Vector2(1600,720),Vector2(1024,768)]:
		ui.deck.layout(Rect2(Vector2.ZERO,size))
		check(not ui.deck.count_overlaps(),"touch spacing")
		for key in ["atlas","help","pause","book"]:
			check(ui.deck.hit(ui.deck.positions[key],6)==key,"hit "+key)
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	print("LAYOUT errors=",errors)
	quit(int(errors>0))
