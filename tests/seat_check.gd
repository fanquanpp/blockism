extends SceneTree
var g: Main
var ui
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors+=1

func key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	ui._input(event)

func stick(device: int, x: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = x
	ui._input(event)

func touch(id: int, idx: int, down := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = ui.pair_deck.boxes[idx].get_center()
	event.pressed = down
	ui._input(event)

func shot(label: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 34: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/"+label+".jpg",0.91)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.seat_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ui.pause_on_blur = false
	ui.opening.finish()
	ui.trigger("expedition")
	ui.trigger("xp_network")
	await shot("network")
	ui.trigger("xp_pair_local")
	for i in 8: await physics_frame
	var first := g.controls
	var second := g.helpers.second
	key(KEY_A)
	key(KEY_RIGHT)
	check(first.move_axis()==-1 and second.move_axis()==1,"isolated arrows")
	var a := g.players[0].position.x
	var b := g.players[1].position.x
	for i in 7: await physics_frame
	check(g.players[0].position.x<a and g.players[1].position.x>b,"independent bodies")
	key(KEY_A,false)
	key(KEY_RIGHT,false)
	key(KEY_K)
	key(KEY_SPACE)
	check(second.held("skill") and not first.held("skill") and first.held("jump") and not second.held("jump"),"skill and jump")
	key(KEY_K,false)
	key(KEY_SPACE,false)
	ui.open("pause")
	check(first.holds.is_empty() and second.holds.is_empty() and "travel" not in ui.actions(),"pause clears both")
	ui.open("play")
	await shot("duet")
	stick(4,1)
	stick(8,-1)
	stick(7,-1)
	check(first.axis==1 and second.axis==-1,"two pads and third device")
	ui._on_pad(8,false)
	check(second.axis==0 and first.axis==1,"P2 disconnect")
	ui._on_pad(4,false)
	check(first.axis==0,"P1 disconnect")
	check(ui.screen=="pause","pause after primary pad disconnect")
	ui.open("play")
	ui.pair_deck.layout(ui.bounds)
	touch(1,0)
	touch(2,6)
	touch(3,7)
	check(first.move_axis()==-1 and second.move_axis()==1 and second.held("jump") and not first.held("jump"),"two touch seats")
	touch(1,0,false)
	touch(2,6,false)
	touch(3,7,false)
	await shot("split")
	var link = g.duet.link
	link.epoch = 5
	var frame: PackedByteArray = link.frame(3)
	frame.encode_s16(6,1000)
	link.receive_input(g,frame)
	check(second.axis==0,"ignore stale packet")
	frame.encode_u16(50,5)
	link.receive_input(g,frame)
	check(second.axis==1,"accept current packet")
	g.to_title()
	g.play()
	g.enter(4,false)
	g.helpers.coop = true
	g.helpers.reset()
	var mate := g.helpers.partner
	g.roster.switch_to(mate.index)
	check(g.helpers.partner==mate and g.roster.leader()!=mate,"no stealing")
	var actor := g.roster.leader()
	actor.velocity = Vector3(0,9,0)
	actor.sprinting = true
	check(actor.motion().x>0.9,"vertical speed")
	g.paper.speed_ink.update(g.paper,g.players)
	var wake: ColorRect = g.paper.speed_ink.strips[actor.index]
	check(is_equal_approx(wake.rotation,-PI/2),"upward wake")
	actor.velocity.y = -9
	g.paper.speed_ink.update(g.paper,g.players)
	check(is_equal_approx(wake.rotation,PI/2),"downward wake")
	ui.open("pause")
	ui.trigger("travel")
	check(not ui.travel.stops.has(32),"locked finale")
	ui.back()
	g.settings.cfg.set_value("wells","legacy",107)
	ui.trigger("travel")
	check(ui.travel.stops.size()==108,"all visited")
	await shot("islands")
	ui.trigger("city_3")
	check(ui.travel.detail and ui.travel.page==3,"island opens district")
	ui.back()
	check(not ui.travel.detail and ui.screen=="travel","back to islands")
	ui.navigate(KEY_END)
	check(ui.travel.page==5 and ui.travel.detail,"last city")
	ui.navigate(KEY_HOME)
	ui.navigate(KEY_RIGHT)
	await shot("travel")
	ui.trigger("travel_go")
	check(g.index==Main.itinerary()[1] and ui.screen=="play","travel to visited")
	check(g.settings.checkpoint()==g.index,"checkpoint after travel")
	ui.open("ending")
	ui.navigate(KEY_RIGHT)
	ui.navigate(KEY_ENTER)
	check(ui.screen=="travel","travel after ending")
	ui.back()
	check(ui.screen=="ending","return to ending")
	ui.trigger("travel")
	ui.navigate(KEY_HOME)
	ui.navigate(KEY_ENTER)
	check(ui.screen=="play" and g.index==0,"ending to first street")
	g.free()
	print("SEATS errors=",errors)
	quit(errors)
