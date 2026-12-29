extends RefCounted
## The city and the printing plate are cached in a separate canvas item.
const Daylight = preload("res://scripts/art/daylight.gd")
const Art = preload("res://scripts/journey/print_art.gd")
const INK := Art.DARK
const IVORY := Art.PAPER
const ANGLE := -0.49
const ORIGIN := Vector2(943, 376)


static func color_for(id: int) -> Color:
	# The two red acts share a street tint. Give the later eclipse its own ink.
	return Color("ce415d") if id==5 else Color(Art.TINT[id])

static func print_city(g: Node2D, act: int, palette := -1, hour := -1.0, solar := 0, lunar := 0) -> void:
	var dye := color_for(palette if palette>=0 else act)
	var sky := INK.lerp(dye,0.07)
	var rng := RandomNumberGenerator.new()
	rng.seed = 973+act*211
	# Extend the printed sheet through letterboxed tablet and ultrawide layouts.
	g.draw_rect(Rect2(-1280,-720,3840,2160),INK)
	var p := Vector2(942, 317)
	for i in 12:
		g.draw_circle(p,343-i*9,Color(dye,0.009))
	Art.Horizon.distant(g,rng,dye,sky,act,act+3,p)
	g.draw_set_transform(p,0,Vector2.ONE*1.73)
	Daylight.stamp(g,dye,act,hour if hour>=0 else Daylight.local_hour(),0,sky,solar,lunar)
	g.draw_set_transform(Vector2.ZERO)
	if act==2:
		Art.Horizon.inverted(g,rng,dye,sky)
	if act in [3,5,6]:
		Art.Horizon.folded(g,rng,dye,sky,act)
	if act==4:
		Art.Horizon.crossing(g,dye,sky,act)
	# Distant roofline, water towers and a narrow lit face on each building.
	for layer in (2 if act in [0,1,2] else 0):
		var x := 654
		while x < 1234:
			var w := mini(rng.randi_range(19, 52), 1234 - x)
			var top := int(488 - 0.33 * (x - 660)) + layer * 83 + rng.randi_range(-59, 52)
			if x < 733:
				top = maxi(410, top)
			top = mini(top, 513)
			var shade := sky.lerp(IVORY,0.05) if layer == 0 else INK
			var light := sky.lerp(dye,0.28) if layer == 0 else Color("242835")
			if rng.randf() < 0.34:
				g.draw_line(Vector2(x + 9, top), Vector2(x + 9, top - 38), shade, 2)
				g.draw_circle(Vector2(x + 9, top - 38), 3, IVORY if layer == 0 else dye)
			g.draw_rect(Rect2(x, top, w, 1090 - top), shade)
			g.draw_rect(Rect2(x + w - 8, top, 8, 1090 - top), light)
			for i in range(4):
				for j in range(3):
					if rng.randf() < 0.44 and 5 + j * 5 < w:
						g.draw_rect(
							Rect2(x + 3 + j * 5, top + 7 + i * 10, 2.5, 5), Color(dye, 0.65)
						)
			x += w + rng.randi_range(2, 9)
	# Dark cutaway planes, leaving the original sun and title silhouette intact.
	for i in 13:
		var x := 629.0+i*52.0
		var top := 606+sin(i*1.39)*37
		var tone := INK.lerp(dye,0.055)
		Art.face(g,[x-54,1070, x+27,top,x+71,1070],tone)
		Art.face(g,[x+35,1070,x+27,top,x+96,1070],INK)
		g.draw_line(Vector2(x+27,top),Vector2(x+46,top+120),Color(dye,0.14),1.0,true)
	# Feather the print into the dark title column without covering the actors.
	g.draw_rect(Rect2(-1600,-920,2176,2840),INK)
	for i in 80:
		g.draw_rect(Rect2(576+i*2,-920,2,2840),Color(INK,1.0-smoothstep(0,80,i)))

static func ramp(g: Node2D, act: int, origin: Vector2, angle: float, scale: Vector2, detail: float) -> void:
	var dye := color_for(act)
	var hair := Color(IVORY,0.23)
	g.draw_set_transform(origin,angle,scale)
	g.draw_rect(Rect2(-385,6,741,38),Color(Color.BLACK,0.42))
	g.draw_rect(Rect2(-377,32,718,5),IVORY.darkened(0.28))
	g.draw_rect(Rect2(-381, 0, 728, 34), IVORY, true, -1, true)
	g.draw_rect(Rect2(-381, 41, 707, 3), IVORY, true, -1, true)
	g.draw_rect(Rect2(-328, 50, 592, 10), dye if act else Art.BLUE, true, -1, true)
	for i in range(12):
		g.draw_line(Vector2(-370 + 8 * i, 5), Vector2(-354 + 8 * i, 29), INK, 2, true)
	g.draw_set_transform(Vector2.ZERO)
	hair.a *= detail
	for x in [687, 1190]:
		for y in [81, 581]:
			g.draw_line(Vector2(x - 8, y), Vector2(x + 8, y), hair)
			g.draw_line(Vector2(x, y - 8), Vector2(x, y + 8), hair)
	for i in 3:
		var at := Vector2(1038+i*31,156+sin(i*4.0)*22)
		Art.face(g,[at.x-6,at.y,at.x+4,at.y-3,at.x,at.y+4],Color(IVORY,0.65*detail))
