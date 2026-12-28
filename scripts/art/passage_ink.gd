extends RefCounted
## Shared paper cutouts for the streets, shaft landings and field guide.
const D := Ink.NIGHT
const W := Ink.PAPER
const M := Ink.MINT
const G := Ink.GOLD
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

# Each chapter uses the same stock for the shaft, threshold and folded hood.
# The ivory contact edge continues the slab. Keep the drop below that edge.
const STOCK := ["d98262","75b6c6","aa92cf","c3ad96","d5945d","ce7463","dab762"]

static func well(g: Node2D, base: Vector2, unit: float, t: float, active: bool, act := 0, contrast := false) -> void:
	g.draw_set_transform(base,0,Vector2.ONE*unit/70)
	var dye := Color(STOCK[act])
	var light := W if contrast else dye.lerp(W,0.68 if active else 0.34)
	var stone := D.lerp(dye,0.50)
	var shadow := D.lerp(dye,0.19)
	var void_ink := D.darkened(0.52).lerp(dye,0.045)
	# A blind recess masks the moving skyline. The folded lintel is a single
	# silhouette, with a lit face on one side and a return on the other.
	PrintArt.face(g,[-49,0,-49,-68,-24,-93,24,-93,49,-68,49,0],void_ink)
	PrintArt.face(g,[-40,-4,-40,-63,-20,-83,20,-83,40,-63,40,-4],shadow)
	PrintArt.face(g,[-36,-7,-36,-61,-18,-79,18,-79,36,-61,36,-7],D.lerp(dye,0.055))
	for side in [-1.0,1.0]:
		var x: float = side
		var bevel := light if x<0 else stone
		PrintArt.face(g,[0,-96,25*x,-96,52*x,-69,42*x,-65,20*x,-86,0,-86],bevel)
		PrintArt.face(g,[52*x,-69,42*x,-65,42*x,-13,52*x,-4],stone if x<0 else shadow)
		PrintArt.face(g,[52*x,-69,42*x,-13,42*x,-65],Color(dye,0.43))
		PrintArt.face(g,[56*x,0,42*x,-26,32*x,0],bevel)
		PrintArt.face(g,[42*x,-26,32*x,0,42*x,0],stone)
	# Drum set into the lintel. The moving wedge is the only motion above ground.
	g.draw_circle(Vector2(0,-84),15,void_ink,true,-1,true)
	g.draw_circle(Vector2(0,-84),11,light,true,-1,true)
	g.draw_circle(Vector2(0,-84),6,shadow,true,-1,true)
	var y := -47.0+sin(t*2.7)*(4 if active else 2)
	PrintArt.face(g,[-16,y-6,0,y,16,y-6,0,y+14],light)
	PrintArt.face(g,[0,y,16,y-6,0,y+14],dye)
	PrintArt.face(g,[-46,0,46,0,32,61,-32,61],shadow)
	PrintArt.face(g,[-36,0,36,0,26,61,-26,61],void_ink)
	for i in 5:
		var u := (i+0.4)/5.0
		var half := 32.0-u*9
		g.draw_rect(Rect2(-half,6+u*52,half*2,4),stone.lerp(void_ink,u))
	PrintArt.face(g,[-55,0,-37,-12,37,-12,55,0],stone)
	PrintArt.face(g,[-43,0,-31,-7,31,-7,43,0],void_ink)
	PrintArt.face(g,[-55,0,55,0,45,9,-45,9],dye if active else stone)
	g.draw_rect(Rect2(-55,0,110,4),W)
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
