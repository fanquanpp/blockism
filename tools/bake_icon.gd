extends SceneTree
## Keep the launcher artwork separate from the Android mask and monochrome layer.
func _initialize() -> void:
	var paper := Image.load_from_file(ProjectSettings.globalize_path("res://assets/ink/rag_stock.png"))
	if paper==null or paper.is_empty():
		quit(1)
		return
	for output in ["res://icon.png","res://assets/brand/icon_192.png","res://assets/brand/icon_bg_432.png","res://assets/brand/icon_fg_432.png","res://assets/brand/icon_mono_432.png"]:
		var source := "res://art_source/brand_layers/"+String(output).get_file()
		var image := Image.new()
		if image.load(ProjectSettings.globalize_path(source))!=OK:
			push_error(source)
			quit(1)
			return
		var size := 256 if output=="res://icon.png" else (192 if "192" in output else 432)
		image.resize(size,size,Image.INTERPOLATE_LANCZOS)
		if not "mono" in output:
			emboss(image,paper,size)
		if image.save_png(output)!=OK:
			quit(1)
			return
	quit()

# Apply the same paper relief at each export size without moving adaptive masks.
func emboss(image: Image, paper: Image, size: int) -> void:
	image.convert(Image.FORMAT_RGBA8)
	var grain := paper.duplicate() as Image
	grain.resize(size,size,Image.INTERPOLATE_LANCZOS)
	for y in size:
		for x in size:
			var c := image.get_pixel(x,y)
			if c.a==0: continue
			var d := (x*0.63+y)/size-0.81
			var crease := signf(d)*maxf(0,1-absf(d)*34)
			var relief := (grain.get_pixel(x,y).r-0.6)*0.76+crease*0.22
			if d<0: relief += 0.024
			var edge := Color(1,0.95,0.79,c.a) if relief>0 else Color(0.04,0.02,0.05,c.a)
			image.set_pixel(x,y,c.lerp(edge,minf(absf(relief),0.46)))
