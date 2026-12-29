extends Node2D
## Keep start-up independent of gameplay resources, fonts and imported scenes.
const MAIN := "res://scenes/Main.tscn"
const COLORS := ["de4435","f0bd36","4b96d6","b186ce","f7ebd4","f28441","b6b6b1"]
var elapsed := 0.0
var amount := 0.0
var quiet := false
var failed := false

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://city.cfg")==OK:
		quiet = cfg.get_value("access","reduce",false)==true
	failed = ResourceLoader.load_threaded_request(MAIN,"PackedScene")!=OK

func _process(dt: float) -> void:
	elapsed += dt
	var data := []
	var status := ResourceLoader.load_threaded_get_status(MAIN,data)
	if not data.is_empty():
		amount = maxf(amount,clampf(data[0],0,1))
	queue_redraw()
	if failed or status in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(MAIN)
	elif status==ResourceLoader.THREAD_LOAD_LOADED:
		set_process(false)
		var scene: PackedScene = ResourceLoader.load_threaded_get(MAIN)
		get_tree().change_scene_to_packed.call_deferred(scene)

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,size),Color("14171e"))
	var unit := minf(size.x/1280.0,size.y/720.0)
	for i in 7:
		var t := 1.0 if quiet else smoothstep(0,0.46,elapsed-i*0.058)
		var center := size*0.5+Vector2((i-3)*34,(1-t)*24)*unit
		if not quiet: center.y -= 6*sin(elapsed*4-i*0.7)*t
		draw_set_transform(center,(1-t)*0.48,Vector2.ONE*unit)
		var dye := Color(COLORS[i])
		if i==6:
			draw_arc(Vector2.ZERO,11,0,TAU,40,dye,6,true)
			continue
		draw_rect(Rect2(-14,-14,28,28),dye)
		draw_colored_polygon(PackedVector2Array([Vector2(-14,14),Vector2(14,-14),Vector2(14,14)]),dye.darkened(0.32))
	draw_set_transform(size*0.5,0,Vector2.ONE*unit)
	draw_rect(Rect2(-116,42,232,3),Color("30333e"))
	draw_rect(Rect2(-116,42,232*amount,3),Color("f6eedc"))
