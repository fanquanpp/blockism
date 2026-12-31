extends "res://tests/page_audit.gd"

func view(id:String) -> void:
	await shot(id)
	for a in ui.widgets:
		var r:Rect2=ui.widgets[a]
		if ui.over(r.get_center(),true)!=a: push_error("Blocked "+a)
		for b in ui.widgets:
			if a!=b and r.intersects(ui.widgets[b]): push_error("Overlap "+a+" "+b)

func finger(p:Vector2,down:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.position=ui.to_global(p)
	e.index=2
	e.pressed=down
	ui._input(e)

func check_tile() -> void:
	assert(ui.rail_extra==0)
	var p:Vector2=ui.widgets["island_3"].get_center()
	finger(p,true)
	finger(p+Vector2(70,0),false)
	assert(ui.guide.index_open)
	finger(p,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=2
	drag.position=ui.to_global(p+Vector2(0,70))
	ui._input(drag)
	finger(p,false)
	assert(ui.guide.index_open and not ui.held.has(2))
	finger(p,true)
	finger(p+Vector2(9,0),false)
	assert(not ui.guide.index_open and ui.guide.page==9)
	ui.back()

func run() -> void:
	dir="res://build/overview/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	cjk.compile("[\u4e00-\u9fff]")
	g=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.overview_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui=g.overlay
	ui.pause_on_blur=false
	ui.opening.finish()
	g.get_node("Interface/PageFolds").set_process(false)
	Ink.audit_text=inspect
	for lang in 3:
		Ui.use_language(lang)
		root.size=[Vector2i(1280,720),Vector2i(1024,768),Vector2i(1200,540)][lang]
		g.settings.change("reduce",lang==1)
		ui.trigger("workshop")
		await view("studio")
		for sub in ["skills","pairs","thousand","battle"]:
			ui.trigger("xp_"+sub)
			await view(sub)
			if sub=="battle":
				assert(g.chapter.trail.panel=="battle")
				ui.trigger("sheet_4")
				await shot("skills_tree")
				ui.back()
			ui.back()
			assert(ui.screen=="expedition" and g.expedition.book.options()[g.expedition.book.focus]==sub)
			assert(g.expedition.phase=="studio")
		ui.trigger("xp_network")
		ui.back()
		assert(g.expedition.phase=="studio")
		ui.back()
		ui.trigger("cabinet")
		await view("archive")
		for id in ["people","portraits","cities"]:
			ui.trigger("xp_"+id)
			await view(id)
			assert(ui.guide.index_open and ui.portrait==null)
			if id=="portraits": check_tile()
			for n in (6 if id=="cities" else 7):
				ui.trigger("island_"+str(n))
				assert(ui.guide.page==n+(6 if id=="portraits" else 0))
				if id=="people" and n==5:
					ui.trigger("see_portrait")
					assert(ui.guide.page==11 and ui.guide.exhibition.clean)
					ui.back()
					assert(ui.guide.page==5 and ui.guide.tab==0)
				if id=="portraits" and lang==0:
					await process_frame
					await process_frame
					await shot("model"+str(n))
					if n<6:
						ui.trigger("art_medium")
						await shot("drawing"+str(n))
						ui.trigger("art_medium")
				elif n==2: await shot(id+"_detail")
				ui.back()
				assert(ui.guide.index_open and ui.guide.index_cursor==n)
			ui.back()
		ui.back()
		ui.travel.begin(ui,true)
		await view("map")
		ui.trigger("city_4")
		await shot("district")
		ui.trigger("city_art")
		assert(ui.guide.page==4 and ui.guide.exhibition.clean)
		ui.back()
		assert(ui.screen=="atlas" and ui.travel.page==4)
		ui.back()
		ui.back()
	g.play()
	g.enter(32,false)
	ui.trigger("quick")
	await view("quick")
	Ink.audit_text=Callable()
	var base:=g.save_path
	g.free()
	for suffix in ["",".bak",".preferences",".preferences.bak"]:
		if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	print("OVERVIEWS ",count)
	quit()
