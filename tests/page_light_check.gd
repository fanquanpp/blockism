extends SceneTree
## Graphical regression. Use --fixed-fps 60 on the mobile renderer.
## Optional -- film writes the same silent sequence as JPEGs for review.
var g: Main
var frame := 0
var previous := -1.0
var failures := 0
var film := false

func _initialize() -> void:
	run.call_deferred()

func clip(id: String, frames: int) -> void:
	var peak := 0.0
	for i in frames:
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		if film:
			im.save_jpg("res://.shots/paper-film/%04d.jpg"%frame,0.97)
		frame += 1
		# Uniform samples across the entire output, including the first new frame.
		im.resize(128,72,Image.INTERPOLATE_BILINEAR)
		var avg := 0.0
		for y in 72:
			for x in 128: avg += im.get_pixel(x,y).get_luminance()
		avg *= 255.0/(128*72)
		if i==0: print(id," mean ",snappedf(avg,0.01))
		if previous>=0: peak = maxf(peak,absf(previous-avg))
		previous = avg
	print(id," peak ",snappedf(peak,0.01))
	if peak>4.0 or g.overlay.modulate!=Color.WHITE:
		failures += 1
		push_error("Page luminance jump: "+id)

func run() -> void:
	if not RenderingServer.get_rendering_device():
		print("PAGE LIGHT requires a graphical RenderingDevice")
		quit(1)
		return
	film = "film" in OS.get_cmdline_user_args()
	if film: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.shots/paper-film"))
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.light_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	var ui = g.overlay
	ui.pause_on_blur = false
	ui.set_process_input(false)
	await clip("intro",35)
	ui.opening.skip()
	await clip("skip",38)
	g.play()
	await clip("start",82)
	ui.open("pause")
	await clip("pause",64)
	ui.open("settings")
	await clip("settings",64)
	ui.prefs.change_group(ui,1)
	await clip("tab",60)
	ui.open("play")
	await clip("resume",65)
	g.enter(9,false)
	await clip("travel",110)
	g.to_title()
	await clip("return",76)
	var file := g.save_path
	g.queue_free()
	for i in 12: await process_frame
	for ext in ["",".bak",".tmp",".preferences",".preferences.bak"]:
		if FileAccess.file_exists(file+ext): DirAccess.remove_absolute(file+ext)
	print("PAGE LIGHT ",frame," frames, ",failures," failures")
	quit(failures)
