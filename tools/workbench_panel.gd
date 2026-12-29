extends CanvasLayer
var game: Main
var info := Label.new()
var delay := 0.0
var slow := false
var slow_epoch := -1
var baseline := 1.0

func reset_speed() -> void:
	if not slow: return
	game.overlay.wheel.cancel()
	Engine.time_scale = baseline
	slow = false

func _exit_tree() -> void:
	if slow: Engine.time_scale = baseline

func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	info.position = Vector2(28,108)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_font_size_override("font_size",16)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("191b24ea")
	sheet.border_color = Color("f8b847")
	sheet.border_width_left = 4
	sheet.set_content_margin_all(12)
	info.add_theme_stylebox_override("normal",sheet)
	add_child(info)

func inspect() -> Dictionary:
	var body := game.roster.leader()
	if not body: return {}
	var samples := {}
	for piece in game.section.pieces:
		if piece.kind in ["grey","ice","veil","eye","catch","timed","mover","bellows","trace","cinder"]:
			samples[str(piece.name)] = {"kind":piece.kind,"timer":piece.timer,"phase":piece.progress,
				"active":piece.enabled,"occupants":piece.occupants,"exposure":piece.exposure.duplicate()}
	return {"environment":samples,"fog":game.devices.veiled,"ice":body.skiing,"grey":body.forced_phase,
		"street":Main.INDEX.data[Main.STREET_IDS.data[game.index]].id,
		"actor":body.def.slug,"position":[body.position.x,body.position.y],
		"velocity":[body.velocity.x,body.velocity.y],"life":Player.Life.keys()[body.life],
		"epoch":game.arrival,"loaded":game.city.resident.size(),"pool":game.roster.pool.size(),
		"circuits":game.section.circuits.duplicate(),"devices":game.section.pieces.size(),
		"fps":Engine.get_frames_per_second()}

func allowed() -> bool:
	return game.running and game.overlay.screen=="play" and not game.session.changing and not game.duet.active and not game.expedition.active and not game.wells.inside and not game.chapter.active and not game.overlay.wheel.visible

func _process(dt: float) -> void:
	if slow and (game.arrival!=slow_epoch or not game.running or game.overlay.screen!="play" or game.duet.active or game.expedition.active):
		reset_speed()
	info.visible = visible and allowed()
	delay -= dt/maxf(0.01,Engine.time_scale)
	if not info.visible or delay>0: return
	delay = 0.12
	var s := inspect()
	if not s: return
	var fps := "%d FPS"%s.fps if s.fps>1 else "..."
	info.text = "GM    %s   /   %s   %s    %s\n"%[s.street,s.actor,s.life,fps]
	info.text += "XY  %.2f   %.2f     V  %.2f   %.2f\n"%[s.position[0],s.position[1],s.velocity[0],s.velocity[1]]
	info.text += "Epoch %d    Rooms %d    Pool %d    Devices %d\n"%[s.epoch,s.loaded,s.pool,s.devices]
	info.text += "Circuits  "+str(s.circuits.keys())+"\n"
	info.text += "Fog %s    Ice %s    Grey %s    Fields %d\n"%[s.fog,s.ice,s.grey,s.environment.size()]
	info.text += "F2 HUD    F3/F4 Prev/Next    F5 Reset\nF6 Save    F7 Restore    F8 Death    F9 Log\nF10  "+("0.25x" if slow else "1.00x")

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.keycode<KEY_F2 or event.keycode>KEY_F10: return
	if not allowed(): return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo: command(event.keycode)

func command(key: Key) -> void:
	if not allowed(): return
	match key:
		KEY_F2: visible = not visible
		KEY_F3,KEY_F4:
			var target := Main.edge(game.index,"west" if key==KEY_F3 else "east")
			if target>=0:
				game.controls.clear()
				game.enter(target,false)
		KEY_F5: game.recall()
		KEY_F6: game.helpers.remember(true)
		KEY_F7: game.helpers.restore(true)
		KEY_F8: game.roster.leader().die()
		KEY_F9: print("WORKBENCH ",JSON.stringify(inspect()))
		KEY_F10:
			if slow: reset_speed()
			else:
				baseline = Engine.time_scale
				slow_epoch = game.arrival
				slow = true
				Engine.time_scale = baseline*0.25
	delay = 0
