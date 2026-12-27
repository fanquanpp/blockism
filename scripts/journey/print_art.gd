class_name PrintArt
extends RefCounted

const PAPER = Color("f6eedc")
const DARK = Color("14171e")
const RED = Color("f34932")
const GOLD = Color("ffcd47")
const BLUE = Color("42bada")
const TINT = ["f34932", "42bada", "bf91ff", "e1cdb7", "ff8844", "f34932", "ffc83e"]
const ACT = [
	"序幕    画错了",
	"第一幕    黑里有声音",
	"第二幕    看不见的路",
	"第三幕    被擦掉的部分",
	"第四幕    彼此之间",
	"终幕    让它记起",
	"尾声    自己成为颜色"
]


static func act(n: int) -> int:
	n = int(preload("res://scripts/journey/chapters.json").data[n].get("after",n+1))-1
	return int(n >= 2) + int(n >= 9) + int(n >= 16) + int(n >= 23) + int(n >= 30) + int(n >= 33)


static func band(g: Node2D, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	g.draw_line(a, b, c, w, true)


const Horizon = preload("res://scripts/journey/horizon.gd")


static func world(g: Node2D, n: int, leaf: int) -> void:
	var a := act(n)
	var ink := Color(TINT[a])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1037 + leaf * 277
	var p := Vector2(800 - a % 3 * 145, 284)
	var sky := DARK.lerp(ink, 0.055)
	g.draw_rect(Rect2(-480,-150,2240,1010), sky)
	for i in range(-8,29):
		band(g, Vector2(i * 64, -120), Vector2(i * 64, 812), 1, Color(PAPER, 0.045))
	for i in range(-3,12):
		band(g, Vector2(-480,128+i*64), Vector2(1760,128+i*64), 1, Color(PAPER, 0.045))
	g.draw_circle(p, 135, ink.darkened(0.37), true, -1, true)
	# A narrow second impression and two paper planes on the solar disc.
	# Keep the original RNG sequence so skyline silhouettes remain identical.
	var fold := p+Vector2(-128,40)
	g.draw_colored_polygon(PackedVector2Array([fold,p+Vector2(-35,-129),p+Vector2(57,-121)]),Color(PAPER,0.042))
	g.draw_colored_polygon(PackedVector2Array([fold,p+Vector2(57,-121),p+Vector2(31,-54)]),Color(DARK,0.064))
	g.draw_arc(p,134,-2.96,-0.73,74,Color(PAPER,0.21),1.1,true)
	for i in 19:
		var ray := Vector2.from_angle(-2.82+i*0.058)
		band(g,p+ray*161,p+ray*(171 if i%6==0 else 164),1,Color(PAPER,0.24 if i%6==0 else 0.13))
	for r in [150, 159, 174]:
		g.draw_arc(p, r, 0, TAU, 132, Color(ink, 0.4), 1, true)
	for i in 12:
		var offset := Vector2(0, 8 * i)
		band(g, p + Vector2(-154, 18) + offset, p + Vector2(154, 18) + offset, 2 + i * 0.4, sky)
	if a == 2 or a == 5:
		g.draw_circle(p + Vector2(37, -12), 115, sky, true, -1, true)
	for i in 5:
		var q := Vector2(rng.randi_range(0, 1050), rng.randi_range(180, 410))
		band(g, q, q + Vector2(144, -47), rng.randi_range(1, 6), Color(PAPER, 0.18))
	for i in 14:
		var pos := Vector2(rng.randf_range(50, 1210), rng.randf_range(166, 498))
		pos.y += sin(leaf + i) * 6
		g.draw_set_transform(pos, PI / 4)
		g.draw_rect(Rect2(-2, -2, 4, 4), Color(PAPER, 0.65))
	g.draw_set_transform(Vector2.ZERO)
	Horizon.draw(g, rng, ink, sky, a, leaf, p)


static func slab(g: Node2D, r: Rect2, accent := BLUE) -> void:
	var x := r.position.x
	var y := r.position.y
	var end := r.end.x
	var z := r.end.y
	var beam := DARK.lerp(accent, 0.26)
	var deep := DARK.lerp(accent, 0.075)
	# Continuous ivory lip is the sole collision edge.
	# Folded lip, with the cast shadow on the underside, never above a jump surface.
	g.draw_rect(Rect2(x+4,y+8,r.size.x,r.size.y),Color("090d17",0.47))
	g.draw_rect(r, deep)
	g.draw_rect(Rect2(x, y, r.size.x, 4), PAPER)
	g.draw_rect(Rect2(x, y + 4, r.size.x, 3), PAPER.darkened(0.32))
	var panels := maxi(1, roundi(r.size.x / 118))
	var unit := r.size.x / panels
	for i in panels:
		var l := x + i * unit
		var u := l + unit
		face(g, [l + 1, y + 7, u - 1, y + 7, u - 10, z - 2, l + 1, z - 2], beam)
		face(
			g,
			[l + 1, z - 2, l + unit * 0.4, y + 7, u - 1, y + 7, u - 10, z - 2],
			beam.darkened(0.31)
		)
		if r.size.y >= 20:
			g.draw_rect(Rect2(l + 12, y + 11, unit * 0.32, 2), Color(PAPER, 0.35))
			g.draw_rect(Rect2(u - 25, y + 11, 9, 3), accent)
			band(g, Vector2(u - 7, y + 8), Vector2(u - 17, z - 2), 1, Color(PAPER, 0.4))
	if r.size.y > 14:
		for edge in [x, end - 16]:
			g.draw_rect(Rect2(edge, y, 16, 5), accent)
			g.draw_rect(Rect2(edge + 6, y + 6, 4, r.size.y - 8), accent.darkened(0.28))
	band(g, Vector2(x, z - 1), Vector2(end, z - 1), 2, beam.lightened(0.14))
	if r.size.y>20:
		face(g,[x,z, x+23,z, x+7,z+13],beam.darkened(0.3))
		face(g,[end,z, end-23,z, end-17,z+13],beam.darkened(0.3))


static func face(g: Node2D, pts: Array, c: Color) -> void:
	var polygon := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		polygon.append(Vector2(pts[i], pts[i + 1]))
	g.draw_colored_polygon(polygon, c)
