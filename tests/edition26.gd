extends SceneTree
const F=preload("res://scripts/journey/thousand_folds.gd")
var g:Main
var errors:=0
var frames:=0

func _initialize() -> void:
	run.call_deferred()

func shot(tag:String) -> void:
	if DisplayServer.get_name()=="headless":return
	g.overlay.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	frames+=1
	var rects:=[]
	for k in g.overlay.widgets:
		var rect:Rect2=g.overlay.widgets[k]
		for prev in rects:assert(not rect.intersects(prev),tag+" overlap "+k)
		rects.append(rect)
		assert(g.overlay.bounds.encloses(g.overlay.global_transform*rect),tag+" outside "+k)
	root.get_texture().get_image().save_png("res://build/work26/"+tag+".png")

func solve(f) -> void:
	var path:Array=f.board.solution()
	assert(path,"No solve "+str(f.active_room))
	for x in path:
		if x=="swap":continue
		var code:int=9 if x=="seam" else f.board.ACTIONS.find(x)+1
		f.select(code)
	assert(f.phase!="room","Failed to settle "+str(f.active_room))

func run() -> void:
	g=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.edition26_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	var ui=g.overlay
	ui.opening.finish()
	ui.pause_on_blur=false
	g.get_node("Interface/PageFolds").set_process(false)
	Ui.use_language(0)
	var ch=g.chapter
	var t=ch.trail
	var cfg:=g.settings.cfg
	cfg.set_value("story","next",0)
	for i in 22:cfg.set_value("paper_trail","T%02d"%(i+1),10)
	g.expedition.workshop.show(g,"resonance")
	await shot("resonance")
	g.expedition.book.trigger(ui,"xp_thousand")
	assert(ui.screen=="chapter" and t.panel=="realm")
	ch.back(ui)
	assert(ui.screen=="expedition" and g.expedition.phase=="resonance")
	ui.open("title")
	ch.menu()
	ch.choose(ui,ch.options(ui).size()-2)
	await shot("route")
	ch.choose(ui,7)
	var e=t.evidence
	await shot("evidence")
	ch.choose(ui,6)
	for who in 7:
		e.cursor=who
		ch.choose(ui,4)
		await shot("wardrobe%d"%who)
	ch.choose(ui,3)
	for i in 23:
		e.cursor=i
		if i!=20:assert(e.use(t))
	e.cursor=20
	assert(not e.use(t))
	ch.choose(ui,3)
	for i in 24:
		e.cursor=i
		e.subject=(floori(i/4.0)+1)%6
		assert(not e.use(t))
		e.subject=floori(i/4.0)
		assert(e.use(t))
		if i in [0,11,17,22]:await shot("memory%d"%i)
	assert(e.total(t)==24)
	e.memories=false
	e.cursor=20
	assert(e.use(t))
	ch.back(ui)
	ch.choose(ui,8)
	await shot("realm")
	var f=t.realm
	ch.choose(ui,1)
	await shot("fork")
	ch.choose(ui,1)
	await shot("room")
	var step:int=f.board.ACTIONS.find(f.board.solution()[0])+1
	ch.choose(ui,step)
	var expected:Vector3i=f.board.state
	ch.back(ui)
	ch.choose(ui,8)
	assert(f.phase=="room" and f.board.state==expected)
	solve(f)
	await shot("draft")
	for seed_id in 18:
		f.start(127000+seed_id,12 if seed_id%3==0 else 24,false)
		var seen:={}
		var trial_count:=0
		var rounds:=0
		while f.phase!="won" and rounds<100:
			rounds+=1
			match f.phase:
				"fork":
					assert(f.preview[0].id!=f.preview[1].id)
					f.select(1+((seed_id+f.depth)%2))
					assert(not seen.has(f.state.room))
					seen[f.state.room]=true
					if f.trial:
						trial_count+=1
						if seed_id==1:await shot("trial%d"%f.act)
				"room":
					var before:Array=f.board.solution()
					f.save(cfg)
					f.restore(cfg)
					assert(f.phase=="room" and before==f.board.solution())
					solve(f)
				"shop","event","seal","draft":
					if seed_id==1 and f.phase!="draft":await shot(f.phase+str(f.act))
					f.select(1+seed_id%3)
				_:assert(false,"unexpected "+f.phase)
		assert(f.phase=="won" and f.depth==f.state.length and trial_count==f.state.length/f.span)
	await shot("win")
	f.start(123456,24,false)
	f.open_room(0)
	for i in 10:f.select(8)
	assert(f.phase=="lost")
	f.start(123456,24,true)
	f.open_room(0)
	for i in 11:f.select(8)
	assert(f.phase=="room" and f.state.hp==10)
	f.save(cfg)
	assert(g.settings.flush())
	var restored:=ConfigFile.new()
	assert(restored.load(g.save_path)==OK)
	f.restore(restored)
	assert(f.phase=="room")
	assert(restored.get_value("story","next")==0)
	print("PASS edition26 | 23 items, 24 memories, 18 seeded runs, checkpoints, defeat, practice, ",frames," screens")
	quit()

