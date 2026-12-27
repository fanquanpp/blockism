extends SceneTree
var g: Main
var captured := 0
func _initialize() -> void:
	check.call_deferred()

func capture(id: String) -> void:
	for i in 9:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://.shots/run-"+id+".png")
	captured+=1

func check() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.route_screen_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	var ui = g.overlay
	await process_frame
	ui.trigger("expedition")
	await capture("home")
	ui.trigger("xp_seed")
	for key in "20261227":
		ui.trigger("xp_"+key)
	await capture("route_code")
	ui.back()
	ui.trigger("xp_files")
	await capture("files")
	ui.back()
	ui.trigger("xp_network")
	await capture("network")
	ui.trigger("xp_join")
	for k in "192.168.1.24":
		ui.trigger("xp_"+k)
	ui.trigger("xp_field")
	for k in "4565":
		ui.trigger("xp_"+k)
	await capture("address")
	ui.back()
	ui.back()
	var xp := g.expedition
	xp.launch(20261227)
	await capture("play")
	xp.advance()
	xp.advance()
	await capture("draft")
	ui.trigger("xp_gift1")
	await capture("chosen")
	xp.finish()
	await capture("result")
	ui.back()
	var path := g.save_path
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".today",".last"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("ROUTE SCREENS ",captured)
	quit()
