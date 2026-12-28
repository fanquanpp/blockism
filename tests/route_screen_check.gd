extends SceneTree
var g: Main
var captured := 0
var failures := 0

func verify(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",what)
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
	ui.opening.finish()
	await process_frame
	var xp := g.expedition
	verify(MechanismSurface.vertical_face(Vector3.LEFT) and MechanismSurface.vertical_face(Vector3.RIGHT),"climb vertical walls")
	for n in [Vector3(-1,-0.05,0),Vector3(1,0.04,0),Vector3.UP,Vector3.FORWARD]:
		verify(not MechanismSurface.vertical_face(n.normalized()),"no slope cling")
	verify(ui.collection.available==[0],"new journey hides later covers")
	g.settings.cfg.set_value("story","complete",true)
	ui.collection.refresh(g)
	for act in PrintArt.ACT.size():
		ui.cover_act = act
		ui.cover_time = 2
		ui.plate.queue_redraw()
		await capture("theme"+str(act))
	ui.cover_time = 26.99
	await process_frame
	await process_frame
	verify(ui.cover_act!=6,"rotate to different theme")
	g.settings.cfg.erase_section_key("story","complete")
	ui.collection.refresh(g)
	ui.turn_cover()
	verify(ui.cover_act==0,"fallback to unlocked cover")
	g.settings.cfg.set_value("access","music",0.55)
	g.settings.advance(9)
	g.settings.advance(10)
	verify(xp.use_slot(1),"select another slot")
	g.settings.advance(3)
	verify(xp.use_slot(0),"return to first slot")
	for ext in [".tmp",".last",".today"]:
		DirAccess.copy_absolute(g.save_path,g.save_path+ext)
	ui.trigger("expedition")
	await capture("home")
	ui.trigger("xp_seed")
	for key in "20261227":
		ui.trigger("xp_"+key)
	await capture("route_code")
	ui.back()
	ui.trigger("xp_files")
	await capture("files")
	var touch := InputEventScreenTouch.new()
	touch.position = ui.to_global(Vector2(1042,216))
	touch.pressed = true
	ui._input(touch)
	verify(ui.taps.size()==1,"touch impression")
	touch.pressed = false
	touch.canceled = true
	ui._input(touch)
	verify(xp.phase=="files","canceled touch")
	xp.book.focus = 0
	verify(xp.book.removable==[0,1],"no delete action for empty slot")
	xp.key(ui,KEY_RIGHT)
	xp.key(ui,KEY_ENTER)
	await capture("delete")
	verify(ui.widgets.xp_destroy.end.x<963,"double tap cannot confirm")
	verify(xp.phase=="delete" and xp.book.focus==0,"safe default")
	xp.key(ui,KEY_ENTER)
	verify(xp.phase=="files" and g.settings.checkpoint()==10,"cancel keeps progress")
	ui.trigger("xp_delete1")
	ui.trigger("xp_destroy")
	verify(g.settings.checkpoint()==10 and xp.book.removable==[0],"isolated delete")
	ui.trigger("xp_delete0")
	ui.trigger("xp_destroy")
	verify(g.settings.checkpoint()==0 and xp.book.removable.is_empty(),"clear active slot")
	for ext in [".tmp",".bak",".last",".today"]:
		verify(not FileAccess.file_exists(g.save_path+ext),"remove "+ext)
	var c := ConfigFile.new()
	SettingsManager.Save.new().restore(c,g.save_path)
	verify(c.get_value("story","next",-1)==0 and c.get_value("access","music",0)==0.55,"clean save survives reload")
	c.set_value("version","schema",999)
	c.save(xp.slot_file(2))
	verify(not xp.clear_slot(2) and not xp.use_slot(2) and xp.slot==0,"protected version")
	await capture("cleared")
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
	for ext in ["",".bak",".tmp",".today",".last",".1",".1.bak",".2",".profile"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("ROUTE SCREENS ",captured)
	quit(1 if failures else 0)
