extends SceneTree
## Render all archive pages and exercise the actual input surface.
## Run with --resolution 1280x720 --fixed-fps 30 --script tests/guide_check.gd
var game: Main
var errors := 0
var checks := 0

func _initialize() -> void:
	start.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func start() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://.guide_%d.cfg" % OS.get_process_id()
	root.add_child(game)
	game.settings.cfg.clear()
	var o = game.overlay
	var book: FieldGuide = o.guide
	game.settings.cfg.set_value("story","complete",true)
	o.open("book")
	var pages := 0
	for i in Main.itinerary():
		game.settings.cfg.set_value("seen",str(i),true)
		game.settings.cfg.set_value("marks",str(i),true)
	for i in 3:
		book.choose(i)
		for j in book.count():
			book.pick(j)
			await process_frame
			await process_frame
			# Pause at an identical instant to compare before/after captures.
			book.paused = true
			book.play_time = 2.46
			for k in 6:
				await process_frame
			verify(o.widgets.has("entry"+str(j)) and o.widgets.has("diagram"),"page hit targets")
			if i==0 or i==1 or j in [0,5,6,9,16,19,23,29,32]:
				await shot("guide-%d-%02d" % [i,j])
			pages += 1
	verify(pages==44+Main.itinerary().size(),"archive size")
	book.choose(0)
	verify(book.page==6,"remember last companion")
	book.choose(1)
	verify(book.page==FieldGuide.PAGES.size()-1,"remember last mechanism")
	verify(book.swipe(Vector2(-94,-12)) and book.page==0,"swipe to next")
	verify(not book.swipe(Vector2(-7,-100)) and book.page==0,"vertical drag ignored")
	await process_frame
	await process_frame
	var bar: Rect2=o.widgets.diagram_seek
	var touch:=InputEventScreenTouch.new()
	touch.index=5
	touch.position=o.to_global(bar.position+Vector2(12,26))
	touch.pressed=true
	o._input(touch)
	var move:=InputEventScreenDrag.new()
	move.index=5
	move.position=o.to_global(bar.get_center()+Vector2(70,0))
	o._input(move)
	touch.position=move.position
	touch.pressed=false
	o._input(touch)
	verify(book.page==0 and book.paused and book.play_time>3.3,"scrubbing owns swipe and pauses the current diagram")
	var freeze := book.play_time
	book.paused = true
	for k in 4:
		await process_frame
	verify(book.play_time==freeze,"animation paused")
	book.toggle()
	await process_frame
	await process_frame
	verify(book.play_time!=freeze,"animation resumed")
	game.play()
	game.enter(4,false)
	o.detected = true
	var deck: TouchDeck = o.deck
	for k in 45:
		await process_frame
	await shot("guide-touch")
	var red := game.roster.leader()
	verify(game.settings.option("touch_sprint") and not deck.show_sprint,"auto sprint default")
	verify(deck.hit(deck.positions.sprint,3)!="sprint","hidden control has no target")
	deck.press(o,7,deck.positions.stick+Vector2(deck.radii.stick*0.82,0),false)
	await physics_frame
	await physics_frame
	verify(red.sprinting and red.dash==0 and red.dash_ready,"touch sprint preserves dash")
	game.controls.press("test","left")
	await physics_frame
	verify(not red.sprinting,"keyboard overrides touch")
	game.controls.release("test")
	game.controls.axis = -1
	await physics_frame
	verify(red.sprinting,"full stick auto run")
	game.settings.change("pad_run",false)
	await physics_frame
	await physics_frame
	verify(not red.sprinting,"manual pad overrides touch")
	game.controls.axis = 0
	deck.release(7)
	await physics_frame
	verify(not red.sprinting and game.controls.move_axis()==0,"release clears touch sprint")
	game.settings.change("touch_sprint",false)
	await process_frame
	await process_frame
	deck.press(o,7,deck.positions.stick+Vector2(deck.radii.stick*0.82,0),false)
	await physics_frame
	await physics_frame
	verify(not red.sprinting and deck.show_sprint,"manual touch mode")
	deck.release(7)
	deck.press(o,8,deck.positions.sprint,false)
	verify(game.controls.held("sprint") and not game.controls.held("skill"),"sprint button isolated")
	deck.press(o,9,deck.positions.skill,false)
	deck.release(9)
	verify(game.controls.held("sprint"),"other finger release keeps sprint")
	deck.release(8)
	verify(not game.controls.held("sprint"),"release sprint")
	o.open("layout")
	await process_frame
	var old_jump: float = deck.radii.jump
	var old_skill: float = deck.radii.skill
	deck.press(o,5,deck.positions.skill,true)
	deck.release(5)
	for step in 4:
		o.trigger("larger")
	verify(is_equal_approx(deck.radii.skill,old_skill*1.2) and deck.radii.jump==old_jump,"independent skill size")
	await process_frame
	await process_frame
	await shot("guide-sizing")
	verify(deck.scale_stops()==15 and deck.scale_index()==10,"120 percent mark")
	var saved := ConfigFile.new()
	verify(saved.load(game.save_path+".preferences")==OK and is_equal_approx(saved.get_value("layout","scale_skill",0.0),1.2),"size saved")
	verify(saved.get_value("access","touch_sprint",true)==false,"manual mode persisted")
	o.trigger("reset")
	deck.layout(o.bounds)
	verify(is_equal_approx(deck.radii.skill,old_skill),"reset individual sizing")
	verify(deck.scale_index()==6,"default scale mark")
	o.open("play")
	for size in [Vector2(960,720),Vector2(1280,720),Vector2(1750,720),Vector2(1280,960)]:
		for left in [false,true]:
			for scale in [0.8,1.0,1.2]:
				game.settings.cfg.set_value("access","lefty",left)
				game.settings.cfg.set_value("access","size",scale)
				deck.layout(Rect2(Vector2(60,21),size-Vector2(117,40)))
				verify(not deck.count_overlaps(),"non-intersecting controls")
				for i in Geometries.PATHS.size():
					verify(deck.hit(deck.team_pos(i,6),6)=="slot"+str(i),"distinct slot")
				for side in [-1,1]:
					deck.press(o,1,deck.positions.stick+Vector2(side*deck.radii.stick*0.82,0),false)
					verify(game.controls.move_axis()*side>0.99,"direct arrow press")
					deck.release(1)
				deck.press(o,1,deck.positions.stick,false)
				deck.move(1,deck.positions.stick+Vector2(60,-160))
				verify(game.controls.move_axis()>0.72,"thumb drift compensated")
				deck.press(o,2,deck.positions.jump,false)
				deck.move(2,deck.positions.skill)
				verify(game.controls.held("skill") and not game.controls.held("jump"),"slide from jump to skill")
				deck.release(2)
				verify(not game.controls.held("skill") and game.controls.move_axis()>0.72,"second thumb independent")
				deck.clear()
				for key in deck.NAMES:
					game.settings.cfg.set_value("layout","scale_"+key,1.4)
				deck.layout_size = -1.0
				deck.layout(deck.safe)
				verify(not deck.count_overlaps(),"maximum sizes fit")
				game.settings.cfg.erase_section("layout")
				deck.clear()
	var path := game.save_path
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("GUIDE CHECK ",checks," assertions, ",errors," failures")
	quit(1 if errors else 0)

func shot(file: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var path := "res://.shots/"+file+".png"
	verify(root.get_texture().get_image().save_png(path)==OK,"snapshot "+file)
