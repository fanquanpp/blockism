extends RefCounted
## The same six stamps as the playable cast. Grey is a closed ring.
static func tint(id: int) -> Color:
	return Geometries.get_def(id).color.lightened(0.32) if id<6 else Color("c1c0b8")

static func draw(g, id: int, at: Vector2, scale: float) -> void:
	var ink := tint(id)
	g.draw_set_transform(at,0,Vector2.ONE*scale)
	g.draw_circle(Vector2.ZERO,100,Color(ink,0.075))
	for j in 3:
		var a := id*0.76+j*TAU/3
		g.draw_arc(Vector2.ZERO,98+j*6,a,a+1.35,38,Color(ink,0.48),1.4,true)
		g.draw_circle(Vector2.from_angle(a)*(98+j*6),3,ink)
	if id==6:
		g.draw_arc(Vector2.ZERO,53,0,TAU,96,Color("797c83"),24,true)
		g.draw_arc(Vector2.ZERO,65,0,TAU,96,ink,2,true)
	else:
		Ink.actor(g,id,Vector2.ZERO,135)
	g.draw_set_transform(Vector2.ZERO)
