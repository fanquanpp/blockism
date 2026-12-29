extends SceneTree
var ui
var ch
var failures := 0
var pages := 0
var label := ""
var cjk := RegEx.new()
var seen := {}
var dir := "res://build/archive/"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok or seen.has(what): return
	seen[what] = true
	failures += 1
	push_error(label+" "+what)

func inspect(text: String,font: Font,size: int,width: float) -> void:
	if Ui.Lang.language==1: check(not cjk.search(text),"mixed "+text)
	if width>0: check(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width+2,"clip "+text)

func render(name := "") -> void:
	label = str(Ui.Lang.language)+"_"+name
	ui.age = 2
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	pages+=1
	if name:
		root.get_texture().get_image().save_jpg(dir+label+".jpg",0.9)
	var rects := []
	for action: String in ui.widgets:
		var r: Rect2 = ui.widgets[action]
		check(ui.bounds.encloses(ui.global_transform*r),"unsafe "+action)
		for other in rects: check(not r.intersects(other),"overlap "+action)
		rects.append(r)
	check(ui.widgets.has("sheet_"+str(ui.focus)),"lost focus "+ch.mode)
	check(rects.size()==ch.options(ui).size(),"missing button "+ch.mode)

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("Archive render check requires a display")
		quit()
		return
	cjk.compile("[\u4e00-\u9fff]")
	var game: Main = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://.archive_%d.cfg"%OS.get_process_id()
	root.add_child(game)
	ui = game.overlay
	ch = game.chapter
	ui.pause_on_blur = false
	ui.opening.finish()
	game.get_node("Interface/PageFolds").set_process(false)
	dir+=str(root.size.x)+"x"+str(root.size.y)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	Ink.audit_text = inspect
	var cfg := game.settings.cfg
	if root.size.x==960: cfg.set_value("access","ui_scale",1.05)
	if root.size.x==1600: cfg.set_value("access","ui_scale",0.8)
	for lang in 3:
		Ui.use_language(lang)
		cfg.set_value("chapter1","finished",false)
		cfg.set_value("chapter1","read",0)
		ch.menu()
		await render("empty")
		ch.choose(ui,0)
		await render("hint")
		ch.choose(ui,1)
		await render("empty_log")
		check(ch.log_view and ch.empty_book(),"empty log")
		cfg.set_value("chapter1","read",2)
		ch.menu()
		await render("partial")
		ch.choose(ui,0)
		ch.choose(ui,7)
		await render("partial_index")
		check(ch.options(ui).size()==3,"uncollected chapters hidden")
		cfg.set_value("chapter1","read",10)
		cfg.set_value("chapter1","finished",true)
		ch.menu()
		await render("cover")
		ch.choose(ui,ch.options(ui).size()-1)
		check(ch.mode=="quests","open quest journal")
		for page in ch.ROOMS.data.size():
			await render("task"+str(page))
			ch.choose(ui,1)
		ch.choose(ui,3)
		check(ch.side_view,"side tab")
		for i in ch.side_tasks.size():
			await render("goal"+str(i))
			ch.choose(ui,1)
		ch.back(ui)
		check(ch.mode=="menu","close journal")
		ch.choose(ui,3)
		await render("shelf")
		for i in 6:
			ch.choose(ui,i)
			await render("game"+str(i))
			if i==0:
				for move in "11221111": ch.choose(ui,int(move))
				await create_timer(0.2).timeout
				await render("complete")
				ch.choose(ui,3)
				await render("retry")
			ch.back(ui)
			check(ch.mode=="shelf" and ui.focus==i,"shelf return")
		ch.back(ui)
		ch.choose(ui,1)
		await render("poster")
		ch.choose(ui,2)
		ch.choose(ui,7)
		await render("index")
		ch.choose(ui,3)
		check(ch.page==6,"index offset")
		for i in ch.pages.size():
			ch.page = i
			for side in 2:
				ch.flip = side==1
				await render(("page"+str(side)) if i==4 else "")
		ch.choose(ui,4)
		for i in ch.pages.size():
			ch.page = i
			await render("log" if i==39 else "")
		ch.choose(ui,4)
		check(ch.page==15,"restore notes")
		ch.navigate(ui,KEY_E)
		check(ch.page==0,"shoulder turn")
		var touch := InputEventScreenTouch.new()
		touch.index = 2
		touch.pressed = true
		touch.position = ui.to_global(Vector2(800,300))
		ui._input(touch)
		touch.pressed = false
		touch.position = ui.to_global(Vector2(460,310))
		ui._input(touch)
		check(ch.page==1,"swipe")
		var wheel := InputEventMouseButton.new()
		wheel.pressed = true
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		ui._input(wheel)
		check(ch.page==0,"mouse wheel")
	Ink.audit_text = Callable()
	print("ARCHIVE pages=",pages," errors=",failures)
	game.free()
	quit(failures)
