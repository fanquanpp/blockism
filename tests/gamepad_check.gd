extends SceneTree
var game: Main
var ui
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, where: String) -> void:
	if not ok:
		errors += 1
		push_error(where)

func button(id: int, down := true) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = id
	event.device = 7
	event.pressed = down
	ui._input(event)

func tap(id: int) -> void:
	button(id)
	button(id,false)

func frame(id: String) -> void:
	for i in 23:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/pad-"+id+".png")

func run() -> void:
	var path := "user://.pad_%d.cfg"%OS.get_process_id()
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	ui = game.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	button(JOY_BUTTON_DPAD_DOWN)
	ui.controller.tick(ui,0.45)
	check(ui.focus==2,"one repeat")
	button(JOY_BUTTON_DPAD_DOWN,false)
	ui.controller.tick(ui,0.45)
	check(ui.focus==2,"repeat released")
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_A)
	tap(JOY_BUTTON_RIGHT_SHOULDER)
	tap(JOY_BUTTON_RIGHT_SHOULDER)
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_A)
	check(ui.screen=="pad_layout","enter controller page")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(ui.controller.binding(ui,"jump")=="X" and ui.controller.binding(ui,"skill")=="A","exchange")
	var saved := ConfigFile.new()
	check(saved.load(path+".preferences")==OK and saved.get_value("access","pad_layout",[])[0]=="skill","persistent")
	await frame("bindings")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_B)
	check(ui.screen=="title","back from bindings")
	ui.trigger("start")
	await frame("play")
	button(JOY_BUTTON_X)
	check(game.controls.held("jump"),"remapped jump")
	button(JOY_BUTTON_X,false)
	button(JOY_BUTTON_DPAD_RIGHT)
	check(game.controls.running(game.settings),"d-pad auto")
	game.controls.handoff(true)
	check(not game.controls.running(game.settings),"no inherited run")
	button(JOY_BUTTON_DPAD_RIGHT,false)
	game.controls.press("key68","right")
	check(game.controls.running(game.settings),"desktop auto")
	game.controls.press("key16","sprint")
	check(not game.controls.running(game.settings),"walk override")
	game.controls.clear()
	game.settings.change("pad_symbols",true)
	tap(JOY_BUTTON_RIGHT_STICK)
	check(ui.screen=="atlas","R3")
	tap(JOY_BUTTON_X)
	check(ui.room_view,"room via X")
	await frame("room")
	tap(JOY_BUTTON_Y)
	check(not ui.room_view,"recenter")
	await frame("atlas")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_LEFT_STICK)
	check(ui.screen=="help","L3")
	await frame("help")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_BACK)
	check(ui.screen=="book","view")
	tap(JOY_BUTTON_B)
	button(JOY_BUTTON_DPAD_LEFT)
	ui._on_pad(7,false)
	check(ui.screen=="pause" and not game.controls.held("left"),"safe disconnect")
	check(ui.cursor.shape(48).get_width()==48,"custom cursor")
	game.to_title()
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp",".profile"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("GAMEPAD errors=",errors)
	quit(int(errors>0))
