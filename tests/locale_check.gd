extends SceneTree
var game: Main
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)

func snap(id: String, ticks := 18) -> void:
	for i in ticks:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/lang-"+id+".png")

func run() -> void:
	var path := "user://.locale_%d.cfg"%OS.get_process_id()
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	var ui = game.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	for i in [1,2,0]:
		ui.navigate(KEY_RIGHT)
		check(Ui.Lang.language==i,"language navigation")
		var cfg := ConfigFile.new()
		check(cfg.load(path)==OK and cfg.get_value("access","language")==i,"persist locale")
		await snap("title"+str(i))
		if DisplayServer.get_name()!="headless":
			check(ui.widgets.has("locale_1"),"language hit target")
		ui.trigger("files")
		check(game.expedition.phase=="files","direct slots")
		await snap("slots"+str(i))
		ui.back()
		check(ui.screen=="title","direct return")
		ui.trigger("gallery")
		for n in (7 if i==1 else 1):
			await snap("gallery%d-%d"%[i,n],48)
			ui.navigate(KEY_RIGHT)
		ui.navigate(KEY_P)
		var clock: float = ui.gallery.time
		ui.navigate(KEY_SPACE)
		await snap("clean"+str(i),28)
		check(ui.gallery.time==clock,"gallery motion stopped")
		ui.navigate(KEY_P)
		check(ui.gallery.clean and not game.running,"gallery hides interface")
		ui.back()
		ui.open("settings")
		ui.prefs.change_group(ui,4)
		await snap("settings"+str(i))
		ui.open("title")
		game.play()
		game.enter(0,false)
		game.captions.post(game.story_line(0))
		await snap("play"+str(i),42)
		ui.open("book")
		ui.guide.choose(0)
		ui.guide.pick(0)
		await snap("guide"+str(i))
		ui.open("play")
		game.to_title()
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".bak.new"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("LOCALE ",errors," failures")
	quit(int(errors>0))
