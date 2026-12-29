class_name RosterController
extends Node

@onready var game: Main = get_parent() as Main

var players: Array[Player] = []
# Single authority for both seats. Assignment swaps are atomic.
var seats: Array[Player] = [null,null]

func assign_partner(p: Player) -> void:
	if p and (p not in players or p==seats[0]): return
	seats[1] = p

func release_links(p: Player) -> void:
	var g := get_parent() as Main
	if g.abilities.owner==p: g.abilities.unbind()
	for mate in players:
		if mate.rider_of==p: mate.rider_of = null
		if mate.passages.has(p): mate.set_passage(p,false)
	if g.section:
		for item in g.section.pieces:
			item.occupants &= ~(1<<p.index)
			item.exposure.erase(p.index)
	g.devices.fold_guard.erase(p)

var pool: Dictionary[int, Player] = {}
# Compact HUD order, fixed character IDs for number keys and queued input.
var slots := PackedInt32Array()

func member(id: int) -> Player:
	for p in players:
		if p.index==id:
			return p
	return null

func leader() -> Player:
	return seats[0]

# Only the roster writes the controlled slot, including silent restores.
func assign_leader(id: int) -> bool:
	var target := member(id)
	if not target: return false
	if seats[1]==target: seats[1] = seats[0]
	seats[0] = target
	return true

func switch_to(slot: int) -> void:
	if game.duet.active: return
	if slot not in slots or players.is_empty():
		return
	var old := leader()
	var next := member(slot)
	if not next or next==old or next.dying:
		return
	if next==game.helpers.partner: return
	game.helpers.remember()
	game.helpers.note("swap")
	if game.expedition.active:
		game.expedition.swaps += 1
		game.expedition.used[next.index] = true
	old.release_control()
	game.controls.handoff(true)
	assign_leader(next.index)
	# Preserve simultaneous jump or ability presses for the incoming body.
	for action in ["slot0","slot1","slot2","slot3","slot4","slot5","next","prev","flip"]:
		game.controls.taps.erase(action)
	Sfx.play("switch",-2.0,[1.0,0.75,1.125,0.89,1.335,1.5][next.index])
	PlayerCosmetics.swap_burst(next)

func rotate(step: int) -> void:
	if players.is_empty() or slots.size()<2:
		return
	var start := slots.find(leader().index)
	for i in range(1,slots.size()):
		var id := slots[posmod(start+step*i,slots.size())]
		var target := member(id)
		if target and target!=game.helpers.partner and not target.dying:
			switch_to(id)
			return

func assemble(ids: PackedInt32Array, base: Vector3, carry_lead: bool, exit_x := 0.0) -> void:
	if ids.is_empty(): return
	var seen := 0
	for id in ids:
		if id<0 or id>=Geometries.PATHS.size() or (seen & (1<<id))!=0: return
		seen |= 1<<id
	slots = ids.duplicate()
	slots.sort()
	var front := leader() if carry_lead else null
	var x := clampf(front.position.x - base.x, 1.45, 3.6) if front else 1.45
	# Identity follows the player, positions follow the authored puzzle.
	var lead := ids.find(front.index) if front and not ids.is_empty() and member(ids[0]) else -1
	var entry_speed := 0.0
	if lead>=0 and not front.dying and not front.speed_buffed and front.dash<=0 and front.rush_time<=0:
		entry_speed = front.velocity.x
	for p in players:
		if p.index not in slots:
			p.park()
	game.controls.handoff()
	players.clear()
	seats.fill(null)
	var active_slot := maxi(0,lead)
	for id in ids:
		var offset := x-players.size()*0.66 if players.size()<3 else x+(players.size()-2)*0.66
		if exit_x>0:
			# Mirror the formation behind the returning leader, inside the flat seam.
			offset = exit_x-0.95+posmod(players.size()-active_slot,ids.size())*0.66
		var spot := base + Vector3(offset, Geometries.get_def(id).height_units() * 0.5 + 0.018, Player.PLANE_Z)
		var p: Player = pool.get(id)
		if not p:
			p = CharacterManager.I.create_character(Geometries.get_def(id),id,spot)
			p.game = get_parent() as Main
			pool[id] = p
			add_child(p)
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.show()
		move_child(p,-1)
		var speed := entry_speed if players.size()==active_slot else 0.0
		p.spawn_pos = spot
		p.reset_body(spot,Player.ResetPolicy.ENTRY)
		p.velocity.x = speed
		players.append(p)
	assign_leader(ids[active_slot])

func clear_team() -> void:
	for p in players:
		p.park()
	players.clear()
	slots.clear()
	seats.fill(null)
