class_name MechanismSurface
extends RefCounted


static func world_wall_normal(p: Player) -> Vector2:
	for i in p.get_slide_collision_count():
		var col := p.get_slide_collision(i)
		var n := col.get_normal()
		if absf(n.y) < 0.3 and not (col.get_collider() is Player):
			return Vector2(n.x, n.z)
	return Vector2.ZERO
