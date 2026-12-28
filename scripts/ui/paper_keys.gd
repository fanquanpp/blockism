extends RefCounted
## Normalized print plates. Hit regions and handedness belong to TouchDeck.
const BONE := Color("fff1d9")
const INK := Color("11121c")
const OCHRE := Color("e3ad78")

static func plate(g: CanvasItem, at: Vector2, r: float, points: Array, dye: Color) -> void:
	var path := PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(at+Vector2(points[i],points[i+1])*r)
	g.draw_colored_polygon(path,dye)
	path.append(path[0])
	g.draw_polyline(path,dye,0.8,true)

static func tab(g: CanvasItem, at: Vector2, r: float, dye: Color, on: bool, a: float) -> void:
	var sheet := [-0.84,-0.7,0.79,-0.81,0.72,0.75,-0.46,0.78,-0.84,0.39]
	plate(g,at+Vector2(1,2),r,sheet,Color(INK,a*0.34))
	plate(g,at,r,sheet,Color(BONE if on else INK,a*0.92))
	plate(g,at,r,[-0.84,0.39,-0.44,0.37,-0.46,0.78],Color(dye,a*0.78))

static func utility(g: CanvasItem, at: Vector2, r: float, icon: String, a: float, on := false) -> void:
	tab(g,at,r,BONE,on,a)
	var ink := Color(INK if on else BONE,a)
	match icon:
		"atlas":
			for i in 3:
				var p := at+Vector2(-0.48+0.32*i,-0.34-0.14*(i%2))*r
				var q := p+Vector2(0.29,0.14 if i==1 else -0.14)*r
				var h := Vector2(0,0.77*r)
				g.draw_colored_polygon(PackedVector2Array([p,q,q+h,p+h]),Color(ink,a*0.56) if i==1 else ink)
		"help":
			g.draw_arc(at,r*0.46,0,TAU,32,ink,2,true)
			Ink.center(g,at,"?",roundi(r*0.72),ink,true)
		_:
			Ink.stamp(g,icon,at,r*0.96,ink)

static func action(g: CanvasItem, at: Vector2, r: float, primary: bool, icon: String, dye: Color, a: float, down: float) -> void:
	var sheet := [-0.82,-0.53,0.41,-0.89,0.84,-0.35,0.76,0.65,-0.47,0.84,-0.86,0.24] if primary else [-0.87,-0.71,0.6,-0.79,0.89,0.51,-0.31,0.85,-0.78,0.53]
	var stock := BONE if primary else INK
	var tone := OCHRE if primary else dye.lerp(BONE,0.18)
	plate(g,at+Vector2(-2,3),r,sheet,Color(INK,a*0.42))
	plate(g,at,r,sheet,Color(stock.lerp(tone,down),a))
	if primary:
		plate(g,at,r,[-0.47,0.84,0.84,-0.35,0.76,0.65],Color(Color("896950"),0.18*a))
		plate(g,at,r,[0.41,-0.89,0.84,-0.35,0.31,-0.37],Color(Color("b39c85"),a*0.78))
	else:
		plate(g,at,r,[-0.78,0.53,0.6,-0.79,0.89,0.51,-0.31,0.85],Color(tone,a*0.13))
		plate(g,at,r,[-0.78,0.53,-0.31,0.85,-0.34,0.41],Color(tone,a*0.86))
	var paint := Color(INK if primary else tone.lerp(INK,down),a)
	var cut := icon in ["jump","dash"]
	Ink.stamp(g,icon,at if cut else at+Vector2(0,-0.035*r),r*(1.2 if cut else 1.06),paint)

static func slider(g: CanvasItem, at: Vector2, r: float, axis: float, a: float, held: bool) -> void:
	for side in [-1,1]:
		var lit: bool = side*axis>0.06
		var paper := OCHRE if lit else BONE
		var end := at+Vector2(side*r,0)
		plate(g,end,r,[0,0,-side*0.75,-0.36,-side*0.54,0],Color(paper,a if lit else a*0.87))
		plate(g,end,r,[0,0,-side*0.54,0,-side*0.73,0.34],Color(paper.darkened(0.26),a))
	var knob := at+Vector2(axis*r*0.39,0)
	plate(g,knob,r,[0,-0.34,0.29,0,0,0.34,-0.29,0],Color(INK,a*0.94))
	plate(g,knob,r,[0,-0.24,0.18,0,0,0.24,-0.18,0],Color(OCHRE if held else BONE,a))
	plate(g,knob,r,[0,-0.24,0.18,0,0,0.24],Color(INK,a*0.23))
