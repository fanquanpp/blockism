extends "res://tests/workshop_check.gd"

func place(i:int,x:float,y:float=0.0) -> void:
	var p := g.players[i]
	p.recall_to(g.section.position+Vector3(x,y+p.def.height_units()/2+0.003,0))

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.duet_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.overlay.opening.finish()
	var d := g.duet
	var xp := g.expedition
	var ui = g.overlay
	var pairs := {}
	for r in d.Protocol.ROOMS.data:
		var ids:Array = r.cast.duplicate()
		ids.sort()
		pairs[str(ids)] = true
	check(pairs.size()>=10,"distinct duets")
	ui.trigger("workshop")
	ui.trigger("xp_pairs")
	for n in range(6,18):
		if n%6==0: ui.trigger("xp_next")
		ui.trigger("xp_room%d"%(n%6))
		await frames(8)
		check(d.active and d.index==n and d.last==n,"selection %d"%n)
		start = g.section.position.x
		var pads := g.chapter.pads
		var a := g.abilities
		var r := d.rules
		place(0,18.2)
		place(1,19.6)
		await frames(5)
		check(not d.finished,"closed exit %d"%n)
		g.recall()
		await frames(10)
		if "wall" in r:
			var p := g.roster.member(3)
			p.recall_to(g.section.position+Vector3(6.65,0.35,0))
			a.activate(p)
			await frames(5)
			a.activate(p)
			check(g.section.opened("B"),"wall")
		if "dash" in r:
			a.activate(g.roster.member(0))
			await frames(15)
		if "boost" in r:
			a.launch(g.players[1],g.players[0])
			await frames(72)
		if "ink" in r:
			place(1,7,2)
			await frames(3)
			a.activate(g.players[1])
			await frames(3)
		if "rope" in r or "knot" in r:
			place(0,pads[0].position.x+0.8)
			await frames(10)
			a.activate(g.players[0])
			await frames(6)
			if "fix" in r:
				place(1,7.2)
				await frames(5)
				a.activate(g.players[1])
		if "swing" in r:
			if "sky" in r:
				place(1,7.7)
				g.helpers.second.taps.jump=true
				await frames(65)
			place(0,6.85)
			await frames(6)
			a.activate(g.players[0])
			g.controls.axis=1
			await button("jump")
			await frames(9)
			if "double" in r: await button("jump")
			await frames(9)
			g.controls.axis=0
			a.activate(g.players[0])
			await frames(28)
		check(not g.section.opened("A"),"one cannot open %d"%n)
		for i in 2:
			var pad:CityPiece = pads[i]
			place(i,pad.position.x+0.8,pad.position.y)
			if g.players[i].index==2:
				var blue := g.players[i]
				blue.gravity_dir=-1
				blue.up_direction=Vector3.DOWN
				blue.position.y=6.499-blue.def.height_units()/2
		await frames(44)
		print(n," ",d.marks," ",g.section.circuits," ",pads[0].occupants," ",pads[1].occupants)
		check(g.section.opened("A"),"joint seal %d"%n)
		place(0,18.6)
		place(1,19.6)
		await frames(10)
		check(d.finished and xp.phase=="duet_end" and not d.record_room(g,n,1,0),"settlement %d"%n)
		if d.finished: ui.trigger("xp_pairs")
		else:
			g.to_title()
			xp.workshop.show(g,"pairs")
	check(not g.settings.cfg.has_section("chapter1"),"no story")
	xp.link.standard=true
	xp.launch(12345678,true)
	xp.ready_time=0
	xp.elapsed=12.3
	xp.pickup()
	xp.bonus=3000
	check(xp.standard and xp.milliseconds()==12300 and not xp.link.offer(0),"standard raw")
	for i in 8:
		xp.elapsed=12.3+i
		xp.advance()
	check(xp.phase=="result" and xp.score==19300 and xp.perks.is_empty() and xp.team_score()==0,"standard finish")
	g.to_title()
	xp.link.standard = false
	xp.launch(12345678,true)
	xp.link.host = true
	xp.handoffs.assign([1000,1000,1000,1000,1000,1000,1000,1000])
	xp.link.splits.assign([2000,2000,2000,2000,2000,2000,2000,2000])
	xp.link.end_remote = 16000
	xp.link.sent_aid = 1
	xp.link.incoming_aid = 1
	xp.finish()
	xp.settle_baton()
	check(xp.team_best==10000 and xp.ghost.read_record(g.settings.cfg,12345678,"standard")==19300,"separate team record")
	g.to_title()
	g.queue_free()
	await process_frame
	print("DUET pairs=",pairs.size()," errors=",errors)
	quit(errors)
