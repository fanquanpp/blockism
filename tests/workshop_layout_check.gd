extends "res://tests/page_audit.gd"
## Keep this matrix separate from the 1,659-page campaign audit.
func run() -> void:
	dir = "res://build/qa-workshop/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	cjk.compile("[\u4e00-\u9fff]")
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.audit_studio_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ui.pause_on_blur=false
	ui.opening.finish()
	g.get_node("Interface/PageFolds").set_process(false)
	root.size=Vector2i(960,540)
	g.settings.change("text_scale",1.3)
	g.settings.change("touch",true)
	g.settings.change("contrast",true)
	g.settings.change("reduce",true)
	var xp:=g.expedition
	var w:=xp.workshop
	Ink.audit_text=inspect
	for lang in 3:
		Ui.use_language(lang)
		ui.trigger("workshop")
		await shot("studio")
		for j in 4:
			w.gift_page=j
			w.show(g,"gifts")
			await shot("echoes%d"%j)
		for i in 3:
			w.volume=i
			w.group=i
			w.show(g,"skills")
			await shot("skills%d"%i)
			w.show(g,"pairs")
			await shot("duets%d"%i)
		w.start(g,w.lookup("crease36"))
		for i in 3:
			await shot("layer%d"%i)
			ui.trigger("xp_swap")
		for cmd in w.board.solution(): ui.trigger("xp_"+cmd)
		await shot("proof")
		g.to_title()
		xp.launch(80243,false,-1,"mini")
		await shot("draft")
		for n in 4:
			if xp.phase=="draft": ui.trigger("xp_gift0")
			xp.elapsed+=5
			xp.pickup()
			xp.advance()
		await shot("result")
		ui.trigger("xp_details")
		await shot("details")
		g.to_title()
		ui.open("settings")
		g.settings.preferences_failed=true
		await shot("repair")
		g.settings.preferences_failed=false
		ui.back()
	Ink.audit_text=Callable()
	var base:=g.save_path
	g.free()
	for suffix in ["",".bak",".preferences",".preferences.bak"]:
		if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	SettingsManager.Shadows.collect(base,ConfigFile.new())
	print("WORKSHOP LAYOUT ",count)
	quit()
