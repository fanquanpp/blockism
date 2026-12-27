class_name RosterController
extends Node

var players: Array[Player] = []
var active_slot := 0
# Fixed identity order on every device. Waiting cards have no invisible bodies.
var slots := PackedInt32Array(range(Geometries.PATHS.size()))
var entrance := Vector3.ZERO

func member(slot: int) -> Player:
	if slot>=0 and slot<slots.size():
		for p in players:
			if p.index==slots[slot]:
				return p
	return null

func join_from_start(slot: int) -> Player:
	var id := slots[slot]
	var shape := Geometries.get_def(id)
	var spot := entrance+Vector3(0,shape.height_units()*0.5+0.018,Player.PLANE_Z)
	# Keep newly arrived bodies clear of pressure plates and earlier companions.
	for x in [1.45,0.79,0.2,2.11,2.77,3.43,4.09]:
		spot.x = entrance.x+x
		var free := true
		for p in players:
			if absf(p.position.x-spot.x)<0.57 or absf(p.spawn_pos.x-spot.x)<0.57:
				free = false
				break
		if free:
			break
	var newcomer := CharacterManager.I.create_character(shape,id,spot)
	add_child(newcomer)
	newcomer.spawn_pos = spot
	newcomer.recall_to(spot)
	players.append(newcomer)
	Main.I.toast(shape.full_name+"   ·   从入口加入")
	return newcomer

func leader() -> Player:
	return players[active_slot] if not players.is_empty() else null

func switch_to(slot: int) -> void:
	if slot < 0 or slot >= slots.size():
		return
	var old := leader()
	var next := member(slot)
	var waiting := next==null
	if waiting:
		next = join_from_start(slot)
	if next==old or next.dying:
		return
	if not waiting and not old.dying and not next.locked() and next.rider_of == null and absf(next.velocity.x) < 0.1:
		next.velocity.x = old.velocity.x * MovementTuning.I.switch_momentum_ratio
	old.is_active = false
	next.is_active = true
	active_slot = players.find(next)
	# Preserve simultaneous jump or ability presses for the incoming body.
	for action in ["slot0","slot1","slot2","slot3","slot4","slot5","next","prev","flip"]:
		Main.I.controls.taps.erase(action)
	Main.I.trail.clear()
	Sfx.play("switch",-2.0,[1.0,0.75,1.125,0.89,1.335,1.5][next.index])
	PlayerCosmetics.swap_burst(next)

func rotate(step: int) -> void:
	switch_to(posmod(slots.find(leader().index) + step, slots.size()))

func assemble(ids: PackedInt32Array, base: Vector3, carry_lead: bool) -> void:
	entrance = base
	var old := players.duplicate()
	var front := leader() if carry_lead else null
	var x := clampf(front.position.x - base.x, 1.45, 3.6) if front else 1.45
	players.clear()
	active_slot = 0
	for id in ids:
		var offset := x-players.size()*0.66 if players.size()<3 else x+(players.size()-2)*0.66
		var spot := base + Vector3(offset, Geometries.get_def(id).height_units() * 0.5 + 0.018, Player.PLANE_Z)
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
