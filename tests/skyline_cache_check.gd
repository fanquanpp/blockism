extends SceneTree

var times := []
var sheet := Node2D.new()

func _initialize() -> void:
	root.add_child(sheet)
	sheet.draw.connect(measure)

func measure() -> void:
	var start := Time.get_ticks_usec()
	for layer in 5:
		PrintArt.scenery(sheet,layer,times.size() % 2)
	times.append(Time.get_ticks_usec()-start)
	if times.size()==42:
		var warm := times.slice(2)
		warm.sort()
		print("skyline alternating acts, 5 layers, median us: ",warm[20]," p95: ",warm[37])
		quit()
	else:
		sheet.queue_redraw.call_deferred()
