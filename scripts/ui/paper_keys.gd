extends RefCounted
## Normalized print plates. Hit regions and handedness belong to TouchDeck.
const BONE := Color("fff1d9")
const INK := Color("11121c")
const JADE := Color("79cec5")
const LILAC := Color("b6a7d3")

static func plate(g: CanvasItem, at: Vector2, r: float, points: Array, dye: Color) -> void:
	var path := PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(at+Vector2(points[i],points[i+1])*r)
	g.draw_colored_polygon(path,dye)
	path.append(path[0])
	g.draw_polyline(path,dye,0.8,true)

static func tab(g: CanvasItem, at: Vector2, r: float, dye: Color, on: bool, a: float) -> void:
	var shape := [-0.84,-0.38,-0.44,-0.78,0.8,-0.78,0.8,0.43,0.45,0.78,-0.84,0.78]
	plate(g,at+Vector2(1,3),r,shape,Color(INK,a*0.72))
	plate(g,at,r,shape,Color(BONE if on else INK,a*0.9))
	plate(g,at,r,[-0.84,-0.38,-0.44,-0.78,0.07,-0.78,-0.84,0.12],Color(dye,a))
	plate(g,at,r,[0.8,0.43,0.45,0.78,0.45,0.43],Color(dye,a*0.8))
	g.draw_line(at+Vector2(0.1,-0.78)*r,at+Vector2(0.8,-0.78)*r,Color(BONE,0.55*a),1.4,true)

static func utility(g: CanvasItem, at: Vector2, r: float, icon: String, a: float, on := false) -> void:
	tab(g,at,r,LILAC if icon=="book" else JADE,on,a)
	Ink.stamp(g,icon,at,r*0.96,Color(INK if on else BONE,a))

static func action(g: CanvasItem, at: Vector2, r: float, primary: bool, icon: String, dye: Color, a: float, down: float) -> void:
	var trim := JADE if primary else dye
	var stock := BONE if primary else INK
	var mark := INK if primary else trim
	var shape := [-0.85,-0.19,-0.19,-0.85,0.83,-0.85,0.83,0.42,0.4,0.85,-0.85,0.85]
	plate(g,at+Vector2(-3,5),r,shape,Color(INK,0.78*a))
	plate(g,at,r,[-0.96,-0.12,-0.19,-0.89,0.16,-0.89,-0.96,0.23],Color(trim,a))
	plate(g,at,r,[0.27,0.96,0.92,0.31,0.92,0.53,0.49,0.96],Color(trim,a))
	plate(g,at,r,shape,Color(stock.lerp(trim,down*0.92),a))
	plate(g,at,r,[-0.85,0.85,0.83,-0.85,0.83,0.42,0.4,0.85],Color(INK if primary else BONE,0.095*a))
	plate(g,at,r,[0.4,0.85,0.4,0.42,0.83,0.42],Color(trim.darkened(0.18),a))
	plate(g,at,r,[-0.85,-0.19,-0.19,-0.85,-0.19,-0.54,-0.85,0.12],Color(INK if primary else trim,0.94*a))
	for j in 3:
		var start := at+Vector2(0.43+j*0.115,-0.64)*r
		g.draw_line(start,start+Vector2(-0.09,0.09)*r,Color(mark,a*0.66),r*0.045,true)
	var paint := Color(mark.lerp(INK,down),a)
	if icon=="jump":
		plate(g,at,r,[-0.43,0.03,0,-0.43,0.43,0.03,0.43,0.25,0, -0.16,-0.43,0.25],paint)
		plate(g,at,r,[-0.11,0.1,0,0,0.11,0.1,0.11,0.37,-0.11,0.37],paint)
	else:
		Ink.stamp(g,icon,at+Vector2(0,-0.01*r),r*1.09,paint)

static func slider(g: CanvasItem, at: Vector2, r: float, axis: float, a: float, held: bool) -> void:
	var base := [-1.05,0,-0.67,-0.39,1.05,-0.39,1.05,0,0.67,0.39,-1.05,0.39]
	plate(g,at+Vector2(0,3),r,base,Color(INK,a*0.65))
	plate(g,at,r,base,Color(INK,a*0.81))
	g.draw_line(at-Vector2(0.59*r,0),at+Vector2(0.59*r,0),Color(BONE,a*0.28),1.5,true)
	for sign_x in [-1,1]:
		var hi: bool = sign_x*axis>0.06
		var tip := at+Vector2(sign_x*r*0.91,0)
		plate(g,tip,r,[-sign_x*0.24,-0.22,0,0,-sign_x*0.24,0.22,-sign_x*0.16,0],Color(JADE if hi else BONE,a))
		var v := Vector2(sign_x*r*0.66,sign_x*r*-0.39)
		g.draw_line(at+v,at+v+Vector2(sign_x*0.39*r,0),Color(JADE if hi else BONE,a),2.5,true)
	var knob := at+Vector2(axis*r*0.5,0)
	plate(g,knob,r,[-0.29,-0.09,-0.03,-0.35,0.29,-0.35,0.29,0.09,0.03,0.35,-0.29,0.35],Color(JADE if held else BONE,a))
	plate(g,knob,r,[-0.29,0.35,0.29,-0.35,0.29,0.09,0.03,0.35],Color(INK,a*0.16))
	for j in [-1,0,1]:
		g.draw_line(knob+Vector2(j*0.069,-0.118)*r,knob+Vector2(j*0.069,0.118)*r,Color(INK,a),2,true)
