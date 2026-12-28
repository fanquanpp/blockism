extends SceneTree
## Run with --fixed-fps 60. Optional --write-movie .shots/intro.avi --script tests/opening_check.gd -- film
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func run() -> void:
	var game: Main = load("res://scenes/Main.tscn").instantiate()
	var file := "user://.opening_%d.cfg"%OS.get_process_id()
	game.save_path = file
	root.add_child(game)
	var ui = game.overlay
	ui.pause_on_blur = false
	if "film" in OS.get_cmdline_user_args():
		ui.cover_act = 2
		ui.plate.queue_redraw()
	await frames(70)
	check(ui.opening.active() and ui.widgets.is_empty(),"intro blocks all menu targets")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/launch.png")
	await frames(59)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/handoff.png")
	await frames(88)
	check(not ui.opening.active() and ui.widgets.has("start"),"menu ready after intro")
	if "film" not in OS.get_cmdline_user_args():
		check(ui.opening.points.size()==7,"all seven cover instruments")
		for i in 7:
			var tap := InputEventScreenTouch.new()
			tap.position = ui.to_global(ui.opening.points[i])
			tap.pressed = true
			ui._input(tap)
			check(ui.opening.impulses[i]==1 and ui.screen=="title","play "+str(i))
			tap.pressed = false
			ui._input(tap)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		var touch := InputEventScreenTouch.new()
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_A
		for e in [mouse,touch,key,pad]:
			ui.opening.t = 0.55
			await frames(2)
			if e==mouse or e==touch:
				e.position = ui.to_global(Vector2(260,330))
			e.pressed = true
			ui._input(e)
			await frames(18)
			if e==key or e==pad:
				ui._input(e)
			e.pressed = false
			ui._input(e)
			check(ui.screen=="title" and not ui.opening.active() and not game.running,"skip consumes input")
		SettingsManager.reduced_motion = true
		ui.opening.t = 0
		await frames(30)
		check(not ui.opening.active(),"quiet title ready")
		SettingsManager.reduced_motion = false
		ui.detected = false
		ui.pad = false
		game.play()
		await frames(6)
		check(ui.widgets.has("slot0") and not ui.widgets.has("slot1"),"solo desktop")
		ui.trigger("slot5")
		check(game.players.size()==1,"stale pointer action rejected")
		game.enter(3,false)
		await frames(6)
		check(ui.widgets.has("slot2") and not ui.widgets.has("slot1"),"sparse desktop IDs")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/cast.png")
		mouse.position = ui.to_global(ui.widgets.slot0.get_center())
		mouse.pressed = true
		ui._input(mouse)
		mouse.pressed = false
		ui._input(mouse)
		await frames(3)
		check(game.roster.leader().index==0,"click red")
		pad.button_index = JOY_BUTTON_RIGHT_SHOULDER
		pad.pressed = true
		ui._input(pad)
		pad.pressed = false
		ui._input(pad)
		await frames(3)
		check(game.roster.leader().index==2,"pad skips missing companion")
		ui.pad = false
		ui.detected = true
		await frames(3)
		for i in [0,1]:
			touch.position = ui.to_global(ui.deck.team_pos(i,2))
			touch.pressed = true
			ui._input(touch)
			touch.pressed = false
			ui._input(touch)
			await frames(3)
			check(game.roster.leader().index==i*2 and game.players.size()==2,"touch compact cards")
		game.to_title()
		await frames(3)
		check(not ui.opening.active() and ui.widgets.has("start"),"no replay on return")
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(file+ext):
			DirAccess.remove_absolute(file+ext)
	print("OPENING / INPUT ",errors," failures")
	quit(int(errors>0))
