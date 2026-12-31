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
	rng.seed = 1037 + leaf * 277 + n * 391
	var p := Vector2(800 - a % 3 * 145, 284)
	var sky := DARK.lerp(ink, 0.055)
	g.draw_rect(Rect2(-480,-150,2240,1010), sky)
	preload("res://scripts/art/street_sky.gd").expose(g,n,ink)
	for i in 5:
		var q := Vector2(rng.randi_range(0, 1050), rng.randi_range(180, 410))
		var size := rng.randi_range(1,6)
		# Paper flecks preserve the seed without drawing stray streaks across the sky.
		face(g,[q.x-size,q.y,q.x,q.y-size*0.58,q.x+size,q.y+size*0.52],Color(PAPER,0.19))
	for i in (0 if n==0 else 3+n%9):
		var pos := Vector2(rng.randf_range(50, 1210), rng.randf_range(166, 498))
		pos.y += sin(leaf + i) * 6
		g.draw_set_transform(pos, PI / 4)
		g.draw_rect(Rect2(-2, -2, 4, 4), Color(PAPER, 0.65))
	g.draw_set_transform(Vector2.ZERO)
	Horizon.distant(g,rng,ink,sky,a,n,p)

const Districts = preload("res://scripts/art/districts.gd")
const PLANES := ["FarTowers","Silhouette","Bridge","PrintHalls","FoldedRoofs"]
const PERIODS := [1824.0,1584.0,1572.0,1968.0,2310.0]

# Two recently used variants per plane. Keep only CPU geometry, never scene nodes.
static var _planes: Array[Dictionary] = [{}, {}, {}, {}, {}]

static func scenery(g: Node2D, layer: int, act_id: int, record := 0, well := false) -> void:
	var site: int = Districts.SHAFT if well else Districts.STREETS[record]
	var key := Vector3i(act_id,record,int(well)) if layer in [1,2,4] else Vector3i(act_id,site,0)
	var cache := _planes[layer]
	if cache.has(key):
		var saved = cache[key]
		cache.erase(key)
		cache[key] = saved
		saved.submit(g,PERIODS[layer])
		return
	var ink := Color(TINT[act_id])
	var sky := DARK.lerp(ink,0.055)
	var mesh := preload("res://scripts/art/skyline_mesh.gd").new()
	match layer:
		0:
			if act_id==2:
				var rng := RandomNumberGenerator.new()
				rng.seed = 1037
				Horizon.inverted(mesh,rng,ink,sky,int(PERIODS[layer]))
			Horizon.distant_city(mesh,ink,sky,act_id+site*7)
		1:
			Districts.new().street(mesh,ink,sky,record,well)
		2:
			if site==Districts.BRIDGE: Horizon.crossing(mesh,ink,sky,record)
			else: preload("res://scripts/art/street_spans.gd").draw(mesh,site,int(Main.Chapters.data[record].rank),ink,sky)
		3:
			if site in [Districts.CANAL,Districts.PORT]:
				Districts.wharf(mesh,ink,site==Districts.PORT)
			elif site in [Districts.GROVE,Districts.FOLIO,Districts.SHAFT]:
				Districts.cut_banks(mesh,ink,site)
			else:
				Horizon.works(mesh,ink,sky,act_id+site*7)
		4:
			var rng := RandomNumberGenerator.new()
			rng.seed = 2493+act_id*97+site*59+record*173
			Horizon.roofs(mesh,rng,ink,site in [Districts.CANAL,Districts.PORT])
	if cache.size()>=2: cache.erase(cache.keys()[0])
	cache[key] = mesh
	mesh.submit(g,PERIODS[layer])

static func slab(g: Node2D, r: Rect2, accent := BLUE, left := false, right := false) -> void:
	var x := r.position.x
	var y := r.position.y
	var end := r.end.x
	var z := r.end.y
	var w := r.size.x
	var h := r.size.y
	var edge := minf(5.0,h*0.24)
	var paper := PAPER.lerp(accent,0.08)
	# When mist collapses the slab to one pixel, a subpixel rim can
	# lose precision in polygon triangulation. Use a single line there.
	if h<3.0:
		g.draw_rect(Rect2(x,y,w,h),paper)
		return
	var shade := DARK.lerp(accent,0.19).lerp(PAPER,0.085)
	var tuck := minf(w*0.19,h*0.85)
	# Box sides are climbable. Keep the folds inside the solid silhouette.
	g.draw_rect(r,shade.darkened(0.26))
	face(g,[x,y,x+tuck,z,x,z],shade.lightened(0.16))
	face(g,[end,y,end,z,end-tuck*0.62,z],shade.darkened(0.13))
	if not left:
		band(g,Vector2(x,y),Vector2(x,z),1.5,Color(paper,0.65))
	if not right:
		band(g,Vector2(end,y),Vector2(end,z),1.5,Color(paper,0.65))
	face(g,[x,y, end,y, end-tuck*0.62,z, x+tuck,z],shade)
	face(g,[x,y, x+w*0.61,y, x+tuck,z],shade.lightened(0.082))
	face(g,[end-tuck*0.62,z, end,y, end-w*0.52,y],Color(DARK,0.29))
	if w>h*3:
		var bays := clampi(roundi(w/(h*2.6)),2,12)
		for i in bays:
			var a := x+w*i/bays
			var b := x+w*(i+1)/bays
			face(g,[a,z,b,z,lerpf(a,b,0.68),y],Color(DARK,0.29))
			face(g,[a,z,lerpf(a,b,0.68),y,lerpf(a,b,0.39),z],Color(accent,0.17))
	if h>14 and w>38:
		# Exposed plies follow the load-bearing edge, inside the collision shape.
		var lip := minf(h*0.32,12.0)
		face(g,[x,y+edge,end,y+edge,end-tuck,y+lip,x+tuck,y+lip],Color(paper,0.21))
		face(g,[x+tuck,y+lip,end-tuck,y+lip,x+w*0.38,y+lip+minf(8,h*0.27)],Color(DARK,0.42))
		band(g,Vector2(x+tuck,y+lip),Vector2(end-tuck,y+lip),1,Color(accent,0.68))
	if left:
		face(g,[x,y,x+tuck*0.52,y,x,y+tuck],accent)
	else:
		face(g,[x,y,x+tuck,z,x+tuck*1.31,y],paper.darkened(0.28))
		face(g,[x,y,x+tuck*0.68,y,x+tuck,z],accent)
	if right:
		face(g,[end,y,end,y+tuck,end-tuck*0.52,y],accent.darkened(0.3))
	else:
		face(g,[end-tuck*1.24,y,end,y,end-tuck*0.62,z],shade.lightened(0.26))
		face(g,[end,y,end-tuck*0.62,z,end-tuck*0.36,y],accent.darkened(0.14))
	face(g,[x,y, end,y, end-tuck*0.25,y+edge],paper)
	face(g,[x,y, end-tuck*0.25,y+edge, x+tuck*0.34,y+edge*1.18],paper)
	band(g,Vector2(x,y+0.75),Vector2(end,y+0.75),1.5,PAPER)


static func face(g, pts: Array, c: Color) -> void:
	var polygon := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		polygon.append(Vector2(pts[i], pts[i + 1]))
	g.draw_colored_polygon(polygon, c)
