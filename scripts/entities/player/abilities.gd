class_name Abilities
extends RefCounted
## Abilities change the very same bodies and platforms that handle locomotion.
const Skill = GeometryDef.Ability.Kind
const Effects = preload("res://scripts/journey/run_effects.gd")
var game: Main
var anchor: CityPiece
var owner: Player
var line: CityPiece
func reach() -> float:
	return game.expedition.modified(Effects.Id.TETHER,Geometries.get_def(5).ability.tether_reach)

func brush() -> float:
	return Geometries.get_def(4).ability.brush_reach + (2.0 if game.expedition.has(Effects.Id.INK) else 0.0)

var radius := 0.0
const Pendulum=preload("res://scripts/entities/player/swing/pendulum.gd")
var pumped := false
var catch_buffer := 0.0
var glide := 0.0
var chorus := 0.0
var violet_path: Array[Vector3] = []
var fading := 0.0
var shadow_dash := false
var still_water := false
var trails: Array[CityPiece] = []


func reset() -> void:
	violet_path.clear()
	fading = 0
	shadow_dash = false
	glide = 0
	unbind()
	for piece in trails:
		release_piece(piece)
	trails.clear()
	still_water = false
	chorus = 0

func tick(dt: float) -> void:
	chorus = maxf(0, chorus - dt)
	fading = maxf(0,fading-dt)
	var violet := game.roster.member(3)
	if violet and violet.phase and not violet.dying:
		fading = violet.def.ability.memory_seconds
		if violet_path.is_empty() or violet_path.back().distance_to(violet.position)>0.38:
			violet_path.append(violet.position)
			if violet_path.size()>22:
				violet_path.pop_front()
			if game.expedition.has(Effects.Id.PHASE_TRAIL):
				var extended := game.expedition.linked(Effects.Link.FLOATING_INK)
				if extended: game.expedition.effects.trigger(Effects.Link.FLOATING_INK)
				ink_step(violet.position,5.0 if extended else 1.8)
	elif fading<=0:
		violet_path.clear()
	var red := game.roster.member(0)
	if shadow_dash and red and red.dash<=0:
		shadow_dash = false
		red.phase = false
		resolve_phase(red)
	var yellow := game.roster.member(1)
	if game.helpers.available() and red and red.dash>0 and yellow and yellow.armed and not yellow.dying and red.position.distance_to(yellow.position)<0.86:
		red.dash = 0
		launch(red,yellow)
		red.velocity.x = 8.5*red.rush_direction
		red.velocity.y *= 1.08
		game.toast("超载弹射")
	if owner and (owner.dying or anchor.midpoint().distance_to(owner.position) > reach()+0.4):
		unbind()
	sync_line()
	for piece in trails.duplicate():
		piece.timer -= dt
		if piece.timer <= 0:
			release_piece(piece)
			trails.erase(piece)
		else:
			for mate in game.players:
				piece.update_passage(mate)

func sync_line() -> void:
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

func ink_step(pos: Vector3, life: float) -> void:
	var t := platform(pos.x-0.32,pos.y-0.34,0.64)
	t.timer = life
	t.trail_color = 3
	trails.append(t)

func fix_line(duration: float) -> void:
	if line and line.enabled:
		if duration==10: game.expedition.effects.trigger(Effects.Link.LONG_BRIDGE)
		line.timer = duration
		line.trail_color = 5
		trails.append(line)
		line = null

func can_ink(p: Player) -> bool:
	if game.helpers.available() and line and line.enabled and distance(p,line)<=brush():
		return true
	if game.helpers.available() and not violet_path.is_empty() and p.position.distance_to(violet_path.back())<=brush():
		return true
	for item in game.section.pieces:
		if item.kind=="trace" and not item.lit and distance(p,item)<=brush():
			return true
	for mate in game.players:
		if mate.hidden_body() and mate.position.distance_to(p.position)<brush():
			return true
	return false

enum Result { SUCCESS, NO_TARGET, COOLDOWN, BLOCKED, CHARGING }

func succeeded(p: Player) -> Result:
	if game.expedition.active:
		game.expedition.abilities_used[p.index] = true
	else:
		game.helpers.note("cast%d"%p.index)
	return Result.SUCCESS

func activate(p: Player) -> Result:
	if p.dying or p.silence>0 or p not in game.players: return Result.BLOCKED
	match p.def.ability.kind:
		Skill.DASH:
			if not p.dash_ready and not (p.wind and p.dash<=0): return Result.COOLDOWN
			cast_dash(p)
		Skill.SPRING:
			if not p.armed: return Result.CHARGING
			cast_disarm(p)
		Skill.INVERT: cast_invert(p)
		Skill.PHASE: cast_phase(p)
		Skill.OUTLINE:
			if not cast_outline(p): return Result.NO_TARGET
		Skill.TETHER:
			var releasing := owner!=null
			cast_tether(p)
			if not releasing and not owner: return Result.NO_TARGET
		_: return Result.BLOCKED
	return succeeded(p)

func cast_dash(p: Player) -> void:
	if p.dash_ready or (p.wind and p.dash<=0):
		if not p.dash_ready:
			p.wind = false
		var direction := game.helpers.controller(p).move_axis()
		if absf(direction) > 0.1:
			p.facing = signf(direction)
		p.dash_ready = false
		p.rush_direction = p.facing
		p.motion_phase = 0
		p.dash = p.def.ability.dash_seconds
		if game.helpers.available():
			for point in violet_path:
				if point.distance_to(p.position)<0.7:
					shadow_dash = true
					p.phase = true
					resolve_phase(p)
					game.helpers.connect_pair(game.roster.member(3),p)
					break
		game.sound.play("rush",p.position.x,-12)
		PlayerCosmetics.air_burst(p)

func cast_disarm(p: Player) -> void:
	if p.armed:
		p.armed = false
		p.charging = -2
		Sfx.play("switch")

func cast_invert(p: Player) -> void:
	if owner and anchor.kind=="swing" and game.helpers.available():
		owner.gravity_dir *= -1
		owner.up_direction = Vector3.UP*owner.gravity_dir
		owner.velocity.y *= -1
		game.helpers.connect_pair(p,owner)
		return
	var pool := nearest(p, ["water"], p.def.ability.water_reach)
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
		game.helpers.controller(p).taps["flip"] = true

func cast_phase(p: Player) -> void:
	p.phase = not p.phase
	game.sound.play("brush",p.position.x,-15,0.65 if p.phase else 1.2)
	resolve_phase(p)
	Sfx.play("switch", -3, 0.83 if p.phase else 1.12)

func cast_outline(p: Player) -> bool:
	var found := false
	var duration := p.def.ability.ink_seconds*(2.0 if game.expedition.has(Effects.Id.INK) else 1.0)
	if game.helpers.available():
		if line and line.enabled and distance(p,line)<=brush():
			game.helpers.connect_pair(p,owner)
			fix_line(10)
			if game.duet.active: game.duet.marks.fix = true
			unbind()
			found = true
		if not violet_path.is_empty() and p.position.distance_to(violet_path.back())<=brush():
			for point in violet_path:
				ink_step(point,4)
			violet_path.clear()
			game.helpers.connect_pair(p,game.roster.member(3))
			found = true
	for item in game.section.pieces:
		if item.kind == "trace" and not item.lit and distance(p, item) <= brush():
			item.sparked = game.city_time
			item.timer = duration
			item.set_solid(true)
			found = true
	for mate in game.players:
		if mate.hidden_body() and mate.position.distance_to(p.position) < brush():
			mate.outlined = duration
			found = true
	if found:
		game.sound.play("brush",p.position.x,-13)
		Sfx.play("paper")
		PlayerCosmetics.swap_burst(p)
	else:
		game.toast("靠近虚线或隐没的同伴，再描边")
	return found

func cast_tether(p: Player) -> void:
	if owner:
		if anchor.kind=="swing" and not p.is_on_floor():
			glide = p.def.ability.glide_seconds + (0.22 if pumped else 0.0)
		if game.expedition.has(Effects.Id.FIX_LINE):
			fix_line(10 if game.expedition.linked(Effects.Link.LONG_BRIDGE) else 4)
		unbind()
		return
	anchor = target(p)
	if not anchor:
		game.toast("靠近圆环锚点，再系线")
		return
	owner = p
	anchor.sparked = game.city_time
	radius = p.position.distance_to(anchor.midpoint())
	pumped = anchor.kind=="swing" and not p.is_on_floor()
	if pumped: radius = maxf(1.65,radius-0.85)
	if anchor.kind == "rope":
		game.helpers.note("bridge")
		var left := minf(p.position.x, anchor.midpoint().x)
		line = platform(left, anchor.global_position.y, maxf(absf(anchor.midpoint().x-p.position.x),0.01))
		line.set_solid(p.is_on_floor() and not p.hidden_body() and line.width>0.01)
		for mate in game.players:
			line.update_passage(mate)
	if anchor.kind=="knot" or (anchor.kind=="swing" and anchor.circuit):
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
	if game.expedition.active:
		game.expedition.helpers_used[spring.index] = true
	p.velocity.y = GeometryDef.jump_v_for(6) / Geometries.UNIT_PX * top_jump() * spring.gravity_dir
	game.helpers.connect_pair(spring,p)
	game.helpers.note("catch")
	p.spring_jump = true
	p._air_jumps_left = 1
	spring.armed = false
	game.sound.play("flutter",p.position.x,-15,1.4)
	spring.silence = 1.5 if game.expedition.has(Effects.Id.CHARGE) else 3.0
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
	catch_buffer = 0.0
	pumped = false

func platform(x: float, y: float, w: float) -> CityPiece:
	var piece := CityPiece.new()
	piece.kind = "thin"
	piece.width = w
	piece.height = 0.09
	piece.position = Vector3(x,y,0)
	game.add_child(piece)
	return piece

func trail(p: Player) -> void:
	if (game.era() < 27 and not game.expedition.has(Effects.Id.DASH_TRAIL) and not game.section.has_cinder) or absf(p.run.fire_x - p.position.x) < 0.34:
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
	p.run.fire_x = p.position.x
	var piece := platform(p.run.fire_x - 0.32,p.position.y - 0.28,0.64)
	piece.timer = 2
	piece.trail_color = 0
	piece.update_passage(p)
	trails.append(piece)

# Prefer the first overhead anchor ahead of the player. A second jump while
# airborne can transfer tension without a frame of zero horizontal velocity.
func target(p: Player, transfer := false) -> CityPiece:
	var choice: CityPiece
	var best := INF
	var axis := game.helpers.controller(p).move_axis()
	var dir := signf(axis) if absf(axis)>0.12 else p.facing
	for item in game.section.anchors:
		if item==anchor or item.kind not in ["rope","knot","swing"]: continue
		var delta := item.midpoint()-p.position
		var d := delta.length()
		if d>reach(): continue
		if transfer and (item.kind!="swing" or delta.x*dir<0.45): continue
		if item.kind=="swing":
			if delta.y<0.25 or d<1.0: continue
			if anchor and (item.midpoint().x-anchor.midpoint().x)*dir<0.1: continue
			if delta.x*dir< -0.5: d+=reach()
		if item.kind=="swing" and p.is_on_floor() and not item.circuit: d+=reach()
		elif item.kind!="swing" and not p.is_on_floor(): d+=reach()
		if d>=best: continue
		var blocked := false
		for gate in game.section.barriers:
			if not gate.enabled or gate.kind not in ["wall","door"]: continue
			var rect := AABB(gate.global_position-Vector3(0,gate.height,0),Vector3(gate.width,gate.height,1))
			if rect.intersects_segment(p.position,item.midpoint())!=null:
				blocked = true
				break
		if not blocked:
			choice = item
			best = d
	return choice

func transfer_to_next(p: Player) -> bool:
	if p!=owner or not anchor or anchor.kind!="swing" or p.is_on_floor(): return false
	var next := target(p,true)
	if not next:
		catch_buffer = 0.14
		return false
	catch_buffer = 0.0
	pumped = true
	if next.circuit: game.section.seal(next.circuit)
	anchor = next
	if game.duet.active: game.duet.marks.transfer = true
	anchor.sparked = game.city_time
	# Take up slack gradually over the next few frames.
	radius = maxf(1.8,p.position.distance_to(anchor.midpoint())-1.45)
	game.sound.play("brush",p.position.x,-10,1.18)
	PlayerCosmetics.air_burst(p)
	return true

func swing(p: Player, v: Vector2, dt: float) -> Vector2:
	if p.index!=5: return v
	if p.is_on_floor():
		glide = 0
		catch_buffer = 0
		return v
	if p!=owner or not anchor or anchor.kind!="swing":
		if glide>0:
			glide = maxf(0,glide-dt)
			var carry := p.velocity.x*Geometries.UNIT_PX
			if carry*p.input_x>=0 and absf(carry)>absf(v.x):
				v.x = move_toward(carry,v.x,dt*110)
		return v
	if catch_buffer>0:
		var remaining := catch_buffer-dt
		if not transfer_to_next(p): catch_buffer = maxf(0,remaining)
	var d := p.position-anchor.midpoint()
	var vel := Vector2(p.velocity.x*Geometries.UNIT_PX,v.y)
	return Pendulum.advance(Vector2(d.x,-d.y),radius,vel,p.input_x,dt,pumped)
