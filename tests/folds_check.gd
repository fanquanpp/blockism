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
	check(game.roster.leader()!=before and folds.effect=="swap","switch during reveal")
	game.overlay.open("pause")
	await snapshot("pause")
	check(paused and folds.effect=="turn","pause turns page")
	game.overlay.open("settings")
	await snapshot("settings")
	game.overlay.prefs.change_group(game.overlay,1)
	await process_frame
	await process_frame
	await snapshot("tab")
	check(folds.effect=="tab" and folds.progress<1,"tab cue while paused")
	for i in ceili(folds.duration*60)+4:
		await process_frame
	check(folds.progress==1,"no held animation on pause")
	if not OS.has_feature("mobile"):
		game.overlay.prefs.change_group(game.overlay,5)
		for i in ceili(folds.duration*60)+4:
			await process_frame
		game.overlay.prefs.change_page(game.overlay,1)
		await snapshot("keypage")
		check(folds.effect=="tab" and folds.progress<1 and folds.page==Vector2i(5,1),"keyboard subpage cue")
	game.overlay.open("book")
	await snapshot("book")
	game.settings.change("reduce",true)
	game.overlay.open("play")
	await snapshot("quiet")
	check(not paused and folds.progress==1,"reduced motion cancels existing fold and skips new ones")
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("FOLDS ",errors," failures")
	quit(int(errors>0))
