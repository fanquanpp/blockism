class_name RosterController
extends Node

var players: Array[Player] = []
var active_slot := 0
# Compact HUD order, fixed character IDs for number keys and queued input.
var slots := PackedInt32Array()

func member(id: int) -> Player:
	for p in players:
		if p.index==id:
			return p
	return null

func leader() -> Player:
	return players[active_slot] if not players.is_empty() else null

func switch_to(slot: int) -> void:
	if slot not in slots or players.is_empty():
		return
	var old := leader()
	var next := member(slot)
	if not next or next==old or next.dying:
		return
	if not old.dying and not next.locked() and next.rider_of == null and absf(next.velocity.x) < 0.1:
		next.velocity.x = old.velocity.x * MovementTuning.I.switch_momentum_ratio
	old.is_active = false
	old.sprinting = false
	next.is_active = true
	active_slot = players.find(next)
	# Preserve simultaneous jump or ability presses for the incoming body.
	for action in ["slot0","slot1","slot2","slot3","slot4","slot5","next","prev","flip"]:
		Main.I.controls.taps.erase(action)
	Main.I.trail.clear()
	Sfx.play("switch",-2.0,[1.0,0.75,1.125,0.89,1.335,1.5][next.index])
	PlayerCosmetics.swap_burst(next)

func rotate(step: int) -> void:
	if players.is_empty() or slots.size()<2:
		return
	var start := slots.find(leader().index)
	for i in range(1,slots.size()):
		var id := slots[posmod(start+step*i,slots.size())]
		var target := member(id)
		if target and not target.dying:
			switch_to(id)
			return

func assemble(ids: PackedInt32Array, base: Vector3, carry_lead: bool, exit_x := 0.0) -> void:
	slots = ids.duplicate()
	slots.sort()
	var old := players.duplicate()
	var front := leader() if carry_lead else null
	var x := clampf(front.position.x - base.x, 1.45, 3.6) if front else 1.45
	# Identity follows the player, positions follow the authored puzzle.
	var lead := ids.find(front.index) if front and not ids.is_empty() and member(ids[0]) else -1
	var entry_speed := front.velocity.x if front else 0.0
	players.clear()
	active_slot = maxi(0,lead)
	for id in ids:
		var offset := x-players.size()*0.66 if players.size()<3 else x+(players.size()-2)*0.66
		if exit_x>0:
			# Mirror the formation behind the returning leader, inside the flat seam.
			offset = exit_x-0.95+posmod(players.size()-active_slot,ids.size())*0.66
		var spot := base + Vector3(offset, Geometries.get_def(id).height_units() * 0.5 + 0.018, Player.PLANE_Z)
		var p: Player
		for candidate in old:
			if candidate.index == id:
				p = candidate
				old.erase(candidate)
				break
		if not p:
			p = CharacterManager.I.create_character(Geometries.get_def(id),id,spot)
			add_child(p)
		var speed := entry_speed if players.size()==active_slot else 0.0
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
