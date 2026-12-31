extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g:Main=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.folio29_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	var ui=g.overlay
	ui.opening.finish()
	ui.pause_on_blur=false
	g.get_node("Interface/PageFolds").set_process(false)
	Ui.use_language(0)
	ui.open("book")
	var book:FieldGuide=ui.guide
	book.choose(2)
	var hooks:=0
	var rooms:=0
	for id in Main.itinerary():
		var strip:=g.illustration(id)
		if 5 in strip.cast:
			rooms+=1
			assert(strip.by_kind.get("swing",[]).size()>=2)
			hooks+=strip.by_kind.swing.size()
		book.memory_stage.prepare(strip,id,g.story_line(id))
		assert(book.memory_stage.route.size()>1)
	print(rooms," rooms ",hooks," pivots")
	assert(hooks==95 and rooms==17)
	if DisplayServer.get_name()!="headless":
		for page in [55,0,25,107]:
			var id:int=Main.itinerary()[page]
			g.settings.cfg.set_value("seen",str(id),true)
			g.settings.cfg.set_value("marks",str(id),true)
			book.pick(page)
			book.paused=true
			book.play_time=2.46
			ui.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(book.memory_stage.record==id)
			root.get_texture().get_image().save_png("res://build/work29/page%d.png"%page)
	g.queue_free()
	await process_frame
	print("PASS edition29")
	quit()
