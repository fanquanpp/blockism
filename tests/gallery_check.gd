extends "res://tests/traverse.gd"
## Start on an existing ledge, then use normal controls to reach each relocated seal.
const CLIMBS := [
	[2,0,11.6,4.18,"j9.5 j6.3"],
	[19,0,17,3.45,"j13.8 j10.4"],
	[22,0,20.5,4.0,"d17 d20.6"],
	[25,5,15.6,2.3,"d18 d21.2"],
	[40,0,16.2,4.5,"d19.4 d23.1"],
	[43,3,24.2,4.9,"d21.24"],
	[56,0,23.3,4.65,"d20.6 d16.7"],
	[79,0,70,5.25,"j73.2"],
	[80,4,36.3,5.65,"d32.6"],
	[92,0,27,3.85,"d30 d34.5"],
	[96,0,53,4.08,"d55.9 d52.24"],
	[104,3,38,3.1,"d40.7 d44.2"]
]

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()
	var errors := 0
	for row in CLIMBS:
		g.controls.clear()
		failed = false
		expected = row[0]
		g.enter(expected,false)
		if expected==22:
			g.section.seal("A")
		g.roster.switch_to(row[1])
		start = g.section.position.x
		actor.recall_to(Vector3(start+row[2],row[3]+actor.def.height_units()/2+0.018,0.5))
		await frames(14)
		for token in row[4].split(" "):
			await step(token)
			if failed:
				break
		if failed or not g.settings.cfg.has_section_key("marks",str(expected)):
			errors += 1
			print("FAIL gallery ",expected," at ",actor.position.x-start," ",actor.position.y)
	g.to_title()
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".bak.new"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("GALLERY ",CLIMBS.size()," seals, ",errors," failures")
	quit(1 if errors else 0)
