extends SceneTree

var g: Main
var errors := 0
var directory := "res://build/"+str(ProjectSettings.get_setting("application/config/version"))+"/regions/"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func snap(label: String) -> void:
	for i in 34: await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_jpg(directory+label+".jpg",0.9)==OK,label)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.regions_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	var ui = g.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	for lang in 3:
		Ui.use_language(lang)
		ui.open("book")
		ui.guide.choose(3)
		ui.guide.pick(0)
		for i in 6: ui.navigate(KEY_DOWN)
		check(ui.collection.action==6,"moon focus")
		ui.navigate(KEY_ENTER)
		ui.trigger("apply_4")
		ui.trigger("apply_3")
		await snap("cover"+str(lang))
		if DisplayServer.get_name()=="headless":
			ui.back()
			continue
		check(ui.widgets.has("apply_5"),"moon touch")
		for i in 6:
			var r: Rect2 = ui.widgets["apply_"+str(i)]
			for j in i:
				check(not r.intersects(ui.widgets["apply_"+str(j)]),"overlap")
		ui.back()
		await snap("sky"+str(lang))
	ui.trigger("book")
	ui.guide.choose(3)
	ui.guide.pick(0)
	ui.trigger("apply_3")
	ui.trigger("apply_3")
	ui.trigger("apply_5")
	ui.trigger("apply_5")
	ui.trigger("gallery")
	await snap("night")
	ui.back()
	ui.back()
	g.play()
	for n in [10,19,21,6,3]:
		g.enter(n,false)
		var p := g.roster.leader()
		var found := false
		for tile in g.section.pieces:
			if tile.kind not in ["grey","veil","water","ice","speed"]: continue
			found = true
			var to := tile.global_position+Vector3(0.55,p.def.height_units()*0.5+0.005,0.5)
			if tile.kind=="veil": to += Vector3(1.1,1.18,0)
			p.recall_to(to)
			g.follow.reset()
			g.camera.position.x = to.x+2.0
			g.camera.reset_physics_interpolation()
			g.captions.clear()
			await snap(tile.kind)
			if tile.kind=="veil":
				check(g.devices.veiled,"fog state")
				var base := p.position
				for height in [tile.height+1.5,-2.0]:
					p.position.y = height
					g.devices.step(0.0)
					check(g.devices.veiled,"full fog column at "+str(height))
				for x in [-1.5,tile.width+1.5]:
					p.position = Vector3(tile.global_position.x+x,base.y,base.z)
					g.devices.step(0.0)
					check(not g.devices.veiled,"clear outside fog")
				p.recall_to(base)
				g.devices.step(0.0)
			if tile.kind=="grey": check(p.forced_phase,"phase state")
			SettingsManager.reduced_motion = true
			await snap(tile.kind+"_quiet")
			SettingsManager.reduced_motion = false
			break
		check(found,"region "+str(n))
	g.queue_free()
	await process_frame
	print("REGIONS errors=",errors)
	quit(errors)
