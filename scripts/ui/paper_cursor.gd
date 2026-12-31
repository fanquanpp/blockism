extends RefCounted
## Rasterize a folded arrow only when its physical pixel size changes.
var idle := 0.0
var pixels := 0
var hidden := false
var active := OS.has_feature("pc") and DisplayServer.get_name()!="headless"

func shape(n: int) -> ImageTexture:
	var img := Image.create(n,n,false,Image.FORMAT_RGBA8)
	var border := PackedVector2Array([Vector2.ZERO,Vector2(31,19),Vector2(17,21),Vector2(9,32)])
	var paper := PackedVector2Array([Vector2(3,4),Vector2(26,18),Vector2(15,19),Vector2(10,27)])
	for y in n:
		for x in n:
			var p := Vector2(x+0.5,y+0.5)*32/n
			if Geometry2D.is_point_in_polygon(p,border):
				var c := Ink.NIGHT
				if Geometry2D.is_point_in_polygon(p,paper):
					c = Ink.PAPER if p.y<p.x*1.26 else Ink.GOLD
					if p.y>p.x*1.76:
						c = PrintArt.RED
				img.set_pixel(x,y,c)
	return ImageTexture.create_from_image(img)

func tick(ui,dt: float) -> void:
	if not active or not ui.get_window().has_focus():
		return
	var settings: SettingsManager = ui.game.settings
	idle += dt
	var n := clampi(roundi(32*settings.option("cursor_size")*ui.get_window().size.y/900.0),16,120)
	if n!=pixels:
		pixels = n
		Input.set_custom_mouse_cursor(shape(n))
	var hide: bool = ui.keys_only() or ui.pad or (settings.option("cursor_hide") and idle>settings.option("cursor_time") and ui.held.is_empty() and not ui.prefs.slider)
	if hide!=hidden:
		hidden = hide
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if hide else Input.MOUSE_MODE_VISIBLE

func restore() -> void:
	if active:
		if hidden:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.set_custom_mouse_cursor(null)
		pixels = 0
		hidden = false
		idle = 0.0
