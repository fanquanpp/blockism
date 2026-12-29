class_name Mechanisms
extends RefCounted
const Effects = preload("res://scripts/journey/run_effects.gd")

# Contacts accumulate during one physics generation, before any door moves.
class Signals:
	var pulses := {}
	var pairs := {}
	var power := {}

	func pulse(item: CityPiece) -> void:
		if item.circuit: pulses[item.circuit] = true

	func require_contact(item: CityPiece, hit: bool) -> void:
		pairs[item.circuit] = hit and pairs.get(item.circuit,true)

	func supply(item: CityPiece, hit: bool) -> void:
		power[item.circuit] = hit or power.get(item.circuit,false)

	func commit(section: CitySection, returning: bool) -> void:
		section.resolve_circuits(power,pairs,returning,pulses)
		pulses.clear()
		pairs.clear()
		power.clear()

var signals := Signals.new()
var game: Main
# Temporary footholds are per body and per section. Never persist into a new cast.
var footholds := {}
var sequence := {}
var patrols: Array[CityPiece] = []
# Each bellows recharges independently for each companion.
var launch_times := {}
var fold_guard := {}
var lights := 0
var caught := false
var insight := false
var veiled := false

func reset() -> void:
	veiled = false
	patrols.clear()
	footholds.clear()
	sequence.clear()
	launch_times.clear()
	fold_guard.clear()
	caught = false
	lights = 0

func step(dt: float) -> void:
	var section := game.section
	patrols.clear()
	insight = game.expedition.has(Effects.Id.INSIGHT)
	var veil_margin := 0.12 if veiled else 0.0
	veiled = false
	for p in game.players:
		if p.dying:
			continue
		if p.position.y < -4.6 or p.position.y > section.upper_limit:
			p.die()
			continue
		if p.position.x < section.position.x - 1.8:
			p.position.x = section.position.x - 1.8
			p.velocity.x = maxf(p.velocity.x, 0)
		p.forced_phase = false
		p.skiing = false
		for zone in section.zones:
			match zone.kind:
				"grey":
					if zone.inside(p):
						p.forced_phase = true
				"ice":
					if zone.touches(p):
						p.skiing = true
				"veil":
					if p.is_active and zone.inside(p,veil_margin):
						veiled = not game.expedition.has(Effects.Id.INSIGHT)
		game.abilities.resolve_phase(p)
		# On flat seams allow a reversal through the waiting formation.
		# Keep jumping onto a companion and stacking elsewhere unchanged.
		if game.players.size()>1 and not game.expedition.active:
			var x := p.position.x-section.position.x
			var axis := game.controls.move_axis()
			var leaving := (x<2.2 and axis<0 and game.previous_strip()>=0) or (x>section.length-2.2 and axis>0 and game.returning)
			for mate in game.players:
				if mate==p:
					continue
				var overlap := absf(p.position.x-mate.position.x)<(p.extent.x+mate.extent.x)*0.5+0.02
				var passing := p.is_active and leaving and p.is_on_floor() and mate.is_on_floor() and not p.rider_of and not mate.rider_of
				p.set_passage(mate,passing or (overlap and p.passages.has(mate)))
		if p.is_active and p.is_on_floor() and not p.rider_of and not p.hidden_body() and p.gravity_dir>0 and not p.settling:
			remember(p)
		if p.index == 3 and p.hidden_body():
			insight = true
		if p.rider_of and (p.rider_of.dying or p.rider_of.collision_layer == 0):
			p.rider_of = null
	for item in section.pieces:
		if item.kind in CityPiece.Catalog.GROUPED:
			update_fold(item)
			continue
		if item.kind=="eye":
			scan(item,dt)
			if item.timer>0:
				patrols.append(item)
			continue
		var before := item.occupants
		item.occupants = 0
		for p in game.players:
			if p.dying:
				continue
			item.update_passage(p)
			if item.kind=="negative" and p.index==item.pigment and p.hidden_body() and item.touches(p):
				item.occupants |= 1 << p.index
				if p.outlined>0:
					signals.pulse(item)
			if p.hidden_body() or p.locked() or (item.pigment >= 0 and p.index != item.pigment):
				continue
			var contact := item.touches(p)
			if item.kind in ["mark","gravity"]:
				contact = item.inside(p,1.15 if item.kind=="mark" and game.expedition.has(Effects.Id.MAGNET) else 0.0)
			if item.kind=="fold" and p.is_active and p.gravity_dir>0:
				var exit := item.midpoint()+Vector3(item.travel.x,item.travel.y,0)
				var feet := p.position-Vector3.UP*p.def.height_units()*0.5
				var at_exit := absf(feet.x-exit.x)<=item.width/2 and absf(feet.y-exit.y)<0.06 and p.is_on_floor()
				if fold_guard.get(p)==item:
					if absf(feet.x-exit.x)>item.width/2+0.4 and absf(feet.x-item.midpoint().x)>item.width/2+0.4:
						fold_guard.erase(p)
					continue
				if at_exit and not game.expedition.active and game.controls.move_axis() < -0.1 and (not item.circuit or section.opened(item.circuit)):
					fold_to(p,item,item.midpoint())
					continue
			if not contact:
				continue
			var bit := 1 << p.index
			item.occupants |= bit
			match item.kind:
				"fold":
					if not p.is_active or p.gravity_dir<0 or (item.circuit and not section.opened(item.circuit)):
						continue
					fold_to(p,item,item.midpoint()+Vector3(item.travel.x,item.travel.y,0))
				"speed":
					if not p.speed_buffed or not (before & bit):
						p.apply_speed_gate()
				"mark":
					if game.expedition.active:
						if not game.expedition.seals.has(game.index):
							item.sparked = game.city_time
						game.expedition.pickup()
						continue
					var key := str(game.index)
					if not game.settings.cfg.has_section_key("marks", key):
						item.sparked = game.city_time
						game.settings.cfg.set_value("marks",key,true)
						game.settings.save_progress()
						Sfx.play("arrive")
						game.toast("拾到刻印  ·  " + game.title_text())
				"keys":
					if before==0 and item.occupants==bit: key_edge(item)
				"trace":
					if p.index == 4 and item.enabled and not item.lit:
						item.lit = true
						signals.pulse(item)
						Sfx.play("paper")
				"gravity":
					if p.gravity_dir>0:
						item.occupants &= ~bit
					elif item.order==0:
						signals.pulse(item)
				"cinder":
					if item.enabled and not item.lit:
						signals.pulse(item)
						game.sound.play("flutter",item.midpoint().x,-16)
				"pad","pigment":
					if item.order == 0:
						signals.pulse(item)
				"ice":
					if before == 0 and item.occupants==bit:
						Sfx.play("ski",-8)
		if item.kind == "keys" or (item.kind in ["pad","gravity"] and item.order>0):
			var hit := item.lit if item.kind == "keys" else item.occupants > 0
			signals.require_contact(item,hit)
		if item.occupants and not before and item.kind in ["speed","pad","ice","gravity","negative","pigment"]:
			item.sparked = game.city_time
		update_device(item,dt)
	signals.commit(section,game.returning)

func key_edge(item: CityPiece) -> void:
	Sfx.play_note(item.note, true, 0.67)
	var expected: int = sequence.get(item.circuit, 0) + 1
	if item.order == expected:
		item.sparked = game.city_time
		sequence[item.circuit] = expected
		item.lit = true
	elif not item.lit and item.order>expected:
		game.toast("先去点亮第 %d 枚琴砖" % expected)

func fold_to(p: Player, item: CityPiece, base: Vector3) -> void:
	if game.abilities.owner==p:
		game.abilities.unbind()
	fold_guard[p] = item
	p.recall_to(base+Vector3.UP*(p.def.height_units()/2+0.02))
	item.sparked = game.city_time
	game.follow.reset()
	Sfx.play("arrive",-5)

func update_fold(item: CityPiece) -> void:
	var count := 0
	var before := item.occupants
	item.occupants=0
	for p in game.players:
		if p.dying:
			continue
		if item.pigment>=0 and item.pigment!=p.index:
			continue
		if item.kind=="ghost":
			if p.hidden_body() and item.inside(p):
				item.occupants |= 1<<p.index
				signals.pulse(item)
			continue
		if p.hidden_body() or p.locked():
			continue
		var base := p
		var touch := item.touches(p)
		match item.kind:
			"stamp":
				touch = p.rider_of!=null and item.touches(p.rider_of)
			"scale":
				for depth in 2:
					if base.rider_of==null:
						break
					base=base.rider_of
				touch=item.touches(base)
			"chime": touch=item.inside(p)
		if not touch:
			continue
		item.occupants |= 1<<p.index
		count+=1
		match item.kind:
			"stamp": signals.pulse(item)
			"chime":
				if not item.lit:
					item.lit=true
					item.sparked=game.city_time
					Sfx.play_note(item.note,true,0.53)
			"bellows":
				if not launch_times.has(item):
					launch_times[item] = {}
				var last: Dictionary = launch_times[item]
				if not (before & (1 << p.index)) and game.city_time-last.get(p.index,-2.0)>1.6:
					last[p.index] = game.city_time
					item.lit=true
					item.sparked=game.city_time
					p.velocity.y=GeometryDef.jump_v_for(item.travel.y if item.travel.y>0 else 5.0)*p.gravity_dir/Geometries.UNIT_PX
					p.spring_jump = true
					p.rider_of = null
					signals.pulse(item)
					game.sound.play("rush",p.position.x,-9)
					PlayerCosmetics.air_burst(p)
	if item.kind in ["relay","scale","stamp"] and item.occupants & ~before:
		item.sparked = game.city_time
	match item.kind:
		"chime": signals.require_contact(item,item.lit)
		"scale":
			item.progress = count/float(maxi(2,item.order))
			if count>=maxi(2,item.order):
				signals.pulse(item)
			elif count>0 and before!=item.occupants:
				Sfx.play("key_press",-5)
		"relay": signals.supply(item,count>0)

func scan(item: CityPiece, dt: float) -> void:
	var before := item.occupants
	var stage := int(item.timer*5)
	item.timer = 0
	item.occupants = 0
	if item.lit or game.section.opened(item.circuit):
		item.exposure.clear()
		return
	item.progress = sin(game.clock*TAU/item.period)
	var gain := dt*(0.55 if game.expedition.has(Effects.Id.SLOW_TIME) else 1.0)
	for p in game.players:
		var elapsed: float = item.exposure.get(p.index,0.0)
		if p.dying:
			item.exposure.erase(p.index)
			continue
		if not p.hidden_body() and not p.locked() and (item.pigment<0 or item.pigment==p.index) and item.illuminated(p):
			item.occupants |= 1 << p.index
			elapsed += gain
			if elapsed > CityPiece.LOCK_TIME:
				p.die()
				elapsed = 0
		else:
			elapsed = maxf(0,elapsed-dt*2)
		item.exposure[p.index] = elapsed
		item.timer = maxf(item.timer,elapsed)
	if item.occupants and (not before or int(item.timer*5)>stage):
		game.sound.play("lamp",item.midpoint().x,-15.0+item.timer*7,0.8+item.timer)

func update_device(item: CityPiece, dt: float) -> void:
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
			item.progress = fposmod(t + item.order * 0.5,period) / period
			item.set_solid(item.progress < (0.85 if game.expedition.has(Effects.Id.SLOW_TIME) else 0.7))
		"trace","cinder":
			item.timer = maxf(0,item.timer - dt)
			if not item.lit and item.timer <= 0 and not item.occupants:
				item.set_solid(false)
		"catch":
			if item.lit or item.order!=lights+1:
				return
			item.timer += dt
			var hang := 1.15 if lights==0 else 0.82
			item.progress = clampf((item.timer-hang)/1.8,0,1)
			var target := item.catch_center()
			for p in game.players:
				if not item.catches(p):
					continue
				lights += 1
				item.lit = true
				item.sparked = game.city_time
				game.sound.play("flutter",target.x,-15)
				Sfx.play("arrive",-5,0.87+lights*0.08)
				if lights==3:
					caught = true
					game.section.seal(item.circuit)
					game.captions.post(game.story_line(32),Main.Track.Kind.STORY)
				break
			if item.timer>=hang+2.22:
				item.timer = 0
				item.progress = 0

func remember(p: Player) -> void:
	if p.position.x-game.section.position.x < 5 or p.position.y>4.65 or p.velocity.y>0.06:
		return
	var prev: Vector3 = footholds.get(p,p.spawn_pos)
	var direction := -1 if game.returning else 1
	if (p.position.x-prev.x)*direction < 3.8:
		return
	for piece: CityPiece in game.section.by_kind.get("floor",[]):
		if not piece.touches(p):
			continue
		var x := p.position.x-piece.global_position.x
		if minf(x,piece.width-x) < 0.74:
			continue
		if safe_for(p,p.position):
			footholds[p] = p.position
			piece.sparked = game.city_time
		return

func safe_for(p: Player, pos: Vector3, local_height := false) -> bool:
	for item in game.section.pieces:
		var d := pos-item.global_position
		if item.kind=="eye" and not item.lit and absf(pos.x-item.midpoint().x) <= item.width/2+absf(item.travel.x)+0.8:
			return false
		if local_height and item.kind!="eye" and (d.y < -item.height-0.8 or d.y>item.height+1.4):
			continue
		if d.x< -0.75 or d.x>item.width+0.75:
			continue
		if item.kind in ["wall","door"] and not item.enabled:
			continue
		if item.kind in ["wall","door","fold","speed","grey","pad","water","ice","veil","bellows","relay","scale","stamp"]:
			return false
	for mate in game.players:
		if mate!=p and absf(mate.position.x-pos.x)<0.76 and absf(mate.position.y-pos.y)<1.4:
			return false
	return true

func respawn_for(p: Player) -> Vector3:
	if footholds.has(p):
		var saved: Vector3 = footholds[p]
		if safe_for(p,saved):
			return saved
		# Never advance past a gate. Look backwards along this exact floor only.
		for slab in game.section.pieces:
			if slab.kind!="floor" or not slab.enabled:
				continue
			var d := saved-slab.global_position
			if d.x<0 or d.x>slab.width or absf(d.y-p.def.height_units()*0.5)>0.055:
				continue
			for distance in [1.12,1.72,2.32]:
				if d.x-distance<0.74:
					break
				var candidate: Vector3 = saved-Vector3.RIGHT*distance
				if safe_for(p,candidate):
					return candidate
			break
	var occupied := false
	for mate in game.players:
		var gap := (mate.def.size.x+p.def.size.x)*0.005+0.04
		if mate!=p and not mate.dying and absf(mate.position.x-p.spawn_pos.x)<gap and absf(mate.position.y-p.spawn_pos.y)<1.4:
			occupied = true
			break
	if occupied:
		for n in [1,2,3,-1,-2,4]:
			var pos := p.spawn_pos+Vector3(n*0.9,0,0)
			if pos.x<game.section.position.x+0.29 or not safe_for(p,pos):
				continue
			for slab in game.section.pieces:
				var dx := pos.x-slab.global_position.x
				if slab.kind=="floor" and dx>0.29 and dx<slab.width-0.29 and absf(slab.position.y)<0.04:
					return pos
	return p.spawn_pos
