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
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("CAMERA ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
