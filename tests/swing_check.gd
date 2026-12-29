extends "res://tests/traverse.gd"
func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.play()
	g.enter(62,false)
	start = g.section.position.x
	await frames(12)
	var p := actor
	var anchors := []
	g.controls.axis = 1
	var released := false
	var landed := false
	var peak := 0.0
	for j in 350:
		await frames(1)
		if failed: break
		var x := p.position.x-start
		if anchors.is_empty() and x>=7.1:
			await button("skill")
			anchors.append(g.abilities.anchor)
		elif g.abilities.anchor and not p.is_on_floor():
			peak = maxf(peak,p.velocity.length())
			var next := g.abilities.target(p,true)
			var dx := p.position.x-g.abilities.anchor.midpoint().x
			if dx>=2.3 and next and anchors.size()<3:
				await button("jump")
				if g.abilities.anchor==next: anchors.append(next)
			elif anchors.size()==3 and dx>1.6 and p.velocity.y>0:
				await button("skill")
				released = not g.abilities.owner
		if released and p.is_on_floor() and x>21:
			landed = true
			break
	print("CHAIN anchors=",anchors.size()," release=",released," landed=",landed," peak=",peak," x=",p.position.x-start)
	var ok := anchors.size()==3 and released and landed and not failed
	g.queue_free()
	await process_frame
	quit(0 if ok else 1)
