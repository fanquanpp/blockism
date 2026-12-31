extends SceneTree
var ui
func _initialize():
	run.call_deferred()

func shot(label: String):
	if DisplayServer.get_name()=="headless" or not OS.has_environment("BLOCKISM_STREET_SHOTS"): return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/街景图鉴"))
	for i in 84: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/街景图鉴/"+label+".png")

func tap(id: String):
	if DisplayServer.get_name()=="headless":
		ui.trigger(id)
		return
	for frame in 4: await process_frame
	assert(ui.widgets.has(id))
	var at: Vector2 = ui.to_global(ui.widgets[id].get_center())
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 2
		e.position = at
		e.pressed = down
		ui._input(e)

func run():
	var game: Main = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://.street_%d.cfg"%OS.get_process_id()
	root.add_child(game)
	ui = game.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	ui.open("book")
	ui.guide.choose(3)
	ui.guide.pick(1)
	ui.navigate(KEY_DOWN)
	assert(ui.guide.current(ui)=="street_book")
	await shot("book")
	await tap("street_book")
	assert(ui.gallery.index_open and ui.screen=="gallery")
	await tap("street_area_13")
	await shot("index")
	Ui.use_language(1)
	await shot("en")
	Ui.use_language(2)
	await shot("ja")
	Ui.use_language(0)
	await tap("street_row_6")
	assert(ui.guide.street_page==97 and ui.gallery.current_site.y==1)
	await shot("well")
	ui.trigger("sky_freeze")
	ui.trigger("sky_light")
	var hour: int = ui.gallery.preview_hour
	ui.gallery.time = 3.5
	ui.navigate(KEY_RIGHT)
	assert(ui.gallery.preview_hour==-1)
	ui.navigate(KEY_LEFT)
	assert(ui.gallery.preview_hour==hour and ui.gallery.time==3.5)
	ui.trigger("sky_clean")
	ui.back()
	assert(not ui.gallery.clean and not ui.gallery.index_open)
	ui.back()
	assert(ui.gallery.index_open)
	ui.back()
	assert(ui.screen=="book" and ui.guide.page==1)
	var saved := FieldGuide.new()
	saved.restore(game.settings.cfg)
	assert(saved.street_page==97 and saved.panoramas[128]==[hour,3.5])
	ui.trigger("gallery")
	assert(ui.gallery.current_act==1 and not ui.gallery.streets)
	ui.back()
	ui.trigger("street_book")
	ui.navigate(KEY_ENTER)
	ui.navigate(KEY_ENTER)
	assert(ui.gallery.current_site.y==1 and ui.guide.street_page==97)
	SettingsManager.reduced_motion=true
	var seen := {}
	for i in FieldGuide.street_count():
		var site: Vector2i = ui.gallery.current_site
		assert(not seen.has(site))
		seen[site]=true
		var page: int=ui.guide.street_page
		var name: String=ui.gallery.location(page)
		if site.y==1: assert(name==game.wells.NAMES[page/7])
		else: assert(name==game.street(site.x).landmark)
		ui.trigger("sky_next")
		await process_frame
	assert(ui.guide.street_page==97 and ui.collection.available==[0])
	print("STREET GUIDE views=",seen.size())
	game.free()
	quit()
