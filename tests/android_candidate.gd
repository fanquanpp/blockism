extends Node
## Probe only the QA package. Use real frames, including transitions and disk I/O.
var errors := 0
var g: Main

func check(ok: bool,what: String) -> void:
	if not ok:
		errors+=1
		print("QA FAIL ",what)

func frames(count: int) -> void:
	for i in count: await get_tree().process_frame

func sample(label: String) -> void:
	print("QA WINDOW ",label)
	g.samples = g.Samples.new()
	for i in 303:
		if label=="board" and i%24==0: g.overlay.trigger("xp_swap")
		if label=="retry" and i%30==0: g.recall()
		if label=="travel" and i%50==0: g.enter([1,20,51,92,33,5,0][i/50],false)
		if label=="roof" and i==30: g.controls.press("probe","right")
		if label=="roof" and i==90: g.controls.release("probe")
		await get_tree().process_frame
	g.samples=null

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/name")!="Blockism Acceptance 25": return
	process_mode=Node.PROCESS_MODE_ALWAYS
	while not get_tree().current_scene is Main: await get_tree().process_frame
	g=get_tree().current_scene
	var ui=g.overlay
	ui.opening.finish()
	ui.pause_on_blur=false
	var xp:=g.expedition
	var w:=xp.workshop
	var cfg:=g.settings.cfg
	check(g.settings.checkpoint()==2 and cfg.get_value("marks","2",false)==true,"checkpoint and mark")
	check(cfg.get_value("cover","palette",-1)==1 and cfg.get_value("chapter1","read",0)==2,"collection and story")
	check(is_equal_approx(g.settings.option("music"),0.35),"volume")
	ui.trigger("workshop")
	ui.trigger("xp_library")
	check(w.ids.size()==1,"0.99.20 shadow imported")
	if w.ids:
		ui.trigger("xp_"+w.ids.front())
		ui.trigger("xp_challenge")
		check(xp.phase=="details" and not g.running,"legacy read only")
		ui.back()
	ui.back()
	ui.back()
	print("QA MIGRATION errors=",errors," boot_ms=",Time.get_ticks_msec())
	g.settings.change("muted",true)
	check(xp.use_slot(1),"separate benchmark slot")
	for quality in [1,2]:
		g.settings.change("quality",quality)
		g.play()
		g.enter(0,false)
		await sample("roof")
		g.enter(18,false)
		await sample("patrol")
		g.enter(19,false)
		await sample("veil")
		await sample("travel")
		g.enter(29,false)
		check(g.chapter.cross(29) and g.players.size()==6,"six roles")
		await sample("chapter")
		g.to_title()
		ui.trigger("workshop")
		ui.trigger("xp_skills")
		ui.trigger("xp_spring")
		await sample("retry")
		check(w.live and g.roster.leader().is_active,"restarts")
		ui.open("pause")
		ui.trigger("workshop")
		ui.trigger("xp_puzzles")
		w.start(g,w.lookup("crease36"))
		await sample("board")
		check(w.board.layers.size()==3,"three layers")
		for move in w.board.solution(): ui.trigger("xp_"+move)
		check(xp.phase=="proof","puzzle solved")
		await frames(12)
		g.to_title()
		xp.launch(80243,false,-1,"album")
		await sample("album")
		for n in 8:
			if xp.phase=="draft": ui.trigger("xp_gift0")
			await frames(12)
			xp.advance()
		check(xp.phase=="result" and xp.library.legs.size()==8,"result")
		await frames(24)
		ui.trigger("xp_details")
		await frames(24)
		ui.trigger("xp_challenge")
		check(xp.album.active and xp.course==80243 and not xp.ghost.previous.is_empty(),"replay")
		g.to_title()
		print("QA QUALITY ",quality," errors=",errors)
	check(xp.use_slot(0) and g.settings.checkpoint()==2,"original slot")
	print("QA COMPLETE errors=",errors)
