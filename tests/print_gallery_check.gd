extends "res://tests/page_audit.gd"

func run() -> void:
	dir="res://build/qa-prints/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	cjk.compile("[\u4e00-\u9fff]")
	g=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.prints_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui=g.overlay
	ui.pause_on_blur=false
	ui.opening.finish()
	g.get_node("Interface/PageFolds").set_process(false)
	Ink.audit_text=inspect
	for lang in 3:
		Ui.use_language(lang)
		root.size=Vector2i(1280,720) if lang==0 else Vector2i(960,540)
		g.settings.change("reduce",lang==2)
		ui.trigger("settings")
		await shot("settings")
		ui.trigger("credits")
		await shot("credits")
		ui.back()
		assert(ui.screen=="settings" and ui.actions()[ui.focus]=="credits")
		ui.back()
		ui.trigger("cabinet")
		await shot("cabinet")
		for key in ["portraits","prints","cities"]:
			var target: int = ui.guide.exhibition.bookmarks[["cities","portraits","prints"].find(key)]
			ui.trigger("xp_"+key)
			assert(ui.screen=="book" and ui.guide.tab==5)
			assert(ui.guide.page==target)
			ui.back()
			assert(g.expedition.phase=="cabinet")
		ui.trigger("xp_cities")
		for n in ui.guide.count():
			ui.guide.pick(n)
			for edition in 3:
				if ui.guide.exhibition.group(n)==1:
					await process_frame
					await process_frame
				await shot("print%d-%d"%[n,edition])
				ui.trigger("art_variant")
		ui.trigger("art_clean")
		await shot("clean")
		ui.back()
		assert(ui.screen=="book" and not ui.guide.exhibition.clean)
		ui.guide.pick(6)
		ui.trigger("art_clean")
		await process_frame
		await process_frame
		var press:=InputEventScreenTouch.new()
		press.index=3
		press.position=ui.to_global(Vector2(640,360))
		press.pressed=true
		ui._input(press)
		press.pressed=false
		ui._input(press)
		assert(ui.guide.exhibition.clean and ui.guide.page==6)
		press.pressed=true
		ui._input(press)
		var drag:=InputEventScreenDrag.new()
		drag.index=3
		drag.position=press.position+Vector2(130,20)
		ui._input(drag)
		press.position=drag.position
		press.pressed=false
		ui._input(press)
		assert(ui.guide.exhibition.clean and ui.guide.page==6 and ui.guide.exhibition.rotation.x>0.5)
		var pose: Vector2 = ui.guide.exhibition.rotation
		for action in ["following","art_variant","art_motion","previous"]:
			await process_frame
			await RenderingServer.frame_post_draw
			assert(ui.widgets.has(action))
			press.position=ui.to_global(ui.widgets[action].get_center())
			press.pressed=true
			ui._input(press)
			press.pressed=false
			ui._input(press)
			assert(ui.guide.exhibition.clean)
		assert(ui.guide.page==6 and ui.guide.exhibition.rotation==pose)
		ui.guide.exhibition.stopped=true
		ui.guide.exhibition.rotation=Vector2(-2.54,0.29)
		for frame in 24: await process_frame
		assert(ui.portrait.last_pose.y< -2.0)
		await shot("backface")
		# Sample the composited frame before JPEG encoding, including the varnish layer.
		if lang==0:
			var frame_image := root.get_texture().get_image()
			var origin := frame_image.get_size()/2-Vector2i(12,12)
			var sample := frame_image.get_pixelv(origin)
			assert(sample.r>0.6 and sample.b<0.25)
			for y in 24:
				for x in 24:
					var pixel := frame_image.get_pixelv(origin+Vector2i(x,y))
					assert(maxf(absf(pixel.r-sample.r),maxf(absf(pixel.g-sample.g),absf(pixel.b-sample.b)))<=1.01/255.0)
			print("BACKFACE flat 24x24 ",sample)
		ui.guide.exhibition.rotation=pose
		ui.navigate(KEY_G)
		assert(ui.guide.exhibition.flat_print)
		for id in 7:
			ui.guide.pick(6+id)
			await process_frame
			await shot("portrait%d"%id)
			assert(ui.portrait==null and ui.widgets.has("art_medium")==bool(id<6))
		ui.guide.pick(6)
		ui.trigger("art_medium")
		assert(not ui.guide.exhibition.flat_print and ui.guide.exhibition.rotation==pose)
		ui.navigate(KEY_E)
		assert(ui.guide.page==7 and ui.guide.exhibition.clean)
		ui.navigate(KEY_Q)
		assert(ui.guide.page==6 and ui.guide.exhibition.clean)
		ui.back()
		assert(ui.guide.exhibition.rotation.x>0.5)
		ui.guide.exhibition.rotate_by(Vector2(-130,-20))
		ui.trigger("tab3")
		ui.trigger("gallery")
		await process_frame
		press.position=ui.to_global(Vector2(640,360))
		press.pressed=true
		ui._input(press)
		press.pressed=false
		ui._input(press)
		assert(ui.screen=="gallery" and not ui.gallery.clean)
		ui.back()
		for n in 7:
			ui.guide.pick(n)
			await shot("sky%d"%n)
			ui.trigger("gallery")
			assert(ui.screen=="gallery" and ui.gallery.current_act==n)
			ui.back()
		assert(ui.collection.available==[0])
		ui.trigger("tab4")
		assert(ui.guide.count()==9)
		for n in 9:
			ui.guide.pick(n)
			for tick in 300:
				await process_frame
				if ui.music_book.selected==n and ui.music_book.voice.stream: break
			assert(ui.music_book.selected==n and ui.music_book.voice.stream)
			await shot("album%d"%n)
		ui.trigger("music_next")
		assert(ui.guide.page==0)
		ui.trigger("music_prev")
		assert(ui.guide.page==8)
		ui.trigger("music_disc")
		assert(ui.music_book.playing)
		ui.trigger("music_disc")
		ui.back()
		ui.back()
	Ink.audit_text=Callable()
	print("PRINT GALLERY ",count)
	g.free()
	quit()
