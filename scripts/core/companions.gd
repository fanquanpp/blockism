extends RefCounted
## Local play and in-room checkpoints. Never serialize object references.
const Snapshot = preload("res://scripts/core/room_snapshot.gd")
var game: Main
var stats := preload("res://scripts/core/journey_stats.gd").new()
var pad1 := -1
var pad2 := -1

func local_pair() -> bool:
	return partner!=null and (not game.duet.active or game.duet.local)

func release_pads() -> void:
	pad1 = -1
	pad2 = -1
	second.clear()

var report := false
var second := PlayerInput.new()
var partner: Player:
	get: return game.roster.seats[1] if game else null
	set(value): game.roster.assign_partner(value)
var coop := false
var undo := {}
var checkpoint := {}
var hint_level := 0
var stale := 0.0
var far := -INF
var pulse := 0.0
var pair := Vector2i(-1,-1)

func available() -> bool:
	return game.running and not game.expedition.active and not game.wells.inside and not game.players.is_empty()

func reset() -> void:
	report = false
	game.overlay.pair_deck.clear()
	if not coop:
		release_pads()
	undo.clear()
	checkpoint.clear()
	hint_level = 0
	stale = 0
	far = -INF
	pulse = 0
	partner = null
	second.clear()
	if coop and available():
		cycle()

func cycle(direction := 1) -> void:
	if game.players.size()<2:
		return
	var start := game.players.find(partner)
	for step in range(1,game.players.size()+1):
		var p := game.players[posmod(start+step*direction,game.players.size())]
		if p!=game.roster.leader() and not p.dying:
			if p==partner: return
			if partner: partner.release_control()
			partner = p
			second.clear()
			return

func controller(p: Player) -> PlayerInput:
	return second if p==partner else game.controls

const SeatInput = preload("res://scripts/core/seat_input.gd")

func input(e: InputEvent) -> bool:
	return SeatInput.route(self,e)

func note(key: String) -> void:
	if game.expedition.workshop.live: return
	if available():
		stats.cfg = game.settings.cfg
		stats.active = true
		stats.note(key)

func connect_pair(a: Player, b: Player) -> void:
	pair = Vector2i(a.index,b.index)
	pulse = 0.72
	note("pair%d%d"%[mini(a.index,b.index),maxi(a.index,b.index)])
	note("help%d"%a.index)

func remember(manual := false) -> void:
	if not available():
		return
	var a := game.abilities
	var codec := Snapshot.new()
	var snap := { "version":Snapshot.VERSION,"room":game.arrival, "time":game.clock, "circuits":game.section.circuits.duplicate(),
		"lead":game.roster.leader().index, "partner":partner.index if partner else -1, "bodies":{}, "parts":{}, "trails":[],
		"devices":codec.capture(game.devices,Snapshot.DEVICE), "skills":codec.capture(a,Snapshot.SKILLS),
		"line":a.line!=null, "extra":game.chapter.snapshot() }
	for p in game.players:
		if p.dying:
			return
		snap.bodies[p] = codec.capture(p,Snapshot.BODY)
	for item in game.section.pieces:
		snap.parts[item] = [codec.capture(item,Snapshot.PIECE),item.enabled]
	for t in a.trails:
		snap.trails.append([t.position,t.width,t.timer,t.trail_color])
	snap = codec.refs(snap,false)
	if not codec.valid: return
	Snapshot.seal(snap)
	if manual:
		checkpoint = snap
	else:
		undo = snap

func valid_snapshot(stored: Dictionary) -> bool:
	return matches_room(Snapshot.new().decode(game,stored))

func matches_room(snap: Dictionary) -> bool:
	if snap.get("room",-1)!=game.arrival or not game.roster.member(snap.lead): return false
	if snap.bodies.size()!=game.players.size() or snap.parts.size()!=game.section.pieces.size(): return false
	return true

func restore(manual := false) -> void:
	var codec := Snapshot.new()
	var plan := codec.plan(game,checkpoint if manual else undo)
	if not available() or plan==null:
		game.toast("本段还没有记录")
		return
	game.session.submit(game,game.arrival,_restore_plan.bind(plan,manual))

func _restore_plan(plan: Snapshot.RestorePlan,manual: bool) -> void:
	var snap := plan.snapshot
	var codec := Snapshot.new()
	var a := game.abilities
	a.reset()
	note("restore" if manual else "undo")
	game.clock = plan.clock
	game.section.circuits = snap.circuits.duplicate()
	game.roster.assign_leader(plan.lead)
	partner = game.roster.member(plan.partner) if coop else null
	if coop and not partner:
		cycle()
	for body in plan.actors:
		body.actor.reset_body(body.position,Player.ResetPolicy.RESTORE)
	for body in plan.actors:
		codec.apply(body.actor,body.state)
		body.actor.reset_physics_interpolation()
	for device in plan.devices:
		codec.apply(device.piece,device.state)
		device.piece.set_solid(device.solid)
		device.piece.reset_physics_interpolation()
	codec.apply(game.devices,snap.devices)
	codec.apply(a,snap.skills)
	if plan.line:
		a.line = a.platform(a.owner.position.x,a.anchor.midpoint().y,0.01)
	for data in plan.effects:
		var t := a.platform(data.position.x,data.position.y,data.width)
		t.timer = data.timer
		t.trail_color = data.color
		a.trails.append(t)
	if a.line: a.sync_line()
	game.chapter.restore(snap.extra)
	game.controls.clear()
	second.clear()
	game.follow.reset()
	undo = {}
	game.toast("已回到记录点" if manual else "已撤销上一步")

func solo_reset() -> void:
	if not available():
		return
	remember()
	var p := game.roster.leader()
	game.roster.release_links(p)
	p.recall_to(game.devices.respawn_for(p))
	game.follow.reset()
	game.toast("已单独复位")

func tick(dt: float) -> void:
	stats.sample(game,dt)
	pulse = maxf(0,pulse-dt)
	if not available():
		return
	var p := game.roster.leader()
	if p.position.x>far+0.6:
		far = p.position.x
		stale = 0
	else:
		stale += dt
	if not game.duet.active and (game.controls.taps.has("skill") or second.taps.has("skill")):
		remember()

func request_hint() -> void:
	hint_level = mini(3,hint_level+1)
	var p := game.roster.leader()
	var hint := game.section.next_instruction(p.position.x)
	var item := target()
	if item and hint_level==1 and game.settings.option("notes"):
		hint = "留意光圈中的机关"
	elif item and item.role()>=0 and hint_level==2:
		hint = Geometries.get_def(item.role()).name+"  ·  "+game.overlay.LABELS[item.role()]
	elif item and hint_level>=3 and item.instruction:
		hint = item.instruction
	game.toast(hint if hint else "观察前方的机关和同伴的位置")

func target() -> CityPiece:
	var best: CityPiece
	var dist := INF
	for part in game.section.pieces:
		if part.lit or part.kind in ["floor","thin","door","mover","wall","mark","ice","grey"] or (part.circuit and game.section.opened(part.circuit)):
			continue
		var d := part.midpoint().distance_to(game.roster.leader().position)
		if d<dist:
			best = part
			dist = d
	return best

func draw(ui) -> void:
	var cam := game.camera
	if partner:
		var lead := game.roster.leader()
		for p: Player in [lead,partner]:
			var first := (p==lead)!=game.duet.guest
			var at := cam.unproject_position(p.global_position)-Vector2(0,54*p.gravity_dir)
			if absf(lead.position.x-partner.position.x)<0.7: at.x += -20 if first else 20
			ui.draw_rect(Rect2(at-Vector2(18,14),Vector2(36,28)),Color(Ink.NIGHT,0.92))
			Ink.center(ui,at,"P1" if first else "P2",18,Ink.MINT if first else Ink.GOLD,true,32)
	if pulse>0 and not SettingsManager.reduced_motion:
		var a := game.roster.member(pair.x)
		var b := game.roster.member(pair.y)
		if a and b:
			var start := cam.unproject_position(a.position)
			var end := cam.unproject_position(b.position)
			ui.draw_line(start,end,Color(a.def.color,pulse),3,true)
			ui.draw_circle(start.lerp(end,1-pulse/0.72),5,b.def.color)
	if not game.settings.option("notes") or not available():
		return
	if hint_level>0 or stale>24 or game.section.mistakes>=3:
		var item := target()
		if item:
			var point := cam.unproject_position(item.midpoint())
			var radius := 36.0 if SettingsManager.reduced_motion else 36+sin(game.clock*4)*4
			ui.draw_arc(point,radius,0,TAU,42,Ink.GOLD,2,true)
			if item.role()>=0 and (hint_level>=2 or stale>45 or game.section.mistakes>=5):
				Ink.actor(ui,item.role(),point-Vector2(0,60),34)
	for p in game.players:
		var at := cam.unproject_position(p.position)
		if p.index==2 and p.is_active and p.is_on_floor():
			var closest := INF
			for slab in game.section.pieces:
				if slab.kind!="floor" or p.position.x<slab.global_position.x or p.position.x>slab.global_position.x+slab.width:
					continue
				var y := slab.global_position.y-(slab.height if p.gravity_dir>0 else 0.0)
				var delta := (y-p.position.y)*p.gravity_dir
				if delta>0.1 and delta<closest:
					closest = delta
			if closest<INF:
				var mark := cam.unproject_position(p.position+Vector3.UP*closest*p.gravity_dir)
				ui.draw_line(mark-Vector2(16,0),mark+Vector2(16,0),Ink.BLUE,3,true)
		if p.armed or p.outlined>0 or p.silence>0:
			ui.draw_arc(at,32,0,TAU*clampf(maxf(p.outlined/4,p.silence/3) if not p.armed else 1.0,0,1),40,p.def.color,3,true)
		if p.index==0 and not p.dash_ready:
			Ink.dash(ui,at+Vector2(-16,32),at+Vector2(16,32),Ink.MUTED)
