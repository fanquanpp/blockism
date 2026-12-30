extends SceneTree
var failures := 0
var ui

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func press(code: int) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		ui._input(key)

func touch(at: Vector2, down: bool, cancel := false) -> void:
	var e := InputEventScreenTouch.new()
	e.position = ui.to_global(at)
	e.index = 4
	e.pressed = down
	e.canceled = cancel
	ui._input(e)

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.folio_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	g.settings.cfg.set_value("story","complete",true)
	g.play()
	press(KEY_P)
	check(ui.screen=="pause","pause shortcut")
	press(KEY_P)
	check(ui.screen=="play","resume shortcut")
	ui.trigger("quick")
	ui.trigger("book")
	for tab in 6:
		ui.guide.choose(tab)
		ui.guide.pick(0)
		press(KEY_D)
		check(ui.guide.page==1 and ui.guide.tab==tab,"next entry "+str(tab))
		press(KEY_LEFT)
		press(KEY_S)
		check(ui.guide.tab==tab and ui.guide.page==0,"vertical stays on entry "+str(tab))
		press(KEY_UP)
		press(KEY_TAB)
		check(ui.guide.tab==(tab+1)%6,"next category "+str(tab))
	ui.trigger("tab2")
	ui.guide.pick(4)
	ui.trigger("memory_map")
	check(ui.screen=="atlas" and ui.travel.cursor==4,"notes to district")
	ui.back()
	check(ui.screen=="book" and ui.guide.page==4,"direct return to notes")
	ui.trigger("tab4")
	var player = ui.music_book
	ui.trigger("music_toggle")
	ui.trigger("music_next")
	ui.trigger("music_next")
	ui.trigger("music_toggle")
	for i in 450:
		await process_frame
		if player.voice.stream and player.pending<0 and ui.widgets.has("music_seek"): break
	check(player.voice.stream!=null and player.selected==2 and not player.playing,"rapid selection and pause")
	if player.voice.stream:
		check(not player.voice.stream.loop and player.motif.stream.loop,"audition never changes shared loop")
		var length: float = player.voice.stream.get_length()
		player.seek(0.45)
		check(not player.playing and absf(player.cursor-length*0.45)<0.05,"paused seek")
		if ui.widgets.has("music_seek"):
			var bar: Rect2 = ui.widgets.music_seek
			touch(bar.get_center(),true)
			touch(bar.get_center()+Vector2(124,0),false,true)
			check(player.drag_id==-2 and absf(player.cursor-length*0.45)<0.05,"cancel scrub")
			touch(bar.get_center(),true)
			touch(bar.get_center(),false)
			check(absf(player.cursor-length/2)<0.05 and not player.playing,"touch seek")
		press(KEY_SPACE)
		check(player.playing and player.cursor>length*0.4,"resume")
		press(KEY_R)
		check(player.playing and player.cursor<0.05,"replay")
		player.seek(0.999)
		# The audio mixer uses wall time even under --fixed-fps.
		var deadline := Time.get_ticks_msec()+1500
		while not player.ended and Time.get_ticks_msec()<deadline:
			OS.delay_msec(5)
			await process_frame
		check(player.ended and not player.playing and not g.music.previewing,"natural end")
		press(KEY_ENTER)
		check(player.playing and not player.ended,"play after end")
	press(KEY_E)
	check(not player.active and not g.music.previewing,"release mix on tab")
	ui.back()
	check(ui.screen=="quick","back to tool")
	ui.back()
	check(ui.screen=="play" and not paused,"restore play")
	g.queue_free()
	await process_frame
	OS.delay_msec(160)
	print("FOLIO CONTROLS failures=",failures)
	quit(failures)
