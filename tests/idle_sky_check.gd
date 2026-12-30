extends SceneTree
## Measure settled skyline drift and luminance steps away from the HUD.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Main=load("res://scenes/Main.tscn").instantiate()
	game.save_path="user://.idle_%d.cfg"%OS.get_process_id()
	root.add_child(game)
	game.overlay.pause_on_blur=false
	game.overlay.opening.finish()
	game.play()
	var errors := 0
	for street in [0,2,9,16,23,30,33]:
		game.enter(street,false)
		for frame in 150: await process_frame
		var skyline: Node2D=game.paper.sky
		var origin := skyline.position
		var peak := 0.0
		var jump := 0.0
		var previous := -1.0
		for frame in 90:
			await process_frame
			await RenderingServer.frame_post_draw
			if not is_instance_valid(skyline) or game.paper.sky!=skyline:
				errors+=1
				break
			peak=maxf(peak,skyline.position.distance_to(origin))
			var image := root.get_texture().get_image()
			image.resize(40,24,Image.INTERPOLATE_BILINEAR)
			var mean := 0.0
			for row in range(4,12):
				for col in 40: mean+=image.get_pixel(col,row).get_luminance()/320.0
			if previous>=0: jump=maxf(jump,absf(previous-mean))
			previous=mean
		print("street ",street," drift_px=",peak," peak_luma_step=",jump)
		if peak>0.2 or jump>0.035: errors+=1
	print("IDLE SKY errors=",errors)
	game.free()
	quit(errors)
