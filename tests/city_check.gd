extends SceneTree
var game: Main
var failures := 0
var checks := 0
var path := "user://.test_92_%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	run.call_deferred()

func check(cond: bool, message: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL ",message)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func place(p: Player, x: float, y := 0.0) -> void:
	p.recall_to(Vector3(game.section.position.x+x,y+p.def.height_units()/2+0.018,0.5))

func tap(a: String) -> void:
	game.controls.press(a,a)
	game.controls.release(a)

func run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	check(game.overlay.screen=="title","title")
	game.overlay.opening.finish()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	game.overlay._input(key)
	await frames(4)
	check(game.running,"keyboard launch")
	for pair in [[KEY_A,"left"],[KEY_D,"right"],[KEY_SHIFT,"sprint"],[KEY_F,"skill"],[KEY_SPACE,"jump"],[KEY_W,"jump"],[KEY_UP,"jump"],[KEY_R,"recall"],[KEY_1,"slot0"],[KEY_TAB,"next"]]:
		key.physical_keycode = pair[0]
		key.keycode = pair[0]
		key.pressed = true
		game.overlay._input(key)
		check(game.controls.held(pair[1]),"key "+pair[1])
		key.pressed = false
		game.overlay._input(key)
		check(not game.controls.held(pair[1]),"release "+pair[1])
	for pair in [[JOY_BUTTON_A,"jump"],[JOY_BUTTON_X,"skill"],[JOY_BUTTON_Y,"recall"],[JOY_BUTTON_RIGHT_SHOULDER,"next"],[JOY_BUTTON_DPAD_LEFT,"left"]]:
		var button := InputEventJoypadButton.new()
		button.button_index = pair[0]
		button.pressed = true
		game.overlay._input(button)
		check(game.controls.held(pair[1]),"pad "+pair[1])
		button.pressed = false
		game.overlay._input(button)
		check(not game.controls.held(pair[1]),"pad release "+pair[1])
	game.controls.clear()
	check(game.city.get_child_count()==Main.itinerary().size(),"all narrative beats")
	var kinds := {}
	for i in Main.itinerary():
		game.enter(i,false)
		await frames(8)
		var s := game.section
		var marks := 0
		for item in s.pieces:
			kinds[item.kind] = true
			if item.kind=="mark":
				marks+=1
			if item.collider:
				check(item.collider.get_child(0).shape.size.x == item.width or is_equal_approx(item.collider.get_child(0).shape.size.x,item.width),"collider size")
			if item.kind=="door":
				var writable := item.circuit in ["boost","gift"]
				for other in s.pieces:
					if other != item and other.circuit == item.circuit and other.kind in ["keys","gravity","trace","pad","pigment","catch","knot","swing","water","negative","cinder","chime","scale","relay","ghost","bellows","stamp"]:
						writable = true
				check(writable,"orphan door "+str(i))
		check(marks==1,"one mark per strip")
		for p in game.players:
			if not p.is_on_floor():
				print("UNSTABLE ",i,p.index,p.position,p.velocity, p.dying)
			check(p.is_on_floor() and not p.dying,"stable spawn %d, %d" % [i,p.index])
		# Fixed FPS advances simulation independently of filesystem time. Wait
		# for normal background completion without forcing a synchronous save.
		var deadline := Time.get_ticks_msec()+2000
		while game.settings.task>=0 and Time.get_ticks_msec()<deadline:
			await process_frame
		var saved := ConfigFile.new()
		check(game.settings.task<0 and not game.settings.failed and SettingsManager.Save.read(saved,path) and saved.get_value("story","next")==i,"load progress "+str(i))
		if i != 33:
			check(is_equal_approx(game.city.get_child(Main.following(i)).position.x,s.position.x+s.length),"continuous space")
			place(game.roster.leader(),s.length+1.48)
			await frames(7)
			if i in game.chapter.STREETS:
				check(game.chapter.active and game.chapter.STREETS[game.chapter.stage]==i,"story entrance "+str(i))
				if game.chapter.active: game.chapter.continue_street()
			check(game.index==Main.following(i),"no break at "+str(i))
	for entry in FieldGuide.ITEMS:
		check(kinds.has(entry[0]), "retired entry "+str(entry[0]))
	check(kinds.size()==FieldGuide.ITEMS.size(),"all components documented")
	game.enter(0,false)
	await frames(10)
	var overlay = game.overlay
	var deck: TouchDeck = overlay.deck
	for size in [Vector2(1280,720),Vector2(1600,720),Vector2(1280,960),Vector2(1720,720)]:
		var inset := Rect2(Vector2(55,20),size-Vector2(114,42))
		for hand in [false,true]:
			game.settings.cfg.set_value("access","lefty",hand)
			deck.layout(inset)
			check(inset.has_point(deck.positions.jump) and inset.has_point(deck.team_pos(2,6)), "touch safe bounds")
			check(deck.hit(deck.positions.skill,6)=="skill" and deck.hit(deck.positions.jump,6)=="jump", "non-overlapping actions")
			check(deck.hit(deck.team_pos(2,6),6)=="slot2", "select a single teammate")
	game.settings.cfg.set_value("access","lefty",false)
	deck.layout(overlay.bounds)
	var joy: Vector2 = deck.positions.stick
	overlay.detected = true
	var touch := InputEventScreenTouch.new()
	touch.index=3
	touch.position=joy
	touch.pressed=true
	overlay._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = joy+Vector2(70,0)
	overlay._input(drag)
	touch.index=4
	touch.position=deck.positions.jump
	overlay._input(touch)
	await frames(16)
	var red := game.roster.leader()
	check(red.position.y>1 and red.position.x>1.65,"two fingers run and jump")
	touch.pressed=false
	overlay._input(touch)
	check(game.controls.move_axis()>0.5 and not game.controls.held("jump"),"independent releases")
	overlay.open("pause")
	var before := red.position
	var t := game.clock
	await frames(15)
	check(game.clock==t and before==red.position and game.controls.move_axis()==0,"pause and clear")
	overlay.open("play")
	overlay.open("layout")
	var pos: Vector2 = deck.positions.jump
	deck.press(overlay,9,pos,true)
	deck.move(9,pos-Vector2(25,5))
	deck.release(9)
	deck.layout(deck.safe)
	check(deck.positions.jump.distance_to(pos-Vector2(25,5))<0.01,"layout retained")
	overlay.open("play")
	game.enter(2,false)
	var yellow := game.players[0]
	red = game.players[1]
	place(yellow,8)
	place(red,8,1.02)
	await frames(32)
	check(red.rider_of == yellow,"stand on yellow")
	game.controls.press("run","right")
	await frames(16)
	check(red.position.x>game.section.position.x+8.35 and absf(red.position.x-yellow.position.x)<0.25,"standing passenger moves with base")
	game.controls.clear()
	await frames(24)
	game.roster.switch_to(game.players[1].index)
	game.controls.press("j","jump")
	await frames(28)
	check(red.position.y>4.3 and game.section.opened("boost"),"ordinary spring launch")
	game.controls.clear()
	game.enter(6,false)
	yellow = game.players[0]
	red = game.players[1]
	place(yellow,9)
	await frames(8)
	game.controls.press("hold","skill")
	await frames(66)
	game.controls.clear()
	check(yellow.armed,"charge")
	game.roster.switch_to(game.players[1].index)
	place(red,9,1.25)
	await frames(61)
	check(yellow.silence > 1 and red.position.y>6 and game.section.opened("gift"),"charged spring launch")
	game.enter(9,false)
	var violet := game.players[0]
	place(violet,5)
	await frames(10)
	tap("skill")
	await frames(3)
	check(violet.hidden_body() and violet.collision_mask==1,"phase state")
	violet.position.x = game.section.position.x + 6.1
	tap("skill")
	await frames(2)
	check(not violet.hidden_body() and violet.position.x<game.section.position.x+5.5,"thickening inside wall")
	game.enter(10,false)
	for i in 2:
		place(game.players[i],11.5+i*4)
	await frames(10)
	check(game.section.opened("A"),"simultaneous plates")
	game.recall()
	await frames(4)
	check(not game.section.opened("A"),"recall clears plates")
	game.enter(16,false)
	place(game.players[0],5.5)
	await frames(6)
	tap("skill")
	await frames(2)
	place(game.players[0],7)
	await frames(7)
	check(game.section.opened("A"),"chalk fixes first span")
	game.enter(23,false)
	place(game.players[0],7.1)
	await frames(7)
	tap("skill")
	await frames(3)
	check(game.abilities.line!=null and game.abilities.line.enabled,"activate anchored bridge")
	game.roster.switch_to(game.players[1].index)
	place(game.players[1],10)
	await frames(16)
	check(game.players[1].is_on_floor(),"line supports teammate")
	game.enter(32,false)
	place(game.players[0],6.5)
	await frames(390)
	check(game.devices.lights==1 and not game.devices.caught,"standing on one target cannot finish")
	for loc in [Vector2(12,1.62),Vector2(17.9,3.16)]:
		place(game.players[0],loc.x,loc.y)
		await frames(206)
	check(game.devices.caught and game.section.opened("A"),"recover a missed light")
	game.enter(33,false)
	for i in 6:
		var item := game.section.pieces[i+1]
		place(game.players[0],item.position.x+0.75,item.position.y)
		await frames(8)
	check(game.section.opened("A"),"six notes complete")
	place(game.players[0],34.6)
	await frames(9)
	check(game.settings.finished() and game.overlay.screen=="ending","ending")
	game.to_title()
	var previous := SettingsManager.new()
	previous.restore(path)
	check(previous.finished() and previous.checkpoint()==0,"reload ending")
	var corrupt := FileAccess.open(path,FileAccess.WRITE)
	corrupt.store_string("[version]\\nschema=4\\n[story]\\nnext=-5")
	corrupt.close()
	var fallback := SettingsManager.new()
	fallback.restore(path)
	check(fallback.progress.recovered and fallback.checkpoint()==33, "recover last verified backup")
	var bad := FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("[version]\nschema=99\n")
	bad.close()
	var prefs := SettingsManager.new()
	prefs.restore(path)
	check(prefs.failed,"newer save protected")
	var legacy := ConfigFile.new()
	legacy.set_value("version","schema",3)
	legacy.set_value("story","next",18)
	legacy.set_value("story","part",1)
	legacy.set_value("marks","4",true)
	legacy.set_value("access","music",0.3)
	legacy.set_value("runs","seed",77)
	legacy.save(path+".legacy")
	var imported := SettingsManager.new()
	imported.import_journey(path+".legacy")
	check(imported.checkpoint()==18 and imported.cfg.has_section_key("marks","4"),"import v0.91 by story beat")
	check(imported.option("music")==0.3 and not imported.cfg.has_section("runs"),"migrate active settings only")
	check(not imported.cfg.has_section_key("story","part"),"discard obsolete screen coordinates")
	DirAccess.remove_absolute(path+".legacy")
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("CITY CHECK ",checks," assertions, ",failures," failed")
	quit(1 if failures else 0)
