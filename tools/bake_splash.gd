extends SceneTree
# The engine fits this first frame to the viewport before the scene is ready.
func _initialize() -> void:
	var sheet := Image.create(1280,720,false,Image.FORMAT_RGB8)
	sheet.fill(Color("14171e"))
	for i in Geometries.PATHS.size():
		sheet.fill_rect(Rect2i(582+20*i,340,16,40),Geometries.get_def(i).color)
	quit(sheet.save_png("res://assets/brand/first_frame.png"))
