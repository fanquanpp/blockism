extends RefCounted
## Orthographic framing, in world units. The route is continuous across seams.
var anchor := 0.0
var speed := Vector2.ZERO
var subject: Player
var cut := true
var framing := 10.2
var ahead := 0.0
var floor_level := 0.0
var vertical_anchor := 0.0
var look_down := 0.0

# The spring tracks a moving destination while the displayed camera travels.
# A second swap starts at the current displayed position, never at the old goal.
var pan_from := Vector2.ZERO
var pan_goal := Vector2.ZERO
var pan_elapsed := 0.0
var pan_duration := 0.0

func reset() -> void:
	pan_duration = 0.0
	cut = true
	look_down = 0.0
	speed = Vector2.ZERO
	ahead = 0.0

func limits(g: Main, half: float) -> Vector2:
	if g.wells.inside or g.chapter.active:
		var edge := minf(half-0.75,g.section.length/2)
		return Vector2(g.section.position.x+edge,g.section.position.x+g.section.length-edge)
	var route: Array = g.expedition.route if g.expedition.active else Main.itinerary()
	var first: CitySection = g.street(route.front())
	var last: CitySection = g.street(route.back())
	# Leave a bleed for the printed entrance and exit on ultra-wide screens.
	var inset := maxf(3.5,half-3.4)
	var lo := first.position.x+inset
	var hi := last.position.x+last.length-inset
	if hi<lo:
		return Vector2.ONE*(lo+hi)*0.5
	return Vector2(lo,hi)

# Ease the final world unit into a hard stop. The target has zero slope at
# the wall and joins the unrestricted follow target with unit slope.
func soft_limit(value: float, bounds: Vector2) -> float:
	var span := minf(1.35,(bounds.y-bounds.x)*0.5)
	if span<=0.001:
		return bounds.x
	var x := clampf(value,bounds.x,bounds.y)
	var left := x-bounds.x
	var right := bounds.y-x
	var u := minf(left,right)/span
	if u>=1:
		return x
	var d := span*u*u*(2.0-u)
	return bounds.x+d if left<right else bounds.y-d

func update(g: Main, dt: float) -> void:
	var cam := g.camera
	var p := g.roster.leader()
	var xyz := p.get_global_transform_interpolated().origin
	var pos := Vector2(xyz.x,xyz.y)
	if g.helpers.partner:
		var other := g.helpers.partner.position
		pos = pos.lerp(Vector2(other.x,other.y),0.5)
	var quiet := SettingsManager.reduced_motion
	var tower := g.wells.inside
	var max_y := g.section.upper_limit-3.4
	var aspect := g.get_viewport().get_visible_rect().size.aspect()
	var want := maxf(10.65 if g.overlay.touch() else 10.2,15.5/aspect)
	if g.helpers.partner:
		var separation := g.helpers.partner.position-p.position
		want = maxf(want,maxf(absf(separation.y)+5,(absf(separation.x)+7)/aspect))
	if tower:
		want = maxf(want,11.6)
	elif not quiet:
		# Open the frame on the upper galleries so the descent stays visible.
		want += smoothstep(3.2,7.2,pos.y if cut else floor_level)*1.45
	framing = want if cut or quiet else lerpf(framing,want,1.0-exp(-dt*6))
	if absf(framing-want)<0.00015: framing=want
	if cam.size!=framing: cam.size=framing
	var half := framing*aspect*0.5
	if tower:
		max_y = maxf(1.96,g.section.upper_limit-framing*0.5)
	else:
		max_y = maxf(max_y,g.section.upper_limit-framing*0.35)
	var bounds := limits(g,half)
	var center := Vector2(cam.position.x,cam.position.y)
	var switched := subject!=p
	subject = p
	var gap := (pos-center).abs()
	if switched and not cut and (pan_duration>0 or gap.x>half*0.54 or gap.y>framing*0.28):
		pan_from = center
		pan_elapsed = 0.0
		var screens := (gap/Vector2(half*2,framing)).length()
		pan_duration = clampf(0.19+0.22*sqrt(screens),0.23,0.63)
		if quiet:
			pan_duration *= 0.72
		anchor = pos.x
		floor_level = maxf(0.0,pos.y)
		vertical_anchor = pos.y+1.25 if tower else 1.96+maxf(0.0,pos.y-0.45)*0.58
		look_down = 0
		ahead = 0
		speed = Vector2.ZERO
		pan_goal = Vector2(pos.x+2.05,vertical_anchor)
	if pan_duration>0:
		center = pan_goal
	elif cut or (not switched and gap.x>half*0.96):
		anchor = pos.x
		floor_level = maxf(0.0,pos.y)
		ahead = 0.0
		speed = Vector2.ZERO
		center = Vector2(pos.x+2.05,clampf(pos.y+1.25 if tower else 1.96+maxf(0.0,pos.y-0.45)*0.58,1.96,max_y))
		vertical_anchor = center.y
		look_down = 0.0
		cut = false
	elif switched:
		speed *= 0.25
		ahead = 0.0

	# Hysteresis: only displacement outside the box advances the frame.
	var slack := clampf(half*(0.17 if tower else 0.14),1.05,1.85)
	var before := anchor
	anchor = clampf(anchor,pos.x-slack,pos.x+slack*0.80)
	if not quiet and anchor!=before:
		var dx := anchor-before
		var lead := (0.1 if tower else 1.58) if dx>0 else -3.8
		ahead = move_toward(ahead,lead,minf(absf(dx)*0.55,dt*2.2))
	if quiet:
		ahead = 0.0
	var goal_x := anchor+2.05+ahead
	goal_x = soft_limit(goal_x,bounds)
	# Hold the landing plane through short hops. Lift the view on high arcs,
	# track elevated landings, and ignore the last metres of a fatal fall.
	if p.is_on_floor() and not p.dying:
		floor_level = clampf(floor_level,pos.y-0.32,pos.y+0.32)
	var landing := floor_level+1.25 if tower else 1.96+maxf(0,floor_level-0.45)*0.58
	# Retain the last framing through short jumps. On a sustained descent
	# reveal the next landing before the character reaches the lower edge.
	var falling := not quiet and not p.dying and p.gravity_dir>0 and pos.y<floor_level-0.75 and pos.y>0
	var preview := smoothstep(3.0,10.0,-p.velocity.y) if falling else 0.0
	look_down = move_toward(look_down,preview,dt*4.2)
	var upper := pos.y-framing*(0.21 if tower else 0.23)
	var lower := pos.y+framing*0.24-look_down*1.45
	if p.is_on_floor() and not p.dying:
		vertical_anchor = landing
	vertical_anchor = clampf(vertical_anchor,upper,lower)
	var goal_y := clampf(vertical_anchor,1.96,max_y)
	var target := Vector2(goal_x,goal_y)
	# Exact critically damped spring for a constant target over the render step.
	var omega := Vector2(11.4,9.4) if not quiet else Vector2(10,8)
	var decay := Vector2(exp(-omega.x*dt),exp(-omega.y*dt))
	var error := center-target
	var impulse := speed+omega*error
	center = target+(error+impulse*dt)*decay
	speed = (speed-omega*impulse*dt)*decay
	# Remove the subpixel spring tail without snapping a moving subject.
	for axis in 2:
		if absf(center[axis]-target[axis])<0.0005 and absf(speed[axis])<0.005:
			center[axis]=target[axis]
			speed[axis]=0.0
	var free := center
	center.x = clampf(clampf(center.x,pos.x-half*0.64,pos.x+half*0.64),bounds.x,bounds.y)
	center.y = clampf(clampf(center.y,pos.y-framing*0.37,pos.y+framing*0.33 if tower else max_y),1.96,max_y)
	if (free.x-center.x)*speed.x>0:
		speed.x = 0.0
	if (free.y-center.y)*speed.y>0:
		speed.y = 0.0
	if pan_duration>0:
		pan_goal = center
		# Keep intermediate frames even after a long render stall.
		pan_elapsed += minf(dt,pan_duration*0.16)
		center = pan_from.lerp(pan_goal,smoothstep(0,pan_duration,pan_elapsed))
		center.x = clampf(center.x,bounds.x,bounds.y)
		center.y = clampf(center.y,1.96,max_y)
		if pan_elapsed>=pan_duration:
			pan_duration = 0.0
	var next := Vector3(center.x,center.y,16)
	if cam.position!=next: cam.position=next
