extends "res://tests/traverse.gd"

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.play()
	for id in [23,24,58,60,107]:
		g.controls.clear()
		g.enter(id,false)
		start = g.section.position.x
		failed = false
		await frames(12)
		await step("5")
		g.controls.axis = 1
		var jumped := false
		var caught := 0
		var peak := 0.0
		for j in 300:
			await frames(1)
			if failed:break
			var x := actor.position.x-start
			if not jumped and x>=4.2:
				await button("jump")
				jumped = true
			elif jumped and not caught and x>=5.2:
				await button("skill")
				if not g.abilities.anchor or g.abilities.anchor.kind!="swing":break
				caught=1
			elif caught and g.abilities.anchor:
				var dx := actor.position.x-g.abilities.anchor.midpoint().x
				if actor.is_on_floor():break
				peak=maxf(peak,actor.velocity.length())
				if dx>=0.45 and caught<3 and g.abilities.target(actor,true):
					var prev:=g.abilities.anchor
					await button("jump")
					if g.abilities.anchor!=prev:caught+=1
				if caught==3:break
		assert(not failed and caught==3 and peak>8 and peak<14.21)
		print(id+1," catches ",caught," x ",actor.position.x-start," speed ",peak)
	g.queue_free()
	await process_frame
	print("PASS chain")
	quit()
