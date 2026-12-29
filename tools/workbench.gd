extends SceneTree
## Development-only entry point. Nothing in the game loads this script.
const PanelScript = preload("res://tools/workbench_panel.gd")
var game: Main
var directory: String
var script_line := 0
var language := 0

# Stage an event in the disposable rehearsal room without completing a real journey.
func stage_cue(trigger: String, end: int) -> void:
	var ch := game.chapter
	ch.room.reset()
	ch.spoken = end
	ch.seat_time = -1
	ch.fold_time = -1
	ch.folded = ch.event()=="fold" and trigger!="enter"
	ch.progress = 0
	if ch.event() in ["layers","connection"]:
		ch.progress = 3 if trigger=="clear" else trigger.to_int()
		if ch.event()=="connection":
			for j in ch.progress:
				ch.room.seal("layer"+str(j),true)
	ch.collected = trigger=="clear" or ch.progress==3
	if ch.collected: ch.room.seal("A",true)

func seek_line(line: int) -> void:
	var ch := game.chapter
	var page: Dictionary = ch.ROOMS.data[ch.stage]
	var lines: Array = ch.SCRIPT.data[int(page.dialogue)].lines
	script_line = posmod(line,lines.size())
	var cues: Dictionary = ch.EVENTS.data[page.id].cues
	var cue: Dictionary = cues["clear"]
	var name := "clear"
	var steps: Array = ch.EVENTS.data[page.id].quest.steps
	for trigger in ["enter"]+steps+["clear"]:
		if cues.has(trigger) and script_line<int(cues[trigger].end):
			cue = cues[trigger]
			name = trigger
			break
	stage_cue(name,int(cue.end))
	Ui.use_language(language)
	var d := ch.dialogue
	d.clear()
	d.muted = false
	d.enqueue(lines[script_line],ch.stage,cue)
	d.advance(1.0)
	DisplayServer.window_set_title("%s / %s   %d of %d   %s   F3 ‹   F4 ›   F5 replay   F6 language"%[page.id,name,script_line+1,lines.size(),Ui.Lang.NAMES[language]])
	print("CUE ",page.id," ",name," ",script_line+1," ",d.original)

# Intercept the keys before the normal F3 tools and F4 soundtrack bindings.
class RehearsalKeys extends Node:
	var game: Main
	var on_key: Callable

	func _input(e: InputEvent) -> void:
		if not e is InputEventKey or e.keycode not in [KEY_F3,KEY_F4,KEY_F5,KEY_F6]: return
		if not game.chapter.active or game.duet.active or game.overlay.screen!="play": return
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo: on_key.call(e.keycode)

func dispatch(key: Key) -> void:
	if key==KEY_F6: language = (language+1)%3
	seek_line(script_line+int(key==KEY_F4)-int(key==KEY_F3))

func check_rehearsal() -> bool:
	for step in [[KEY_F4,1,0],[KEY_F6,1,1],[KEY_F5,1,1],[KEY_F3,0,1]]:
		var key := InputEventKey.new()
		key.keycode = step[0]
		key.physical_keycode = step[0]
		key.pressed = true
		root.push_input(key,true)
		key.pressed = false
		root.push_input(key,true)
		await process_frame
		if game.overlay.screen!="play" or script_line!=step[1] or language!=step[2]: return false
	stage_cue("clear",game.chapter.spoken)
	if not game.chapter.room.opened("A") or game.chapter.progress!=3: return false
	stage_cue("enter",0)
	return not game.chapter.room.opened("A") and game.chapter.progress==0

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	if not OS.has_feature("editor"):
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.size()<2:
		quit(2)
		return
	var street := Main.content_id(args[0])
	var role := -1
	for item in Geometries.ALL:
		if item.slug==args[1]: role = item.index
	if street<0 or (args[1]!="-" and (role<0 or role not in PackedInt32Array(Main.INDEX.data[Main.STREET_IDS.data[street]].cast))):
		printerr("Invalid street or unavailable role")
		quit(2)
		return
	directory = "user://workbench-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(directory)!=OK:
		quit(2)
		return
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = directory+"/run.cfg"
	root.add_child(game)
	game.overlay.pause_on_blur = false
	game.overlay.opening.finish()
	game.play()
	game.enter(street,false)
	if role>=0: game.roster.switch_to(role)
	if game.index!=street or (role>=0 and game.roster.leader().index!=role):
		quit(1)
		return
	if "--storyboard" in args:
		await storyboard(args[3])
		return
	if "--rehearse" in args:
		if not game.chapter.cross(street,true):
			quit(2)
			return
		for i in 45: await process_frame
		var keys := RehearsalKeys.new()
		keys.game = game
		keys.on_key = dispatch
		root.add_child(keys)
		language = int(args[4])
		seek_line(int(args[3])-1)
		if "--check-keys" in args:
			var passed := await check_rehearsal()
			print("REHEARSAL keys=",passed)
			quit(0 if passed else 1)
			return
		if "--capture" in args:
			var file := "res://build/workbench/%s-%d-%d.png"%[args[0],script_line+1,language]
			quit(0 if await capture_cue(file) else 1)
		return
	var panel := PanelScript.new()
	panel.game = game
	root.add_child(panel)
	print("WORKBENCH ",JSON.stringify(panel.inspect()))
	if "--smoke" in args:
		await physics_frame
		var before := game.arrival
		panel.command(KEY_F6)
		var ok := game.helpers.valid_snapshot(game.helpers.checkpoint)
		panel.command(KEY_F8)
		ok = ok and game.roster.leader().dying
		panel.command(KEY_F7)
		ok = ok and not game.roster.leader().dying
		panel.command(KEY_F10)
		ok = ok and is_equal_approx(Engine.time_scale,0.25)
		panel.command(KEY_F4)
		await process_frame
		await process_frame
		ok = ok and is_equal_approx(Engine.time_scale,1.0)
		ok = ok and game.arrival>before
		panel.command(KEY_F3)
		ok = ok and game.index==street
		game.overlay.open("pause")
		var paused_epoch := game.arrival
		panel.command(KEY_F4)
		ok = ok and paused_epoch==game.arrival
		game.overlay.open("play")
		print("WORKBENCH smoke=",ok)
		quit(0 if ok else 1)
	elif "--capture" in args:
		for i in 100: await process_frame
		while Engine.get_frames_per_second()<=1 and Time.get_ticks_msec()<2500: await process_frame
		panel.delay = 0
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var out := "res://build/workbench/"+args[0]+".png"
		var status := image.save_png(out)
		if status==OK: print("CAPTURE ",out)
		quit(int(status!=OK))
	elif "--profile" in args:
		panel.hide()
		for i in 905: await process_frame
		quit()

func capture_cue(file: String) -> bool:
	var d := game.chapter.dialogue
	var first := d.current
	for i in 360:
		await process_frame
		await RenderingServer.frame_post_draw
		if d.current!=first or not game.chapter.active: break
		if d.age<0.72 or not d.visible(game) or not d.lane.has_area(): continue
		if not game.overlay.bounds.encloses(d.lane): break
		var image := root.get_texture().get_image()
		var result := image.save_png(file) if file.ends_with(".png") else image.save_jpg(file,0.91)
		if result!=OK: break
		print("CAPTURE ",file)
		return true
	printerr("No visible cue captured ",d.age," ",d.lane," ",game.captions.text)
	return false

func storyboard(run_id: String) -> void:
	if run_id!=run_id.get_file() or not run_id.replace("-","").is_valid_int():
		quit(2)
		return
	var folder := "res://build/workbench/"+run_id+"/"
	var shots = JSON.parse_string(FileAccess.get_file_as_string(folder+"shots.json"))
	if not shots is Array or shots.is_empty():
		quit(2)
		return
	var previous := -1
	for i in shots.size():
		var shot: Dictionary = shots[i]
		var street := Main.content_id(shot.street)
		if street!=previous:
			game.enter(street,false)
			if not game.chapter.cross(street,true):
				quit(2)
				return
			for tick in 45: await process_frame
			previous = street
		language = int(shot.language)
		seek_line(int(shot.line)-1)
		if not await capture_cue(folder+"%03d.jpg"%i):
			quit(1)
			return
	print("STORYBOARD ",shots.size())
	quit()

func _finalize() -> void:
	if directory.is_empty(): return
	if is_instance_valid(game): game.settings.drain()
	var dir := DirAccess.open(directory)
	if not dir: return
	for file in dir.get_files():
		if file.begins_with("run.cfg"): dir.remove(file)
	DirAccess.remove_absolute(directory)
