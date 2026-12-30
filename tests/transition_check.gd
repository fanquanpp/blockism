extends SceneTree
# Elapsed main-thread time inside enter(), excluding rendering and frame waits.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	var file := "user://.seams_%d.cfg"%OS.get_process_id()
	g.save_path = file
	root.add_child(g)
	g.overlay.pause_on_blur = false
	await process_frame
	g.play()
	var samples: Array[int] = []
	var acts: Array[int] = []
	for id in Main.itinerary():
		await process_frame
		await process_frame
		var changed := PrintArt.act(g.index)!=PrintArt.act(id)
		var start := Time.get_ticks_usec()
		g.enter(id,true)
		var cost := Time.get_ticks_usec()-start
		samples.append(cost)
		if changed:
			acts.append(cost)
	g.to_title()
	samples.sort()
	print("ENTER us count=",samples.size()," median=",samples[samples.size()>>1]," p95=",samples[floori(samples.size()*0.95)]," max=",samples.back()," acts=",acts)
	var c := ConfigFile.new()
	var ok: bool = SettingsManager.Save.read(c,file) and c.get_value("story","next",-1)==33 and SettingsManager.Save.count(c,"seen")==Main.Chapters.data.size()
	# Overlap an in-flight checkpoint with consecutive pickups, then leave
	# immediately. Neither the queued checkpoint nor either mark may be lost.
	g.settings.advance(2,true)
	g.settings.cfg.set_value("marks","2",true)
	g.settings.save_progress()
	g.settings.advance(3,true)
	g.settings.cfg.set_value("marks","3",true)
	g.settings.save_progress()
	g.settings.drain()
	ok = ok and SettingsManager.Save.read(c,file) and c.get_value("story","next",-1)==3 and SettingsManager.Save.count(c,"marks")==2
	# A protected preferences file must not trap the player in this slot.
	var prefs := g.settings.preferences
	var bad := ConfigFile.new()
	bad.set_value("version","schema",999)
	bad.set_value("story","next",0)
	bad.save(prefs)
	var original := FileAccess.get_file_as_bytes(prefs)
	g.settings.cfg.set_value("access","music",0.32)
	ok = ok and g.journeys.use_slot(1) and g.settings.preferences_failed and not g.settings.failed
	g.settings.advance(7,true)
	g.settings.drain()
	ok = ok and g.journeys.use_slot(0) and g.settings.checkpoint()==3 and is_equal_approx(g.settings.option("music"),0.32)
	ok = ok and SettingsManager.Save.read(c,file+".1") and c.get_value("story","next")==7
	ok = ok and FileAccess.get_file_as_bytes(prefs)==original
	g.queue_free()
	await process_frame
	for suffix in ["",".tmp",".bak",".bak.new",".1",".1.bak",".preferences",".preferences.bak",".profile"]:
		if FileAccess.file_exists(file+suffix):
			DirAccess.remove_absolute(file+suffix)
	print("latest checkpoint on disk: ",ok)
	quit(0 if ok else 1)
