extends RefCounted
## Screen velocities are px/s. The rope and world positions are in metres.
static func advance(radial: Vector2, radius: float, v: Vector2, axis: float, dt: float, pumped: bool) -> Vector2:
	var distance := radial.length()
	if distance < 0.001: return v
	var n := radial/distance
	var tangent := Vector2(n.y,-n.x)
	var drive := 940.0 + (260.0*maxf(n.y,0) if pumped else 0.0)
	v += tangent*axis*drive*clampf(n.y,0.14,1.0)*dt
	if distance >= radius-0.08:
		var correction := minf(440,maxf(0,distance-radius)*Geometries.UNIT_PX*minf(16,1.0/maxf(dt,0.001)))
		var outward := v.dot(n)
		# On a fresh catch, turn some of the falling speed into travel.
		if pumped and outward>0 and v.dot(tangent)*axis>0:
			var carry := v.dot(tangent)
			var gain := sqrt(carry*carry+0.64*outward*outward)-absf(carry)
			v += tangent*signf(carry)*minf(gain,240)
		v -= n*maxf(0,outward+correction)
	return v.limit_length(1420 if pumped else 1220)
