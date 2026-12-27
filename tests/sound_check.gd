extends "res://tests/play_desk.gd"
## Render with --fixed-fps 30 --write-movie .shots/pov/company.avi
func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	pack = "res://.shots/pov/company"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.shots/pov"))
	stride = 50000
	var count := 0
	for id in Ambience.MOTIFS:
		var track := Ambience._load_motif(id)
		if not track.stream.loop or track.stream.get_length()<85:
			push_error("Short or non-looping score "+id)
			failed = true
		print(id," ",track.stream.get_length(),"s")
		count+=1
	for id in Sfx.SPECS:
		if Sfx._load_spec(id).stream.get_length()<0.04:
			failed = true
	await frames(242)
	await picture()
	await button("enter")
	await frames(130)
	phone = true
	g.enter(3,false)
	await frames(10)
	for i in [0,2,0]:
		await button("slot"+str(i))
		await frames(44)
		if g.roster.leader().index!=i:
			push_error("Touch failed "+str(i))
			failed = true
	await picture()
	for n in [1,5,12,22,28,31,34]:
		g.controls.clear()
		g.enter(n-1,false)
		g.overlay.detected = true
		await frames(120)
		if g.music._motif_name!=Main.SCORE[PrintArt.act(n-1)]:
			failed = true
		for token in ROUTES[n-1].split(" "):
			await step(token)
			if failed:
				break
			if actor and actor.position.x-start>10:
				break
		axis(0)
		await picture()
		if failed:
			break
	g.expedition.launch(21706825)
	await frames(300)
	if g.music._motif_name!="relay":
		failed = true
	print("SOUND ",count," tracks, failed ",failed)
	g.queue_free()
	await process_frame
	clean_save()
	quit(int(failed))
