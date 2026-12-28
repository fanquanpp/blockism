extends SceneTree
var failures := 0
var checks := 0
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.shots/actor-"+id+".png")

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	var path := "user://.actors_%d.cfg"%OS.get_process_id()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()
	g.enter(2,false)
	var yellow := g.roster.member(1)
	var red := g.roster.member(0)
	g.roster.switch_to(0)
	red.recall_to(g.section.position+Vector3(5,0.35,0))
	yellow.recall_to(g.section.position+Vector3(2,0.48,0))
	await frames(38)
	g.controls.press("F","skill")
	await frames(5)
	check(red.dash>0 and red.velocity.x>9,"red launched")
	g.roster.switch_to(1)
	check(yellow.velocity.x==0 and yellow.dash==0 and yellow.motion()==Vector4.ZERO,"no inherited dash")
	await frames(2)
	check(red.dash>0 and yellow.charging==0 and yellow.rush_time==0,"skill hold isolated")
	check(g.paper.speed_ink.strips.has(0) and not g.paper.speed_ink.strips.has(1),"wake stays on red")
	await shot("swap")
	g.controls.release("F")
	g.controls.press("F","skill")
	await frames(3)
	check(yellow.charging>0,"new press after handoff")
	g.controls.clear()
	g.controls.stick = Vector2.RIGHT
	g.controls.press("shift","sprint")
	await frames(2)
	g.roster.switch_to(0)
	await frames(2)
	check(not red.sprinting and g.controls.move_axis()==1.0,"walk but no inherited touch or held sprint")
	g.controls.stick = Vector2.ZERO
	g.controls.stick = Vector2.RIGHT
	check(g.controls.touch_drives_movement(),"fresh stick gesture")
	g.controls.clear()
	g.roster.switch_to(0)
	await frames(14)
	red.apply_speed_gate()
	g.controls.press("D","right")
	await frames(8)
	await shot("wind")
	g.controls.clear()
	g.roster.switch_to(1)
	check(not yellow.speed_buffed and red.speed_buffed,"wind ownership")
	g.roster.switch_to(0)
	red.die()
	var previous := red.run.echo.duplicate()
	g.roster.switch_to(1)
	await frames(18)
	check(previous.size()>2 and red.run.echo==previous,"replay independent of respawn")
	check(red.run.color==red.def.color and yellow.run.echo.is_empty(),"replay pigment")
	check(not red.speed_buffed and not red.dying,"respawn reset")
	await shot("replay")
	yellow.armed = true
	g.roster.switch_to(0)
	check(yellow.armed,"yellow remains a spring")
	yellow.die()
	g.enter(0,false)
	check(yellow.process_mode==Node.PROCESS_MODE_DISABLED and yellow.collision_layer==0 and not yellow.visible,"park")
	g.enter(2,false)
	await frames(22)
	check(g.roster.member(1)==yellow and not yellow.dying and not yellow.armed,"safe reuse during tween")
	check(yellow.run.echo.is_empty() and red.run.echo.is_empty(),"no old replay")
	for id in 6:
		g.roster.assemble(PackedInt32Array([id]),g.section.position,false)
		var p := g.roster.leader()
		check(p.index==id and not p.speed_buffed and not p.dash and p.run.history.is_empty(),"fresh state "+str(id))
	check(g.roster.pool.size()==6 and g.roster.get_children().filter(func(child): return child is Player).size()==6,"bounded pool")
	g.to_title()
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".bak.new"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("ACTOR STATE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
