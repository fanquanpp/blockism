extends SceneTree
var g: Main
var ui
var ch
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func snap(label: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.shots/"+label+".png")

func settle() -> void:
	for j in 5:
		await physics_frame

func place(id: int, x: float, y := 0.0) -> Player:
	var p := g.roster.member(id)
	p.recall_to(g.section.position+Vector3(x,y+p.def.height_units()*0.5+0.002,0))
	return p

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.chapter_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui = g.overlay
	ch = g.chapter
	ui.pause_on_blur = false
	ui.opening.finish()
	SettingsManager.reduced_motion = true
	await snap("home_v2")
	check("stories" not in ui.actions(),"no story mode")
	ui.trigger("archive")
	check(not g.running and ch.mode=="menu","story menu")
	await snap("stories_v2")
	ui.back()
	g.play()
	check(g.index==0 and not ch.active,"journey first")
	check(ch.cross(0),"story seam")
	g.to_title()
	g.play()
	check(ch.active and ch.stage==0,"resume fold")
	for j in 40:
		await process_frame
	check(ui.screen=="play" and not paused,"dialogue does not pause")
	ch.dialogue.tick(g,0.55)
	ch.dialogue.tick(g,0.3)
	await snap("red_v2")
	ui.detected = true
	ui.adjust()
	await snap("dialogue_touch")
	ui.detected = false
	for i in 10:
		for j in 26:
			if ui.screen=="play": break
			ui.navigate(KEY_ENTER)
		check(ui.screen=="play" and ch.stage==i,"enter "+str(i))
		await settle()
		if i==1:
			g.helpers.remember(true)
			var saved := g.roster.leader().position
			g.roster.switch_to(0)
			place(1,9)
			g.helpers.restore()
			check(g.roster.leader().position.is_equal_approx(saved),"undo")
			ui.open("pause")
			ui.trigger("assist")
			await snap("assist_v2")
			ui.trigger("sheet_4")
			check(g.helpers.partner!=null,"partner")
			var pad := InputEventJoypadButton.new()
			pad.device = 7
			pad.button_index = JOY_BUTTON_START
			pad.pressed = true
			ui._input(pad)
			check(g.helpers.pad2==7 and ui.screen=="play","partner pad join")
			pad.button_index = JOY_BUTTON_DPAD_RIGHT
			ui._input(pad)
			check(g.helpers.second.held("right") and not g.controls.held("right"),"separate controllers")
			ui._on_pad(7,false)
			check(g.helpers.pad2==-1 and not g.helpers.second.held("right"),"disconnect clears holds")
			var e := InputEventKey.new()
			e.keycode=KEY_L
			e.pressed=true
			ui._input(e)
			await settle()
			check(g.helpers.partner.velocity.x>0,"P2 drives")
			e.pressed=false
			ui._input(e)
			ui.open("pause")
			ui.trigger("assist")
			ui.trigger("sheet_4")
			g.helpers.restore(true)
			check(g.helpers.partner==null,"solo")
			ui.open("assist")
			ch.choose(ui,6)
			check(g.helpers.report and g.helpers.stats.value("duo")>0,"co-op ledger")
			await snap("ledger")
			ui.back()
			ui.open("play")
		if i in [2,5,6,9]:
			ch.dialogue.tick(g,0.7)
			ch.dialogue.tick(g,0.3)
			await snap("desk"+str(i))
		match i:
			0: place(0,10.5,2)
			1:
				var red := place(0,5.4)
				var spring := place(1,6)
				spring.armed = true
				red.dash = 0.12
				g.abilities.tick(0.01)
				check(red.velocity.y>0 and red.velocity.x>0 and not spring.armed,"red yellow")
				place(0,11,4)
			2:
				var spring := g.roster.member(1)
				spring.gravity_dir = -1
				g.abilities.launch(g.roster.member(0),spring)
				check(g.roster.member(0).velocity.y<0,"reverse spring")
				var blue := place(2,8,5.8)
				blue.gravity_dir=-1
				blue.up_direction=Vector3.DOWN
			3:
				place(3,8.5).phase=true
				await settle()
				var red := place(0,8.5)
				g.abilities.activate(red)
				check(red.phase and g.abilities.shadow_dash,"shadow dash")
				place(0,12.5,1.4)
			4:
				var violet := place(3,5)
				violet.phase=true
				place(4,6)
				await settle()
				g.abilities.activate(g.roster.member(4))
				check(g.abilities.trails.size()>0,"violet trace")
				place(4,16)
			5:
				place(2,7.4)
				await settle()
				place(2,3.8)
			6:
				var orange := place(5,7)
				await settle()
				g.abilities.activate(orange)
				check(g.abilities.line!=null,"rope")
				place(4,6.1)
				await settle()
				g.helpers.remember(true)
				g.abilities.activate(g.roster.member(4))
				check(g.abilities.line==null and g.abilities.trails.size()==1,"fixed rope")
				if g.abilities.trails.size():
					check(g.abilities.trails[0].pigment==-1,"everyone can use fixed rope")
				g.helpers.restore(true)
				await settle()
				check(g.abilities.line!=null and g.abilities.line.enabled and g.abilities.trails.is_empty(),"restore rope")
				place(4,16)
			7:
				var ferryman := place(5,7)
				await settle()
				g.abilities.activate(ferryman)
				g.abilities.activate(g.roster.member(2))
				check(ferryman.gravity_dir==-1,"pendulum reversal")
				g.abilities.activate(g.roster.member(2))
				g.abilities.unbind()
				place(5,2.75)
				place(3,4.3)
				await settle()
				g.roster.switch_to(4)
				place(4,6.9)
			8:
				for x in [5,9,13]:
					place(0,x)
					await settle()
			9:
				for id in 6:
					place(id,4.7+2*id)
					await settle()
		await settle()
		check(g.section.opened("A"),"unlock "+str(i))
		check(ch.earned(i),"task stamp "+str(i))
		if i==9:
			check(not g.section.opened("seat"),"optional fold starts closed")
			place(g.roster.leader().index,13.0,3.49)
			await settle()
			check(g.section.opened("seat"),"seventh landing")
			await snap("seventh")
			g.helpers.restore()
			await settle()
			check(not g.section.opened("seat"),"undo seventh landing")
			check(ch.earned(i,"/seat"),"keep earned optional stamp")
			place(g.roster.leader().index,11.3,3.49)
			await settle()
			place(g.roster.leader().index,13.0,3.49)
			await settle()
			check(g.section.opened("seat"),"repeat seventh landing")
		place(g.roster.leader().index,19.4)
		await settle()
		check(ui.screen=="play","automatic collection "+str(i))
		check(not ch.active and g.index==Main.following(ch.STREETS[i]),"street return "+str(i))
		if i<9:
			g.enter(ch.STREETS[i+1],false)
			check(ch.cross(g.index),"seam "+str(i))
		else:
			g.to_title()
			ui.trigger("archive")
			ch.choose(ui,1)
	check(ch.mode=="poster","ending")
	await snap("poster_v2")
	ch.choose(ui,2)
	check(ch.pages.size()==16,"archive")
	var paths := ["11221111","11221","12111121","12111121","12112111","112121"]
	for n in 6:
		ch.page = n
		ch.choose(ui,6)
		check(ch.mode=="puzzle" and ch.puzzle.id==n,"book game")
		for step in 7: ch.choose(ui,1)
		check(not ch.puzzle.done,"requires interaction")
		ch.choose(ui,3)
		if n==2: await snap("turn_page")
		for step in paths[n]: ch.choose(ui,int(step))
		check(ch.puzzle.done and g.settings.cfg.get_value("chapter1","fold%d"%n,false),"puzzle "+str(n))
		ch.choose(ui,0)
		check(ch.mode=="book" and ch.page==n,"return to same page")
	ch.page = 4
	await snap("bloom_v2")
	ch.page = 6
	await snap("sea_v2")
	ch.choose(ui,4)
	check(ch.log_view,"log")
	await snap("log_v2")
	ch.choose(ui,3)
	ch.choose(ui,0)
	check(not g.running and not ch.active and g.settings.checkpoint()==33,"main journey saved")
	g.play()
	await settle()
	check(g.index==33 and g.section==g.city.get_child(33),"continue at finale")
	g.queue_free()
	for j in 6: await process_frame
	print("CHAPTER errors=",errors)
	if DisplayServer.get_name()!="headless":
		await create_timer(0.35,true,false,true).timeout
	quit(errors)
