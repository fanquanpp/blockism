class_name Abilities
extends RefCounted
## Abilities change the very same bodies and platforms that handle locomotion.
var game: Main
var anchor: CityPiece
var owner: Player
var line: CityPiece
func reach() -> float:
	return 10.0 if game.expedition.has(4) else 8.0

func brush() -> float:
	return 6.0 if game.expedition.has(7) else 4.0

var radius := 0.0
var chorus := 0.0
var still_water := false
var trails: Array[CityPiece] = []
var last_trail := -100.0

func reset() -> void:
	unbind()
	for piece in trails:
		release_piece(piece)
	trails.clear()
	still_water = false
	chorus = 0
	last_trail = -100

func tick(dt: float) -> void:
	chorus = maxf(0, chorus - dt)
	if owner and (owner.dying or anchor.midpoint().distance_to(owner.position) > reach()+0.4):
		unbind()
	if line:
		# Both endpoints are projected onto the same horizontal paper strip.
		var end := anchor.midpoint().x
		var span := absf(end-owner.position.x)
		var origin := minf(end,owner.position.x)
		if absf(line.width-span)>0.001 or absf(line.position.x-origin)>0.001:
			line.position.x = origin
			line.width = maxf(0.01,span)
			var shape := line.collider.get_child(0) as CollisionShape3D
			(shape.shape as BoxShape3D).size.x = line.width
			shape.position.x = line.width/2
		line.set_solid(span>0.01 and owner.is_on_floor() and not owner.hidden_body())
		for mate in game.players:
			line.update_passage(mate)
	for piece in trails.duplicate():
		piece.timer -= dt
		if piece.timer <= 0:
			release_piece(piece)
			trails.erase(piece)
		else:
			for mate in game.players:
				piece.update_passage(mate)

func can_ink(p: Player) -> bool:
	for item in game.section.pieces:
		if item.kind=="trace" and not item.lit and distance(p,item)<=brush():
			return true
	for mate in game.players:
		if mate.hidden_body() and mate.position.distance_to(p.position)<brush():
			return true
	return false

func activate(p: Player) -> void:
	match p.index:
		0:
			if p.dash_ready or (p.wind and p.dash<=0):
				if not p.dash_ready:
					p.wind = false
				var direction := game.controls.move_axis()
				if absf(direction) > 0.1:
					p.facing = signf(direction)
				p.dash_ready = false
				p.rush_direction = p.facing
				p.rush_line.clear()
				p.dash = 0.16
				game.sound.play("rush",p.position.x,-12)
				PlayerCosmetics.air_burst(p)
		1:
			if p.armed:
				p.armed = false
				p.charging = -2
				Sfx.play("switch")
		2:
			var pool := nearest(p, ["water"], 2.4)
			if pool or still_water:
				still_water = not still_water
				for mate in game.players:
					if mate.locked() or mate.dying:
						continue
					mate.gravity_dir = -1 if still_water else 1
					mate.up_direction = Vector3.UP * mate.gravity_dir
					mate.velocity.y = 0
					mate.rider_of = null
				if pool:
					pool.sparked = game.city_time
					game.section.seal(pool.circuit)
				Sfx.play("swap")
			else:
				game.controls.taps["flip"] = true
		3:
			p.phase = not p.phase
			game.sound.play("brush",p.position.x,-15,0.65 if p.phase else 1.2)
			resolve_phase(p)
			Sfx.play("switch", -3, 0.83 if p.phase else 1.12)
		4:
			var found := false
			for item in game.section.pieces:
				if item.kind == "trace" and not item.lit and distance(p, item) <= brush():
					item.sparked = game.city_time
					item.timer = 8 if game.expedition.has(7) else 4
					item.set_solid(true)
					found = true
			for mate in game.players:
				if mate.hidden_body() and mate.position.distance_to(p.position) < brush():
					mate.outlined = 8 if game.expedition.has(7) else 4
					found = true
			if found:
				game.sound.play("brush",p.position.x,-13)
				Sfx.play("paper")
				PlayerCosmetics.swap_burst(p)
			else:
				game.toast("靠近虚线或隐没的同伴，再描边")
		5:
			if owner:
				unbind()
				return
			anchor = nearest(p, ["rope","swing","knot"], reach())
			if not anchor:
				game.toast("靠近圆环锚点，再系线")
				return
			owner = p
			anchor.sparked = game.city_time
			radius = p.position.distance_to(anchor.midpoint())
			if anchor.kind == "rope":
				var left := minf(p.position.x, anchor.midpoint().x)
				line = platform(left, anchor.global_position.y, maxf(absf(anchor.midpoint().x-p.position.x),0.01))
				line.set_solid(p.is_on_floor() and not p.hidden_body() and line.width>0.01)
				for mate in game.players:
					line.update_passage(mate)
			if anchor.kind == "knot":
				game.section.seal(anchor.circuit)
			Sfx.play("bridge_on")

func resolve_phase(p: Player) -> void:
	var hidden := p.hidden_body()
	if not hidden and not (p.collision_mask & 4):
		for item in game.section.pieces:
			if item.kind != "wall" or not item.enabled:
				continue
			var offset := p.position - item.global_position
			var half := p.def.size * 0.005
			if offset.x > -half.x and offset.x < item.width + half.x and offset.y > -item.height - half.y and offset.y < half.y:
				p.position = p.safe_point
				p.velocity = Vector3.ZERO
				p.reset_physics_interpolation()
				game.toast("完全穿过薄墙后再恢复实体")
				break
	if p.settling:
		p.settling = false
		p.collision_mask = 5
		p.collision_layer = 0
		return
	p.collision_mask = 1 if hidden else 7
	p.collision_layer = 2 if not hidden or p.outlined > 0 else 0
	if hidden:
		p.rider_of = null
		p.armed = false

func nearest(p: Player, kinds: Array, limit: float) -> CityPiece:
	var choice: CityPiece
	for item in game.section.pieces:
		if item.kind in kinds:
			var d := distance(p,item) if item.kind=="water" else p.position.distance_to(item.midpoint())
			if d <= limit:
				choice = item
				limit = d
	return choice

func distance(p: Player, item: CityPiece) -> float:
	var delta := p.position - item.global_position
	return Vector2(delta.x - clampf(delta.x,0,item.width),delta.y).length()

func launch(p: Player, spring: Player) -> void:
	p.velocity.y = GeometryDef.jump_v_for(6) / Geometries.UNIT_PX * top_jump()
	p.spring_jump = true
	p._air_jumps_left = 1
	spring.armed = false
	game.sound.play("flutter",p.position.x,-15,1.4)
	spring.silence = 1.5 if game.expedition.has(3) else 3.0
	spring.collision_layer = 0
	game.section.seal("gift")
	PlayerCosmetics.swap_burst(p)
	Sfx.play_note("G4", true, 0.6)

func top_jump() -> float:
	var bonus := 1.25 if chorus > 0 else 1.0
	if game.era() >= 28:
		chorus = 3.0
	game.section.seal("boost")
	Sfx.play_note("D4")
	return bonus

func release_piece(piece: CityPiece) -> void:
	for p in game.players:
		if is_instance_valid(p):
			p.set_passage(piece.collider,false)
	piece.set_solid(false)
	piece.queue_free()

func unbind() -> void:
	if line:
		line.set_solid(false)
		release_piece(line)
		line = null
	owner = null
	anchor = null

func platform(x: float, y: float, w: float) -> CityPiece:
	var piece := CityPiece.new()
	piece.kind = "thin"
	piece.width = w
	piece.height = 0.09
	piece.position = Vector3(x,y,0)
	game.add_child(piece)
	return piece

func trail(p: Player) -> void:
	if game.era() < 27 or absf(last_trail - p.position.x) < 0.34:
		return
	for paper in game.section.pieces:
		if paper.kind!="cinder" or paper.lit:
			continue
		var dx := p.position.x - paper.global_position.x
		var half := p.def.size*0.005
		if dx< -half.x or dx>paper.width+half.x or p.position.y+half.y<paper.global_position.y:
			continue
		if not paper.enabled:
			paper.sparked = game.city_time
			game.sound.play("brush",p.position.x,-11)
			game.toast("火线已亮  ·  换橙落在上面")
		paper.timer = 6
		paper.set_solid(true)
	last_trail = p.position.x
	var piece := platform(last_trail - 0.32,p.position.y - 0.28,0.64)
	piece.timer = 2
	trails.append(piece)

func swing(p: Player, v: Vector2, dt: float) -> Vector2:
	if p != owner or not anchor or anchor.kind != "swing" or p.is_on_floor():
		return v
	var d := p.position - anchor.midpoint()
	var radial := Vector2(d.x, -d.y)
	var vel := Vector2(p.velocity.x * 100 + p.input_x * 700 * dt, v.y)
	if radial.length() >= radius - 0.04:
		var n := radial.normalized()
		vel -= n * (maxf(0,vel.dot(n)) + maxf(0, radial.length() - radius) * 900)
	return vel.limit_length(1100)
