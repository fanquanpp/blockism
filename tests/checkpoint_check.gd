extends "res://tests/traverse.gd"
var errors := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label+" "+g.settings.cfg.encode_to_text())

func reload_disk() -> void:
	g.settings.drain()
	g.queue_free()
	await process_frame
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()
	g.enter(23,false)
	actor.recall_to(g.section.position+Vector3(15,actor.def.height_units()/2+0.018,Player.PLANE_Z))
	await frames(85)
	await reload_disk()
	check(g.overlay.cable_hint().contains("召回全队"),"explain missed tether on reload")
	g.recall()
	check(g.overlay.cable_hint().contains("搭桥"),"recall restores tutorial")
	actor.recall_to(g.section.position+Vector3(7,actor.def.height_units()/2+0.018,Player.PLANE_Z))
	await frames(15)
	g.abilities.activate(actor)
	check(g.overlay.cable_hint().contains("换白"),"keep anchor")
	g.section.seal("A")
	check(g.overlay.cable_hint().is_empty(),"stop tutorial on success")
	g.enter(2,false)
	const Hud = preload("res://scripts/ui/gameplay_hud.gd")
	check(Hud.spring_hint(g).contains("踏板下方"),"stage the spring")
	var yellow := g.roster.member(1)
	yellow.position.x = g.section.position.x+9.8
	check(Hud.spring_hint(g).contains("换红"),"prompt handoff at platform")
	g.roster.switch_to(0)
	actor.rider_of = yellow
	check(Hud.spring_hint(g).contains("再跳一次"),"explain top jump")
	actor.rider_of = null
	g.section.seal("A")
	actor.recall_to(g.section.position+Vector3(6,actor.def.height_units()/2+0.018,Player.PLANE_Z))
	await frames(100)
	g.settings.drain()
	var disk := ConfigFile.new()
	check(disk.load(path)==OK and disk.get_value("resume","role",-1)==0,"background save without pausing")
	actor.recall_to(actor.position+Vector3(2,3,0))
	g.overlay.open("pause")
	await reload_disk()
	check(g.index==2 and actor.index==0 and absf(actor.position.x-g.section.position.x-6)<0.1,"resume last stable stance")
	check(g.section.opened("A") and not g.section.get_node("door_5").enabled and g.section.get_node("door_4").enabled,"resume latch")
	g.recall()
	check(not g.settings.cfg.has_section("resume"),"recall clears checkpoint")
	g.enter(0,false,true)
	await reload_disk()
	check(g.returning and actor.position.x>g.section.position.x+25,"reverse entrance")
	g.enter(0,false)
	g.wells.arrive(0,0)
	var spot := g.wells.landing(0,3)
	actor.recall_to(g.section.position+Vector3(spot.x,spot.y+actor.def.height_units()/2+0.018,Player.PLANE_Z))
	await frames(90)
	await reload_disk()
	check(g.wells.inside and absf(actor.position.y-g.section.position.y-spot.y)<1,"well floor")
	g.enter(0,false)
	g.settings.cfg.set_value("resume","role",0)
	g.settings.cfg.set_value("resume","floor","floor_1")
	g.settings.cfg.set_value("resume","offset",999.0)
	g.settings.commit()
	await reload_disk()
	check(not g.wells.inside and actor.position.distance_to(actor.spawn_pos)<0.01,"invalid floor fallback")
	g.recall()
	var ledge := g.wells.window_at
	actor.recall_to(g.section.position+Vector3(ledge.x,ledge.y+actor.def.height_units()/2+0.018,Player.PLANE_Z))
	await frames(60)
	g.overlay.open("pause")
	await reload_disk()
	check(absf(actor.position.y-g.section.position.y-ledge.y)<0.9,"upper gallery")
	g.to_title()
	g.overlay.open("book")
	g.overlay.guide.choose(3)
	g.overlay.guide.pick(4)
	g.overlay.trigger("apply_0")
	g.overlay.trigger("apply_2")
	for key in ["apply_3","apply_4","apply_5","apply_5"]:
		g.overlay.trigger(key)
	check(g.overlay.collection.sky==[1,1,2] and g.overlay.collection.hour()==12,"cover clock and independent moon preview")
	g.overlay.back()
	check(g.overlay.cover_act==4 and g.overlay.collection.choices[2]==4,"use visited background and music")
	check(g.expedition.use_slot(1),"new slot")
	check(g.overlay.cover_act==0 and g.overlay.collection.choices==[-1,-1,-1],"no leaked themes")
	check(g.overlay.collection.sky==[0,0,0],"isolated cover sky")
	g.settings.cfg.set_value("cover","palette",6)
	g.overlay.collection.refresh(g)
	check(g.overlay.cover_palette()==0,"reject unavailable slot palette")
	g.play()
	g.enter(3,false)
	g.to_title()
	check(g.expedition.use_slot(0) and g.settings.checkpoint()==0,"slot isolation")
	check(g.overlay.cover_act==4 and g.overlay.collection.choices==[4,-1,4],"persistent slot themes")
	check(g.overlay.collection.sky==[1,1,2],"persist sky")
	g.queue_free()
	await process_frame
	for slot in ["",".1",".profile"]:
		for ext in ["",".tmp",".bak",".bak.new"]:
			if FileAccess.file_exists(path+slot+ext):
				DirAccess.remove_absolute(path+slot+ext)
	print("CHECKPOINT ",errors," failures")
	quit(int(errors>0))
