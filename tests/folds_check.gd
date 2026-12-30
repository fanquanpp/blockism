extends SceneTree
## --resolution 1280x720 --fixed-fps 30 --script tests/folds_check.gd
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		push_error(description)

func snapshot(id: String) -> void:
	await process_frame
	if DisplayServer.get_name()=="headless":
		await process_frame
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/fold-"+id+".png")

func run() -> void:
	var game: Main = load("res://scenes/Main.tscn").instantiate()
	var path := "user://.folds_%d.cfg"%OS.get_process_id()
	game.save_path = path
	root.add_child(game)
	game.overlay.pause_on_blur = false
	var folds = game.get_node("Interface/PageFolds")
	await process_frame
	check(folds.progress==1,"opening has no second curtain")
	game.play()
	game.enter(4,false)
	await snapshot("start")
	check(folds.effect=="start" and folds.progress<1,"start reveal")
	var before := game.roster.leader()
	game.controls.press("test","next")
	await physics_frame
	await physics_frame
	game.controls.release("test")
	await snapshot("swap")
	check(game.roster.leader()!=before and folds.progress==1 and not folds.memory.visible,"switch cancels reveal")
	game.overlay.open("pause")
	await snapshot("pause")
	check(paused and folds.progress==1 and not folds.memory.capture,"pause is immediate")
	game.overlay.open("settings")
	await snapshot("settings")
	game.overlay.prefs.change_group(game.overlay,1)
	await process_frame
	await process_frame
	await snapshot("tab")
	check(folds.progress==1 and not folds.memory.visible,"settings group instant")
	for i in ceili(folds.duration*60)+4:
		await process_frame
	check(folds.progress==1 and not folds.memory.visible and not folds.memory.capture,"no retained page on pause")
	check(game.overlay.modulate==Color.WHITE,"no global menu tint")
	if not OS.has_feature("mobile"):
		game.overlay.prefs.change_group(game.overlay,5)
		for i in ceili(folds.duration*60)+4:
			await process_frame
		game.overlay.prefs.change_page(game.overlay,1)
		await snapshot("keypage")
		check(folds.progress==1 and not folds.memory.visible,"keyboard subpage instant")
	game.overlay.open("book")
	await snapshot("book")
	var ui = game.overlay
	check(folds.progress==1,"secondary book entry")
	for action in ["tab4","following","previous","music_toggle","music_toggle","music_replay","tab5","art_set_1","art_variant","art_motion","art_clean","back","tab3","gallery","sky_next","sky_prev","sky_freeze","sky_clean","sky_clean","back"]:
		ui.trigger(action)
		await process_frame
		await process_frame
		check(folds.progress==1 and not folds.memory.visible and not folds.memory.capture,"immediate "+action)
	ui.open("play")
	await snapshot("resume")
	check(not paused and folds.progress==1,"resume has no curtain")
	game.to_title()
	await snapshot("home")
	check(folds.effect=="turn" and folds.progress<1,"return from journey")
	ui.trigger("settings")
	await snapshot("quick_settings")
	check(folds.progress==1 and not folds.memory.capture,"interrupt releases previous frame")
	ui.back()
	await snapshot("settings_back")
	check(folds.progress==1,"no reverse curtain from settings")
	ui.trigger("slots")
	await snapshot("files")
	check(folds.progress==1,"direct file picker")
	ui.back()
	await snapshot("files_back")
	check(ui.screen=="title" and folds.progress==1,"files return")
	ui.trigger("cabinet")
	await snapshot("cabinet")
	check(folds.effect=="turn" and folds.progress<1,"root archive entrance")
	ui.trigger("xp_cities")
	await snapshot("cities")
	check(ui.screen=="book" and folds.progress==1 and not folds.memory.capture,"archive drill down")
	ui.back()
	await snapshot("cabinet_again")
	check(folds.progress==1,"no reverse curtain to archive")
	ui.back()
	await snapshot("cabinet_back")
	check(ui.screen=="title" and folds.progress<1,"root archive return")
	game.settings.change("reduce",true)
	ui.trigger("workshop")
	await snapshot("quiet")
	check(not paused and folds.progress==1 and not folds.memory.visible and not folds.memory.capture,"reduced motion cancels existing fold and skips new ones")
	game.queue_free()
	for i in 12: await process_frame
	for ext in ["",".bak",".tmp",".preferences",".preferences.bak"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("FOLDS ",errors," failures")
	quit(int(errors>0))
