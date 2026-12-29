extends "res://tests/traverse.gd"
const Net = preload("res://scripts/world/wells.gd")
var errors := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		print("FAIL ",msg," ",g.wells.hub," ",g.wells.port," ",actor.position-g.section.position)
		errors += 1

func at_port(i: int) -> void:
	var v := g.wells.landing(g.wells.district(),i)
	actor.recall_to(g.section.position+Vector3(v.x,v.y+actor.def.height_units()/2+0.018,0.5))
	await frames(12)
	check(g.wells.port==i,"port "+str(i))

func use() -> void:
	g.overlay.trigger("passage")
	await frames(12)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()
	var net := g.wells
	await frames(12)
	await at_port(Net.STREET)
	g.overlay.open("book")
	check(g.overlay.guide.page==FieldGuide.ITEMS.size(),"street opens the well diagram")
	g.overlay.back()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	g.overlay._input(key)
	key.pressed = false
	g.overlay._input(key)
	await frames(12)
	g.overlay.trigger("atlas")
	g.overlay.navigate(KEY_RIGHT)
	check(g.overlay.screen=="atlas" and g.overlay.travel.page==1,"map input")
	g.overlay.back()
	check(g.overlay.screen=="play","map back")
	check(net.hub==0 and net.port==0,"first street")
	check(not net.connected(net.latch(0)) and not net.met(1) and g.players.size()==1,"fresh")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	pad.pressed = true
	g.overlay._input(pad)
	pad.pressed = false
	g.overlay._input(pad)
	await frames(12)
	check(not net.inside and g.index==0,"pad exit")
	await at_port(Net.STREET)
	g.overlay.pad = false
	g.overlay.detected = true
	await process_frame
	await process_frame
	check(g.overlay.widgets.has("passage"),"touch prompt")
	if g.overlay.widgets.has("passage"):
		var tap := InputEventScreenTouch.new()
		tap.position = g.overlay.to_global(g.overlay.widgets["passage"].get_center())
		tap.pressed = true
		g.overlay._input(tap)
		tap.pressed = false
		g.overlay._input(tap)
		await frames(12)
		check(net.hub==0,"touch entry")
	g.overlay.detected = false
	await at_port(Net.NEXT)
	await use()
	check(net.hub==0,"locked near side")
	net.arrive(0,0)
	await frames(12)
	start = g.section.position.x
	for level in range(1,6):
		await step("m20")
		await step("j20")
		await step("j20")
		await step("m"+str(net.landing(0,level).x))
		check(not failed and net.port==level,"ascend "+str(level))
		if failed:
			break
	await at_port(4)
	await use()
	check(not net.inside and g.index==net.floor_id(0,4),"branch")
	check(not net.available(1,0),"protect first encounter")
	for role in range(1,6):
		g.enter(Main.itinerary()[Net.INTRO[role]],false)
	for n in range(1,18):
		net.arrive(n,Net.PREV)
		await frames(12)
		await use()
		check(net.hub==n-1 and net.connected(net.latch(n-1)) and net.port==Net.NEXT,"far unlock")
		await use()
		check(net.hub==n and net.port==Net.PREV,"shortcut return")
	for route in Net.LINKS:
		var n: int = route[0]
		var role: int = route[2]
		net.arrive(n,0)
		await frames(12)
		start = g.section.position.x
		failed = false
		check(g.roster.member(role)!=null and not net.connected(net.wing_key(n)),"partner")
		g.roster.switch_to(role)
		match role:
			1:
				await step("m10")
				await step("h")
				await step("0")
				await step("m12")
				await step("j10")
			2:
				await step("m9.5")
				await step("flip")
				await step("flip")
			3:
				await step("a")
				await step("m7")
				await step("a")
			4:
				await step("a")
				await step("d8")
			5:
				await step("a")
				await step("a")
		await frames(10)
		check(net.connected(net.wing_key(n)),"ability "+str(role))
		await at_port(Net.WEST)
		await use()
		check(net.hub==route[1],"west route")
		await use()
		check(net.hub==n,"west return")
	g.settings.drain()
	var disk := ConfigFile.new()
	check(SettingsManager.Save.read(disk,path) and disk.get_value("wells","at",false)==Vector2i(15,6),"saved location")
	g.to_title()
	g.play()
	await frames(12)
	check(net.hub==15 and net.port==Net.WEST,"resume")
	g.recall()
	check(not net.inside and not g.settings.cfg.has_section_key("wells","at"),"recall")
	for row in Net.WINDOWS:
		var rank := int(Main.Chapters.data[row[0]].rank)
		g.enter(row[2],false)
		await frames(10)
		check(not net.window_ready(),"locked skylight below")
		net.arrive(rank/6,rank%6)
		await frames(12)
		await use()
		check(net.guest==row[3] and g.roster.member(row[3])!=null,"return with guest")
		if row[0]==0:
			g.to_title()
			g.play()
			await frames(12)
			check(net.guest==1,"restore guest")
			start = g.section.position.x
			failed = false
			for token in "0 m7 j10.5 m12 d13.3 d16.35 d19.8".split(" "):
				await step(token)
			check(not failed,"roof exploration from entry")
		else:
			var v := net.window_at
			actor.recall_to(g.section.position+Vector3(v.x,v.y+actor.def.height_units()/2+0.018,0.5))
		await frames(12)
		check(net.port==Net.WINDOW and net.window_ready(),"upper skylight")
		await use()
		check(g.index==row[2] and net.port==Net.WINDOW and net.connected(net.window_key(row)),"descend")
		await use()
		check(g.index==row[0] and net.port==Net.WINDOW and actor.is_on_floor(),"return above")
	for rank in Main.itinerary().size():
		var id := Main.itinerary()[rank]
		g.enter(id,false)
		await at_port(Net.STREET)
		await use()
		check(net.hub==rank/6 and net.port==rank%6,"street to landing "+str(rank))
		await use()
		check(g.index==id and not net.inside,"landing to street "+str(rank))
	g.to_title()
	check(g.expedition.use_slot(1),"switch slot")
	g.play()
	await frames(12)
	check(not net.met(1) and not net.connected(net.latch(0)) and not net.visited(0),"fresh slot isolated")
	g.to_title()
	check(g.expedition.use_slot(2),"legacy slot")
	g.settings.advance(23)
	g.play()
	await frames(12)
	check(net.met(5) and not net.barred(76) and not net.connected(net.latch(0)),"legacy progress")
	g.to_title()
	check(g.expedition.use_slot(0),"restore slot")
	g.play()
	await frames(12)
	check(net.connected(net.latch(0)) and net.connected(net.wing_key(0)) and net.connected("roof_0"),"restored links")
	g.to_title()
	g.queue_free()
	await process_frame
	for suffix in ["",".1",".2",".profile"]:
		for ext in ["",".tmp",".bak",".bak.new"]:
			if FileAccess.file_exists(path+suffix+ext):
				DirAccess.remove_absolute(path+suffix+ext)
	print("WELLS ",errors," failures")
	quit(1 if errors else 0)
