extends RefCounted
## One fixed tick owns both seats. Capture undo before abilities and sample
## contacts in authored order. A room change invalidates the remaining phase.
func prepare(g: Main, dt: float) -> bool:
	for mate in g.players:
		mate.advance_life(dt)
		mate.run.tick(dt)
		if not mate.dying:
			mate.run.record(mate.position)
	g.helpers.tick(dt)
	if g.controls.take("recall"):
		g.recall()
		return false
	for i in Geometries.PATHS.size():
		if g.controls.take("slot" + str(i)):
			g.roster.switch_to(i)
	if g.controls.take("next"):
		g.roster.rotate(1)
	elif g.controls.take("prev"):
		g.roster.rotate(-1)
	g.controls.take("sprint") # Only a press on the swap tick belongs to the new actor.
	g.abilities.tick(dt)
	# Collision data belongs to the previous move_and_slide. All seats consume
	# the same contact generation. Circuit changes apply before the next move.
	g.devices.step(dt)
	if g.expedition.active:
		g.expedition.observe()
	return true

func integrate(g: Main, dt: float, epoch: int) -> void:
	for actor in g.players:
		if g.arrival!=epoch or not g.running or g.duet.guest: return
		if actor.life in [Player.Life.ACTIVE,Player.Life.REVIVING]:
			actor.simulate(dt)
