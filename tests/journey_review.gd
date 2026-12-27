extends "res://tests/play_desk.gd"
## Without a segment list this only submits input, from a blank title to credits.
## With explicit numbers the film is a montage of selected movement recipes.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var take := args[0]
	var resume := args.size()==2 and args[1].begins_with("resume=")
	var montage := args.size()>1 and not resume
	var numbers := PackedInt32Array()
	if montage:
		for i in range(1,args.size()):
			numbers.append(args[i].to_int())
	else:
		for i in Main.itinerary():
			if not resume or not numbers.is_empty() or i+1==args[1].get_slice("=",1).to_int():
				numbers.append(i+1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.shots/pov"))
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	if resume:
		g.settings.advance(numbers[0]-1)
	pack = "res://.shots/pov/"+take
	stride = 110 if montage else 211
	await frames(110)
	await button("enter")
	for n in numbers:
		axis(0)
		phone = not n in [1,2,3,9,11,12,15,16,17,21,24,27,29,31,34]
		if montage:
			g.controls.clear()
			g.enter(n-1,false)
			g.overlay.detected = phone
		if g.index!=n-1:
			push_error("Wrong entry %s" % n)
			failed = true
			break
		await frames(14)
		print("PLAY ",n," @ ",tick," touch ",phone," frame ",seq)
		for token in ROUTES[n-1].split(" "):
			await step(token)
			if failed:
				print("FAILED ",n," at ",token," x=",actor.position.x-g.section.position.x," y=",actor.position.y," circuits=",g.section.circuits)
				break
		if failed:
			await picture()
			break
	if not failed and numbers[-1]==34:
		await pause_frames(216)
		await picture()
		print("FINAL ",g.overlay.screen," @ ",tick)
	g.queue_free()
	await process_frame
	clean_save()
	quit(int(failed))

func pause_frames(n: int) -> void:
	for i in n:
		await physics_frame
