extends SceneTree
## Development-only entry point. Nothing in the game loads this script.
const PanelScript = preload("res://tools/workbench_panel.gd")
var game: Main
var directory: String

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	if not OS.has_feature("editor"):
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.size()<2:
		quit(2)
		return
	var street := Main.content_id(args[0])
	var role := -1
	for item in Geometries.ALL:
		if item.slug==args[1]: role = item.index
	if street<0 or (args[1]!="-" and (role<0 or role not in PackedInt32Array(Main.INDEX.data[Main.STREET_IDS.data[street]].cast))):
		printerr("Invalid street or unavailable role")
		quit(2)
		return
	directory = "user://workbench-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(directory)!=OK:
		quit(2)
		return
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = directory+"/run.cfg"
	root.add_child(game)
	game.overlay.pause_on_blur = false
	game.overlay.opening.finish()
	game.play()
	game.enter(street,false)
	if role>=0: game.roster.switch_to(role)
	if game.index!=street or (role>=0 and game.roster.leader().index!=role):
		quit(1)
		return
	var panel := PanelScript.new()
	panel.game = game
	root.add_child(panel)
	print("WORKBENCH ",JSON.stringify(panel.inspect()))
	if "--smoke" in args:
		await physics_frame
		var before := game.arrival
		panel.command(KEY_F6)
		var ok := game.helpers.valid_snapshot(game.helpers.checkpoint)
		panel.command(KEY_F8)
		ok = ok and game.roster.leader().dying
		panel.command(KEY_F7)
		ok = ok and not game.roster.leader().dying
		panel.command(KEY_F10)
		ok = ok and is_equal_approx(Engine.time_scale,0.25)
		panel.command(KEY_F4)
		await process_frame
		await process_frame
		ok = ok and is_equal_approx(Engine.time_scale,1.0)
		ok = ok and game.arrival>before
		panel.command(KEY_F3)
		ok = ok and game.index==street
		game.overlay.open("pause")
		var paused_epoch := game.arrival
		panel.command(KEY_F4)
		ok = ok and paused_epoch==game.arrival
		game.overlay.open("play")
		print("WORKBENCH smoke=",ok)
		quit(0 if ok else 1)
	elif "--capture" in args:
		for i in 100: await process_frame
		while Engine.get_frames_per_second()<=1 and Time.get_ticks_msec()<2500: await process_frame
		panel.delay = 0
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var out := "res://build/workbench/"+args[0]+".png"
		var status := image.save_png(out)
		if status==OK: print("CAPTURE ",out)
		quit(int(status!=OK))
	elif "--profile" in args:
		panel.hide()
		for i in 905: await process_frame
		quit()

func _finalize() -> void:
	if directory.is_empty(): return
	if is_instance_valid(game): game.settings.drain()
	var dir := DirAccess.open(directory)
	if not dir: return
	for file in dir.get_files():
		if file.begins_with("run.cfg"): dir.remove(file)
	DirAccess.remove_absolute(directory)
