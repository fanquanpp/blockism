extends RefCounted
## Orthographic framing, in world units. The route is continuous across seams.
var anchor := 0.0
var speed := Vector2.ZERO
var subject: Player
var cut := true
var framing := 10.2
var ahead := 0.0
var floor_level := 0.0

func reset() -> void:
	cut = true
	speed = Vector2.ZERO
	ahead = 0.0

func limits(g: Main, half: float) -> Vector2:
	var route: Array = g.expedition.route if g.expedition.active else Main.itinerary()
	var first: CitySection = g.city.get_child(route.front())
	var last: CitySection = g.city.get_child(route.back())
	# Leave a bleed for the printed entrance and exit on ultra-wide screens.
	var inset := clampf(half-4.4,3.5,half*0.65)
	var lo := first.position.x+inset
	var hi := last.position.x+last.length-inset
	if hi<lo:
		return Vector2.ONE*(lo+hi)*0.5
	return Vector2(lo,hi)

func update(g: Main, dt: float) -> void:
	var cam := g.camera
	var p := g.roster.leader()
	var xyz := p.get_global_transform_interpolated().origin
	var pos := Vector2(xyz.x,xyz.y)
	var quiet := SettingsManager.reduced_motion
	var aspect := g.get_viewport().get_visible_rect().size.aspect()
	var want := maxf(10.65 if g.overlay.touch() else 10.2,15.5/aspect)
	framing = want if cut or quiet else lerpf(framing,want,1.0-exp(-dt*6))
	cam.size = framing
	var half := framing*aspect*0.5
	var bounds := limits(g,half)
	var center := Vector2(cam.position.x,cam.position.y)
	var switched := subject!=p
	subject = p
	if cut or absf(pos.x-center.x)>half*0.96 or (quiet and switched):
		anchor = pos.x
		floor_level = maxf(0.0,pos.y)
		ahead = 0.0
		speed = Vector2.ZERO
		center = Vector2(pos.x+2.05,clampf(1.96+maxf(0.0,pos.y-0.45)*0.46,1.96,4.65))
		cut = false
	elif switched:
		speed *= 0.25
		ahead = 0.0

	# Hysteresis: only displacement outside the box advances the frame.
	var slack := clampf(half*0.135,1.0,1.65)
	var before := anchor
	anchor = clampf(anchor,pos.x-slack,pos.x+slack*0.80)
	if not quiet and anchor!=before:
		var dx := anchor-before
		ahead = move_toward(ahead,1.58 if dx>0 else -3.8,minf(absf(dx)*0.55,dt*2.2))
	if quiet:
		ahead = 0.0
	var goal_x := anchor+2.05+ahead
	goal_x = clampf(goal_x,bounds.x,bounds.y)
	# Hold the landing plane through short hops. Lift the view on high arcs,
	# track elevated landings, and ignore the last metres of a fatal fall.
	if p.is_on_floor() and not p.dying:
		floor_level = clampf(floor_level,pos.y-0.32,pos.y+0.32)
	var goal_y := 1.96+maxf(0,floor_level-0.45)*0.46
	goal_y = clampf(maxf(goal_y,pos.y-framing*0.23),1.96,4.65)
	var target := Vector2(goal_x,goal_y)
	# Exact critically damped spring for a constant target over the render step.
	var omega := Vector2(11.4,9.4) if not quiet else Vector2(10,8)
	var decay := Vector2(exp(-omega.x*dt),exp(-omega.y*dt))
	var error := center-target
	var impulse := speed+omega*error
	center = target+(error+impulse*dt)*decay
	speed = (speed-omega*impulse*dt)*decay
	var free := center
	center.x = clampf(clampf(center.x,pos.x-half*0.64,pos.x+half*0.64),bounds.x,bounds.y)
	center.y = clampf(maxf(center.y,pos.y-framing*0.37),1.96,4.65)
	if (free.x-center.x)*speed.x>0:
		speed.x = 0.0
	if (free.y-center.y)*speed.y>0:
		speed.y = 0.0
	cam.position = Vector3(center.x,center.y,16)
