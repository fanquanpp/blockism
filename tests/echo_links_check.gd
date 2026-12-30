extends "res://tests/resonance_check.gd"
const E = preload("res://scripts/journey/run_effects.gd")

func setup_room(id: int,pair: int) -> void:
	if g.running:
		g.to_title()
		await process_frame
	var xp = g.expedition
	xp.album.active = true
	g.session.start(g.session.Type.RELAY)
	xp.route.assign([id])
	xp.cursor = 0
	xp.phase = "home"
	xp.perks.clear()
	xp.effects.grant(E.PAIRS[pair][0])
	verify(not xp.linked(pair),"single echo is not a link")
	xp.effects.grant(E.PAIRS[pair][1])
	verify(xp.linked(pair),"link "+str(pair))
	xp.album.enter(xp)
	start = g.section.position.x
	failed = false
	await frames(20)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.echo_check_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.opening.finish()
	g.overlay.pause_on_blur = false
	await setup_room(7,E.Link.LONG_BRIDGE)
	await step("m7.1")
	await step("a")
	await frames(5)
	await step("a")
	verify(g.abilities.trails.size()>0 and g.abilities.trails.back().timer>9.8,"held line lasts ten seconds")
	await setup_room(9,E.Link.FLOATING_INK)
	await step("a")
	await frames(5)
	verify(g.abilities.trails.size()>0 and g.abilities.trails.front().timer>4.7,"ink steps last five seconds")
	await setup_room(2,E.Link.REVERSE)
	verify(actor.extra_flip and actor.spare_flip,"two flips available")
	actor._coyote = 0
	await button("jump")
	await frames(8)
	actor._swap_cd = 0
	await button("jump")
	verify(actor.extra_flip and not actor.spare_flip,"one flip left")
	actor._swap_cd = 0
	await button("jump")
	verify(not actor.extra_flip and not actor.spare_flip,"air flips exhausted")
	await setup_room(0,E.Link.DASH_RESET)
	await button("jump")
	await frames(7)
	actor.dash_ready = false
	actor.wind = false
	await button("jump")
	await frames(2)
	verify(actor.wind,"air jump restores wind")
	await setup_room(6,E.Link.LAUNCH)
	var red := g.roster.member(0)
	g.controls.press("jump","jump")
	var peak := 0.0
	for i in 80:
		await frames(1)
		peak = maxf(peak,red.velocity.y)
	g.controls.release("jump")
	verify(peak>6,"boost at rebound "+str(peak))
	await setup_room(10,E.Link.SPRING_TRAIL)
	var strip := g.abilities.platform(actor.position.x-0.5,0,1)
	strip.trail_color = 0
	strip.timer = 2
	g.abilities.trails.append(strip)
	await frames(4)
	g.controls.press("jump","jump")
	await frames(2)
	var enhanced := actor.velocity.y
	g.controls.release("jump")
	await setup_room(10,E.Link.SPRING_TRAIL)
	g.controls.press("jump","jump")
	await frames(2)
	verify(enhanced>actor.velocity.y*1.18,"trail boost "+str(enhanced)+" vs "+str(actor.velocity.y))
	verify(g.expedition.effects.triggers.size()==6,"all link events counted")
	g.to_title()
	verify(not g.expedition.linked(E.Link.SPRING_TRAIL),"no carryover")
	print("ECHO LINKS errors=",errors)
	quit(1 if errors else 0)
