extends SceneTree
var g: Main
var ui
var dir := "res://build/"+str(ProjectSettings.get_setting("application/config/version"))+"/audit/"
var count := 0
var seen := {}
var label := ""
var cjk := RegEx.new()

func _initialize() -> void:
	run.call_deferred()

func inspect(value: String,font: Font,size: int,width: float) -> void:
	if seen.has([Ui.Lang.language,value,width,size]): return
	seen[[Ui.Lang.language,value,width,size]] = true
	if width>0 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width+2:
		print("CLIP ",label," ",size," ",width," ",value)
	if Ui.Lang.language==1 and cjk.search(value):
		print("MIX ",label," ",value)

func shot(key: String) -> void:
	label = str(Ui.Lang.language)+"_"+key
	ui.age = 2
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if pic.save_jpg(dir+label+".jpg",0.82)!=OK: push_error(label)
	count+=1

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	cjk.compile("[\u4e00-\u9fff]")
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.audit_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	g.get_node("Interface/PageFolds").set_process(false)
	Ink.audit_text = inspect
	g.settings.cfg.set_value("story","complete",true)
	for i in Main.itinerary():
		g.settings.cfg.set_value("seen",str(i),true)
		g.settings.cfg.set_value("marks",str(i),true)
	for language in 3:
		Ui.use_language(language)
		for key in ["title","help","pad_layout","leave","layout","settings"]:
			ui.open(key)
			await shot(key)
		for group in 6:
			ui.prefs.change_group(ui,group)
			for j in (SettingsManager.KEY_PAGES.size() if group==5 else 1):
				if group==5: ui.prefs.change_page(ui,j)
				await shot("prefs%d_%d"%[group,j])
		ui.open("title")
		ui.trigger("expedition")
		for p in ["home","files","seed","network","connect"]:
			g.expedition.book.page(ui,p)
			await shot(p)
		ui.open("title")
		ui.open("book")
		for tab in 4:
			ui.guide.choose(tab)
			for j in ui.guide.count():
				ui.guide.pick(j)
				ui.guide.play_time = 2.4
				await shot("guide%d_%d"%[tab,j])
				if tab==3:
					ui.open("gallery")
					await shot("gallery%d"%j)
					ui.open("book")
		ui.open("title")
		var ch = g.chapter
		ch.menu()
		await shot("archive")
		ch.show("poster")
		await shot("poster")
		for j in 6:
			ch.puzzle.reset(j)
			ch.show("puzzle")
			await shot("puzzle%d"%j)
		ch.show("book")
		for log_view in [false,true]:
			ch.log_view = log_view
			ch.pages.clear()
			for chapter in ch.SCRIPT.data:
				ch.pages.append_array(chapter.lines if log_view else chapter.notes)
			for j in ch.pages.size():
				ch.page = j
				for side in (1 if log_view else 2):
					ch.flip = side==1
					await shot("read%d_%d_%d"%[int(log_view),j,side])
		ui.open("title")
		g.play()
		for i in Main.itinerary():
			g.enter(i,false)
			g.captions.clear()
			g.clock = 1.5
			await shot("street%d"%i)
			ui.travel.begin(ui,true,int(Main.Chapters.data[i].rank))
			ui.travel.blueprint = true
			await shot("plan%d"%i)
			ui.open("play")
		ui.travel.begin(ui,true)
		await shot("cities")
		for city in 6:
			ui.travel.city(ui,city,true)
			await shot("city%d"%city)
			ui.travel.detail = false
		ui.travel.shafts = true
		for district in 18:
			g.wells.selected = district
			await shot("atlas%d"%district)
		ui.open("ending")
		await shot("ending")
		ui.open("play")
		ch.stage = 0
		ch.start()
		for i in ch.STREETS.size():
			ch.stage = i
			ch.begin()
			ch.dialogue.enqueue(ch.SCRIPT.data[i].lines[0])
			ch.dialogue.advance(1.0)
			await shot("level%d"%i)
			ch.dialogue.clear()
			await shot("hint%d"%i)
		ui.open("pause")
		await shot("pause")
		ui.open("assist")
		await shot("assist")
		g.to_title()
		g.duet.start(g,true)
		for i in 6:
			g.duet.enter(g,i)
			await shot("team%d"%i)
		g.to_title()
		print("AUDIT ",language," ",count)
	Ink.audit_text = Callable()
	g.queue_free()
	await process_frame
	quit()
