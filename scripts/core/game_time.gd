extends RefCounted
## The wheel owns a single slowdown, restored even if focus or the room changes.
var saved_scale := 1.0
var slowing := false

func slow() -> void:
	if slowing: return
	saved_scale = Engine.time_scale
	slowing = true
	Engine.time_scale = saved_scale*0.16

func release() -> void:
	if not slowing: return
	slowing = false
	Engine.time_scale = saved_scale

static func realtime(dt: float) -> float:
	return dt/maxf(Engine.time_scale,0.01)
