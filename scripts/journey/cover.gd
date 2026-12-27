extends RefCounted
## The city and the printing plate are cached in a separate canvas item.
const Art = preload("res://scripts/journey/print_art.gd")
const INK := Art.DARK
const IVORY := Art.PAPER
const RED := Color("ff5039")
const ANGLE := -0.49
const ORIGIN := Vector2(943, 376)


static func print_city(g: Node2D) -> void:
	# Extend the printed sheet through letterboxed tablet and ultrawide layouts.
	g.draw_rect(Rect2(-1280,-720,3840,2160),INK)
	var p := Vector2(942, 317)
	var hair := Color(IVORY, 0.23)
	for r in [257, 266, 306]:
		g.draw_arc(p, r, -1.87, 3.99, 190, hair, 1, true)
	for i in 80:
		var v := Vector2.from_angle(i * TAU / 80)
		g.draw_line(p + v * 269, p + v * (281 if i % 5 == 0 else 272), hair, 1, true)
	g.draw_circle(p, 233, RED, true, -1, true)
	for i in range(18):
		var d := 24 + i * 12
		var w := sqrt(233 * 233 - d * d)
		g.draw_line(p + Vector2(-w, d), p + Vector2(w, d), INK, 1.4 + 0.48 * i, true)
	# Distant roofline, water towers and a narrow lit face on each building.
	var rng := RandomNumberGenerator.new()
	rng.seed = 973
	for layer in 2:
		var x := 654
		while x < 1234:
			var w := mini(rng.randi_range(19, 52), 1234 - x)
			var top := int(488 - 0.33 * (x - 660)) + layer * 83 + rng.randi_range(-59, 52)
			if x < 733:
				top = maxi(410, top)
			top = mini(top, 513)
			var shade := Color("262431") if layer == 0 else INK
			var light := Color("563330") if layer == 0 else Color("242835")
			if rng.randf() < 0.34:
				g.draw_line(Vector2(x + 9, top), Vector2(x + 9, top - 38), shade, 2)
				g.draw_circle(Vector2(x + 9, top - 38), 3, IVORY if layer == 0 else RED)
			g.draw_rect(Rect2(x, top, w, 1090 - top), shade)
			g.draw_rect(Rect2(x + w - 8, top, 8, 1090 - top), light)
			for i in range(4):
				for j in range(3):
					if rng.randf() < 0.44 and 5 + j * 5 < w:
						g.draw_rect(
							Rect2(x + 3 + j * 5, top + 7 + i * 10, 2.5, 5), Color(RED, 0.65)
						)
			x += w + rng.randi_range(2, 9)
	# Dark cutaway planes, leaving the original sun and title silhouette intact.
	for i in 13:
		var x := 629.0+i*52.0
		var top := 606+sin(i*1.39)*37
		var tone := INK.lerp(Color("603530"),0.11)
		Art.face(g,[x-54,1070, x+27,top,x+71,1070],tone)
		Art.face(g,[x+35,1070,x+27,top,x+96,1070],INK)
		g.draw_line(Vector2(x+27,top),Vector2(x+46,top+120),Color(RED,0.14),1.0,true)
	g.draw_set_transform(ORIGIN, ANGLE)
	g.draw_rect(Rect2(-381, 0, 728, 34), IVORY, true, -1, true)
	g.draw_rect(Rect2(-381, 41, 707, 3), IVORY, true, -1, true)
	g.draw_rect(Rect2(-328, 50, 592, 10), Art.BLUE, true, -1, true)
	for i in range(12):
		g.draw_line(Vector2(-370 + 8 * i, 5), Vector2(-354 + 8 * i, 29), INK, 2, true)
	g.draw_set_transform(Vector2.ZERO)
	for x in [687, 1190]:
		for y in [81, 581]:
			g.draw_line(Vector2(x - 8, y), Vector2(x + 8, y), hair)
			g.draw_line(Vector2(x, y - 8), Vector2(x, y + 8), hair)
	for i in 3:
		var at := Vector2(1038+i*31,156+sin(i*4.0)*22)
		Art.face(g,[at.x-6,at.y,at.x+4,at.y-3,at.x,at.y+4],Color(IVORY,0.65))
