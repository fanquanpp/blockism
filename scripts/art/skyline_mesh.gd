extends RefCounted
## Compile one period of a parallax plane in painter order. Local to one
## draw callback. The canvas owns the submitted arrays until the next redraw.
var points := PackedVector2Array()
var inks := PackedColorArray()
var indices := PackedInt32Array()

func draw_colored_polygon(vertices: PackedVector2Array, color: Color) -> void:
	var start := points.size()
	points.append_array(vertices)
	for i in vertices.size(): inks.append(color)
	for i in range(2,vertices.size()):
		indices.append(start)
		indices.append(start+i-1)
		indices.append(start+i)

func draw_rect(box: Rect2, color: Color) -> void:
	var a := box.position
	var b := box.end
	draw_colored_polygon([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],color)

func draw_line(a: Vector2,b: Vector2,color: Color,width := 1.0,_aa := false) -> void:
	var normal := (b-a).normalized().orthogonal()*width*0.5
	draw_colored_polygon([a+normal,b+normal,b-normal,a-normal],color)

func draw_circle(at: Vector2,radius: float,color: Color) -> void:
	var vertices := PackedVector2Array()
	for i in 10: vertices.append(at+Vector2.from_angle(TAU*i/10)*radius)
	draw_colored_polygon(vertices,color)

func submit(node: Node2D, period: float) -> void:
	if points.is_empty(): return
	for i in range(-1,2):
		node.draw_set_transform(Vector2(period*i,0))
		RenderingServer.canvas_item_add_triangle_array(node.get_canvas_item(),indices,points,inks)
	node.draw_set_transform(Vector2.ZERO)
