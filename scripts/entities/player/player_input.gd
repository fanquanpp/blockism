class_name PlayerInput
extends RefCounted
## Every producer owns its button until release. Latch taps between physics ticks.
var holds := {}
var taps := {}
var axis := 0.0
var stick := Vector2.ZERO

func press(source: String, action: String) -> void:
	if not holds.has(source):
		if not held(action):
			taps[action] = true
		holds[source] = action

func release(source: String) -> void:
	holds.erase(source)

func held(action: String) -> bool:
	return holds.values().has(action)

func take(action: String) -> bool:
	return taps.erase(action)

func touch_drives_movement() -> bool:
	return absf(stick.x)>absf(axis) and held("left")==held("right")

func move_axis() -> float:
	var keys := int(held("right")) - int(held("left"))
	if keys != 0:
		return keys
	return stick.x if absf(stick.x) > absf(axis) else axis

func clear() -> void:
	holds.clear()
	taps.clear()
	stick = Vector2.ZERO
	axis = 0.0
