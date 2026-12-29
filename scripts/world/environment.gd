extends RefCounted
## All mutable exposure, contacts and phase stay on the room pieces.
const RULES = preload("res://data/environment.json")
const Effects = preload("res://scripts/journey/run_effects.gd")

static func duty(game: Main) -> float:
	return RULES.data.timed.slow_on if game.expedition.has(Effects.Id.SLOW_TIME) else RULES.data.timed.on

static func zones_for(p: Player, zones: Array, margin: float) -> bool:
	p.forced_phase = false
	p.skiing = false
	var fog := false
	for zone in zones:
		match zone.kind:
			"grey":
				if zone.inside(p): p.forced_phase = true
			"ice":
				if zone.touches(p): p.skiing = true
			"veil":
				if p.is_active and zone.inside(p,margin): fog = true
	return fog

static func refill(last: Dictionary, now: float, actor: int) -> float:
	var seconds: float = RULES.data.bellows.recharge
	if not last.has(actor) or seconds<=0: return 1.0
	return clampf((now-float(last[actor]))/seconds,0,1)

static func launch(last: Dictionary, now: float, actor: int, held: bool) -> bool:
	if held or refill(last,now,actor)<1.0: return false
	last[actor] = now
	return true

static func scan(game: Main, item: CityPiece, dt: float) -> void:
	var before := item.occupants
	var stage := int(item.timer*RULES.data.eye.beats)
	item.timer = 0
	item.occupants = 0
	if item.lit or game.section.opened(item.circuit):
		item.exposure.clear()
		return
	item.progress = sin(game.clock*TAU/item.period)
	var gain := dt*(float(RULES.data.eye.slow_gain) if game.expedition.has(Effects.Id.SLOW_TIME) else 1.0)
	for p in game.players:
		var elapsed: float = item.exposure.get(p.index,0.0)
		if p.dying:
			item.exposure.erase(p.index)
			continue
		if not p.hidden_body() and not p.locked() and (item.pigment<0 or item.pigment==p.index) and item.illuminated(p):
			item.occupants |= 1 << p.index
			elapsed += gain
			if elapsed > RULES.data.eye.lock:
				p.die()
				elapsed = 0
		else:
			elapsed = maxf(0,elapsed-dt*float(RULES.data.eye.decay))
		item.exposure[p.index] = elapsed
		item.timer = maxf(item.timer,elapsed)
	if item.occupants and (not before or int(item.timer*RULES.data.eye.beats)>stage):
		game.sound.play("lamp",item.midpoint().x,-15.0+item.timer*7,0.8+item.timer)

static func update_device(game: Main, item: CityPiece, dt: float) -> void:
	var t := game.clock
	var period := item.period
	var angle := t * TAU / period
	match item.kind:
		"mover":
			if item.circuit != "":
				item.progress = move_toward(item.progress, 1 if game.section.opened(item.circuit) else 0, dt / period)
			else:
				item.progress = 0.5 - 0.5 * cos(angle)
			item.position = item.base + Vector3(item.travel.x,item.travel.y,0) * item.progress
		"timed":
			item.progress = fposmod(t + item.order * float(RULES.data.timed.stagger),period) / period
			item.set_solid(item.progress < duty(game))
		"trace","cinder":
			item.timer = maxf(0,item.timer - dt)
			if not item.lit and item.timer <= 0 and not item.occupants:
				item.set_solid(false)
