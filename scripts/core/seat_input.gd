extends RefCounted
## Resolve device ownership before interpreting bindings or menu focus.
static func route(seats, e: InputEvent) -> bool:
	if seats.game.duet.active and not seats.game.duet.local: return false
	if seats.partner and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		var ui = seats.game.overlay
		# Menu focus follows the last device. Gameplay ownership never does.
		if e.device!=seats.pad1 and e.device!=seats.pad2:
			var button_down: bool = e is InputEventJoypadButton and e.pressed
			var moved: bool = e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_X and absf(e.axis_value)>0.4
			if not button_down and not moved: return true
			var join: bool = button_down and e.button_index==JOY_BUTTON_START
			if seats.pad2<0 and (join or seats.pad1>=0):
				seats.pad2 = e.device
				seats.game.toast("P2  ·  手柄已连接")
				if join: return true
			elif seats.pad1<0: seats.pad1 = e.device
			else: return true
		if e.device==seats.pad1: return false
		if e is InputEventJoypadMotion:
			if e.axis==JOY_AXIS_LEFT_X:
				var dead: float = seats.game.settings.option("deadzone")
				seats.second.axis = signf(e.axis_value)*clampf((absf(e.axis_value)-dead)/(0.85-dead),0,1)
			elif e.axis==JOY_AXIS_TRIGGER_RIGHT:
				if e.axis_value>0.55: seats.second.press("pad2.rt","sprint")
				elif e.axis_value<0.28: seats.second.release("pad2.rt")
		else:
			var button: String = ui.controller.play_action(e.button_index,seats.game.settings)
			var src := "pad2."+str(e.button_index)
			if not e.pressed: seats.second.release(src)
			elif e.button_index==JOY_BUTTON_START: ui.open("pause")
			elif button in ["prev","next"]: seats.cycle(-1 if button=="prev" else 1)
			elif button in ["jump","skill","left","right"]: seats.second.press(src,button)
		return true
	if not seats.local_pair() or not e is InputEventKey:
		return false
	var key: int = e.physical_keycode if e.physical_keycode else e.keycode
	var owner: String = seats.game.settings.key_owner(key)
	var action := owner
	# Hand the default redundant arrows to P2 only while sharing a keyboard.
	match owner:
		"alt_left": action = "p2_left"
		"alt_right": action = "p2_right"
		"alt_up": action = "p2_jump"
	if key==KEY_DOWN and action.is_empty() and seats.game.wells.port<0: action = "p2_skill"
	if not action.begins_with("p2_"):
		return false
	var source := "key2."+str(key)
	if not e.pressed:
		seats.second.release(source)
	elif not e.is_echo():
		if action=="p2_next":
			seats.cycle()
		else:
			seats.second.press(source,action.trim_prefix("p2_"))
	return true
