extends SceneTree
var errors := 0
var game: Main

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		push_error(label)

func run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://.plates_%d.cfg"%OS.get_process_id()
	root.add_child(game)
	var ui = game.overlay
	ui.opening.finish()
	ui.pause_on_blur = false
	SettingsManager.reduced_motion=true
	var chapter := game.chapter
	chapter.start()
	chapter.stage = 9
	chapter.begin()
	var d := chapter.dialogue
	game.settings.cfg.set_value("access","text_scale",1.3)
	ui.detected = true
	for i in 12: await process_frame
	for frame in 4:
		var flipped := frame%2==1
		game.settings.cfg.set_value("access","lefty",flipped)
		game.settings.cfg.set_value("access","size",1.2)
		if frame>=2:
			game.settings.cfg.set_value("layout","stick",Vector2(0.25,0.83))
		ui.adjust()
		d.clear()
		d.enqueue("灰：“她们留下的思念、期待、悲伤和彼此的接触，渐渐有了可以承载它们的形状。”")
		d.advance(1)
		d.age=0.7
		for j in 5: await process_frame
		check(not paused and ui.screen=="play","live dialogue")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var rect := d.lane
			check(rect.has_area() and ui.bounds.encloses(rect),"safe paper "+str(frame))
			for key in ui.deck.NAMES:
				if key=="sprint" and not ui.deck.show_sprint: continue
				for i in (6 if key=="team" else 1):
					var at: Vector2 = ui.deck.team_pos(i,6) if key=="team" else ui.deck.positions[key]
					check(not rect.grow(ui.deck.radii[key]).has_point(at),"touch conflict "+key)
			root.get_texture().get_image().save_png("res://.shots/reading"+str(frame)+".png")
		ui.open("book")
		check(ui.screen=="chapter" and chapter.mode=="book","book")
		var toggle := chapter.options(ui).find("隐藏对白")
		check(toggle>=0,"hide action exists")
		chapter.choose(ui,toggle)
		check(d.muted,"hidden")
		chapter.choose(ui,toggle)
		check(not d.muted,"shown")
		ui.back()
		check(not paused,"resume")
	game.queue_free()
	for i in 10: await process_frame
	print("DIALOGUE errors=",errors)
	if DisplayServer.get_name()!="headless":
		await create_timer(0.35,true,false,true).timeout
	quit(errors)
