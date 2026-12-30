extends "res://tests/team_check.gd"

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.duetlan_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur=false
	g.overlay.opening.finish()
	var host := OS.get_cmdline_user_args()[0]=="host"
	var d := g.duet
	g.expedition.workshop.volume=2 if host else 0
	d.link.open(host,"127.0.0.1",5036)
	var until := Time.get_ticks_msec()+12000
	while not d.active and Time.get_ticks_msec()<until: await process_frame
	check(d.active and d.first==12,"volume handshake")
	if host and d.active:
		for n in range(12,18):
			await ticks(14)
			check(d.index==n,"room order")
			g.section.seal("A")
			for i in 2:
				var p := g.players[i]
				p.recall_to(g.section.position+Vector3(18.5+i,p.def.height_units()/2+0.002,0))
			await ticks(6)
	while not d.finished and Time.get_ticks_msec()<until: await process_frame
	check(d.receipts.size()==6 and g.expedition.phase=="duet_end","settled album")
	for row in d.receipts:
		check(g.expedition.workshop.record(g.settings.cfg,d.Protocol.ROOMS.data[row[0]])==row[1],"saved")
	print("receipts ",d.receipts)
	await create_timer(0.45).timeout
	g.to_title()
	g.queue_free()
	await process_frame
	print("ALBUM errors=",errors)
	quit(errors)
