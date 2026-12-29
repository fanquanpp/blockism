extends SceneTree
## Desktop guest for an unmodified Android host. Only exercise gameplay inputs.
var g: Main
var folder: String

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in ["race","team"] or not preload("res://scripts/journey/lan_protocol.gd").local(args[1]) or args[2].length()!=4 or not args[2].is_valid_int():
		quit(2)
		return
	Engine.max_fps = 120
	folder = "user://device-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		quit(2)
		return
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = folder+"/guest.cfg"
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.overlay.opening.finish()
	var team := args[0]=="team"
	if team:
		g.overlay.trigger("expedition")
		g.overlay.trigger("xp_network")
		g.duet.link.open(false,args[1],int(args[2]))
	else:
		g.expedition.link.open(false,args[1],int(args[2]),0)
	var deadline := Time.get_ticks_msec()+16000
	while not (g.duet.active if team else g.expedition.active) and Time.get_ticks_msec()<deadline:
		await process_frame
	var passed := false
	if team and g.duet.active:
		passed = await play_team()
	elif not team and g.expedition.active:
		passed = await play_race()
	print("DEVICE ",args[0]," pass=",passed)
	g.to_title()
	g.settings.drain()
	g.free()
	quit(0 if passed else 1)

func play_team() -> bool:
	var link := g.duet.link
	print("TEAM connected, guest moving to pad")
	var until := Time.get_ticks_msec()+90000
	var previous := -1
	var axis := ""
	while link.ready and g.duet.active and Time.get_ticks_msec()<until:
		var x := g.players[1].position.x-g.section.position.x
		var target := g.chapter.pads[1].midpoint().x-g.section.position.x
		var move := "" if absf(x-target)<0.5 else ("right" if x<target else "left")
		if axis!=move:
			g.controls.release("test")
			if move: g.controls.press("test",move)
			axis = move
		if link.seen_seq/30!=previous:
			previous = link.seen_seq/30
			print("TEAM ",link.seen_seq," x=",g.players[0].position.x-g.section.position.x," / ",x," target=",target)
		if g.section.opened("A"):
			g.controls.release("test")
			print("BRIDGE seq=",link.seen_seq," charge=",g.duet.charge)
			await create_timer(10).timeout
			return link.ready and g.duet.active and link.seen_seq>30
		await process_frame
	return false

func play_race() -> bool:
	var link := g.expedition.link
	print("RACE course=",g.expedition.course)
	await create_timer(4).timeout
	if not link.connected: return false
	var start := g.roster.leader().position
	g.controls.press("test","right")
	await create_timer(0.85).timeout
	g.controls.release("test")
	var moved := start.distance_to(g.roster.leader().position)>0.5
	await create_timer(22).timeout
	print("RACE connected=",link.connected," seq=",link.last_seq," part=",link.part," moved=",moved)
	return moved and g.expedition.active and link.connected and link.part>=0 and link.last_seq>50

func _finalize() -> void:
	if folder.is_empty(): return
	var dir := DirAccess.open(folder)
	if not dir: return
	for file in dir.get_files():
		if file.begins_with("guest.cfg"): dir.remove(file)
	DirAccess.remove_absolute(folder)
