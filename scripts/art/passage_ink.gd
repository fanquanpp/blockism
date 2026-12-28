extends RefCounted
## Shared paper cutouts for the streets, shaft landings and field guide.
const D := Ink.NIGHT
const W := Ink.PAPER
const M := Ink.MINT
const G := Ink.GOLD
const BRASS := Color("ca8b4e")
const SHADE := Color("080f1a")

static func ring(g: Node2D, at: Vector2, r: float, color: Color, t: float) -> void:
	g.draw_circle(at,r+3,D)
	g.draw_arc(at,r,0,TAU,40,color,2,true)
	for i in 8:
		var v := Vector2.from_angle(i*TAU/8+t)
		g.draw_line(at+v*r*0.55,at+v*r*0.9,color,2,true)
	g.draw_circle(at,r*0.38,color)
	g.draw_circle(at,r*0.18,D)

static func chevron(g: Node2D, at: Vector2, size: float, direction: int, ink: Color) -> void:
	var v := Vector2.DOWN*size*direction
	var h := Vector2.RIGHT*size
	g.draw_polyline(PackedVector2Array([at-h-v*0.4,at+v*0.4,at+h-v*0.4]),ink,2.7,true)

static func well(g: Node2D, base: Vector2, unit: float, t: float, active: bool) -> void:
	g.draw_set_transform(base,0,Vector2.ONE*unit/70)
	var glow := 0.85 if active else 0.55
	# Cut through the beam. Two converging rails disappear below the rim.
	PrintArt.face(g,[-45,0,45,0,23,75,-23,75],Color(SHADE,0.94))
	for side in [-1,1]:
		var x: float =  1.0*side
		g.draw_line(Vector2(29*x,1),Vector2(14*x,74),Color(M,glow),2,true)
		g.draw_line(Vector2(36*x,0),Vector2(19*x,61),Color(M,0.27),4,true)
	for i in 6:
		var u := fposmod(i/6.0+t*0.32,1)
		var y := 10+63*u
		g.draw_line(Vector2(-27+13*u,y),Vector2(27-13*u,y),Color(M,(1-u)*0.56),2,true)
	# A suspended brass drum, braided line and folded stone cheeks.
	for side in [-1,1]:
		var x: float =  42.0*side
		g.draw_line(Vector2(x,-8),Vector2(x*0.86,-91),D,11)
		g.draw_line(Vector2(x,-8),Vector2(x*0.86,-91),BRASS,4)
		g.draw_line(Vector2(x,-80),Vector2(x*0.47,-99),G,2,true)
		PrintArt.face(g,[x*1.3,-3,x*0.95,-41,x*0.8,-8,x,-1],BRASS)
		PrintArt.face(g,[x*1.3,-3,x*0.95,-41,x*1.06,-8],W)
		g.draw_circle(Vector2(x*0.86,-91),5,G)
	g.draw_line(Vector2(-46,-95),Vector2(46,-95),D,9)
	g.draw_line(Vector2(-46,-96),Vector2(46,-96),G,3)
	for x in [-9,9]:
		g.draw_line(Vector2(x,-95),Vector2(x,-65),W,1.7)
	ring(g,Vector2(0,-96),17,G,t*0.55)
	for i in 2:
		var u := fposmod(t*0.65+i*0.5,1)
		chevron(g,Vector2(0,-67+33*u),11,1,Color(M,0.34+0.65*sin(PI*u)))
	var rim := PackedVector2Array([Vector2(-58,-7),Vector2(-35,-20),Vector2(35,-20),Vector2(58,-7),Vector2(36,6),Vector2(-36,6),Vector2(-58,-7)])
	g.draw_colored_polygon(rim.slice(0,6),SHADE)
	g.draw_polyline(rim,Color(M,0.11),16,true)
	g.draw_polyline(rim,M,3,true)
	PrintArt.face(g,[-58,-6,-36,6,36,6,58,-6,48,8,32,14,-32,14,-48,8],Color("397d80"))
	g.draw_line(Vector2(-35,6),Vector2(35,6),W,2)
	for i in 10:
		var u := fposmod(t*0.42+i*0.31,1)
		var p := Vector2(sin(i*4.3)*30,-7-u*50)
		g.draw_line(p,p+Vector2.UP*5,Color(M,glow*(1-u)),2,true)
	g.draw_set_transform(Vector2.ZERO)

static func portal(g: Node2D, base: Vector2, unit: float, t: float, ink: Color, key: String, opened: bool, active: bool, role := 0) -> void:
	g.draw_set_transform(base,0,Vector2.ONE*unit/70)
	var outline := PackedVector2Array([Vector2(-44,0),Vector2(-44,-94),Vector2(-26,-112),Vector2(0,-132),Vector2(26,-112),Vector2(44,-94),Vector2(44,0)])
	g.draw_colored_polygon(outline,Color(SHADE,0.85))
	g.draw_polyline(outline,Color(ink,0.12 if active else 0.06),21,true)
	g.draw_polyline(outline,D,10,true)
	g.draw_polyline(outline,ink,2.8,true)
	for side in [-1,1]:
		var x: float =  side*44.0
		PrintArt.face(g,[x,0,x*0.74,-21,x*0.74,-91,x,-94],Color(ink,0.38))
		PrintArt.face(g,[x,-94,x*0.74,-91,0,-120,0,-132],Color(ink,0.65 if side==1 else 0.32))
		PrintArt.face(g,[x*1.27,0,x,-30,x*0.75,0],ink)
		for j in 3:
			var pt := Vector2(x,-74+j*10)
			g.draw_line(pt,pt+Vector2(9*side,-6),ink,2,true)
	if opened:
		for i in 12:
			var u := fposmod(t*0.32+i*0.618,1)
			var pt := Vector2(28*sin(i*12.1),-6-87*u)
			g.draw_line(pt,pt+Vector2.UP*6,Color(ink,0.7*sin(PI*u)),2,true)
	else:
		for side in [-1,1]:
			g.draw_line(Vector2(-33*side,-28),Vector2(33*side,-65),Color(ink,0.55),4,true)
	var pivot := Vector2(0,-98+2*sin(t*2))
	if key=="shortcut":
		ring(g,pivot,19,ink,t*0.38 if opened else 0.0)
		g.draw_line(Vector2(-42,-49),Vector2(-7 if opened else 42,-49),G,5,true)
		g.draw_circle(Vector2(-10 if opened else 19,-49),6,W)
	elif key=="wing":
		for side in [-1,1]:
			var x: float =  side*36.0
			PrintArt.face(g,[0,-94,x*1.65,-121,x,-91,x*1.29,-95,x*0.64,-73],ink)
			g.draw_line(Vector2(x,-96),Vector2(x*1.55,-118),W,1.6,true)
		g.draw_circle(pivot,22,D)
		g.draw_arc(pivot,22,0,TAU,36,ink,2,true)
		Ink.actor(g,role,pivot,31)
	else:
		for r in [24,17]:
			g.draw_polyline(PackedVector2Array([pivot+Vector2.UP*r,pivot+Vector2.RIGHT*r,pivot+Vector2.DOWN*r,pivot+Vector2.LEFT*r,pivot+Vector2.UP*r]),ink,2,true)
		chevron(g,pivot,8,-1,W)
		if opened:
			chevron(g,Vector2(0,-51+3*sin(t*2)),10,-1,ink)
	g.draw_line(Vector2(-48,0),Vector2(48,0),ink,4,true)
	g.draw_set_transform(Vector2.ZERO)

static func skylight(g: Node2D, base: Vector2, unit: float, t: float, role: int, opened: bool, direction: int) -> void:
	g.draw_set_transform(base,0,Vector2.ONE*unit/70)
	var dye := Geometries.get_def(role).color.lightened(0.36)
	var center := Vector2(0,-79)
	g.draw_circle(center,47,Color(SHADE,0.9))
	for i in 8:
		var a := Vector2.from_angle(i*PI/4)
		var b := a.rotated(PI/4)
		g.draw_colored_polygon(PackedVector2Array([center+a*25,center+a*45,center+b*45]),Color(dye,0.52 if i%2 else 0.23))
		g.draw_line(center+a*25,center+b*45,dye,1.5,true)
		g.draw_line(center+a*48,center+a*(60 if i%2==0 else 52),dye,2,true)
	g.draw_arc(center,45,0,TAU,48,dye,2,true)
	g.draw_arc(center,25,0,TAU,40,W,1.6,true)
	Ink.actor(g,role,center,36)
	if opened:
		g.draw_arc(center,51,t,t+PI*0.65,28,dye,2,true)
		g.draw_arc(center,51,t+PI,t+PI*1.65,28,dye,2,true)
		chevron(g,Vector2(0,-15),10,direction,M)
	else:
		Ink.stamp(g,"door",Vector2(0,-13),20,Ink.MUTED)
	g.draw_line(Vector2(-42,0),Vector2(42,0),dye,4,true)
	g.draw_set_transform(Vector2.ZERO)
