extends SceneTree

var g: Main
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func sample(at: Vector2, dt: float) -> Vector2:
	var p := g.roster.leader()
	p.position = Vector3(at.x,at.y,0)
	p.reset_physics_interpolation()
	g.follow.update(g,dt)
	var c := g.camera.position
	return Vector2(c.x,c.y)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.camera_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.play()
	var path := g.save_path
	var reference := 0.0
	for hz: int in [30,60,120]:
		var dt := 1.0/hz
		g.follow.reset()
		var origin := sample(Vector2(12,0.25),dt)
		var peak := 0.0
		for i in hz:
			var wave := sin(PI*i/hz)
			var c := sample(Vector2(12+wave*0.79,0.25+wave*2.35),dt)
			peak = maxf(peak,c.distance_to(origin))
		check(peak<0.001,"dead zone moves on a tap or low jump")
		var prev := origin
		var step := 0.0
		for i in 2*hz:
			var c := sample(Vector2(12+6.0*(i+1)/hz,0.25),dt)
			step = maxf(step,absf(c.x-prev.x)*hz)
			check(c.x>=prev.x-0.0001 and absf(c.x-prev.x)<8.35*dt,"running camera jitter")
			prev = c
		print(hz," Hz drift ",peak," cruise ",prev.x," peak speed ",step)
		if reference==0:
			reference = prev.x
		check(absf(prev.x-reference)<0.15,"frame dependent follow")
		for i in hz:
			var c := sample(Vector2(24,0.25),dt)
			check(c.x>=prev.x-0.0001,"stop overshoot")
			prev = c
		var reverse_peak := 0.0
		for i in hz*3:
			var c := sample(Vector2(24-4.0*(i+1)/hz,0.25),dt)
			reverse_peak = maxf(reverse_peak,absf(c.x-prev.x)*hz)
			prev = c
		check(reverse_peak<6.6 and prev.x<13,"look behind on reversal")
		print("reverse peak ",reverse_peak," center ",prev.x)
		var high := sample(Vector2(12,8.35),dt)
		check(high.y>=8.35-g.camera.size*0.37-0.001,"ceiling margin")
		var bounds := g.follow.limits(g,g.camera.size*root.get_visible_rect().size.aspect()*0.5)
		check(absf(sample(Vector2(0,0),dt).x-bounds.x)<0.001,"entrance bound")
		check(absf(sample(Vector2(bounds.y+3,0),dt).x-bounds.y)<0.001,"exit bound")
		g.follow.reset()
		var portal := sample(Vector2(53,3.5),dt)
		check(absf(portal.x-55.05)<0.01 and g.follow.speed.length()<0.001,"portal reset")
	# A swap can cross several screens. The safety clamp must follow the
	# destination, not pull the displayed camera directly to its edge.
	g.enter(2,false)
	for hz in [30,60,120]:
		for quiet in [false,true]:
			SettingsManager.reduced_motion = quiet
			var dt := 1.0/float(hz)
			var origin := Vector2(g.section.position.x+4,0.4)
			g.roster.switch_to(1)
			g.follow.reset()
			var from := sample(origin,dt)
			g.roster.switch_to(0)
			var dest := origin+Vector2(63,8)
			var prev := from
			for i in hz:
				var c := sample(dest,dt)
				check(c.x>=prev.x-0.001 and c.x-prev.x<63*0.2,"continuous distant pan")
				prev = c
			check(absf(prev.x-dest.x-2.05)<0.1 and g.follow.pan_duration==0,"arrive at companion")
			g.roster.switch_to(1)
			for i in int(hz*0.15):
				prev = sample(origin,dt)
			g.roster.switch_to(0)
			var back := sample(dest,dt)
			check(back.distance_to(prev)<1.5,"interrupt from visible camera")
			g.follow.reset()
			check(sample(origin,dt).distance_to(from)<0.01,"room reset cancels pan")
	SettingsManager.reduced_motion = false
	# Measure composed offsets, including the parent sky, through one camera step.
	g.enter(27,false)
	g.camera.position.x = g.paper.reference_x
	g.paper._process(0.016)
	var starts := PackedFloat32Array()
	for sheet in g.paper.layers:
		starts.append(sheet.global_position.x)
	var far: float = g.paper.sky.position.x
	g.camera.position.x += 4.0
	g.paper._process(0.016)
	var prior: float = far-g.paper.sky.position.x
	check(prior>0,"distant paper drift")
	for i in starts.size():
		var span: float = starts[i]-g.paper.layers[i].global_position.x
		check(span>prior,"near sheet overtakes distant sheet")
		print("parallax ",i," moved ",span)
		prior = span
	check(g.paper.layers.size()==5,"five city planes")
	var heights := PackedFloat32Array()
	for sheet in g.paper.layers:
		heights.append(sheet.global_position.y)
	g.camera.position.y += 6.0
	g.paper._process(0.016)
	prior = 0
	for i in heights.size():
		var delta: float = g.paper.layers[i].global_position.y-heights[i]
		check(delta>prior,"nearer plane descends faster on ascent")
		prior = delta
	check(is_equal_approx(g.paper.tram.global_position.y,g.paper.layers[2].global_position.y),"tram stays on its viaduct")
	SettingsManager.reduced_motion = true
	g.paper._process(0.016)
	var fixed: float = g.paper.layers.back().global_position.x
	var carriage: Vector2 = g.paper.tram.global_position
	g.city_time += 2
	g.camera.position.y += 3.0
	g.camera.position.x += 5.0
	g.paper._process(0.016)
	check(is_equal_approx(fixed,g.paper.layers.back().global_position.x),"quiet mode holds background")
	check(carriage.is_equal_approx(g.paper.tram.global_position),"quiet mode freezes train on both axes")
	SettingsManager.reduced_motion = false
	g.wells.arrive(0,0)
	var base := g.section.position.x
	var narrow := g.follow.limits(g,24.0)
	check(narrow.x==narrow.y and narrow.x==base+g.section.length/2,"wide viewport centers narrow shaft")
	g.follow.reset()
	var start := sample(Vector2(base+16,17.25),1.0/60)
	for i in 60:
		var hop := sin(PI*i/60.0)
		var center := sample(Vector2(base+16+hop,17.25+2.35*hop),1.0/60)
		check(center.distance_to(start)<0.01,"shaft hop stays in dead zone")
	for i in 90:
		var y := 17.25-15.0*i/90
		var center := sample(Vector2(base+16,y),1.0/60)
		check(center.y-y<=g.camera.size*0.33+0.001,"shaft keeps descent visible")
	var edges := g.follow.limits(g,g.camera.size*root.get_visible_rect().size.aspect()/2)
	check(is_equal_approx(sample(Vector2(base,0),0.016).x,edges.x),"shaft left stop")
	check(is_equal_approx(sample(Vector2(base+32,0),0.016).x,edges.y),"shaft right stop")
	g.roster.assemble(PackedInt32Array([0,1]),g.section.position,false)
	g.follow.reset()
	var low := sample(Vector2(base+16,0.4),0.016)
	g.roster.switch_to(1)
	var high_point := Vector2(base+16,18.5)
	var prior_y := low.y
	for i in 55:
		var at := sample(high_point,1.0/60)
		check(at.y>=prior_y-0.001 and at.y-prior_y<1.4,"vertical swap in shaft")
		prior_y = at.y
	var top := minf(high_point.y+1.25,g.section.upper_limit-g.camera.size/2)
	check(absf(prior_y-top)<0.01,"upper landing respects shaft ceiling")
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("CAMERA ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
