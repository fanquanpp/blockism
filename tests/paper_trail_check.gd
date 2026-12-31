extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func capture(name:String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/work26/trail_"+name+".png")

func run() -> void:
	var game: Main=load("res://scenes/Main.tscn").instantiate()
	game.save_path="user://.trail_%d.cfg"%OS.get_process_id()
	root.add_child(game)
	var ui=game.overlay
	ui.opening.finish()
	Ui.use_language(0)
	game.get_node("Interface/PageFolds").set_process(false)
	ui.pause_on_blur=false
	var ch=game.chapter
	var t=ch.trail
	var cfg: ConfigFile=game.settings.cfg
	cfg.set_value("story","next",0)
	ch.menu()
	await process_frame
	await capture("entry")
	ch.choose(ui,ch.options(ui).size()-2)
	await process_frame
	await capture("route")
	assert(ch.mode=="trail" and t.solved==0 and t.unlocked())
	for i in 22:
		if i>0:
			t.turn(1,cfg)
			assert(not t.unlocked())
		for n in int(t.row.need): cfg.set_value("seen",str(Main.itinerary()[n]),true)
		t.enter(game,cfg)
		assert(t.unlocked() and t.stop==i)
		for gold in [false,true]:
			t.start()
			if i in [0,2,10,16,21]:
				ui.queue_redraw()
				await process_frame
			if i==10 and not gold: await capture("board")
			var path: Array=t.board.solution(gold)
			assert(not path.is_empty(),t.row.id)
			for move in path:
				if move=="swap": continue
				t.play(game,t.board.ACTIONS.find(move)+1)
			assert(t.panel=="route" and t.solved==i+1,t.row.id)
			if gold: assert(cfg.get_value(t.GROUP,t.row.id+"_gold",false))
		ui.queue_redraw()
		await process_frame
	assert(t.limit(true)==51 and t.limit(false)==16)
	assert(t.extras()==32)
	for i in 99:
		t.read_volume(cfg,i)
		for big in [true,false]:
			t.large=big
			t.view.reflow(t)
			assert(t.count>0)
			t.turn(1,cfg)
			assert(t.page<t.count and t.view.lines.size()>0)
		if DisplayServer.get_name()!="headless" or i%8==0:
			ui.queue_redraw()
			await process_frame
			if i>=16: await capture("art_%d"%i)
	t.read_volume(cfg,0)
	t.anchor=0
	t.page=0
	ui.queue_redraw()
	await process_frame
	await capture("novel")
	t.choose(ui,ch,7)
	await process_frame
	await capture("cinema")
	assert(t.cinema and t.autoplay)
	t.tick(70)
	assert(t.page==1)
	t.choose(ui,ch,6)
	var before: float=t.clock
	t.tick(2)
	assert(t.clock==before)
	t.choose(ui,ch,7)
	await process_frame
	assert(not t.cinema)
	for i in 22:
		t.panel="route"
		t.stop=i
		t.clock=2.2
		ui.queue_redraw()
		await process_frame
		await capture("stop_%02d"%i)
	t.panel="read"
	t.leave(ui,ch)
	t.leave(ui,ch)
	assert(ch.mode=="menu")
	assert(game.settings.flush())
	var saved := ConfigFile.new()
	assert(saved.load(game.save_path)==OK)
	assert(saved.get_value(t.GROUP,"T22",0)>0 and saved.get_value("story","next")==0)
	print("PASS paper trail 22 stops, 44 routes, 99 volumes, slot roundtrip")
	quit()
