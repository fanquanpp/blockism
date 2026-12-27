extends "res://tests/traverse.gd"
## Live local play desk. Only produces public keyboard, touch and stick events.
var phone := false
var pack := ""
var seq := 0
var turns := 0
var keys := {"jump":KEY_SPACE,"skill":KEY_F,"shift":KEY_SHIFT,"slot0":KEY_1,"slot1":KEY_2,"slot2":KEY_3,"slot3":KEY_4,"slot4":KEY_5,"slot5":KEY_6,"recall":KEY_R,"pause":KEY_ESCAPE,"book":KEY_B,"enter":KEY_ENTER,"left":KEY_A,"right":KEY_D,"next":KEY_E,"prev":KEY_Q}
var down := {}
var contact := false
var stick_at := Vector2(166,558)
var stride := 120
var prev_screen := 0

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.shots/pov"))
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.hand_%s.cfg" % OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur = false
	pack = "res://.shots/pov/" + OS.get_cmdline_user_args()[0]
	path = g.save_path
	await frames(28)
	while true:
		await picture()
		var stream := FileAccess.open(pack+".out",FileAccess.WRITE)
		var loc := ""
		if g.running and actor:
			loc = str(g.index+1," ",actor.index," ",snappedf(actor.position.x-g.section.position.x,0.01)," ",snappedf(actor.position.y,0.01)," ",g.overlay.screen)
		stream.store_line(str(turns," ",seq," ",tick," ",loc))
		stream.close()
		var deadline := Time.get_ticks_msec()+1200000
		var line := ""
		while line == "" and Time.get_ticks_msec()<deadline:
			if FileAccess.file_exists(pack+".in"):
				var command := FileAccess.get_file_as_string(pack+".in").strip_edges()
				if command.begins_with(str(turns+1)+" "):
					line = command.get_slice(":",1)
			if not line:
				OS.delay_msec(25)
		if line in ["","quit"]:
			break
		turns+=1
		for token in line.split(" ",false):
			if failed:
				await frames(45)
				break
			if token.begins_with("~"):
				stride = int(token.substr(1))
			elif token == "snap":
				await picture()
			elif token == "phone" or token == "pc":
				axis(0)
				phone = token == "phone"
			elif token.contains("/"):
				var parts := token.split("/")
				for e in parts[0].split("+",false):
					input(e,true)
				await frames(int(parts[1]))
				for e in parts[0].split("+",false):
					input(e,false)
			elif token in keys:
				await button(token)
			elif token=="cross":
				await step("end")
				await frames(14)
			elif token.begins_with("p") and token.substr(1).is_valid_int():
				for a in ROUTES[int(token.substr(1))-1].split(" "):
					if failed:
						break
					await step(a)
				await frames(14)
			else:
				await step(token)
		axis(0)
		await frames(4)
		failed = false
	g.queue_free()
	await process_frame
	clean_save()
	quit()

func clean_save() -> void:
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)

func picture() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_jpg(pack+"_%04d.jpg" % seq,0.93)
	seq+=1
	prev_screen = tick

func touch(i: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.index = i
	e.pressed = pressed
	root.push_input(e,true)

func axis(x: float) -> void:
	if phone:
		if x==0 and contact:
			touch(0,stick_at,false)
			contact = false
		if x!=0:
			if not contact:
				touch(0,stick_at,true)
				contact = true
			var drag := InputEventScreenDrag.new()
			drag.index=0
			drag.position=stick_at+Vector2(signf(x)*(0.12+absf(x)*0.52)*g.overlay.deck.radii.stick,0)
			root.push_input(drag,true)
	else:
		var pad := InputEventJoypadMotion.new()
		pad.axis=JOY_AXIS_LEFT_X
		pad.axis_value=signf(x)*(0.2+absf(x)*0.65)
		root.push_input(pad,true)

func input(key: String, state: bool) -> void:
	var deck: TouchDeck = g.overlay.deck
	if phone and key not in ["enter","left","right","next","prev"] and g.overlay.screen=="play":
		var at: Vector2
		if key.begins_with("slot"):
			var local := g.roster.slots.find(int(key.right(1)))
			if local<0 or g.roster.slots.size()<2:
				return
			at = deck.team_pos(local,g.roster.slots.size())
		else:
			at = deck.positions[key]
		touch(keys.keys().find(key)+1,at,state)
	else:
		var k := InputEventKey.new()
		k.keycode = keys[key]
		k.physical_keycode = keys[key]
		k.pressed = state
		root.push_input(k,true)

func frames(count: int) -> void:
	for n in count:
		await physics_frame
		tick+=1
		if tick-prev_screen>=stride:
			call_deferred("capture_during")
			prev_screen=tick
		if actor and actor.dying:
			failed = true

func capture_during() -> void:
	await picture()

func button(key: String) -> void:
	input(key,true)
	await frames(1)
	input(key,false)

func step(token: String) -> void:
	start = g.section.position.x if g.running else 0.0
	expected = g.index
	if token.is_valid_int():
		for i in g.players.size():
			if g.players[i].index == token.to_int():
				await button("slot"+token)
				return
		failed = true
	elif token.begins_with("wait"):
		await frames(token.trim_prefix("wait").to_int())
	elif token == "sync":
		for i in 245:
			if absf(fposmod(g.clock,4.0)-0.43)<0.012:
				break
			await frames(1)
	elif token == "flip":
		await button("jump")
		await frames(65)
	elif token == "jump":
		input("jump",true)
		await frames(21)
		input("jump",false)
	elif token=="a":
		await button("skill")
	elif token=="h":
		input("skill",true)
		await frames(66)
		input("skill",false)
	elif token=="swing":
		axis(1)
		await frames(102)
		await button("skill")
		await frames(46)
		axis(0)
	elif token=="end":
		axis(1)
		for t in 600:
			await frames(1)
			if g.index!=expected or g.overlay.screen=="ending" or failed:
				break
		axis(0)
		if g.index==expected and g.overlay.screen!="ending":
			failed = true
	else:
		var dest := token.substr(1).to_float()
		var leap := token[0] in ["j","d","b","r"]
		if leap:
			input("jump",true)
		var done := false
		for k in 620:
			if k==(30 if token[0] in ["d","b","r"] else 22):
				input("jump",false)
			if k==31 and token[0] in ["d","b","r"]:
				input("jump",true)
			if k==49 and token[0]=="b":
				await button("skill")
			if k==57:
				input("jump",false)
			var delta := start+dest-actor.position.x
			var brake := actor.velocity.x * (0.095 if actor.is_on_floor() else 0.16)
			axis(clampf((delta-brake)*4,-1,1))
			# Chain the next jump on first contact with a moving platform.
			if token[0]=="r" and k>50 and actor.is_on_floor() and absf(delta)<1.4:
				done = true
				break
			if absf(delta)<0.104 and absf(actor.velocity.x)<0.61 and (k>20 or not leap) and actor.is_on_floor() and absf(actor.velocity.y)<0.05:
				done = true
				break
			await frames(1)
			if failed:
				break
		axis(0)
		input("jump",false)
		if not done:
			failed = true
		await frames(5)
