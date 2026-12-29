extends RefCounted
## Opt-in fixed windows. No sampling or sorting during normal play.
var frames := PackedInt64Array()
var ticks := PackedInt64Array()
var previous := 0
var boot := 0

func _init() -> void:
	boot = Time.get_ticks_usec()

static func percentile(samples: PackedInt64Array, ratio: float) -> int:
	return samples[mini(samples.size()-1,int(samples.size()*ratio))] if samples.size() else 0

func render(g: Main) -> void:
	var now := Time.get_ticks_usec()
	if previous:
		frames.append(now-previous)
	else:
		print("BLOCKISM ready_us=",now-boot)
	previous = now
	if frames.size()<300: return
	frames.sort()
	ticks.sort()
	print("BLOCKISM ",JSON.stringify({
		"street":g.index, "mode":g.session.mode(g), "screen":g.overlay.screen,
		"frame_us_p50":percentile(frames,0.50),"frame_us_p95":percentile(frames,0.95),
		"logic_us_p95":percentile(ticks,0.95),"write_us":g.settings.write_us,
		"resident":g.city.resident.size(),"actors":g.players.size(),"pool":g.roster.pool.size(),
		"temporary":g.abilities.trails.size()+int(g.abilities.line!=null),
		"nodes":g.get_tree().get_node_count(),"static_bytes":OS.get_static_memory_usage(),
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}))
	frames.clear()
	ticks.clear()
