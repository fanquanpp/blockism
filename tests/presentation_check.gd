extends SceneTree
const Track = preload("res://scripts/ui/caption_track.gd")
const STYLE = preload("res://data/ui/presentation.tres")
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func capture(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.shots"))
	root.get_texture().get_image().save_png("res://.shots/presentation-"+id+".png")

func run() -> void:
	var cue := Track.new()
	cue.post("story",Track.Kind.STORY)
	check(cue.alpha(false)==0 and cue.alpha(true)==1,"quiet captions appear immediately")
	cue.tick(0.5)
	cue.post("action")
	cue.tick(0.5)
	var before := cue.remaining
	cue.post("action")
	check(before==cue.remaining,"repeating feedback does not reset the timer")
	cue.post("second")
	cue.tick(cue.duration)
	check(cue.text=="story" and cue.pending.is_empty(),"interruption preserves narration once")
	cue.clear()
	cue.factor = 2.0
	cue.post("story")
	check(is_equal_approx(cue.duration,2*STYLE.minimum_seconds),"reading preference")
	check(STYLE.reading_time("123456789012345678901234567890",1)>STYLE.minimum_seconds,"length-based timing")
	for entry in FieldGuide.ITEMS:
		check(STYLE.tips.has(entry[0]) and Ink.LIBRARY.icons.has(entry[0]),"guide key "+entry[0])
	for id in Ink.LIBRARY.icons:
		check(Ink.asset(id) is Texture2D and Ink.asset(id).get_width()>0,"native texture "+id)
	var desk = load("res://scenes/ui/ArtDesk.tscn").instantiate()
	root.add_child(desk)
	await process_frame
	await capture("desk")
	desk.tip_index = 7
	check(desk.get_node("Hint").sample==STYLE.tips[desk.selected()],"preview follows selection")
	desk.queue_free()
	await process_frame
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	var path := "user://.presentation_%d.cfg"%OS.get_process_id()
	g.save_path = path
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.settings.cfg.set_value("access","text_scale",1.3)
	g.settings.cfg.set_value("access","reading",1.6)
	var room: CitySection = g.city.get_child(0)
	room.narration = "图纸上，这里本来没有它。\n高处有一小片纸比别处亮。"
	g.play()
	check(g.captions.text==room.narration and g.story_line(0)==room.narration,"scene override")
	var strip = g.overlay.story_strip
	strip.layout(room.narration,270,Ui.HEAD,30,"")
	check(strip.paragraph.get_line_count()>2 and strip.box.size.x<=270,"wrap large text and explicit breaks")
	g.overlay.detected = true
	g.overlay.pad = false
	for i in 52:
		await process_frame
	await capture("touch")
	if DisplayServer.get_name()!="headless":
		check(strip.visible,"subtitle rendered")
		var tip = g.overlay.hint_strip
		var plate := Rect2(strip.position+strip.box.position,strip.box.size)
		var card := Rect2(tip.position+tip.box.position,tip.box.size)
		check(tip.visible and not plate.intersects(card),"stacked HUD")
		for button in g.overlay.deck.positions:
			var center: Vector2 = g.overlay.deck.positions[button]
			check(not plate.has_point(center) and not card.has_point(center),"touch clearance "+button)
	g.overlay.open("pause")
	before = g.captions.remaining
	for i in 3:
		await process_frame
	check(g.captions.remaining==before,"pause freezes timeline")
	g.overlay.open("play")
	g.toast("同伴已归队")
	g.enter(1,true)
	check(g.captions.pending.is_empty() and g.captions.text!=room.narration,"room clears old cues")
	g.wells.arrive(0,0)
	for i in 7:
		await process_frame
	await capture("travel")
	var folds := g.get_node("Interface/PageFolds")
	check(folds.effect=="travel","shaft transition")
	SettingsManager.reduced_motion = true
	await process_frame
	await process_frame
	check(folds.progress==1,"quiet cancels transition")
	SettingsManager.reduced_motion = false
	g.to_title()
	g.queue_free()
	await process_frame
	for ext in ["",".tmp",".bak",".bak.new"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("PRESENTATION ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
