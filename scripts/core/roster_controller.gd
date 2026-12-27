class_name RosterController
extends Node

var players: Array[Player] = []
var active_slot := 0

func leader() -> Player:
	return players[active_slot] if not players.is_empty() else null

func switch_to(slot: int) -> void:
	if slot == active_slot or slot < 0 or slot >= players.size():
		return
	var old := leader()
	var next := players[slot]
	if next.dying:
		return
	if not old.dying and not next.locked() and next.rider_of == null and absf(next.velocity.x) < 0.1:
		next.velocity.x = old.velocity.x * MovementTuning.I.switch_momentum_ratio
	old.is_active = false
	next.is_active = true
	active_slot = slot
	# Preserve simultaneous jump or ability presses for the incoming body.
	for action in ["slot0","slot1","slot2","next","prev","flip"]:
		Main.I.controls.taps.erase(action)
	Main.I.trail.clear()
	Sfx.play("switch")
	PlayerCosmetics.swap_burst(next)

func rotate(step: int) -> void:
	switch_to(posmod(active_slot + step, players.size()))

func assemble(ids: PackedInt32Array, base: Vector3, carry_lead: bool) -> void:
	var old := players.duplicate()
	var front := leader() if carry_lead else null
	var x := clampf(front.position.x - base.x, 1.45, 3.6) if front else 1.45
	players.clear()
	active_slot = 0
	for id in ids:
		var spot := base + Vector3(x - players.size() * 0.66, Geometries.get_def(id).height_units() * 0.5 + 0.018, Player.PLANE_Z)
		var p: Player
		for candidate in old:
			if candidate.index == id and not candidate.dying:
				p = candidate
				old.erase(candidate)
				break
		if not p:
			p = CharacterManager.I.create_character(Geometries.get_def(id),id,spot)
			add_child(p)
		var speed := front.velocity.x if front and players.is_empty() else 0.0
		p.spawn_pos = spot
		p.recall_to(spot)
		p.velocity.x = speed
		players.append(p)
	for removed in old:
		removed.collision_layer = 0
		removed.collision_mask = 0
		removed.set_physics_process(false)
		removed.queue_free()
	for p in players:
		p.is_active = p == leader()
