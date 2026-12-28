extends SceneTree
const Daylight = preload("res://scripts/art/daylight.gd")
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.sky_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.overlay.opening.finish()
	g.play()
	check(Daylight.light(12)==1 and Daylight.light(0)==0,"day night")
	check(Daylight.light(6)>0 and Daylight.light(6)<1,"dawn")
	for act in 7:
		g.paper.build_sky([0,2,9,16,23,30,33][act],0)
		var dial = g.paper.dial
		check(dial.act==act and dial.get_index()<g.paper.layers[0].get_index(),"horizon depth")
		for h in [12.0,0.0]:
			dial.preview = h
			for frame in 32: await process_frame
			check(dial.hour==h,"clock")
			check(g.paper.sun_at.distance_to(g.paper.sky.position+dial.position*g.paper.sky.scale)<1,"light")
			if DisplayServer.get_name()!="headless" and act in [0,5]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.shots/sky%d_%d.png"%[act,int(h)])
	g.queue_free()
	await process_frame
	print("SKY 14 states errors=",errors)
	quit(errors)
