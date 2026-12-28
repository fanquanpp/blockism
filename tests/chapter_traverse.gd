extends "res://tests/traverse.gd"
## Only movement and ability inputs inside each room.
const PATHS := [
	"m4 j6.2 j10.5 gate",
	"0 d4.9 d7 d10.6 gate",
	"flip m13 flip gate",
	"m4 a m9 a j12.5 gate",
	"m7 a m15.8 gate",
	"m6.9 forward m3.8 m15 gate",
	"m7.1 a 4 m5 j8.6 m16 gate",
	"m4.4 4 m3 j6.9 m15 gate",
	"j5 m9 m13 gate",
	"5 m14.7 4 m12.7 3 m10.7 2 flip m8.7 flip 1 m6.7 0 m4.7 5 gate"
]
func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	var ch := g.chapter
	ch.start()
	var errors := 0
	var indices := OS.get_cmdline_user_args()
	if indices.is_empty():
		for i in 10: indices.append(str(i))
	for value in indices:
		var i := int(value)
		ch.stage = i
		ch.begin()
		expected = g.index
		start = g.section.position.x
		failed = false
		await frames(18)
		for token in PATHS[i].split(" "):
			if token=="gate":
				g.controls.axis=1
				for j in 300:
					await frames(1)
					if failed or ch.stage!=i or ch.finishing: break
				failed = failed or (ch.stage==i and not ch.finishing)
			elif token=="forward":
				g.controls.axis=1
				for j in 60:
					await frames(1)
					if ch.folded: break
				g.controls.axis=0
			else:
				await step(token)
			if failed:
				print("FAIL ",i," ",token," ",actor.position.x-start," ",actor.position.y," ",g.section.circuits)
				errors+=1
				break
		g.controls.clear()
		if not failed: print("PASS ",i)
	g.queue_free()
	await process_frame
	print("CHAPTER TRAVERSE errors=",errors)
	quit(errors)
