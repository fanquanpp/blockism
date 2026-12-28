class_name PlayerInput
extends RefCounted
## Every producer owns its button until release. Latch taps between physics ticks.
var holds := {}
var taps := {}
var axis := 0.0
var blocked_run := ""
var blocked_axis := false
var wait_for_neutral := false
var stick := Vector2.ZERO:
	set(value):
		stick = value
		if is_zero_approx(value.x):
			wait_for_neutral = false

func press(source: String, action: String) -> void:
	if not holds.has(source):
		if not held(action):
			taps[action] = true
		holds[source] = action

func release(source: String) -> void:
	holds.erase(source)
	if blocked_run==source:
		blocked_run = ""

func held(action: String) -> bool:
	return holds.values().has(action)

func take(action: String) -> bool:
	return taps.erase(action)

func touch_drives_movement() -> bool:
	return not wait_for_neutral and absf(stick.x)>absf(axis) and held("left")==held("right")

func move_axis() -> float:
	var keys := int(held("right")) - int(held("left"))
	if keys != 0:
		return keys
	return stick.x if absf(stick.x) > absf(axis) else axis

# Resolve the device that actually drives movement, independent of UI focus.
func direction_source() -> String:
	if held("left")==held("right"):
		return ""
	return holds.find_key("left" if held("left") else "right")

func running(settings: SettingsManager) -> bool:
	var manual := held("sprint")
	var source := direction_source()
	if source:
		if source==blocked_run:
			return manual
		if source.begins_with("key"):
			return manual != settings.option("key_run")
		if source.begins_with("pad"):
			return manual != settings.option("pad_run")
		return manual
	if touch_drives_movement():
		return manual or settings.option("touch_sprint")
	if not blocked_axis and absf(axis)>=0.76 and absf(axis)>=absf(stick.x):
		return manual != settings.option("pad_run")
	return manual

func handoff(switching := false) -> void:
	# Movement can continue across a swap. A sprint belongs to its original
	# press or stick gesture. Crossing an ordinary street seam keeps both.
	if switching:
		wait_for_neutral = not is_zero_approx(stick.x)
		blocked_run = direction_source()
		blocked_axis = not is_zero_approx(axis)
	# A fresh press on this tick belongs to the selected actor. An older hold
	# stays consumed until release, including when another device is connected.
	for source in holds:
		var action: String = holds[source]
		if (action in ["jump","skill","flip"] or (switching and action=="sprint")) and not taps.has(action):
			holds[source] = ""

func clear() -> void:
	blocked_run = ""
	blocked_axis = false
	holds.clear()
	taps.clear()
	stick = Vector2.ZERO
	axis = 0.0
