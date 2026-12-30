extends SceneTree
var failures := 0
var file := "user://.exhibition_%d.cfg"%OS.get_process_id()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func launch() -> Main:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	g.save_path = file
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.overlay.opening.finish()
	return g

func run() -> void:
	var game := launch()
	var ui = game.overlay
	game.settings.cfg.set_value("story","complete",true)
	ui.trigger("cabinet")
	ui.trigger("xp_cities")
	var book: FieldGuide = ui.guide
	var art = book.exhibition
	check(art.folio_number(0)=="01  /  06" and art.folio_number(12)=="07  /  07","first two series")
	check(art.folio_number(13)=="01  /  14" and art.folio_number(41)=="15  /  18" and art.folio_number(44)=="18  /  18","per-series numbering")
	book.pick(3)
	ui.trigger("art_variant")
	ui.trigger("art_motion")
	art.clock = 1.125
	ui.trigger("art_set_0")
	check(book.page==3 and art.stopped and art.variant_id==1,"repeat category is idempotent")
	ui.trigger("art_set_1")
	check(book.page==6 and art.variant_id==0 and art.stopped,"new work has its own edition")
	book.pick(8)
	ui.trigger("art_clean")
	art.rotate_by(Vector2(84,-27))
	var pose: Vector2 = art.rotation
	ui.trigger("art_medium")
	check(art.flat_print and art.clean,"2D stays in fullscreen")
	ui.back()
	ui.trigger("art_variant")
	ui.trigger("art_variant")
	ui.trigger("art_set_0")
	check(book.page==3 and art.clock==1.125 and art.variant_id==1,"city restores exact frame")
	ui.trigger("art_set_1")
	check(book.page==8 and art.rotation==pose and art.variant_id==2,"portrait preserves pose")
	book.tick(ui,0.01)
	book.tick(ui,0.4)
	check(book.pending_save>0,"coalesce browsing before saving")
	book.tick(ui,0.4)
	game.settings.drain()
	var saved := ConfigFile.new()
	check(saved.load(file)==OK and saved.get_value("archive","page_5",-1)==8,"bookmark saved while still browsing")
	var snapshot := FieldGuide.new()
	snapshot.restore(saved)
	check(snapshot.exhibition.flat_print and not snapshot.exhibition.clean,"medium saved independently of fullscreen")
	check(snapshot.exhibition.variant_id==2 and snapshot.exhibition.rotation.is_equal_approx(pose),"idle save includes pose and edition")
	book.tick(ui,1.0)
	check(book.pending_save==0,"idle frames do not requeue a write")
	ui.back()
	ui.trigger("xp_cities")
	check(book.page==3 and art.stopped,"cabinet respects series bookmark")
	ui.trigger("tab3")
	book.pick(2)
	var cover: int = ui.cover_act
	var age: float = ui.cover_time
	ui.trigger("apply_4")
	var preview: int = ui.collection.preview
	ui.trigger("apply_1")
	ui.trigger("apply_2")
	check(ui.cover_act==cover and ui.cover_time==age and preview==ui.collection.preview,"palette and score leave backdrop alone")
	ui.trigger("gallery")
	ui.trigger("sky_light")
	ui.trigger("sky_freeze")
	ui.gallery.time = 3.25
	var hour: int = ui.gallery.preview_hour
	ui.trigger("sky_next")
	check(ui.gallery.time==0 and ui.gallery.preview_hour==-1 and ui.gallery.frozen,"panoramas isolate daylight and time")
	ui.trigger("sky_prev")
	check(ui.gallery.time==3.25 and ui.gallery.preview_hour==hour,"return to frozen panorama")
	ui.back()
	ui.trigger("tab1")
	book.pick(2)
	book.play_time=2.75
	ui.trigger("diagram")
	ui.trigger("tab4")
	book.pick(4)
	ui.music_book.sync()
	for frame in 300:
		if ui.music_book.voice.stream: break
		await process_frame
	ui.music_book.seek(0.43)
	var stamp: float = ui.music_book.cursor
	ui.trigger("music_next")
	ui.trigger("music_prev")
	check(stamp>0 and ui.music_book.cursor==stamp and not ui.music_book.playing,"paused track position")
	var legacy := ConfigFile.new()
	legacy.set_value("archive","tab",4)
	legacy.set_value("archive","page_4",12)
	legacy.set_value("archive","side_0",6)
	var migrated := FieldGuide.new()
	migrated.restore(legacy)
	check(migrated.page==6 and migrated.count()==9,"legacy music bookmark")
	ui.trigger("tab5")
	ui.back()
	ui.back()
	game.settings.drain()
	check(game.journeys.use_slot(1),"open second slot")
	check(ui.guide.tab==0 and ui.guide.exhibition.plates.is_empty(),"isolate new journey")
	check(game.journeys.use_slot(0),"return to first slot")
	check(ui.guide.tab==5 and ui.guide.page==3 and ui.guide.exhibition.stopped,"slot restores city")
	game.free()
	await process_frame
	game=launch()
	book=game.overlay.guide
	check(book.tab==5 and book.page==3 and book.exhibition.variant_id==1,"restart restores selected city")
	check(is_equal_approx(book.listening.get("act3",0.0),stamp),"restore paused track after restart")
	check(book.panoramas[2]==[hour,3.25] and book.sky_paused,"restore panorama after restart")
	book.choose(1)
	check(book.paused and book.page==2 and book.play_time==2.75,"restore diagram after restart")
	book.open_series(1)
	check(book.page==8 and book.exhibition.variant_id==2 and book.exhibition.rotation.is_equal_approx(pose),"restart restores other series")
	check(not book.exhibition.clean and book.exhibition.drag_id==-2,"never restore input capture")
	ui = game.overlay
	ui.trigger("cabinet")
	ui.trigger("xp_portraits")
	ui.trigger("art_variant")
	check(game.journeys.use_slot(1),"switch before debounce")
	check(game.journeys.use_slot(0) and ui.guide.exhibition.variant_id==0 and ui.guide.page==8,"pending edition survives immediate switch")
	var cfg := ConfigFile.new()
	cfg.set_value("archive","tab",99)
	cfg.set_value("archive","page_5",-9)
	cfg.set_value("atelier","series_1",38)
	cfg.set_value("atelier","plate_0",[88,Vector2.INF,NAN])
	var invalid := FieldGuide.new()
	invalid.restore(cfg)
	invalid.open_series(1)
	check(invalid.page==6 and invalid.exhibition.rotation==Vector2.ZERO,"corrupt fields have bounded fallback")
	game.free()
	await process_frame
	for suffix in ["",".1",".profile",".preferences"]:
		for ext in ["",".tmp",".bak",".bak.new"]:
			if FileAccess.file_exists(file+suffix+ext): DirAccess.remove_absolute(file+suffix+ext)
	print("PRINT MEMORY failures=",failures)
	quit(failures)
