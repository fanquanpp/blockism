extends RefCounted
## Static silhouettes for each act, drawn once when a chamber changes.
const NIGHT := Color("14171e")


# A repeat is made of complete bays, so its two edges meet even at the wrap.
static func distant_city(g: Node2D, ink: Color, sky: Color, act: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 381+act*59
	var haze := sky.lerp(ink,0.23).lerp(Color("dac8be"),0.09)
	for i in 48:
		var x := i*38-272
		var w := rng.randi_range(26,38)
		var y := 338+roundi(sin(i*TAU/16)*56)+rng.randi_range(-51,54)
		var tint := haze.lerp(sky,rng.randf_range(0.04,0.36))
		g.draw_rect(Rect2(x,y,w,780-y),tint)
		g.draw_rect(Rect2(x+w*0.68,y,w*0.32,780-y),tint.lerp(sky,0.35))
		if i%5==0:
			g.draw_rect(Rect2(x+4,y-32,w-10,32),tint)
			g.draw_rect(Rect2(x+9,y-71,3,39),tint)
			g.draw_circle(Vector2(x+10,y-71),2,ink.lerp(sky,0.33))
		elif i%3==1:
			PrintArt.face(g,[x,y,x+w,y-25,x+w,y],tint)

static func skyline(g: Node2D, rng: RandomNumberGenerator, ink: Color, sky: Color, act: int) -> void:
	for i in 24:
		var x := i*66-152
		var w := rng.randi_range(46,65)
		var y := rng.randi_range(318,457)+(32 if act in [1,4] else 0)
		var c := sky.lerp(ink,rng.randf_range(0.09,0.19))
		g.draw_rect(Rect2(x,y,w,860-y),c)
		g.draw_rect(Rect2(x+w*0.7,y,w*0.3,860-y),c.darkened(0.32))
		PrintArt.face(g,[x,y,x+w*0.7,y+16,x+w*0.7,y+155],Color(NIGHT,0.24))
		if i%3==0:
			g.draw_rect(Rect2(x+8,y-18,w-22,18),c)
			g.draw_rect(Rect2(x+13,y-63,2,48),c)
			g.draw_circle(Vector2(x+14,y-63),3,Color(ink,0.74))
		for j in 8:
			if rng.randf()>0.42:
				g.draw_rect(Rect2(x+6,y+9+j*12,w*0.46,4),Color(ink,0.24))
				g.draw_rect(Rect2(x+11,y+9+j*12,3,4),c)

# Sawtooth print halls and tall folded stair towers share a recessed window grid.
static func works(g: Node2D, ink: Color, sky: Color, act: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 749+act*13
	for i in 12:
		var x := i*164-332
		var w := rng.randi_range(94,148)
		var y := rng.randi_range(412,548)
		var tower := (i+act)%3==0
		if tower:
			w = 84
			y -= 144
		var edge := x+w
		var axis := x+w*0.68
		var wall := NIGHT.lerp(ink,0.105)
		var lit := sky.lerp(ink,0.26)
		var dark := NIGHT.darkened(0.34)
		g.draw_rect(Rect2(x,y,w,810-y),wall)
		g.draw_rect(Rect2(axis,y,edge-axis,810-y),dark)
		PrintArt.face(g,[x,y,axis,y,axis,y+137],Color(ink,0.09))
		PrintArt.face(g,[axis,y+74,edge,y,edge,y+148],wall.darkened(0.28))
		if tower:
			PrintArt.face(g,[x,y,axis,y-54,axis,y+18],lit)
			PrintArt.face(g,[axis,y-54,edge,y,axis,y+18],dark)
			g.draw_rect(Rect2(x+9,y-78,5,71),wall)
			g.draw_rect(Rect2(x+9,y-78,5,9),ink.lerp(sky,0.32))
			for j in 3:
				g.draw_rect(Rect2(x+9+j*15,y+28,8,134),dark)
				g.draw_rect(Rect2(x+9+j*15,y+28,4,57+j*24),lit)
		else:
			if (i+act)%3==1:
				for j in 3:
					var a := x+w*j/3.0
					var b := x+w*(j+1)/3.0
					PrintArt.face(g,[a,y,b,y-29,b,y],wall)
					PrintArt.face(g,[a,y,b,y-29,b-8,y-12],lit)
			else:
				# Rooftop water tank with a hipped lid and cross-braced legs.
				var cx := x+w*0.46
				for side in [-1,1]:
					g.draw_line(Vector2(cx+side*16,y-34),Vector2(cx+side*20,y),wall,6)
					g.draw_line(Vector2(cx-side*16,y-34),Vector2(cx+side*20,y),wall,3)
				g.draw_rect(Rect2(cx-25,y-82,50,49),wall)
				g.draw_rect(Rect2(cx+9,y-82,16,49),dark)
				PrintArt.face(g,[cx-30,y-82,cx,y-104,cx+30,y-82],dark)
				PrintArt.face(g,[cx-30,y-82,cx,y-104,cx+9,y-82],lit)
				g.draw_rect(Rect2(cx-25,y-54,50,5),lit)
			for row in 4:
				g.draw_rect(Rect2(x+7,y+10+row*22,w*0.57,15),dark)
				for col in 5:
					if rng.randf()>0.42:
						var pane := ink.lerp(Color("ffe1ad"),0.32)
						g.draw_rect(Rect2(x+10+col*w*0.105,y+13+row*22,w*0.073,8),Color(pane,rng.randf_range(0.18,0.48)))

static func viaduct(g: Node2D, ink: Color, sky: Color) -> void:
	var steel := sky.lerp(ink,0.035)
	for i in 6:
		var x := -146+i*262
		g.draw_rect(Rect2(x,416,24,410),steel)
		g.draw_rect(Rect2(x+16,416,8,410),NIGHT)
		PrintArt.face(g,[x+24,484,x+24,422,x+90,422],steel)
		PrintArt.face(g,[x+262,484,x+196,422,x+262,422],steel)
	g.draw_rect(Rect2(-146,412,1572,16),steel)
	g.draw_rect(Rect2(-146,415,1572,5),NIGHT)

static func tram(g: Node2D, ink: Color) -> void:
	for i in 3:
		var x := i*82
		g.draw_rect(Rect2(x,389,79,23),NIGHT)
		g.draw_rect(Rect2(x,389,79,4),NIGHT.lerp(ink,0.54))
		for j in 6:
			g.draw_rect(Rect2(x+5+j*12,396,9,8),ink.lerp(Color("ffc588"),0.5).darkened(0.35))
	PrintArt.face(g,[243,389,259,412,243,412],NIGHT)
	g.draw_circle(Vector2(253,406),2,Color("ffdc9e"))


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
		g.draw_rect(Rect2(x, -40, w, y+40), tint)
		g.draw_rect(Rect2(x, -40, 8, y+40), tint.darkened(0.28))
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
	g.draw_rect(Rect2(-146, 412, 1572, 16), black)
	g.draw_rect(Rect2(-146,416,1572,4), black.darkened(0.43))


static func distant(
	g, rng: RandomNumberGenerator, ink: Color, sky: Color, act: int, n: int, p: Vector2
) -> void:
	if act == 1:
		score(g, ink, n)
	if act == 5:
		for k in 36:
			var v := Vector2.from_angle(k * TAU / 36)
			var center := p + v * rng.randi_range(166, 243)
			g.draw_set_transform(center, v.angle() + PI / 2)
			g.draw_rect(Rect2(-9, -12, 18, 24), Color(ink, 0.29))
			g.draw_line(Vector2(0, 18), Vector2(0, 108), Color(ink, 0.23), 2)
		g.draw_set_transform(Vector2.ZERO)

# The same silhouettes repeat at a fixed world spacing. Three copies cover
# both sides of the wrapped origin even in landscape ultra-wide mode.
static func city(g: Node2D, act: int, ink: Color, sky: Color, state: int, period: float) -> void:
	var rng := RandomNumberGenerator.new()
	for tile in range(-1,2):
		g.draw_set_transform(Vector2(tile*period,0))
		rng.state = state
		if act==2:
			inverted(g,rng,ink,sky)
		if act in [3,5,6]:
			folded(g,rng,ink,sky,act)
		else:
			skyline(g,rng,ink,sky,act)
	g.draw_set_transform(Vector2.ZERO)

static func foreground(g: Node2D, act: int, ink: Color, period: float) -> void:
	for tile in range(-1,2):
		g.draw_set_transform(Vector2(tile*period,0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 2493+act*97
		roofs(g,rng,ink)
	g.draw_set_transform(Vector2.ZERO)

static func roofs(g: Node2D, rng: RandomNumberGenerator, ink: Color) -> void:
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
