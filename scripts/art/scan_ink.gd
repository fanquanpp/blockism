extends RefCounted

# Keep the housing when the shutter closes. Its two paper leaves meet at
# a recessed seam, with no open outline, pupil or targeting ring.
static func shutter(g: CanvasItem, eye: Vector2, size: float, tint: Color, fold: float) -> void:
	var bone := Ink.PAPER.lerp(tint,0.22)
	var shell := Ink.NIGHT.lerp(bone,0.47)
	var top := Vector2(0,-size*(0.36+0.24*(1.0-fold)))
	var left := Vector2(-size,0)
	var right := -left
	var notch := Vector2(0,0.085*size)
	var side := Vector2(size*0.53,0)
	g.draw_set_transform(eye)
	var plate := PackedVector2Array([left,top-side,top+side,right,side-top,-side-top])
	g.draw_colored_polygon(plate,Ink.NIGHT)
	g.draw_set_transform(eye,0,Vector2(0.86,0.81))
	g.draw_colored_polygon(PackedVector2Array([left,top-side,top+side,right,notch]),shell)
	g.draw_colored_polygon(PackedVector2Array([left,top-side,notch]),shell.lightened(0.22))
	g.draw_colored_polygon(PackedVector2Array([right,top+side,notch]),shell.darkened(0.26))
	g.draw_colored_polygon(PackedVector2Array([left,notch,right,side-top,-side-top]),shell.darkened(0.53))
	g.draw_colored_polygon(PackedVector2Array([right,side-top,notch]),shell.darkened(0.32))
	g.draw_polyline(PackedVector2Array([left,notch,right]),Ink.NIGHT,2.6,true)
	g.draw_line(top-side,top+side,bone,1.4,true)
	g.draw_set_transform(eye+notch*0.8,PI/4)
	g.draw_rect(Rect2(-3.7,-3.7,7.4,7.4),Ink.NIGHT)
	g.draw_rect(Rect2(-2,-2,4,4),bone)
	g.draw_set_transform(Vector2.ZERO)

static func beam(g: CanvasItem, eye: Vector2, foot: Vector2, radius: float, lock: float, size: float, off := false, tint := Ink.PAPER, fold := 1.0) -> void:
	if off:
		shutter(g,eye,size,tint,fold)
		return
	var dye := PrintArt.RED.lerp(Ink.GOLD,lock)
	var axis := (foot-eye).normalized()
	var a := foot-Vector2(radius,0)
	var b := foot+Vector2(radius,0)
	var strength := 0.19+lock*0.20
	g.draw_polygon(PackedVector2Array([eye,a,b]),PackedColorArray([Color(dye,strength+0.21),Color(dye,strength),Color(dye,strength)]))
	for side in [-1,1]:
		var edge := foot+Vector2(radius*side,0)
		g.draw_line(eye,edge,Color(dye,0.88),1.6,true)
		g.draw_line(edge,edge+Vector2(0,-7),Ink.PAPER,2,true)
		g.draw_colored_polygon(PackedVector2Array([eye,edge,edge.lerp(foot,0.12)]),Color(dye,0.11))
	g.draw_line(a,b,dye,3,true)
	g.draw_line(eye,foot,Color(Ink.PAPER,0.28),1,true)
	# Two folded lids and a displaced pupil point along the ray.
	var lid := PackedVector2Array()
	for v in [Vector2(-1,0),Vector2(-0.48,-0.48),Vector2(0,-0.6),Vector2(0.48,-0.48),Vector2(1,0),Vector2(0.48,0.48),Vector2(0,0.6),Vector2(-0.48,0.48)]:
		lid.append(eye+v*size)
	g.draw_colored_polygon(lid,Ink.NIGHT)
	lid.append(lid[0])
	g.draw_polyline(lid,dye,2.4,true)
	var pupil := eye+Vector2(axis.x*0.8,0.09)*size
	g.draw_circle(pupil,size*0.34,dye,true,-1,true)
	g.draw_circle(pupil,size*0.18,Ink.NIGHT,true,-1,true)
	g.draw_circle(pupil-Vector2(2,3),2,Ink.PAPER,true,-1,true)
	if lock>0:
		g.draw_arc(eye,size+5,-PI/2,-PI/2+lock*TAU,48,Ink.GOLD,3,true)

static func seal_print(g: CanvasItem, center: Vector2, half: Vector2, pulse: float) -> void:
	var path := PackedVector2Array()
	for dir in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		path.append(center+dir*half)
	for i in 4:
		g.draw_colored_polygon(PackedVector2Array([center,path[i],path[i+1]]),[Ink.PAPER,Ink.GOLD,Color("b95422"),Color("ffad39")][i])
	g.draw_polyline(path,Color(Ink.GOLD,0.14+0.07*pulse),7,true)
	g.draw_polyline(path,Ink.PAPER,1.3,true)
	g.draw_colored_polygon(PackedVector2Array([center-Vector2(0,half.y*0.48),center+Vector2(half.x*0.42,0),center+Vector2(0,half.y*0.48),center-Vector2(half.x*0.42,0)]),Ink.NIGHT)
	g.draw_line(center+Vector2.UP*half.y*0.18,center+Vector2.DOWN*half.y*0.18,Ink.PAPER,2,true)
