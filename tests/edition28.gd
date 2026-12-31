extends SceneTree
const Battle=preload("res://scripts/journey/fold_battle.gd")
var g:Main
var errors:=0
var frames:=0

func _initialize() -> void:
	run.call_deferred()

func shot(tag:String) -> void:
	if DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/work29"))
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
	root.get_texture().get_image().save_png("res://build/work29/"+tag+".png")

func run() -> void:
	var early=preload("res://scripts/journey/ink_teller.gd").new()
	assert(early.decode(JSON.stringify(early.BOOK.data).to_utf8_buffer()))
	g=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.edition28_%d.cfg"%OS.get_process_id()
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
	var script_data:Dictionary=ui.teller.lines.duplicate(true)
	assert(ui.teller.decode(JSON.stringify(script_data).to_utf8_buffer()))
	script_data.rooms[0]="[url]bad"
	assert(ui.teller.decode(JSON.stringify(script_data).to_utf8_buffer()).is_empty())
	ui.open("settings")
	ui.prefs.change_group(ui,2)
	ui.focus=ui.actions().find("keys_only")
	assert(ui.focus>=0)
	ui.trigger("keys_only")
	assert(ui.keys_only())
	var cursor:int=ui.focus
	var move:=InputEventMouseMotion.new()
	move.position=Vector2(96,112)
	move.relative=Vector2(63,40)
	var click:=InputEventMouseButton.new()
	click.pressed=true
	click.position=move.position
	click.button_index=MOUSE_BUTTON_LEFT
	ui._input(move)
	ui._input(click)
	assert(ui.focus==cursor and ui.held.is_empty() and ui.hot=="")
	await shot("input")
	ui.trigger("keys_only")
	assert(not ui.keys_only())
	ui.prefs.change_group(ui,1)
	await shot("updates")
	g.expedition.workshop.show(g,"resonance")
	await shot("resonance")
	g.expedition.book.trigger(ui,"xp_thousand")
	assert(ui.screen=="chapter" and t.panel=="realm")
	ch.choose(ui,t.labels().size()-1)
	var b=t.battle
	assert(b.page=="camp" and t.panel=="battle")
	await shot("camp")
	if DisplayServer.get_name()!="headless":
		assert(ui.relief and ui.relief.shapes.size()==9)
		for i in 6:
			b.hero=i
			b.turn=0
			await shot("hero%d"%i)
		b.turn=PI/2
		await shot("side")
		b.turn=PI
		await shot("rear")
		b.turn=0
		b.hero=0
	ch.choose(ui,5)
	await shot("career")
	ch.choose(ui,1)
	await shot("letters")
	ch.choose(ui,3)
	ch.back(ui)
	ch.choose(ui,4)
	await shot("tree")
	ch.choose(ui,3)
	assert(b.has(0) and b.meta.points==3)
	ch.choose(ui,7)
	ch.choose(ui,3)
	assert(not b.has(2))
	ch.choose(ui,4)
	ch.choose(ui,1)
	assert(b.meta.points==4 and b.meta.skills.is_empty())
	ch.back(ui)
	ch.choose(ui,1)
	await shot("choice")
	ch.choose(ui,1)
	await shot("fight")
	if DisplayServer.get_name()!="headless":
		assert(ui.miniature and ui.miniature.small)
		var original:=SettingsManager.reduced_motion
		SettingsManager.reduced_motion=true
		await shot("reduced")
		SettingsManager.reduced_motion=original
	assert(ui.fighting())
	assert(g.settings.rebind("jump",KEY_F,"skill"))
	for code in [KEY_SPACE,KEY_F]:
		var rebound:=InputEventKey.new()
		rebound.physical_keycode=code
		rebound.pressed=true
		ui._input(rebound)
		assert((2 in b.held.values())==(code==KEY_F))
		rebound.pressed=false
		ui._input(rebound)
	assert(g.settings.rebind("jump",KEY_SPACE,"skill"))
	b.clear_input()
	click.position=Vector2(400,250)
	ui._input(click)
	assert(b.held.get("mouse1")==2)
	ui._input(move)
	assert(b.held.get("mouse1")==2)
	click.button_index=MOUSE_BUTTON_RIGHT
	ui._input(click)
	assert(b.held.get("mouse2")==3)
	var shortcut:=InputEventKey.new()
	shortcut.keycode=KEY_F8
	shortcut.ctrl_pressed=true
	shortcut.pressed=true
	ui._input(shortcut)
	assert(ui.keys_only() and b.held.is_empty() and b.keys.is_empty())
	ui._input(click)
	assert(b.held.is_empty())
	await shot("keys")
	ui._input(shortcut)
	assert(not ui.keys_only())
	if DisplayServer.get_name()!="headless":
		for i in [1,2]:
			var e:=InputEventScreenTouch.new()
			e.index=i
			e.position=ui.global_transform*b.view.buttons[i].get_center()
			e.pressed=true
			ui._input(e)
		assert(b.held.size()==2)
		await shot("thumbs")
		b.tick(0.1)
		assert(b.arena.p.x>65 and b.arena.p.y<356)
		for i in [1,2]:
			var e:=InputEventScreenTouch.new()
			e.index=i
			e.pressed=false
			ui._input(e)
		assert(b.held.is_empty())
	ch.back(ui)
	var freeze:Vector2=b.arena.p
	b.tick(0.1)
	assert(b.arena.p==freeze and b.page=="pause")
	await shot("pause")
	ch.back(ui)
	ch.back(ui)
	assert(t.panel=="realm")
	ch.choose(ui,t.labels().size()-1)
	ch.choose(ui,1)
	assert(ui.fighting() and b.arena.p.x==65)
	var arena=b.arena
	arena.p=arena.letter+Vector2(0,22)
	b.tick(0.016)
	assert(arena.found and arena.voice=="letters")
	b.settle(true)
	var gained:int=b.meta.points
	assert(b.meta.letters==[0])
	b.settle(true)
	assert(gained==b.meta.points)
	b.run.room=11
	b.enter()
	await shot("boss")
	b.run.room=17
	b.enter()
	await shot("night")
	b.run.room=11
	b.enter()
	b.settle(true)
	await shot("reward")
	var before:int=b.meta.points
	b.open(cfg)
	b.choose(1)
	assert(b.page=="reward" and b.meta.points==before)
	b.choose(1)
	assert(b.page=="shop")
	await shot("shop")
	b.choose(3)
	b.choose(2)
	b.arena.hp=0
	b.tick(0.025)
	assert(b.page=="loss" and b.run.is_empty())
	await shot("loss")
	b.open(cfg)
	assert(not b.run and b.meta.points==before)
	b.meta.points=120
	for k in 48:
		b.page="tree"
		b.node=k
		b.choose(3)
	assert(b.meta.points==0 and b.meta.skills.size()==48)
	assert(g.settings.flush())
	var disk:=ConfigFile.new()
	assert(disk.load(g.save_path)==OK)
	b.open(disk)
	assert(b.meta.skills.size()==48 and disk.get_value("story","next")==0)
	for who in 6:
		b.hero=who
		b.start(15424+who)
		for room in 18:
			b.choose(1+int(room%6!=5 and room%2==1))
			assert(b.page=="fight")
			var a=b.arena
			assert(a.hurt_distance_squared(Vector2(0,14))==0)
			assert((a.hurt_distance_squared(Vector2(12,0))>0)==(who in [1,3]))
			assert((a.hurt_distance_squared(Vector2(29,29),19)==0)==(who in [0,2]))
			assert(is_equal_approx(a.hurt_distance_squared(Vector2(0,22)),64))
			a.step(0.01,[2],{2:true})
			assert(a.v.y<0 and a.shots.is_empty())
			for i in 300:a.step(1.0/120,[1],{2:true} if i==50 else {})
			b.settle(true)
			if room!=17:
				b.choose(1+room%3)
				if b.page=="shop":b.choose(3)
		assert(b.page=="win")
	assert(b.meta.wins==6 and b.meta.ceiling==1)
	assert(b.meta.stamps.size()==18)
	b.page="camp"
	b.choose(7)
	b.album=2
	await shot("album")
	b.choose(3)
	b.open(disk)
	b.start(1234)
	assert(b.run.gifts[0]==1 and b.run.gifts[8]==1 and b.run.coins==12)
	b.enter()
	b.settle(true)
	var offer:int=b.gift(0)
	var points:int=b.meta.points
	b.choose(5)
	assert(b.gift(0)!=offer and b.meta.points==points-1)
	b.open(disk)
	b.choose(1)
	assert(b.run.rerolls==1 and b.gift(0)!=offer)
	var fresh=Battle.new()
	fresh.open(ConfigFile.new())
	fresh.start(1024)
	fresh.choose(1)
	var a=fresh.arena
	for i in 120:a.step(1.0/120,[1],{2:true} if i==10 else {})
	assert(a.p.x>300)
	check_stomps()
	test_bot()
	print("PASS edition28 ",frames," screens")
	quit()

func test_bot() -> void:
	var count:=0
	var complete:=0
	for who in 6:
		var b=Battle.new()
		b.open(ConfigFile.new())
		b.hero=who
		b.start(2044+who)
		var continuous:=true
		for room in 18:
			b.run.room=room
			if not continuous:b.run.hp=b.cap()
			b.enter()
			var a=b.arena
			for frame in 2400:
				var target:=Vector2(1010,334)
				var dist:=INF
				for e in a.enemies:
					if e.pos.distance_to(a.p)<dist:
						dist=e.pos.distance_to(a.p)
						target=e.pos
				if a.enemies.is_empty() and not a.collected:target=a.stamp
				var dif:Vector2=target-a.p+Vector2(0,22)
				var controls:=[]
				if absf(dif.x)>12:controls.append(int(dif.x>0))
				var taps:={}
				if dist<INF:
					if a.ground and absf(dif.x)<206 or a.v.y>0 and a.p.y>target.y-19 and a.jumps>0:taps[2]=true
					if a.ground and a.p.y<target.y-45 and absf(dif.x)<40:controls.append(3)
				elif dif.y< -40 and (a.ground or a.v.y>0):taps[2]=true
				elif a.ground and dif.y>45:controls.append(3)
				a.step(1.0/60,controls,taps)
				if a.finished or a.hp<=0:break
			if a.finished:
				count+=1
				if continuous:
					b.settle(true)
					if room==17:
						assert(b.page=="win")
						complete+=1
					else:
						b.choose(4 if b.run.hp<b.cap()-2 else 1)
						if b.page=="shop":
							if b.run.hp<b.cap() and b.run.coins>=5:b.choose(1)
							b.choose(3)
			else:
				continuous=false
				if a.hp>0:print("timeout ",who," ",room," ",a.p," ",a.enemies.size()," ",a.collected)
	print("bot ",count,"/108 won, continuous ",complete)
	assert(complete>=1)
	assert(count==108 and complete==6)

func check_stomps() -> void:
	var b:=Battle.new()
	b.open(ConfigFile.new())
	b.start(998)
	b.choose(1)
	var a=b.arena
	a.platforms=[Rect2(0,356,1060,44)]
	a.enemies.clear()
	a.spawn(1,0,500,1)
	a.inv=0
	a.p=Vector2(500,313)
	a.v=Vector2(0,600)
	a.ground=false
	a.step(1.0/120,[],{})
	assert(a.kills==1 and a.bounces==1 and a.hp==8 and a.v.y<0 and a.shots.is_empty())
	var low:float=a.v.y
	a.spawn(1,0,500,2)
	a.p.y=313
	a.v.y=600
	a.step(1.0/120,[2],{})
	assert(a.enemies[0].hp==1 and a.combo==2 and a.v.y<low)
	a.inv=0
	a.v.y=-380
	a.p.y=353
	a.step(1.0/120,[],{})
	assert(a.hp==7 and a.enemies[0].hp==1)
	a.enemies.clear()
	a.inv=0
	a.shoot(a.p-Vector2(0,22),Vector2.RIGHT)
	a.step(1.0/120,[],{})
	assert(a.hp==6 and a.shots.is_empty())
	a.platforms.append(Rect2(420,200,200,12))
	a.p.y=200
	a.ground=true
	a.v.y=0
	a.step(1.0/120,[3],{3:true})
	assert(a.p.y>200 and not a.ground)
	a.begin(b)
	for i in 120:a.step(1.0/120,[],{4:true,5:true})
	assert(a.kills==0 and a.bounces==0)
