extends RefCounted
## Opt-in fixed windows. No sampling or sorting during normal play.
var frames := PackedInt64Array()
var ticks := PackedInt64Array()
var world := PackedInt64Array()
var ui := PackedInt64Array()
var network := PackedInt64Array()
var decor := PackedInt64Array()
var loads := PackedInt64Array()
var previous := 0
var boot := 0

func _init() -> void:
	boot = Time.get_ticks_usec()

static func percentile(samples: PackedInt64Array, ratio: float) -> int:
	return samples[mini(samples.size()-1,int(samples.size()*ratio))] if samples.size() else 0

static func percent_over(samples: PackedInt64Array, threshold: int) -> float:
	if samples.is_empty(): return 0.0
	return 100.0*(samples.size()-samples.bsearch(threshold,false))/samples.size()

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
	world.sort()
	ui.sort()
	network.sort()
	decor.sort()
	loads.sort()
	print("BLOCKISM ",JSON.stringify({
		"device":OS.get_model_name(), "platform":OS.get_name(), "quality":g.settings.option("quality"),
		"refresh_hz":DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name()!="headless" else 0.0,
		"version":ProjectSettings.get_setting("application/config/version"),"rules":preload("res://data/rule_id.json").data.id,
		"room":g.session.room_key, "street":g.index if g.session.street else -1, "mode":g.session.mode(g), "screen":g.overlay.screen,
		"frame_us_p50":percentile(frames,0.50),"frame_us_p95":percentile(frames,0.95),
		"frame_us_p99":percentile(frames,0.99),"frame_us_max":frames[-1],
		"over_25ms_pct":percent_over(frames,25000),"over_50ms_pct":percent_over(frames,50000),
		"network_poll_us_p95":percentile(network,0.95),"decor_cpu_us_p95":percentile(decor,0.95),
		"decor_redraws":decor.size(),"world_draw_cpu_us_p95":percentile(world,0.95),"ui_draw_cpu_us_p95":percentile(ui,0.95),
		"prepare_us_max":percentile(loads,1.0),"prepares":loads.size(),
		"logic_us_p95":percentile(ticks,0.95),"write_us":g.settings.write_us,
		"resident":g.city.resident.size(),"actors":g.players.size(),"pool":g.roster.pool.size(),
		"temporary":g.abilities.trails.size()+int(g.abilities.line!=null),
		"nodes":g.get_tree().get_node_count(),"static_bytes":OS.get_static_memory_usage(),
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}))
	frames.clear()
	ticks.clear()
	world.clear()
	ui.clear()
	network.clear()
	decor.clear()
	loads.clear()
