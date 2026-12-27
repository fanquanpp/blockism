class_name MechanismSurface
extends RefCounted


static func vertical_face(n: Vector3) -> bool:
	# Only allow solver noise, never the underside of a lip or a depth contact.
	return absf(n.y)<0.001 and absf(n.z)<0.001 and absf(n.x)>0.999

static func world_wall_normal(p: Player) -> Vector2:
	for i in p.get_slide_collision_count():
		var col := p.get_slide_collision(i)
		var n := col.get_normal()
		var body := col.get_collider() as PhysicsBody3D
		if not body or body is Player or not (body.collision_layer & p.collision_mask):
			continue
		if body in p.get_collision_exceptions():
			continue
		if vertical_face(n):
			return Vector2(n.x, n.z)
	return Vector2.ZERO
