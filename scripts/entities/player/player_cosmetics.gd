class_name PlayerCosmetics
extends RefCounted


static func _motion_allowed() -> bool:
	return not SettingsManager.reduced_motion


static func swap_burst(p: Player) -> void:
	if not _motion_allowed():
		return
	var burst: CPUParticles3D = preload("res://scenes/fx/swap_burst.tscn").instantiate()
	burst.color = p.def.color
	burst.finished.connect(burst.queue_free)
	p.add_child(burst)


static func air_burst(p: Player) -> void:
	if not _motion_allowed():
		return
	var ring: CPUParticles3D = preload("res://scenes/fx/air_burst.tscn").instantiate()
	ring.color = Color(p.def.color, 0.8)
	ring.finished.connect(ring.queue_free)
	p.add_child(ring)


static func skid_burst(p: Player) -> void:
	if not _motion_allowed():
		return
	var dust: CPUParticles3D = preload("res://scenes/fx/skid_burst.tscn").instantiate()
	dust.gravity = Vector3.DOWN * 2.6 * p.gravity_dir
	dust.color = Color(Palette.I.paper, 0.55)
	dust.finished.connect(dust.queue_free)
	p.add_child(dust)


static func death_burst(p: Player) -> void:
	if not _motion_allowed():
		return
	var burst: CPUParticles3D = preload("res://scenes/fx/death_burst.tscn").instantiate()
	burst.gravity = Vector3.DOWN * 9.0 * p.gravity_dir
	burst.color = p.def.color
	burst.finished.connect(burst.queue_free)
	p.get_parent().add_child(burst)
	burst.global_position = p.global_position


static func land_dust(p: Player, impact: float) -> void:
	if not _motion_allowed():
		return
	var dust: CPUParticles3D = preload("res://scenes/fx/land_dust.tscn").instantiate()
	dust.direction = Vector3.UP * p.gravity_dir
	dust.gravity = Vector3.DOWN * 3.4 * p.gravity_dir
	dust.initial_velocity_min = 0.5 + impact * 0.0004
	dust.initial_velocity_max = 1.1 + impact * 0.0008
	dust.color = Color(Palette.I.paper, 0.5)
	dust.finished.connect(dust.queue_free)
	p.get_parent().add_child(dust)
	dust.global_position = p.global_position \
		+ Vector3.DOWN * p.def.size.y * 0.005 * p.gravity_dir


const STYLE = preload("res://data/ui/presentation.tres")
const REBOUND: Curve = preload("res://data/ui/rebound.tres")

static func squash_recover(p: Player, dt: float) -> void:
	if p.squash_phase>=1:
		return
	p.squash_phase = minf(1,p.squash_phase+dt/STYLE.rebound) if _motion_allowed() else 1.0
	var weight := REBOUND.sample_baked(p.squash_phase) if p.squash_phase<1 else 0.0
	var shape := Vector2.ONE.lerp(p.squash_start,weight)
	p._squash_x = shape.x
	p._squash_y = shape.y
