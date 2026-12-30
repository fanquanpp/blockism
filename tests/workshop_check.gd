extends "res://tests/traverse.gd"

var errors := 0
func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		push_error(description)

func shot(label: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 28: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/"+label+".png")

func run() -> void:
	path = "user://.workshop_%d.cfg"%OS.get_process_id()
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.opening.finish()
	g.overlay.pause_on_blur = false
	var w = g.expedition.workshop
	var ui = g.overlay
	var cfg := g.settings.cfg
	cfg.set_value("resume","offset",3.75)
	cfg.set_value("chapter1","read",3)
	var checkpoint := g.settings.checkpoint()
	await shot("workshop-title")
	ui.trigger("workshop")
	await shot("workshop")
	if DisplayServer.get_name()!="headless":
		for item in w.options("studio"):
			var action: String = "xp_"+item
			check(ui.over(ui.widgets[action].get_center(),true)==action,"touch "+action)
	for lang in [1,2,0]:
		Ui.use_language(lang)
		for item in w.CATALOG.data:
			for key in ["title","task","success","result","recovery"]:
				check(item[key][lang].length()>0,"missing translation "+key)
			for hint in item.hints: check(hint[lang].length()>0,"missing hint")
		if lang: await shot("workshop-"+str(lang))
	ui.navigate(KEY_DOWN)
	ui.navigate(KEY_RIGHT)
	check(g.expedition.book.focus==3,"studio navigation")
	for i in range(5,8):
		ui.trigger("xp_puzzles")
		ui.trigger("xp_"+w.CATALOG.data[i].id)
		var b = w.board
		ui.pad = false
		ui.navigate(KEY_D)
		check(b.state.x==1,"keyboard")
		ui.navigate(KEY_Z)
		ui.pad = true
		for key in [KEY_DOWN,KEY_DOWN,KEY_DOWN,KEY_RIGHT]:
			ui.navigate(key)
		check(g.expedition.book.options()[g.expedition.book.focus]=="again","gamepad geometry")
		ui.navigate(KEY_ENTER)
		ui.pad = false
		var gold_path: Array = b.solution(true)
		print(w.row.id," par ",w.par," gold ",gold_path)
		check(w.par>0 and gold_path.size()>w.par,"paths")
		if i==6: await shot("workshop-grid")
		ui.trigger("xp_hint")
		check(b.tip=="" and b.hints==1,"hint before solution")
		ui.trigger("xp_hint")
		ui.trigger("xp_hint")
		ui.trigger("xp_"+b.tip)
		ui.trigger("xp_undo")
		check(b.state==Vector3i.ZERO and b.history.is_empty(),"undo")
		for cmd in gold_path: ui.trigger("xp_"+cmd)
		check(w.gold and g.expedition.phase=="proof","seal")
		w.finish(g)
		check(w.record(cfg,w.row,"runs")==1,"idempotent")
		if i==6: await shot("workshop-proof")
		ui.trigger("xp_again")
		check(b.hints==0 and b.state==Vector3i.ZERO,"retry")
		for cmd in b.solution(): ui.trigger("xp_"+cmd)
		check(w.record(cfg,w.row)==w.par and w.record(cfg,w.row,"gold")==1,"best")
		ui.trigger("xp_studio")
	for i in 3:
		ui.trigger("xp_skills")
		expected = Main.content_id(w.CATALOG.data[i].street)
		var origin := g.streets[expected].position
		ui.trigger("xp_"+w.CATALOG.data[i].id)
		await frames(14)
		check(g.section!=g.streets[expected] and g.section==w.instance,"isolation")
		start = g.section.position.x
		if i==0: await shot("workshop-solo")
		if i==0:
			ui.open("pause")
			var stopped: float = w.elapsed
			for n in 5: await process_frame
			check(w.elapsed==stopped,"pause stops clock")
			ui.trigger("resume")
		failed = false
		for token in ROUTES[expected].split(" "):
			if not failed: await step(token)
		print(w.row.id," ",w.value," ",g.expedition.phase)
		check(not failed and w.settled and w.value>0,"solo "+w.row.id)
		if not w.settled: g.to_title()
		ui.trigger("xp_studio")
		check(g.streets[expected].position==origin,"position")
		check(not w.gold,"optional detour "+w.row.id)
		w.start(g,i)
		await frames(14)
		start = g.section.position.x
		failed = false
		var detour: String = [
			"1 m9.8 0 m8 j9.8 d11.42 j9 j6.3 j9 j12 m14.2 j18.8 d22 end",
			"2 m4 flip m15 flip m10 flip m23 flip end",
			"5 m7.1 a 4 m5 j8.6 m17.5 d18.9 end"
		][i]
		for token in detour.split(" "):
			if not failed: await step(token)
		check(not failed and w.settled and w.gold,"solo gold "+w.row.id)
		ui.trigger("xp_studio")
	for tier in 3:
		w.group = tier
		for key in w.GROUPS[tier]:
			var idx: int = w.lookup(key)
			if idx<3: continue
			ui.trigger("xp_skills")
			if key=="ridge": await shot("folio")
			expected = Main.content_id(w.CATALOG.data[idx].street)
			ui.trigger("xp_"+key)
			await frames(14)
			start = g.section.position.x
			failed = false
			for token in ROUTES[expected].split(" "):
				if not failed: await step(token)
			print("SKILL ",key," ",w.value)
			check(not failed and w.settled and g.expedition.library.legs.size()==3,"skill "+key)
			if not w.settled:
				g.to_title()
				w.show(g,"studio")
			else: ui.trigger("xp_studio")
	ui.trigger("xp_library")
	check(w.ids.size()==18,"18 shadows")
	await shot("library")
	ui.trigger("xp_"+w.ids.front())
	await shot("record")
	ui.trigger("xp_pin")
	ui.trigger("xp_challenge")
	check(not g.expedition.ghost.previous.is_empty(),"restore skill shadow")
	w.back(g)
	w.show(g,"studio")
	for i in [3,4]:
		w.start(g,i)
		await frames(15)
		if i==3: await shot("workshop-pair")
		check(g.duet.local and g.players.size()==2,"local pair")
		start = g.section.position.x
		g.section.seal("seal")
		w.pair_step(g)
		check(not g.section.opened("A"),"requires support")
		ui.open("pause")
		ui.trigger("lesson")
		check(w.guidance==1,"pair hints")
		if i==3: await shot("workshop-pause")
		ui.trigger("recall")
		await frames(15)
		check(not g.section.opened("seal") and w.live,"restart resets gates")
		if i==3:
			await walk(1,10)
			await walk(0,8.5)
			await walk(1,8.55,true)
			await walk(1,8.9,true)
		else:
			await walk(1,7.3)
			await walk(0,6.6)
			await step("a")
			await walk(1,8.6,true)
			check(not g.section.opened("A"),"line alone")
			await walk(1,15.6)
		check(g.section.opened("A") and not w.settled,"both contributions")
		await walk(1,19.35)
		check(not w.settled,"wait for other player")
		await walk(0,18.4)
		await frames(12)
		check(w.settled,"pair finish")
		ui.trigger("xp_studio")
		check(not g.duet.active and not g.running,"exit")
	check(checkpoint==g.settings.checkpoint() and not cfg.has_section("seen") and not cfg.has_section("marks") and not cfg.has_section("together"),"journey intact")
	check(cfg.get_value("resume","offset",0)==3.75 and cfg.get_value("chapter1","read",0)==3,"resume and dialogue preserved")
	await shot("workshop-complete")
	g.settings.drain()
	check(g.expedition.use_slot(1),"switch slot")
	check(w.record(g.settings.cfg,w.row)==0,"isolated records")
	check(g.expedition.use_slot(0),"return to slot")
	for item in w.CATALOG.data:
		check(w.record(g.settings.cfg,item)>0,"record restored "+item.id)
	print("WORKSHOP errors ",errors)
	g.queue_free()
	await process_frame
	for ext in ["",".1",".profile",".preferences",".preferences.bak",".bak",".tmp",".1.bak"]:
		if FileAccess.file_exists(path+ext): DirAccess.remove_absolute(path+ext)
	quit(1 if errors else 0)

func walk(j:int,x:float,jump:=false) -> void:
	var ctl:PlayerInput=g.helpers.controller(g.players[j])
	var p: Player=g.players[j]
	if jump: ctl.press("jump","jump")
	for i in 220:
		if i==22: ctl.release("jump")
		var delta := start+x-p.position.x
		ctl.axis=clampf((delta-p.velocity.x*(0.095 if p.is_on_floor() else 0.16))*4,-1,1)
		await frames(1)
		if absf(delta)<0.104 and absf(p.velocity.x)<0.61 and (i>20 or not jump) and p.is_on_floor(): break
	ctl.axis=0
	await frames(26)
	ctl.release("jump")
