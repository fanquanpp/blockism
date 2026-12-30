extends SceneTree
var game: Main
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)

func snap(id: String, ticks := 18) -> void:
	for i in ticks:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/lang-"+id+".png")

func run() -> void:
	for sample in [["zh_CN",0],["zh-Hant-TW",0],["ja_JP",2],["ja",2],["en-US",1],["de_DE",1]]:
		var profile:=ConfigFile.new()
		check(Ui.Lang.initial(profile,sample[0])==sample[1],"first locale "+sample[0])
		check(Ui.Lang.initial(profile,"zh_CN")==sample[1],"saved locale wins")
	var path := "user://.locale_%d.cfg"%OS.get_process_id()
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	var ui = game.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	var first:=ConfigFile.new()
	check(first.load(path+".preferences")==OK and first.get_value("access","language")==Ui.Lang.language,"first launch writes global language")
	Ui.use_language(0)
	for i in [1,2,0]:
		if i==2:
			ui.trigger("language",-1) # Left half of a button still cycles forward.
		else:
			ui.navigate(KEY_RIGHT)
		check(Ui.Lang.language==i,"language navigation")
		var cfg := ConfigFile.new()
		check(cfg.load(path+".preferences")==OK and cfg.get_value("access","language")==i,"persist locale")
		await snap("title"+str(i))
		if DisplayServer.get_name()!="headless":
			check(ui.widgets.has("language"),"single language hit target")
			for rect: Rect2 in ui.widgets.values():
				if rect==ui.widgets.language:
					check(rect.position.x>900 and rect.position.y>570,"language at bottom right")
				else:
					check(rect.end.x<=575,"cover free of controls")
		ui.trigger("expedition")
		await snap("options"+str(i))
		check(game.expedition.book.options()[0]=="files","save slots first")
		ui.navigate(KEY_ENTER)
		check(game.expedition.phase=="files","first option opens slots")
		await snap("slots"+str(i))
		ui.back()
		check(game.expedition.phase=="home","back to journey options")
		ui.back()
		check(ui.screen=="title","back to title")
		ui.trigger("book")
		ui.trigger("tab3")
		ui.guide.pick(0)
		await snap("collection"+str(i))
		if i==1:
			ui.guide.pick(6)
			ui.trigger("gallery")
			check(ui.screen=="gallery" and ui.gallery.current_act==6,"free finale preview")
			ui.back()
			ui.trigger("apply_1")
			check(ui.collection.choices[1]==-1,"locked palette")
			game.settings.cfg.set_value("story","complete",true)
			ui.collection.refresh(game)
			ui.guide.pick(0)
		ui.trigger("gallery")
		for n in (7 if i==1 else 1):
			await snap("gallery%d-%d"%[i,n],48)
			ui.navigate(KEY_RIGHT)
		ui.navigate(KEY_P)
		var clock: float = ui.gallery.time
		ui.navigate(KEY_SPACE)
		await snap("clean"+str(i),28)
		check(ui.gallery.time==clock,"gallery motion stopped")
		ui.navigate(KEY_P)
		check(ui.gallery.clean and not game.running,"gallery hides interface")
		ui.back()
		check(ui.screen=="gallery" and not ui.gallery.clean,"restore hidden controls first")
		ui.back()
		check(ui.screen=="book" and ui.guide.tab==3,"return to scene collection")
		ui.guide.pick(1)
		ui.trigger("apply_0")
		ui.guide.pick(2)
		ui.trigger("apply_1")
		ui.guide.pick(3)
		ui.trigger("apply_2")
		check(ui.collection.choices==[1,2,3],"independent choices")
		await snap("personal"+str(i))
		ui.back()
		check(ui.screen=="title" and ui.cover_act==1 and ui.cover_palette()==2,"custom cover")
		await snap("custom"+str(i))
		for j in 3:
			ui.trigger("book")
			ui.guide.pick(j+1)
			ui.trigger("apply_"+str(j))
			ui.back()
		ui.open("settings")
		ui.prefs.change_group(ui,4)
		await snap("settings"+str(i))
		ui.open("title")
		game.play()
		game.enter(0,false)
		game.captions.post(game.story_line(0))
		await snap("play"+str(i),42)
		ui.open("book")
		ui.guide.choose(0)
		ui.guide.pick(0)
		await snap("guide"+str(i))
		ui.open("play")
		game.to_title()
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".bak.new"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("LOCALE ",errors," failures")
	quit(int(errors>0))
