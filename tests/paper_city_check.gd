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
	g.save_path = "user://.cities_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ui.pause_on_blur = false
	ui.opening.finish()

	g.settings.cfg.set_value("story","complete",true)
	g.settings.cfg.set_value("wells","legacy",107)
	g.play()
	ui.trigger("atlas")
	check(ui.screen=="atlas" and not ui.travel.detail,"world first")
	var mode: int = g.settings.option("sky_mode")
	g.settings.change("sky_mode",1)
	await shot("cities-day")
	if DisplayServer.get_name()!="headless": check(ui.travel.daylight==1,"fixed daylight")
	g.settings.change("sky_mode",2)
	await shot("cities-night")
	if DisplayServer.get_name()!="headless": check(ui.travel.daylight==0,"fixed moonlight")
	g.settings.change("sky_mode",mode)
	await shot("cities")
	ui.navigate(KEY_TAB)
	check(ui.room_view,"room view")
	ui.trigger("shafts")
	check(ui.travel.shafts and not ui.room_view,"room to shaft atlas")
	ui.back()
	check(not ui.travel.shafts,"shaft atlas to cities")
	for lang in [1,2]:
		Ui.use_language(lang)
		await shot("cities-"+str(lang))
		ui.trigger("city_5")
		await shot("district-"+str(lang))
		ui.back()
	Ui.use_language(0)
	SettingsManager.reduced_motion = true
	await shot("still")
	SettingsManager.reduced_motion = false
	for i in 6:
		ui.trigger("city_"+str(i))
		check(ui.travel.page==i and ui.travel.detail,"open city")
		for j in 18:
			var rank := i*18+j
			ui.trigger("stop_"+str(rank))
			check(ui.travel.cursor==rank and Main.itinerary()[rank] in ui.travel.stops,"address")
		ui.back()
	ui.trigger("city_4")
	ui.trigger("stop_76")
	await shot("district")
	ui.trigger("blueprint")
	check(ui.travel.blueprint,"blueprint")
	await shot("blueprint")
	ui.back()
	ui.trigger("notes")
	check(ui.screen=="book" and ui.guide.page==76,"linked notes")
	await shot("notes")
	ui.trigger("memory_map")
	check(ui.screen=="atlas" and ui.travel.cursor==76,"linked map")
	ui.back()
	ui.back()
	check(ui.screen=="play","return to game")
	g.to_title()
	ui.open("book")
	ui.guide.choose(0)
	ui.guide.pick(6)
	await shot("keeper")
	ui.guide.choose(3)
	ui.guide.pick(2)
	await shot("collection")
	var sky: Array = ui.collection.sky.duplicate()
	ui.trigger("gallery")
	ui.trigger("sky_light")
	check(ui.screen=="gallery" and ui.gallery.preview_hour>=0,"panorama")
	await shot("panorama")
	if DisplayServer.get_name()!="headless":
		var folds = g.get_node("Interface/PageFolds")
		var prev: Rect2 = ui.widgets.sky_prev
		await tap(prev.position+Vector2(-5,31))
		check(ui.guide.page==1,"left margin hit")
		await tap(ui.widgets.sky_next.get_center())
		check(ui.guide.page==2,"next scene")
		await tap(ui.widgets.sky_clean.get_center())
		check(ui.gallery.clean and folds.progress==1 and not folds.memory.visible,"hide controls")
		await tap(Vector2(500,300))
		check(not ui.gallery.clean,"restore controls")
		var leave: Rect2 = ui.widgets.back
		check(ui.over(leave.get_center())=="back","back above background")
		await tap(leave.end-Vector2(4,24),Vector2(10,0))
	else:
		ui.back()
	check(ui.collection.sky==sky and ui.screen=="book","preview only")
	g.free()
	print("PAPER CITY errors=",errors)
	quit(errors)
