extends "res://tests/traverse.gd"
## Capture using Godot Movie Maker at 30 fps. Uses the same movement inputs as traversal.
func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	await hold(110)
	g.play()
	await frames(12)
	await show_inputs("0 m7 j10.5 m12 j15")
	await sample(2,"1 m9.8 0 m8 j9.8 d11.75",true)
	await sample(3,"2 m4 flip m11.95",false)
	await sample(9,"3 m5 a m9.9 a",true)
	await sample(23,"5 m7.1 a 4 m5 j8.6 m13",true)
	g.overlay.open("book")
	await hold(82)
	g.overlay.guide.tab=1
	g.overlay.guide.page=21
	await hold(150)
	g.to_title()
	await hold(45)
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	quit()

func sample(n: int, actions: String, touch: bool) -> void:
	expected = n
	g.controls.clear()
	g.enter(n,false)
	g.overlay.detected = touch
	start = g.section.position.x
	await frames(15)
	await show_inputs(actions)

func show_inputs(line: String) -> void:
	for token in line.split(" "):
		await step(token)
		if failed:
			push_error("Preview stopped: " + token)
			quit(1)
			return
	await frames(16)

func hold(count: int) -> void:
	for i in count:
		await physics_frame
