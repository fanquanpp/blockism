class_name Mechanisms
extends RefCounted

var game: Main
# Temporary footholds are per body and per section. Never persist into a new cast.
var footholds := {}
var sequence := {}
var patrols: Array[CityPiece] = []
# Each bellows recharges independently for each companion.
var launch_times := {}
var lights := 0
var caught := false
var insight := false
var veiled := false

func reset() -> void:
	patrols.clear()
	footholds.clear()
	sequence.clear()
	launch_times.clear()
	caught = false
	lights = 0

func step(dt: float) -> void:
	var section := game.section
	patrols.clear()
	insight = game.expedition.has(5)
	veiled = false
	for p in game.players:
		if p.dying:
			continue
		if p.position.y < -4.6 or p.position.y > 10.8:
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
					if p.is_active and zone.inside(p):
						veiled = not game.expedition.has(5)
		game.abilities.resolve_phase(p)
		if p.is_active and p.is_on_floor() and not p.rider_of and not p.hidden_body() and p.gravity_dir>0 and not p.settling:
			remember(p)
		if p.index == 3 and p.hidden_body():
			insight = true
		if p.rider_of and (p.rider_of.dying or p.rider_of.collision_layer == 0):
			p.rider_of = null
	var pairs := {}
	var power := {}
	for item in section.pieces:
		if item.kind in ["chime","scale","bellows","stamp","relay","ghost"]:
			update_fold(item,pairs,power)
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
					section.seal(item.circuit)
			if p.hidden_body() or p.locked() or (item.pigment >= 0 and p.index != item.pigment):
				continue
			var contact := item.touches(p)
			if item.kind in ["mark","gravity"]:
				contact = item.inside(p,1.15 if item.kind=="mark" and game.expedition.has(6) else 0.0)
			if not contact:
				continue
			var bit := 1 << p.index
			item.occupants |= bit
			match item.kind:
				"fold":
					if not p.is_active or p.gravity_dir<0 or (item.circuit and not section.opened(item.circuit)):
						continue
					var dst := item.midpoint()+Vector3(item.travel.x,item.travel.y+p.def.height_units()/2+0.02,0)
					if game.abilities.owner==p:
						game.abilities.unbind()
					p.recall_to(dst)
					p.reset_physics_interpolation()
					item.sparked = game.city_time
					game.follow.reset()
					game.trail.clear()
					Sfx.play("arrive",-5)
				"speed":
					if not p.speed_buffed or not (before & bit):
						p.apply_speed_gate()
				"mark":
					if game.expedition.active:
						game.expedition.pickup()
						continue
					var key := str(game.index)
					if not game.settings.cfg.has_section_key("marks", key):
						game.settings.cfg.set_value("marks",key,true)
						game.settings.save_progress()
						Sfx.play("arrive")
						game.toast("拾到刻印  ·  " + game.title_text())
				"keys":
					if before == 0:
						Sfx.play_note(item.note, true, 0.67)
						var expected: int = sequence.get(item.circuit, 0) + 1
						if item.order == expected:
							item.sparked = game.city_time
							sequence[item.circuit] = expected
							item.lit = true
						elif not item.lit and item.order>expected:
							game.toast("先去点亮第 %d 枚琴砖" % expected)
				"trace":
					if p.index == 4 and item.enabled and not item.lit:
						item.lit = true
						section.seal(item.circuit)
						Sfx.play("paper")
				"gravity":
					if p.gravity_dir>0:
						item.occupants &= ~bit
					elif item.order==0:
						section.seal(item.circuit)
				"cinder":
					if item.enabled and not item.lit:
						section.seal(item.circuit)
						game.sound.play("flutter",item.midpoint().x,-16)
				"pad","pigment":
					if item.order == 0:
						section.seal(item.circuit)
				"ice":
					if before == 0:
						Sfx.play("ski",-8)
		if item.kind == "keys" or (item.kind in ["pad","gravity"] and item.order>0):
			var hit := item.lit if item.kind == "keys" else item.occupants > 0
			pairs[item.circuit] = hit and pairs.get(item.circuit,true)
		update_device(item,dt)
	for circuit in power:
		if section.opened(circuit)!=power[circuit]:
			if power[circuit]:
				section.seal(circuit)
			else:
				section.circuits.erase(circuit)
				for device in section.pieces:
					if device.circuit==circuit:
						device.lit=false
						if device.kind=="lift":
							device.set_solid(false)
				Sfx.play("bridge_off",-5)
	for id in pairs:
		if pairs[id]:
			section.seal(id)

func update_fold(item: CityPiece, pairs: Dictionary, power: Dictionary) -> void:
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
				game.section.seal(item.circuit)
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
			"stamp": game.section.seal(item.circuit)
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
					game.section.seal(item.circuit)
					game.sound.play("rush",p.position.x,-9)
					PlayerCosmetics.air_burst(p)
	match item.kind:
		"chime": pairs[item.circuit] = item.lit and pairs.get(item.circuit,true)
		"scale":
			item.progress = count/float(maxi(2,item.order))
			if count>=maxi(2,item.order):
				game.section.seal(item.circuit)
			elif count>0 and before!=item.occupants:
				Sfx.play("key_press",-5)
		"relay": power[item.circuit] = count>0 or power.get(item.circuit,false)

func scan(item: CityPiece, dt: float) -> void:
	var before := item.occupants
	var stage := int(item.timer*5)
	item.timer = 0
	item.occupants = 0
	if item.lit or game.section.opened(item.circuit):
		item.exposure.clear()
		return
	item.progress = sin(game.clock*TAU/item.period)
	var gain := dt*(0.55 if game.expedition.has(2) else 1.0)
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
			item.set_solid(item.progress < (0.85 if game.expedition.has(2) else 0.7))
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
			var target := item.midpoint()
			target.y += 1.02+4.8*(1.0-item.progress*item.progress)
			for p in game.players:
				if p.index!=1 or p.dying or p.hidden_body() or p.gravity_dir<0:
					continue
				if absf(p.position.x-target.x)>0.75 or absf(p.position.y+p.def.height_units()/2-target.y)>0.28 or item.progress<0.62:
					continue
				lights += 1
				item.lit = true
				item.sparked = game.city_time
				game.sound.play("flutter",target.x,-15)
				Sfx.play("arrive",-5,0.87+lights*0.08)
				if lights==3:
					caught = true
					game.section.seal(item.circuit)
					game.toast("这一次，下面有人。")
				break
			if item.timer>=hang+2.22:
				item.timer = 0
				item.progress = 0

func remember(p: Player) -> void:
	if p.position.x-game.section.position.x < 5 or p.position.y>4.65 or p.velocity.y>0.06:
		return
	var prev: Vector3 = footholds.get(p,p.spawn_pos)
	if prev.x+3.8 > p.position.x:
		return
	for piece in game.section.pieces:
		if piece.kind!="floor" or not piece.touches(p):
			continue
		var x := p.position.x-piece.global_position.x
		if minf(x,piece.width-x) < 0.74:
			continue
		if safe_for(p,p.position):
			footholds[p] = p.position
			piece.sparked = game.city_time
		return

func safe_for(p: Player, pos: Vector3) -> bool:
	for item in game.section.pieces:
		var d := pos-item.global_position
		if item.kind=="eye" and not item.lit and absf(pos.x-item.midpoint().x) <= item.width/2+absf(item.travel.x)+0.8:
			return false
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
