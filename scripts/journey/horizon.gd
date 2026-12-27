extends RefCounted
## Static silhouettes for each act, drawn once when a chamber changes.
const NIGHT := Color("14171e")


static func skyline(g, rng: RandomNumberGenerator, ink: Color, sky: Color, act: int) -> void:
	for layer in 2:
		var x := -160
		while x < 1440:
			var w := rng.randi_range(30, 94)
			var y := rng.randi_range(299, 471) + layer * 72
			if act in [1, 4, 6]:
				y += 65
			if act == 2:
				y += 37
			y = mini(y, 554)
			var c := sky.lerp(ink, 0.15 - layer * 0.105)
			g.draw_rect(Rect2(x, y, w, 860 - y), c)
			g.draw_rect(Rect2(x + w * 0.72, y, w * 0.28, 860 - y), c.darkened(0.31))
			if rng.randf() > 0.65:
				var mast := Vector2(x + 12, y - rng.randi_range(23, 80))
				g.draw_line(Vector2(x + 12, y), mast, c, 2)
				g.draw_circle(mast, 2.5, Color(ink, 0.72), true, -1, true)
			if rng.randf() > 0.65:
				g.draw_rect(Rect2(x + 5, y - 12, w * 0.5, 12), c)
			for j in 6:
				for k in 3:
					if rng.randf() > 0.59:
						g.draw_rect(Rect2(x + 6 + k * 7, y + 11 + j * 10, 3, 5), Color(ink, 0.28))
			x += w + rng.randi_range(3, 19)


static func score(g, ink: Color, seed_id: int) -> void:
	# Five lines curl through two wide arcs, with notes punched out of the paper.
	var base := 245 + seed_id % 4 * 15
	for j in 5:
		var points := PackedVector2Array()
		for i in range(-48,178):
			points.append(Vector2(i * 10, base + sin(i * 0.065 + seed_id) * 67 + j * 14))
		g.draw_polyline(points, Color(ink, 0.28), 1.4, true)
		for k in 2:
			var pos := points[56 + ((j * 21 + k * 59 + seed_id * 5) % 112)]
			g.draw_circle(pos, 6, Color(ink, 0.55), true, -1, true)
			g.draw_line(pos + Vector2(5, 0), pos + Vector2(5, -31), Color(ink, 0.50), 1.5, true)


static func inverted(g, rng: RandomNumberGenerator, ink: Color, sky: Color) -> void:
	var x := -160
	while x < 1440:
		var w := rng.randi_range(17, 75)
		var length := rng.randi_range(18, 155)
		var y := 126 + length
		var tint := sky.lerp(ink, 0.12)
		g.draw_rect(Rect2(x, 0, w, y), tint)
		g.draw_rect(Rect2(x, 0, 8, y), tint.darkened(0.28))
		g.draw_rect(Rect2(x + 9, y, 3, 19), tint)
		g.draw_rect(Rect2(x + 8, y + 17, 5, 5), Color(ink, 0.6))
		for j in 4:
			if length > 48:
				g.draw_rect(Rect2(x + 12, y - 13 - j * 10, 5, 2), Color(ink, 0.28))
		x += w + rng.randi_range(1, 12)


static func folded(g, rng: RandomNumberGenerator, ink: Color, sky: Color, act: int) -> void:
	for layer in 3:
		var x := -140
		while x < 1440:
			var width := rng.randi_range(175, 347)
			var foot := Vector2(x, 810)
			var peak := Vector2(
				x + width * rng.randf_range(0.19, 0.88), rng.randi_range(208, 368) + layer * 76
			)
			var c := sky.lerp(ink, 0.27 - 0.094 * layer)
			var end := foot + Vector2(width, 0)
			var crease := end - Vector2(width * 0.66, 0)
			g.draw_colored_polygon(PackedVector2Array([foot, peak, end]), c.darkened(0.31))
			g.draw_colored_polygon(PackedVector2Array([crease, peak, end]), c)
			g.draw_line(foot, peak, Color(ink, 0.29), 1.5, true)
			if act == 3:
				for j in 4:
					var t := 0.4 + j * 0.027
					g.draw_line(peak.lerp(foot, t), peak.lerp(end, t), Color(sky, 0.44), 2, true)
			x += int(width * 0.72)


static func crossing(g, ink: Color, sky: Color, n: int) -> void:
	var black := sky.lerp(ink, 0.14)
	var offset := n % 3 * 53
	for i in 3:
		var x := 173 + i * 524 - offset
		var y := 206 + i % 2 * 36
		g.draw_rect(Rect2(x - 13, y, 26, 835 - y), black)
		g.draw_rect(Rect2(x + 5, y, 8, 835 - y), black.darkened(0.28))
		g.draw_rect(Rect2(x - 17, y - 7, 34, 7), Color(ink, 0.55))
		for side in [-1, 1]:
			for j in range(1, 9):
				g.draw_line(
					Vector2(x, y + j * 9),
					Vector2(x + side * j * 32, 412),
					Color(ink, 0.32),
					1.5,
					true
				)
	g.draw_rect(Rect2(-480, 412, 2240, 16), black)
	g.draw_rect(Rect2(-480,416,2240,4), black.darkened(0.43))


static func draw(
	g, rng: RandomNumberGenerator, ink: Color, sky: Color, act: int, n: int, p: Vector2
) -> void:
	if act == 1:
		score(g, ink, n)
	if act == 2:
		inverted(g, rng, ink, sky)
	if act == 5:
		for k in 36:
			var v := Vector2.from_angle(k * TAU / 36)
			var center := p + v * rng.randi_range(166, 243)
			g.draw_set_transform(center, v.angle() + PI / 2)
			g.draw_rect(Rect2(-9, -12, 18, 24), Color(ink, 0.29))
			g.draw_line(Vector2(0, 18), Vector2(0, 108), Color(ink, 0.23), 2)
		g.draw_set_transform(Vector2.ZERO)
	if act in [3, 5, 6]:
		folded(g, rng, ink, sky, act)
	else:
		skyline(g, rng, ink, sky, act)
	if act == 4:
		crossing(g, ink, sky, n)
	bleed(g,ink,sky,act)


## Continue the city through the lower edge. Dark folded roofs are a separate
## foreground cutout below the skyline, behind all playable pieces.
static func bleed(g: Node2D, ink: Color, sky: Color, act: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2493+act*97
	var mountains := act in [3,5,6]
	var tone := sky.lerp(ink,0.155)
	for edge in [-1,1]:
		var x := -144 if edge<0 else 1432
		for i in 10:
			var h := rng.randi_range(352,562)
			if mountains:
				g.draw_colored_polygon(PackedVector2Array([Vector2(x-130,835),Vector2(x,h),Vector2(x+130,835)]),tone)
			else:
				g.draw_rect(Rect2(x-24,h,48,845-h),tone)
				g.draw_rect(Rect2(x-17,h+20,5,35),Color(ink,0.34))
			x += 52*edge
	for layer in 2:
		var x := -487.0
		while x<1860:
			var w := rng.randf_range(95,236)
			var y := rng.randf_range(541,667) + 75*layer
			var col := NIGHT.lerp(ink,0.074 if layer==0 else 0.032)
			var ridge := Vector2(x+w*rng.randf_range(0.23,0.78),y)
			var left := Vector2(x-42,869)
			var right := Vector2(x+w+96,869)
			var seam := left.lerp(right,0.46)
			g.draw_colored_polygon(PackedVector2Array([left,ridge,seam]),col.darkened(0.34))
			g.draw_colored_polygon(PackedVector2Array([seam,ridge,right]),col)
			g.draw_line(ridge,right,Color(ink,0.17),1.1,true)
			if layer==0:
				g.draw_line(ridge,ridge.lerp(seam,0.27),Color(ink,0.22),1,true)
			x += 0.73*w
