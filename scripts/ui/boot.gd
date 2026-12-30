extends Node2D
## Stream artwork first. Resolve interdependent GDScript classes on the main thread.
const MAIN := "res://scenes/Main.tscn"
const COLORS := ["de4435","f0bd36","4b96d6","b186ce","f7ebd4","f28441","b6b6b1"]
var elapsed := 0.0
var amount := 0.0
var quiet := false
var pending: Array[String] = []
var ready_assets: Array[Resource] = []
var total := 0

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://city.cfg")==OK:
		quiet = cfg.get_value("access","reduce",false)==true
	for file in ResourceLoader.list_directory("res://assets/ink/"):
		if file.ends_with(".png"): request("res://assets/ink/"+file)
	request("res://data/ui/body.tres")
	total = pending.size()+1

func request(path: String) -> void:
	if ResourceLoader.load_threaded_request(path)==OK: pending.append(path)

func _exit_tree() -> void:
	for path in pending: ResourceLoader.load_threaded_get(path)

func _process(dt: float) -> void:
	elapsed += dt
	for i in range(pending.size()-1,-1,-1):
		var path := pending[i]
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		ready_assets.append(ResourceLoader.load_threaded_get(path))
		pending.remove_at(i)
	amount = float(ready_assets.size())/total
	queue_redraw()
	if pending.is_empty():
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(MAIN)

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
		var a := Vector2(-10,-16)
		var b := Vector2(16,-12)
		var c := Vector2(10,16)
		var d := Vector2(-16,11)
		draw_colored_polygon([a,b,c,d],dye)
		draw_colored_polygon([a,c,d],dye.darkened(0.38))
		draw_colored_polygon([a,b,Vector2(5,-3)],dye.lightened(0.26))
		draw_line(a,c,Color("f6eedc"),1,true)
	draw_set_transform(size*0.5,0,Vector2.ONE*unit)
	preload("res://scripts/ui/fold_meter.gd").draw(self,Vector2(-116,44),232,amount,Color("eb4f36"),Color("f6eedc"),0.8)
