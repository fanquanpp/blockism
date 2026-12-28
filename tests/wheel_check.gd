extends SceneTree
var ui
var game: Main
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		errors+=1
		push_error(msg)

func key(k: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = down
	ui._input(e)

func run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://.wheel_%d.cfg"%OS.get_process_id()
	root.add_child(game)
	ui = game.overlay
	ui.pause_on_blur = false
	game.play()
	game.enter(33,false)
	game.roster.assemble(PackedInt32Array([0,1,2,3,4,5]),game.section.position,false)
	ui.adjust()
	var w = ui.wheel
	key(KEY_E)
	check(not game.controls.taps.has("next"),"early swap")
	key(KEY_E,false)
	check(game.controls.take("next"),"tap")
	key(KEY_Q)
	w.tick(ui,0.26)
	check(w.visible and Engine.time_scale<0.2,"hold")
	key(KEY_RIGHT)
	key(KEY_RIGHT,false)
	check(w.selected==1 or w.selected==2,"direction")
	w.aim(ui,Vector2.UP)
	check(w.selected==-1,"current slot cancels")
	w.aim(ui,Vector2.RIGHT.rotated(-0.04))
	w.aim(ui,Vector2.RIGHT.rotated(0.02))
	check(w.selected==1,"stable boundary")
	w.aim(ui,Vector2.ZERO)
	check(w.selected==-1,"dead zone")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE,false)
	key(KEY_Q,false)
	check(not w.visible and Engine.time_scale==1 and ui.screen=="play","cancel")
	var button := InputEventJoypadButton.new()
	button.device=4
	button.button_index=JOY_BUTTON_RIGHT_SHOULDER
	button.pressed=true
	ui._input(button)
	w.tick(ui,0.25)
	var stick := InputEventJoypadMotion.new()
	stick.device=4
	stick.axis=JOY_AXIS_RIGHT_X
	stick.axis_value=-1
	ui._input(stick)
	check(w.selected in [4,5],"stick")
	var wanted: int = w.selected
	stick.axis=JOY_AXIS_LEFT_X
	stick.axis_value=0.83
	ui._input(stick)
	check(w.selected==wanted,"other stick does not steal focus")
	button.pressed=false
	ui._input(button)
	check(game.controls.take("slot"+str(wanted)),"pad release")
	ui.pad=false
	ui.detected=true
	ui.adjust()
	var touch := InputEventScreenTouch.new()
	touch.index=2
	touch.pressed=true
	touch.position=ui.deck.team_pos(0,game.players.size())
	ui._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index=2
	drag.position=touch.position+Vector2(80,-50)
	ui._input(drag)
	w.tick(ui,0.3)
	check(w.selected==1,"touch")
	await create_timer(0.16,true,false,true).timeout
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/wheel.png")
	touch.pressed=false
	ui._input(touch)
	check(game.controls.take("slot1"),"touch release")
	key(KEY_Q)
	w.tick(ui,0.3)
	ui.open("pause")
	check(Engine.time_scale==1 and not w.visible,"pause")
	ui.open("play")
	key(KEY_E)
	w.tick(ui,0.3)
	game.enter(0,false)
	check(Engine.time_scale==1 and not w.visible,"room")
	print("WHEEL errors=",errors)
	game.free()
	if DisplayServer.get_name()!="headless":
		await create_timer(0.35,true,false,true).timeout
	quit(errors)
