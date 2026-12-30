class_name Player
extends CharacterBody3D
const Effects = preload("res://scripts/journey/run_effects.gd")


const PLANE_Z := 0.5
const AIR_JUMPS := 1

const MOD_SPEED_CAP := 3.75



var run := preload("res://scripts/entities/player/run_state.gd").new()
var def: GeometryDef
var index: int
var spawn_pos: Vector3
enum Life { ACTIVE, DYING, REVIVING, PARKED }
enum ResetPolicy { RECALL, RESPAWN, ENTRY, PARK, RESTORE }
var life := Life.ACTIVE
var dying: bool:
	get: return life==Life.DYING
var game: Main
var is_active: bool:
	get: return game!=null and game.roster.seats[0]==self
var rider_of: Player = null
var speed_buffed := false
var wind_start := -100.0
var last_touch := -100.0
var contact_force := 0.0
var motion_phase := 0.0
var rush_time := 0.0
var rush_direction := 1.0
var sprinting := false
var gravity_dir: int = 1


var world_mask := 1


var shrink := 1.0
var extent := Vector3.ZERO

var facing := 1.0
var skiing := false
var input_x := 0.0


var settling := false
var phase := false
var forced_phase := false
var outlined := 0.0
var armed := false
var charging := 0.0
var silence := 0.0
var dash := 0.0
var dash_ready := true
var wind := false
var safe_point := Vector3.ZERO
var spring_jump := false
var _coyote := 0.0
var _jump_buffer := 0.0
var _air_jumps_left := 0
var _swap_buffer := 0.0
var _swap_cd := 0.0
var _swap_air := false
var extra_flip := false
var spare_flip := false
var _was_on_floor := false
var _jump_cut := false
var _climbing := false
var _climb_budget := 0.0
var _climb_side := 0
var _climb_tick := 0.0
var _skidding := false
var squash_start := Vector2.ONE
var squash_phase := 1.0
var _squash_x := 1.0
var _squash_y := 1.0
var focus_alpha := 1.0
var opacity := 1.0
@onready var body: MeshInstance3D = $Body


func _ready() -> void:
	position.z = PLANE_Z
	spawn_pos.z = PLANE_Z
	collision_layer = 2
	collision_mask = 2 | world_mask
	gravity_dir = def.gravity_dir
	up_direction = Vector3.UP * gravity_dir
	_climb_budget = MovementTuning.I.climb_units * Geometries.UNIT_PX
	extent = Vector3(def.size.x, def.size.y, def.size.x) / Geometries.UNIT_PX
	_build_hull($CollisionShape3D)
	body.mesh = def.model
	$Trail.color = def.color
	_process(0)


func _build_hull(main: CollisionShape3D) -> void:
	match def.shape:
		GeometryDef.Shape.DIAMOND:
			# Small flats keep floor and teammate normals stable at the four tips.
			var hull := ConvexPolygonShape3D.new()
			var vertices := PackedVector3Array()
			for side in [-0.5,0.5]:
				for sign_x in [-1,1]:
					for sign_y in [-1,1]:
						vertices.append(extent*Vector3(0.5*sign_x,GeometryDef.TIP_HALF*sign_y,side))
						vertices.append(extent*Vector3(GeometryDef.TIP_HALF*sign_x,0.5*sign_y,side))
			hull.points = vertices
			hull.margin = 0.001
			main.shape = hull
		GeometryDef.Shape.NOTCHED:
			# The mesh spans [-.5,.1] at the waist and full width on the two arms.
			var arm_w := 0.5-GeometryDef.NOTCH_X
			var arm_h := 0.5-GeometryDef.NOTCH_Y
			main.shape.size = extent*Vector3(1-arm_w,1,1)
			main.position.x = -extent.x*arm_w/2
			for side in [-1,1]:
				var arm := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = extent*Vector3(arm_w,arm_h,1)
				arm.shape = box
				arm.position = extent*Vector3((1-arm_w)/2,(1-arm_h)/2*side,0)
				add_child(arm)
		_:
			main.shape.size = extent

func motion() -> Vector4:
	if dying or SettingsManager.reduced_motion or not (sprinting or speed_buffed or rush_time>0):
		return Vector4.ZERO
	var burst := clampf(rush_time/0.17,0,1)
	var travel := Vector2(velocity.x,velocity.y)
	var stride := smoothstep(0.35,4.6,travel.length()) if sprinting or speed_buffed else 0.0
	if maxf(stride,burst)<=0: return Vector4.ZERO
	if travel.is_zero_approx(): travel.x = rush_direction
	return Vector4(maxf(stride,burst),travel.angle(),motion_phase,burst)

func _process(_delta: float) -> void:
	var effect := motion()
	body.set_instance_shader_parameter(&"motion",effect)
	body.set_instance_shader_parameter(&"pulse",effect.x*0.38)
	body.scale = extent * Vector3(_squash_x, _squash_y, _squash_x) * shrink
	# Anchor squash to the supporting face, including inverted gravity.
	body.position.y = (body.scale.y-def.height_units())*0.5*gravity_dir if is_on_floor() else 0.0
	var rest := 0.0
	if game and not SettingsManager.reduced_motion and not is_active and self!=game.helpers.partner and not locked() and is_on_floor() and velocity.length()<0.15:
		var leader := game.roster.leader()
		if leader and not _has_riders():
			rest = clampf(leader.position.x-position.x,-1,1)*0.037
			if index==1:
				body.position.y += 0.025*pow(maxf(0,sin(game.city_time*3.1)),4)
	body.rotation.z = lerpf(body.rotation.z,-rest,1-exp(-_delta*8))
	body.transparency = 1.0 - focus_alpha * opacity * (0.34 if hidden_body() else 1.0)
	$Trail.emitting = not SettingsManager.reduced_motion and not dying \
		and (absf(velocity.x) if effect.x==0 else velocity.length()) > MovementTuning.I.run_speed * 0.012


## 保留原手感参数的单位（每格 100），只在物理边界换算为米和 Y 向上。
func _planar_velocity() -> Vector2:
	return Vector2(velocity.x, -velocity.y) * Geometries.UNIT_PX


func simulate(delta: float) -> void:
	if game and game.duet.guest: return
	position.z = PLANE_Z
	velocity.z = 0.0
	var dt := delta
	if game == null:
		return
	if dying:
		return
	var controls := game.helpers.controller(self)
	var driven := is_active or self==game.helpers.partner
	silence = maxf(0, silence - dt)
	outlined = maxf(0, outlined - dt)
	if driven and controls.take("skill") and silence <= 0:
		game.abilities.activate(self)
	var holding := driven and controls.held("skill")
	if def.ability.kind==GeometryDef.Ability.Kind.SPRING and not locked() and not hidden_body() and is_on_floor() and holding:
		charging += dt*game.expedition.modified(Effects.Id.CHARGE,1.0)/def.ability.charge_seconds
		if charging >= 1.0 and not armed:
			game.abilities.succeeded(self)
			armed = true
			Sfx.play("buff")
	else:
		charging = 0
	if locked():
		sprinting = false
		if driven:
			controls.take("jump")
		velocity = Vector3.ZERO
		return
	var vel := _planar_velocity()
	var move_input := Vector2(controls.move_axis() if driven else 0.0, 0.0)
	sprinting = driven and def.can_sprint and controls.running(game.settings)
	var jump_pressed := driven and controls.take("jump")
	var jump_held := driven and controls.held("jump")
	if index == 2 and driven and controls.take("flip"):
		jump_pressed = true
	move_input = move_input.limit_length()
	input_x = move_input.x
	if move_input.x != 0.0:
		facing = signf(move_input.x)

	vel = MovementCore.gravity_step(vel, def, gravity_dir, dt)

	var on_ground := is_on_floor()
	var target_mult := _target_multiplier(sprinting) * (0.5 if hidden_body() else 1.0)
	vel.x = MovementCore.horizontal_step(vel, self, move_input, target_mult,
		on_ground, dt, jump_pressed or _jump_buffer>0)

	# Keep the launch momentum while running forward, but allow a deliberate
	# neutral or reverse input to catch a narrow landing during recovery.
	if dash<=0 and rush_time>0 and move_input.x*rush_direction<=0 and vel.x*rush_direction>0:
		vel.x = move_toward(vel.x,0,Geometries.UNIT_PX*48.0*dt)

	if on_ground and move_input.x != 0.0 and absf(vel.x) > 200.0 \
			and signf(move_input.x) != signf(vel.x) and not _skidding:
		_skidding = true
		_squash(1.10, 0.92)
		PlayerCosmetics.skid_burst(self)
	elif move_input.x == 0.0 or absf(vel.x) < 40.0 or not on_ground:
		_skidding = false

	if jump_pressed and index==5 and game.abilities.transfer_to_next(self):
		jump_pressed = false
		_jump_buffer = 0
	if jump_pressed:
		if def.can_jump:
			_jump_buffer = 0.12
		elif def.can_swap:
			_swap_buffer = 0.12
	_jump_buffer -= dt
	_swap_buffer -= dt
	_swap_cd -= dt
	_coyote -= dt
	if on_ground:
		extra_flip = def.can_swap and game.expedition.has(Effects.Id.EXTRA_FLIP)
		spare_flip = extra_flip and game.expedition.linked(Effects.Link.REVERSE)
		wind = game.expedition.has(Effects.Id.WIND) and dash<=0
		dash_ready = dash <= 0
		_coyote = game.expedition.modified(Effects.Id.COYOTE,MovementTuning.I.coyote)
		_jump_cut = false
		_climb_budget = (1.0 if def.can_climb else 0.0) * MovementTuning.I.climb_units * Geometries.UNIT_PX

	var wall_normal := MechanismSurface.world_wall_normal(self) if def.can_climb and not settling and not on_ground else Vector2.ZERO
	var cling := def.can_climb and not on_ground and gravity_dir > 0 \
		and move_input.dot(wall_normal) < -0.25 and vel.y >= -MovementTuning.I.climb_up
	if cling:
		_climbing = true
		_climb_side = -1 if wall_normal.x > 0.0 else 1
		if jump_held and _climb_budget > 0.0:
			vel.y = -MovementTuning.I.climb_up * gravity_dir
			_climb_budget = maxf(_climb_budget - MovementTuning.I.climb_up * dt, 0.0)
			_climb_tick -= dt
			if _climb_tick <= 0.0:
				_climb_tick = 0.16
				Sfx.play("climb")
		else:
			vel.y = MovementTuning.I.climb_slide * gravity_dir
	else:
		_climbing = false

	var jump_power := def.jump_v * _overload_jump_ratio()
	if _jump_buffer>0 and on_ground and game.expedition.has(Effects.Id.BOUNCE_INK):
		for tile in game.section.pieces:
			if tile.kind=="trace" and tile.enabled and tile.touches(self):
				jump_power *= 1.2
				break
	if _jump_buffer>0 and on_ground and game.expedition.linked(Effects.Link.SPRING_TRAIL):
		for tile in game.abilities.trails:
			if tile.trail_color==0 and tile.enabled and tile.touches(self):
				game.expedition.effects.trigger(Effects.Link.SPRING_TRAIL)
				jump_power *= 1.25
				break
	if _jump_buffer > 0.0 and def.can_jump:
		if on_ground or _coyote > 0.0:

			vel.y = -jump_power * _top_boost_ratio() * gravity_dir
			rider_of = null
			_jump_buffer = 0.0
			_coyote = 0.0
			_jump_cut = false
			_squash(0.78, 1.24)
			Sfx.play("jump", 0.0, _note_pitch())
		elif _air_jumps_left > 0:

			_air_jumps_left -= 1
			if index==0 and game.expedition.linked(Effects.Link.DASH_RESET) and not dash_ready:
				game.expedition.effects.trigger(Effects.Link.DASH_RESET)
				wind = true
			vel.y = -jump_power * gravity_dir
			_jump_buffer = 0.0
			_jump_cut = false
			_squash(0.82, 1.18)
			Sfx.play("jump2", 0.0, _note_pitch() * 1.26)
			PlayerCosmetics.air_burst(self)
	elif _swap_buffer > 0.0 and def.can_swap \
			and (on_ground or _coyote > 0.0 or extra_flip) and _swap_cd <= 0.0:
		if not on_ground and _coyote<=0:
			if spare_flip: game.expedition.effects.trigger(Effects.Link.REVERSE)
			extra_flip = spare_flip
			spare_flip = false
		vel = _perform_swap(vel)


	if not _jump_cut and not spring_jump and def.can_jump and not jump_held \
			and vel.y * gravity_dir < -def.jump_v * MovementTuning.I.jump_cut_ratio:
		vel.y *= MovementTuning.I.jump_cut_mult
		_jump_cut = true

	if not spring_jump:
		vel.y = clampf(vel.y, -MovementTuning.I.max_fall, MovementTuning.I.max_fall)

	if rider_of != null and is_instance_valid(rider_of) \
			and gravity_dir > 0 and vel.y * gravity_dir >= 0.0:
		if move_input.x == 0.0:
			vel.x = 0.0
		if rider_of.is_on_floor() or rider_of.velocity.y * gravity_dir > 0.0:
			vel.y = -rider_of.velocity.y * Geometries.UNIT_PX

	rush_time = maxf(0,rush_time-dt)
	if dash>0 and dash<0.075 and move_input.x*rush_direction< -0.35:
		# Countersteer to land on a narrow ledge without refunding the dash.
		dash = 0
		vel.x *= 0.16
	if dash > 0:
		rush_time = 0.17
		dash = maxf(0, dash - dt)
		vel = Vector2(1020 * rush_direction, 0)
		game.abilities.trail(self)
	vel = game.abilities.swing(self, vel, dt)
	var impact := absf(vel.y)
	var was_floor := _was_on_floor
	var before := position
	velocity = Vector3(vel.x, -vel.y, 0.0) / Geometries.UNIT_PX
	move_and_slide()
	if dash>0 and is_on_wall() and get_wall_normal().x*rush_direction< -0.6:
		dash = 0
		rush_time = 0
		velocity.x = 0
	motion_phase = fposmod(motion_phase+position.distance_to(before)*0.61,1.0)
	vel = _planar_velocity()
	if not is_on_floor() and was_floor and vel.y * gravity_dir > 0:
		_coyote = game.expedition.modified(Effects.Id.COYOTE,MovementTuning.I.coyote)

	var now_on_floor := is_on_floor()
	if was_floor and not now_on_floor:
		_air_jumps_left = AIR_JUMPS + int(game.expedition.modified(Effects.Id.AIR_JUMP,0))

	var landed := now_on_floor and not was_floor
	if landed:
		last_touch = game.city_time
		contact_force = clampf(impact/750.0,0.0,1.0)
		game.expedition.landed(self)
		if now_on_floor:
			_air_jumps_left = 0

		spring_jump = false
		if impact > 620 and not SettingsManager.reduced_motion:
			PlayerCosmetics.land_dust(self, impact)
		if impact > 300:
			Sfx.play_note(def.note, false, 0.16)
			game.sound.play("leaf",position.x, -24.0 + minf(impact/100,8.0),1.23 - def.height_units()*0.35)
		var eff_bounce := effective_bounce()
		var carrying := _has_riders() or _standing_on_player()
		if carrying or impact <= MovementTuning.I.bounce_min or eff_bounce <= 0.0:

			if absf(vel.y) < 5.0:
				_squash(1.24, 0.78)
			elif impact > 120.0:
				Sfx.play("land", 0.0, _note_pitch())
		else:
			var restitution := clampf(eff_bounce * 0.5, 0.0, 1.0)
			if jump_held and def.can_jump:

				restitution = minf(restitution + 0.18, 1.12)
			else:
				restitution *= MovementTuning.I.bounce_settle
				if _swap_air:
					restitution *= MovementTuning.I.swap_settle
			if index==1 and game.expedition.has(Effects.Id.SHOCK):
				for mate in game.players:
					if mate!=self and mate.is_on_floor() and not mate.locked() and not mate.dying and mate.position.distance_to(position)<2.0:
						var launch := mate.index==0 and game.expedition.linked(Effects.Link.LAUNCH)
						if launch: game.expedition.effects.trigger(Effects.Link.LAUNCH)
						mate.velocity.y = (8.5 if launch else 5.5)*mate.gravity_dir
						mate.spring_jump = true
						PlayerCosmetics.air_burst(mate)
			vel.y = -impact * restitution * gravity_dir
			velocity.y = -vel.y / Geometries.UNIT_PX
			_squash(0.72, 1.3)
			Sfx.play("bounce", 0.0, _note_pitch())
		_swap_air = false

	_was_on_floor = now_on_floor

	var new_rider: Player = null
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider() as Player
		if collider != null and col.get_normal().dot(up_direction) > 0.7 \
				and (gravity_dir > 0 or (collider.armed and collider.gravity_dir<0)):
			new_rider = collider
			break
	# A zero relative vertical step can omit the slide contact. Retain only an
	# established support whose top still touches the sole, never a new overlap.
	if not new_rider and rider_of and not rider_of.dying and not hidden_body() and not rider_of.hidden_body() and gravity_dir>0:
		var separation := position.y-rider_of.position.y-(extent.y+rider_of.extent.y)*0.5
		var overlap := def.sole_half()+rider_of.def.sole_half()-absf(position.x-rider_of.position.x)
		if absf(separation)<0.012 and overlap>0.01 and absf(velocity.y-rider_of.velocity.y)<0.05:
			new_rider = rider_of
	rider_of = new_rider
	if rider_of and rider_of.armed:
		game.abilities.launch(self, rider_of)
		rider_of = null

	var shift := position - before
	for p: Player in game.players:
		if p.rider_of != self or p.dying or p.gravity_dir < 0:
			continue
		if p.input_x == 0.0:
			p.position.x += shift.x
			# Displacement already carried the rider. A second velocity impulse
			# would slide it off, especially when the base is updated first.
			p.velocity.x = 0.0

	if is_on_floor() and not hidden_body() and not rider_of:
		safe_point = position
	PlayerCosmetics.squash_recover(self, dt)


# UI on guests consumes authoritative availability without simulating contact.
var remote_status := 0

func leaps_left() -> int:
	if game.duet.guest: return (remote_status>>3)&3
	if locked() or dying:
		return 0
	return 2+int(game.expedition.modified(Effects.Id.AIR_JUMP,0)) if is_on_floor() or _coyote>0 else _air_jumps_left

func has_leap() -> bool:
	if game.duet.guest: return bool(remote_status&2)
	return leaps_left()>0 if def.can_jump else _swap_cd<=0 and (is_on_floor() or _coyote>0 or extra_flip)

func _perform_swap(vel: Vector2) -> Vector2:
	gravity_dir *= -1
	up_direction = Vector3.UP * gravity_dir
	vel.y = MovementTuning.I.swap_launch * gravity_dir
	_swap_buffer = 0.0
	_swap_cd = MovementTuning.I.swap_cooldown
	_coyote = 0.0
	_jump_cut = false
	_swap_air = true
	_squash(1.3, 0.74)
	Sfx.play("swap", 0.0, _note_pitch())
	PlayerCosmetics.swap_burst(self)
	return vel


func _target_multiplier(wants_sprint: bool) -> float:
	var cap := def.base_speed
	if wants_sprint and def.can_sprint:
		cap = maxf(cap, def.sprint_speed)
	if speed_buffed:
		cap = minf(maxf(cap, def.buff_sprint_speed), MOD_SPEED_CAP)
	return cap


func effective_bounce() -> float:
	return def.bounce


func _overload_jump_ratio() -> float:
	if game == null:
		return 1.0
	var rider_load := 0.0
	for p in game.players:
		if p != self and is_instance_valid(p) and p.rider_of == self:
			rider_load += p.def.weight
	if rider_load > def.carry + 0.01:
		return sqrt(MovementTuning.I.overload_jump_ratio)
	return 1.0


func _top_boost_ratio() -> float:
	if rider_of != null and is_instance_valid(rider_of) and rider_of.def.can_top_boost:
		return sqrt(MovementTuning.I.top_boost_height_ratio) * game.abilities.top_jump()
	return 1.0


func _note_pitch() -> float:
	return Sfx.note_ratio(def.note)


func display_name() -> String:
	return def.name


func _has_riders() -> bool:
	if game == null:
		return false
	for p in game.players:
		if p != self and p.rider_of == self:
			return true
	return false


func apply_speed_gate() -> void:
	var was := speed_buffed
	speed_buffed = true
	wind_start = game.city_time
	var cap := _target_multiplier(true) * MovementTuning.I.run_speed / Geometries.UNIT_PX
	# The rail sets a faster cruising speed. Never push a parked partner off a switch.
	var axis := game.helpers.controller(self).move_axis() if is_active or self==game.helpers.partner else 0.0
	if absf(axis)>0.1:
		velocity.x = signf(axis)*maxf(absf(velocity.x) if signf(axis)==signf(velocity.x) else 0.0, cap*absf(axis))
	if not was:
		Sfx.play("buff")


func hidden_body() -> bool:
	return index != 4 and (phase or forced_phase or silence > 0)

func locked() -> bool:
	return armed or silence > 0

func _standing_on_player() -> bool:
	for n in get_slide_collision_count():
		var hit := get_slide_collision(n)
		if hit.get_collider() is Player and hit.get_normal().dot(up_direction) > 0.7:
			return true
	return false

func _squash(sx: float, sy: float) -> void:
	_squash_x = 1.0 if SettingsManager.reduced_motion else lerpf(1.0,sx,0.55)
	_squash_y = 1.0 if SettingsManager.reduced_motion else lerpf(1.0,sy,0.55)
	squash_start = Vector2(_squash_x,_squash_y)
	squash_phase = 0.0


# Godot builds a new array on every get_collision_exceptions() call.
# All one-way surfaces use this same per-body membership set.
var passages := {}

func set_passage(obstacle: PhysicsBody3D, through: bool) -> void:
	if through:
		if not passages.has(obstacle):
			add_collision_exception_with(obstacle)
			passages[obstacle] = true
	elif passages.erase(obstacle):
		remove_collision_exception_with(obstacle)

var life_time := 0.0

func advance_life(dt: float) -> void:
	if life not in [Life.DYING,Life.REVIVING]: return
	life_time += dt
	if life==Life.DYING:
		opacity = maxf(0,1-life_time/0.10)
		if life_time>=0.09999: _reset_for_respawn()
	else:
		opacity = minf(1,life_time/0.15)
		if life_time>=0.14999: _finish_respawn()

func release_control() -> void:
	sprinting = false
	input_x = 0
	_jump_buffer = 0
	_swap_buffer = 0
	if not armed:
		charging = 0

func park() -> void:
	reset_body(spawn_pos,ResetPolicy.PARK)
	life = Life.PARKED
	collision_layer = 0
	collision_mask = 0
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED

func die() -> void:
	if life in [Life.DYING,Life.PARKED]:
		return
	life = Life.DYING
	Sfx.play("die", 0.0, _note_pitch())
	PlayerCosmetics.death_burst(self)
	collision_layer = 0
	life_time = 0
	game.on_player_died(self)


func _reset_for_respawn() -> void:
	if life!=Life.DYING: return
	reset_body(game.devices.respawn_for(self),ResetPolicy.RESPAWN)

func _finish_respawn() -> void:
	if life!=Life.REVIVING: return
	life = Life.ACTIVE
	opacity = 1
	_squash(1.18, 0.86)


func recall_to(pos: Vector3, reviving := false) -> void:
	reset_body(pos,ResetPolicy.RESPAWN if reviving else ResetPolicy.RECALL)

func reset_body(pos: Vector3, policy: ResetPolicy) -> void:
	var reviving := policy==ResetPolicy.RESPAWN
	if policy==ResetPolicy.PARK: release_control()
	if policy in [ResetPolicy.ENTRY,ResetPolicy.PARK,ResetPolicy.RESTORE]:
		_jump_buffer = 0
		_swap_buffer = 0
		_swap_cd = 0
		_climb_tick = 0
	life_time = 0
	run.reset(reviving)
	contact_force = 0
	input_x = 0
	facing = 1
	rush_direction = 1
	_skidding = false
	_climb_side = 0
	focus_alpha = 1
	shrink = 1
	# A death callback scheduled in the previous room must never warp a reused body.
	if reviving:
		life = Life.REVIVING
	else:
		life = Life.ACTIVE
		opacity = 1.0
	for other in passages:
		if is_instance_valid(other):
			remove_collision_exception_with(other)
	passages.clear()
	position = Vector3(pos.x, pos.y, PLANE_Z)
	force_update_transform()
	phase = false
	forced_phase = false
	outlined = 0
	silence = 0
	charging = 0
	armed = false
	spring_jump = false
	dash = 0
	dash_ready = true
	wind = false
	speed_buffed = false
	wind_start = -100
	last_touch = -100
	rush_time = 0
	motion_phase = 0
	sprinting = false
	rider_of = null
	skiing = false
	safe_point = position
	_was_on_floor = false
	# A roster reset can exchange two occupied positions during one Jolt tick.
	settling = true
	collision_layer = 0
	collision_mask = 5
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	gravity_dir = def.gravity_dir
	up_direction = Vector3.UP * gravity_dir
	extra_flip = false
	spare_flip = false
	_swap_air = false
	_swap_buffer = 0.0
	_swap_cd = 0.0
	_jump_buffer = 0.0
	_jump_cut = false
	_air_jumps_left = 0
	_coyote = 0.0
	_climbing = false
	_climb_tick = 0.0
	_climb_budget = MovementTuning.I.climb_units * Geometries.UNIT_PX
	$Trail.restart()
	$Trail.emitting = false
	for child in get_children():
		if child is CPUParticles3D and child!=$Trail:
			child.hide()
			child.queue_free()
	_squash(1.15, 0.88)

const NetworkFrame = preload("res://scripts/journey/lan_protocol.gd")
func apply_replica(sample: NetworkFrame.ActorFrame) -> void:
	gravity_dir = -1 if sample.flags&1 else 1
	up_direction = Vector3.UP*gravity_dir
	facing = 1 if sample.movement&1 else -1
	rush_direction = 1 if sample.movement&8 else -1
	sprinting = bool(sample.movement&4)
	velocity = sample.velocity
	motion_phase = sample.phase
	remote_status = sample.status
	dash_ready = bool(remote_status&1)
	silence = sample.silence
	rush_time = sample.rush
	dash = 0.06 if sample.movement&2 else 0.0
	charging = sample.charge
	phase = bool(sample.flags&2)
	armed = bool(sample.flags&4)
	visible = not sample.flags&8
