extends SceneTree
## The focus checks use real InputEvents, including the gaps between rendered paper tabs.
var game: Main
var ui
var checks := 0
var failed := 0
var visible := DisplayServer.get_name()!="headless"

func _initialize() -> void:
	suite.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		print("FAILED ",message)
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(id: String) -> void:
	if not visible:
		return
	await frames(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/menu-"+id+".png")

func key(code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ui._input(ev)
	ev.pressed = false
	ui._input(ev)

func motion(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(0,3)
	ev.position = ui.to_global(pos)
	ui._input(ev)

func click(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = ui.to_global(pos)
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ui._input(ev)

func axis(code: int,value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = code
	ev.axis_value = value
	ui._input(ev)

func suite() -> void:
	var file := "user://.menu_%d.cfg"%OS.get_process_id()
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = file
	root.add_child(game)
	ui = game.overlay
	await frames(3)
	await shot("intro")
	while ui.opening.active():
		await process_frame
	await shot("cover")
	check(not auto_accept_quit and not quit_on_go_back,"OS close is guarded")
	ui.trigger("exit")
	check(ui.screen=="leave" and ui.quit_app and ui.focus==0,"exit defaults to cancel")
	key(KEY_ENTER)
	check(ui.screen=="title","confirm on default keeps game open")
	key(KEY_ESCAPE)
	check(ui.screen=="title","title Escape cannot quit")
	check(game.settings.rebind("sprint",KEY_N) and game.settings.mapped_key(KEY_SHIFT)=="" and game.settings.mapped_key(KEY_N)=="sprint","rebind disables old sprint")
	check(game.settings.rebind("sprint",KEY_SHIFT),"restore Shift binding")
	await frames(2)
	if not visible:
		for i in ui.actions().size()-1:
			ui.register(Rect2(76,294+i*53+(14 if i>=3 else 0),494,53),ui.actions()[i])
	motion(Vector2(175,490))
	check(ui.focus==3,"pointer selects settings")
	for y in range(490,618,2):
		motion(Vector2(175,y))
		check(ui.focus>=3,"cursor between rows "+str(y))
	# The utility buttons share a horizontal row. Visit the actual fifth
	# and sixth targets before leaving the sheet through its right gutter.
	for index in [4,5]:
		motion(ui.widgets[ui.actions()[index]].get_center())
		check(ui.focus==index,"utility target "+str(index))
	motion(Vector2(688,619))
	check(ui.focus==5,"gutter keeps selection")
	key(KEY_UP)
	check(ui.focus==4 and ui.hot=="","keyboard dismisses hover")
	axis(JOY_AXIS_LEFT_Y,-0.94)
	axis(JOY_AXIS_LEFT_Y,-0.84)
	axis(JOY_AXIS_LEFT_Y,-0.55)
	axis(JOY_AXIS_LEFT_Y,-0.93)
	check(ui.focus==3 and ui.pad,"stick threshold and hysteresis")
	axis(JOY_AXIS_LEFT_Y,0)
	await shot("focus")
	click(Vector2(175,490),true)
	click(Vector2(690,511),false)
	check(ui.screen=="title","release outside never commits")
	key(KEY_ENTER)
	check(ui.screen=="settings","open focused row")
	await shot("display")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(game.settings.option("quality")==2,"setting applied")
	check(ui.prefs.stop_count("quality")==3 and ui.prefs.stop_index(game.settings,"quality")==2,"quality marks")
	check(ui.prefs.stop_count("resolution")==6 and ui.prefs.stop_count("frames")==8,"display marks")
	check(ui.prefs.stop_count("vsync")==2 and ui.prefs.stop_count("layout")==0 and ui.prefs.stop_count("jump")==0,"toggle vs actions")
	await shot("levels")
	key(KEY_RIGHT)
	check(ui.prefs.stop_index(game.settings,"quality")==0,"wrap to first mark")
	key(KEY_LEFT)
	key(KEY_E)
	await shot("volume")
	if not visible:
		ui.register(Rect2(396,151,812,66),"master")
	ui.taps.clear()
	click(Vector2(838,184),true)
	check(ui.taps.size()==1,"single mouse press impression")
	check(is_equal_approx(game.settings.option("master"),0.5),"absolute volume click")
	motion(Vector2(741,184))
	check(is_zero_approx(game.settings.option("master")),"drag to mute")
	key(KEY_ESCAPE)
	check(is_equal_approx(game.settings.option("master"),1),"escape reverts preview")
	click(Vector2(837,184),true)
	click(Vector2(935,185),false)
	check(is_equal_approx(game.settings.option("master"),1),"drag release updates value")
	key(KEY_LEFT)
	check(is_equal_approx(game.settings.option("master"),0.95),"volume takes one step")
	check(ui.prefs.stop_count("master")==21 and ui.prefs.stop_index(game.settings,"master")==19,"volume ticks")
	key(KEY_Q)
	check(ui.focus==2,"prior group focus retained")
	key(KEY_Q)
	check(ui.prefs.group==5,"keyboard page")
	key(KEY_ENTER)
	key(KEY_D)
	check(ui.prefs.key_capture=="left","reject key collision")
	key(KEY_V)
	check(game.settings.physical("left")==KEY_V,"rebind")
	for page in SettingsManager.KEY_PAGES:
		for action in page:
			check(game.settings.key_owner(game.settings.physical(action))==action,"unique assignment "+action)
	ui.trigger("recall")
	check(ui.screen=="settings" and ui.prefs.key_capture=="recall","rebind never recalls team")
	key(KEY_ESCAPE)
	key(KEY_RIGHT)
	check(ui.prefs.key_page==1,"switch controls tab")
	await shot("bindings")
	ui.trigger("slot5")
	key(KEY_1)
	check(ui.prefs.swap_with=="slot0" and game.settings.physical("slot5")==KEY_6,"slot conflict guarded")
	key(KEY_1)
	check(game.settings.mapped_key(KEY_1)=="slot5" and game.settings.mapped_key(KEY_6)=="slot0","confirm swap")
	key(KEY_RIGHT)
	ui.trigger("alt_jump")
	key(KEY_CTRL)
	check(game.settings.mapped_key(KEY_W)=="" and game.settings.mapped_key(KEY_CTRL)=="jump","alternate jump reassigned")
	var saved_bindings := SettingsManager.new()
	saved_bindings.restore(file)
	check(saved_bindings.mapped_key(KEY_CTRL)=="jump" and saved_bindings.mapped_key(KEY_6)=="slot0" and saved_bindings.mapped_key(KEY_1)=="slot5","swap and alias survive reload")
	key(KEY_RIGHT)
	check(ui.prefs.key_page==3,"tool shortcuts")
	key(KEY_RIGHT)
	check(ui.prefs.key_page==4 and "use_port" in ui.prefs.actions(),"shortcut bindings")
	key(KEY_RIGHT)
	check(ui.prefs.key_page==5,"local partner shortcuts")
	ui.trigger("p2_left")
	key(KEY_N)
	check(game.settings.mapped_key(KEY_N)=="p2_left","remap P2")
	key(KEY_RIGHT)
	check(ui.prefs.key_page==0,"wrap binding pages")
	key(KEY_R)
	key(KEY_R)
	check(game.settings.physical("left")==KEY_A,"restore binding")
	check(game.settings.mapped_key(KEY_6)=="slot5" and game.settings.mapped_key(KEY_W)=="jump","restore all pages")
	key(KEY_ESCAPE)
	check(ui.screen=="title" and ui.focus==3,"return to settings item")
	ui.trigger("expedition")
	check(ui.screen=="expedition","expedition entry")
	ui.register(Rect2(700,245,450,68),"xp_files")
	ui.pointer(Vector2(850,279))
	ui.pointer(Vector2(10,10))
	check(game.expedition.book.focus==game.expedition.book.options().find("files"),"expedition gutter")
	ui.back()
	ui.open("settings")
	key(KEY_Q)
	await shot("access")
	key(KEY_Q)
	await shot("touch")
	key(KEY_Q)
	await shot("gamepad")
	key(KEY_ESCAPE)
	ui.open("help")
	await shot("help")
	ui.back()
	ui.open("book")
	key(KEY_SPACE)
	key(KEY_RIGHT)
	check(ui.guide.page==1,"book animation and navigation")
	ui.back()
	ui.trigger("start")
	await frames(3)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.85)
	check(game.controls.held("sprint") and not game.controls.held("skill"),"RT runs only")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.39)
	check(game.controls.held("sprint"),"RT hysteresis")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.1)
	check(not game.controls.held("sprint"),"trigger release")
	axis(JOY_AXIS_LEFT_X,0.16)
	check(is_zero_approx(game.controls.axis),"default stick deadzone")
	axis(JOY_AXIS_LEFT_X,0.85)
	check(ui.pad and not ui.touch() and is_equal_approx(game.controls.axis,1),"stick hides mobile controls")
	axis(JOY_AXIS_LEFT_X,0)
	game.settings.change("swap_buttons",true)
	var face := InputEventJoypadButton.new()
	face.button_index = JOY_BUTTON_X
	face.pressed = true
	ui._input(face)
	check(game.controls.held("jump") and not game.controls.held("skill"),"gamepad action swap")
	face.pressed = false
	ui._input(face)
	game.settings.change("swap_buttons",false)
	game.settings.rebind("left",KEY_V)
	var j := InputEventKey.new()
	j.physical_keycode = KEY_V
	j.keycode = KEY_V
	j.pressed = true
	ui._input(j)
	check(game.controls.held("left"),"new physical key moves")
	j.pressed = false
	ui._input(j)
	check(not game.controls.held("left"),"new physical key releases")
	j.keycode = KEY_A
	j.physical_keycode = KEY_A
	j.pressed = true
	ui._input(j)
	check(not game.controls.held("left"),"old physical key removed")
	game.settings.rebind("left",KEY_A)
	check(game.settings.rebind("book",KEY_V) and game.settings.rebind("pause",KEY_N),"remap overlays")
	key(KEY_B)
	key(KEY_P)
	check(ui.screen=="play","old shortcuts removed")
	key(KEY_V)
	check(ui.screen=="book","custom book shortcut")
	key(KEY_V)
	key(KEY_N)
	check(ui.screen=="pause","custom pause")
	key(KEY_N)
	check(ui.screen=="play","custom resume")
	check(game.settings.rebind("slot3",KEY_B),"freed book key can select a slot")
	key(KEY_B)
	check(game.controls.take("slot3") and ui.screen=="play","custom slot pressed")
	check(game.settings.rebind("hint_bridge",KEY_P),"hint uses freed pause key")
	var original: bool = game.settings.option("reveal")
	key(KEY_H)
	check(game.settings.option("reveal")==original,"old hint shortcut disabled")
	key(KEY_P)
	check(game.settings.option("reveal")!=original,"remapped hint")
	key(KEY_P)
	game.settings.cfg.erase_section("bindings")
	key(KEY_ESCAPE)
	ui.trigger("quick")
	await shot("quick")
	ui.back()
	ui.aim(0)
	var settings_row: int = ui.actions().find("settings")
	for i in ui.actions().size():
		if ui.focus==settings_row: break
		key(KEY_DOWN)
	check(ui.focus==settings_row,"pause grid reaches settings")
	key(KEY_RIGHT)
	check(ui.actions()[ui.focus]=="title","pause grid bottom row")
	key(KEY_LEFT)
	await shot("pause")
	key(KEY_ENTER)
	check(ui.screen=="settings","settings from pause")
	ui.back()
	check(ui.screen=="pause" and ui.focus==settings_row,"pause keeps focus")
	ui.back()
	check(ui.screen=="play" and not paused,"resume")
	key(KEY_ESCAPE)
	check(ui.screen=="pause" and ui.focus==0,"fresh pause defaults to resume")
	key(KEY_ENTER)
	check(ui.screen=="play","resume with one confirm")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game.settings.cfg.set_value("learned","probe",true)
	for repeat in 15:
		ui._input(esc)
	check(ui.screen=="pause" and game.running,"held Escape cannot cascade")
	var disk := ConfigFile.new()
	check(disk.load(file)==OK and disk.get_value("learned","probe",false),"pause commits changes")
	esc.pressed = false
	ui._input(esc)
	ui.trigger("title")
	check(ui.screen=="leave" and not ui.quit_app and ui.focus==0,"return title guarded")
	key(KEY_ESCAPE)
	check(ui.screen=="pause","Escape cancels return")
	ui.open("play")
	ui.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	ui.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(ui.screen=="leave" and ui.quit_app and paused and ui.focus==0,"repeated OS close stays safe")
	await shot("leave")
	key(KEY_ESCAPE)
	check(ui.screen=="pause","cancel close keeps run paused")
	game.settings.progress.protected = true
	game.settings.cfg.set_value("learned","unsaved",true)
	ui.trigger("title")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(game.running and ui.screen=="leave" and ui.discard_warning and ui.focus==0,"failed save blocks leave")
	key(KEY_ENTER)
	game.settings.progress.protected = false
	ui.trigger("title")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(not game.running and ui.screen=="title" and not game.settings.failed,"return after successful save")
	var fresh := SettingsManager.new()
	fresh.restore(file)
	check(fresh.option("quality")==2 and is_equal_approx(fresh.option("master"),0.95),"setting persistence")
	check(SettingsManager.fit_resolution(5,Vector2i(1920,1080)).y<=1010,"window fits visible work area")
	game.settings.change("resolution",0)
	await frames(6)
	check(game.settings.option("window_mode")==0 and game.settings.option("resolution")==0,"restore desktop size")
	if visible:
		check(DisplayServer.window_get_size()==Vector2i(960,540),"application window resized")
		game.settings.change("resolution",1)
		await frames(6)
		check(DisplayServer.window_get_size()==Vector2i(1280,720),"application window 720p")
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(file+ext):
			DirAccess.remove_absolute(file+ext)
	print("MENU CHECK ",checks," assertions, ",failed," failed")
	quit(int(failed>0))
