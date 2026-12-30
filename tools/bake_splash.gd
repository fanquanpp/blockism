extends SceneTree
# The engine fits this first frame to the viewport before the scene is ready.
func _initialize() -> void:
	var sheet := Image.create(1280,720,false,Image.FORMAT_RGB8)
	sheet.fill(Color("14171e"))
	for i in Geometries.PATHS.size():
		var ink := Geometries.get_def(i).color
		for y in 40:
			var x := 578+i*22-int(y*0.12)
			var crease := int(17.0*y/40.0)
			sheet.fill_rect(Rect2i(x,340+y,crease,1),ink.darkened(0.32))
			sheet.fill_rect(Rect2i(x+crease,340+y,17-crease,1),ink)
			sheet.set_pixel(x+crease,340+y,ink.lightened(0.5))
	quit(sheet.save_png("res://assets/brand/first_frame.png"))
