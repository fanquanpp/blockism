extends SceneTree
var g: Main
var errors := 0
var flags: PackedStringArray
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,label: String) -> void:
	if not ok:
		errors+=1
		push_error(label)

func ticks(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	flags = OS.get_cmdline_user_args()
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.pair_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.overlay.opening.finish()
	var ui = g.overlay
	ui.trigger("expedition")
	ui.trigger("xp_network")
	if flags.is_empty():
		ui.trigger("xp_pair_local")
		await ticks(6)
		check(g.duet.active and g.duet.local,"local co-op")
		for n in 6:
			check(g.duet.index==n,"room "+str(n))
			if g.duet.index!=n: break
			var origin := g.section.position
			check(g.players.size()==2 and g.helpers.partner==g.players[1],"two roles")
			if n in [2,4]:
				var violet := g.roster.member(3)
				violet.recall_to(origin+Vector3(6.65,0.35,0))
				g.abilities.activate(violet)
				await ticks(5)
				check(g.section.opened("B"),"phase opens the partner wall")
				g.abilities.activate(violet)
			for i in 2:
				var p := g.players[i]
				var pad: CityPiece = g.chapter.pads[i]
				var y := pad.position.y+p.def.height_units()*0.5+0.002
				if p.index==2: y = 6.5-p.def.height_units()*0.5-0.002
				p.recall_to(origin+Vector3(pad.position.x+pad.width/2,y,0))
				if p.index==2:
					p.gravity_dir = -1
					p.up_direction = Vector3.DOWN
				if n==5 and i==0:
					g.abilities.activate(p)
					for part in g.section.pieces:
						if part.kind=="trace": check(part.enabled,"White drew the bridge")
				if i==0:
					await ticks(38)
					check(not g.section.opened("A"),"one player cannot open")
			await ticks(40)
			check(g.section.opened("A"),"pair opens bridge "+str(n))
			for i in 2:
				var p := g.players[i]
				p.recall_to(origin+Vector3(18.6+i,0.001+p.def.height_units()/2,0))
			await ticks(9)
		check(g.duet.finished,"finish")
		g.to_title()
		check(not g.settings.cfg.has_section("chapter1"),"independent of story")
	else:
		var host := flags[0]=="host"
		var phone := "phone" in flags
		var link = g.duet.link
		link.open(host,"127.0.0.1",5832)
		var until := Time.get_ticks_msec()+(175000 if phone else 13000)
		while not g.duet.active and Time.get_ticks_msec()<until:
			await process_frame
		check(g.duet.active,"connect")
		if g.duet.active:
			print("CONNECTED ",flags)
			# Press before the first snapshot. The acknowledgement already opened the room.
			var entered := g.arrival
			var p := g.roster.leader()
			var at := p.position.x
			var goal := g.section.position.x+(4.8 if host else 10.35)
			g.controls.press("key.test","right")
			for step in (3600 if phone else 165):
				if p.position.x>=goal-0.15: break
				await physics_frame
			g.controls.release("key.test")
			check(p.position.x>at+2,"movement")
			check(g.arrival==entered,"initial snapshot must not rebuild the room")
			if phone:
				var last := -1
				while Time.get_ticks_msec()<until and link.ready and g.duet.index==0:
					var current := roundi(10*(g.players[1].position.x-g.section.position.x))
					if current!=last:
						print("PHONE x10=",current," y=",g.players[1].position.y," charge=",g.duet.charge)
						last = current
					if g.section.opened("A"): break
					await process_frame
			await ticks(135 if host else 85)
			if not g.section:
				quit(1)
				return
			check(g.section.opened("A"),"pair unlock")
			print("BRIDGE ",g.section.opened("A")," ",g.players[0].position," ",g.players[1].position)
			await ticks(200 if phone else 100)
			g.to_title()
	g.queue_free()
	await process_frame
	print("TEAM errors=",errors)
	quit(errors)
