extends SceneTree
## Build the monochrome stock map used by the full-bleed paper shader.
## The dye is made of pressed fibres of varying thickness with shorter flecks.
## Regenerate using godot --headless --script tools/bake_stock.gd.
const EDGE := 256

func _initialize() -> void:
	var dye := Image.create(EDGE,EDGE,false,Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 855401
	for y in EDGE:
		for x in EDGE:
			dye.set_pixel(x,y,Color.WHITE * clampf(rng.randfn(0.5,0.115),0.1,0.90))
	for strand in 2700:
		var pos := Vector2(rng.randf()*EDGE,rng.randf()*EDGE)
		var a := rng.randf()*TAU
		var direction := Vector2(cos(a)*1.7,sin(a))
		var span := rng.randi_range(2,10)
		var value := rng.randfn(0,0.155)
		for n in span:
			var p := Vector2i(pos.floor().posmod(EDGE))
			var local := dye.get_pixelv(p).r
			var intensity := clampf(local+value*sin((n+0.5)/span*PI),0.0,1.0)
			dye.set_pixelv(p,Color.WHITE*intensity)
			pos += direction
			direction = direction.rotated(rng.randfn(0,0.072))
	quit(dye.save_png("res://assets/ink/stock.png"))
