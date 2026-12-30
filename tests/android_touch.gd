extends Node
## Isolated Android probe. Input comes from Android, never injected into PlayerInput.
var g: Main
var start := 0
var launch := -1
var y := 0.0
var down := 0
var frames := 0
var finger := -1
var timings: Array[int] = []
var last := 0
var samples := 0

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/name")!="Blockism Acceptance 25": return
	process_physics_priority = 100
	while not get_tree().current_scene is Main: await get_tree().process_frame
	g=get_tree().current_scene
	g.overlay.opening.finish()
	g.settings.change("quality",1)
	g.play()
	g.enter(0,false)
	for i in 55: await get_tree().process_frame
	var ui=g.overlay
	var pos: Vector2=ui.to_global(ui.deck.positions.jump)*Vector2(DisplayServer.window_get_size())/ui.get_viewport_rect().size
	print("TOUCH ready ",roundi(pos.x)," ",roundi(pos.y)," floor=",g.roster.leader().is_on_floor()," agile=",ProjectSettings.get_setting_with_override("input_devices/buffering/agile_event_flushing")," interpolation=",get_tree().physics_interpolation)
	RenderingServer.frame_post_draw.connect(drawn)

func _input(e: InputEvent) -> void:
	if not g or not e is InputEventScreenTouch: return
	if e.pressed:
		if finger>=0 or start or not g.roster.leader().is_on_floor(): return
		if g.overlay.deck.contacts.get(e.index,"")!="jump": return
		finger=e.index
		down=Time.get_ticks_usec()
		start=down
		launch=-1
		frames=0
		y=g.roster.leader().global_position.y
	elif e.index==finger:
		finger=-1
		print("TOUCH up_us ",Time.get_ticks_usec()-down)
		samples+=1
		if samples==10:
			fine.call_deferred()

func fine() -> void:
	g.settings.change("quality",2)
	for i in 24: await get_tree().process_frame
	timings.clear()
	var ui=g.overlay
	var pos: Vector2=ui.to_global(ui.deck.positions.jump)*Vector2(DisplayServer.window_get_size())/ui.get_viewport_rect().size
	print("TOUCH fine ",roundi(pos.x)," ",roundi(pos.y)," scale=",get_tree().root.scaling_3d_scale)

func _physics_process(_dt: float) -> void:
	if start and launch<0 and g.roster.leader().global_position.y>y+0.001:
		launch=Time.get_ticks_usec()-start

func drawn() -> void:
	var now:=Time.get_ticks_usec()
	if last: timings.append(now-last)
	last=now
	if timings.size()==300:
		timings.sort()
		print("TOUCH frame_us ",timings[150]," ",timings[285]," ",timings[297])
		timings.clear()
	if not start: return
	frames+=1
	var p:=g.roster.leader()
	if p.get_global_transform_interpolated().origin.y>y+0.01 or frames>10:
		print("TOUCH result ",launch," ",Time.get_ticks_usec()-start," ",frames," ",g.overlay.deck.pressure.jump)
		start=0
