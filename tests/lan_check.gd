extends SceneTree
## Run twice concurrently, from the project root:
## godot --headless --script tests/lan_check.gd -- host 47483
## godot --headless --script tests/lan_check.gd -- guest 47483
## Servers bind IPv4 loopback only. No external services or real saves are used.
const Race = preload("res://scripts/journey/race_link.gd")
const LOOP := "127.0.0.1"
const PIN := 3346
const COURSE := 21730651
var host := false
var port := 47483
var link := Race.new()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures+=1
	return ok

func wait_for(predicate: Callable, limit: int, manual := true) -> bool:
	var start := Time.get_ticks_msec()
	while not predicate.call() and Time.get_ticks_msec()-start<limit:
		await process_frame
		if manual:
			link.poll(1.0/120.0)
	return predicate.call()

func run() -> void:
	Engine.max_fps = 120
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["host","guest"]:
		quit(2)
		return
	host = args[0]=="host"
	if args.size()>1:
		port = int(args[1])
	print("LOOPBACK ",args[0]," PID ",OS.get_process_id()," port ",port)
	link.open(true,LOOP,PIN,COURSE,0)
	check(link.peer==null and not link.error.is_empty(),"invalid port declined locally")
	link.open(false,"not-a-room",PIN,0,port)
	check(link.peer==null and not link.error.is_empty(),"invalid endpoint rejected locally")
	if host:
		link.open(true,LOOP,PIN,COURSE,port)
		check(link.pending,"listening")
	else:
		link.open(false,LOOP,PIN+1,0,port)
		await wait_for(func(): return link.peer==null or link.started,4200)
		check(not link.connected and link.peer==null and not link.error.is_empty(),"bad PIN declined [%s]"%link.error)
		await create_timer(0.3).timeout
		link.open(false,LOOP,PIN,0,port)
	await wait_for(func(): return link.peer==null or link.started,6800)
	if not check(link.started and link.connected and not link.pending and link.course==COURSE,"agreed route %d [%s]"%[link.course,link.error]):
		link.close()
		quit(1)
		return
	link.started = false
	check(not host or link.peer.refuse_new_connections,"room locked for the race")
	check(link.offer(3) and not link.offer(3),"one aid per leg")
	var incoming := 0
	for frame in 64:
		var x := 70+frame*0.125
		link.send(Race.STATE,Vector2(x,0.5 if host else -0.5),1 if host else 4,3,4000+frame)
		var prev := link.last_seq
		await process_frame
		link.poll(1.0/120.0)
		if link.last_seq>prev:
			incoming+=1
	check(incoming>25 and link.part==3 and link.actor_id==(4 if host else 1) and link.rival.x>3.0 and link.target.x>75.0 and link.target.y==(-0.5 if host else 0.5),"remote motion packets %d at %s"%[incoming,link.rival])
	check(link.incoming_aid==8 and link.sent_aid==8,"two-way aid")
	for i in 8:
		link.send(Race.SPLIT,Vector2.ZERO,0,i,4000+i)
	link.send(Race.DONE,Vector2.ZERO,0,7,64501 if host else 61890)
	var terminal_seq := link.seq
	link.send(Race.STATE,Vector2.ZERO,1,0,500)
	check(link.sent_finish and link.seq==terminal_seq,"finished stream is immutable")
	await wait_for(func(): return link.end_remote>0,900)
	check(link.splits.size()==8 and link.splits[7]==4007,"eight reliable handoffs")
	check(link.end_remote==(61890 if host else 64501),"reliable finish %d ms"%link.end_remote)
	for i in 22:
		await process_frame
		link.poll(1.0/120.0)
	link.close()
	await create_timer(0.12 if host else 0.6).timeout
	await real_session()
	print("LAN CHECK ",args[0]," failures ",failures)
	quit(0 if failures==0 else 1)

func real_session() -> void:
	var game: Main = load("res://scenes/Main.tscn").instantiate()
	var save := "user://.lancheck_%d.cfg"%OS.get_process_id()
	game.save_path = save
	root.add_child(game)
	var xp = game.expedition
	xp.link = link
	link.standard = true
	link.open(host,LOOP,PIN,COURSE+1 if host else 0,port)
	check(link.pending and link.incoming_aid==0 and link.sent_aid==0 and link.splits.is_empty() and link.end_remote==0 and link.part==-1 and link.rival==Vector2.ZERO and not link.sent_finish,"reused same port and cleared old scores")
	await wait_for(func(): return xp.active,4200,false)
	if check(xp.active and game.running and xp.in_race and xp.course==COURSE+1 and xp.route==xp.courses(COURSE+1),"real run launched %s"%[xp.route]):
		await wait_for(func(): return link.part==0,1400,false)
		check(xp.standard and not link.offer(0),"standard negotiated")
		check(link.part==0 and link.connected,"spawn visible during countdown")
		if host:
			await create_timer(0.36).timeout
			game.to_title()
			check(link.peer==null,"host left to title")
		else:
			var since := Time.get_ticks_msec()
			await wait_for(func(): return link.peer==null,5000,false)
			check(link.peer==null and not link.connected and xp.active and game.running,"disconnect handled in %d ms [%s]"%[Time.get_ticks_msec()-since,link.error])
			await wait_for(func(): return xp.ready_time==0,3300,false)
			var start_x := game.roster.leader().position.x
			game.controls.press("D","right")
			for i in 25:
				await physics_frame
			game.controls.release("D")
			check(game.roster.leader().position.x>start_x+0.5 and xp.elapsed>0,"guest still runs offline")
			game.to_title()
	link.close()
	game.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".profile"]:
		if FileAccess.file_exists(save+ext):
			DirAccess.remove_absolute(save+ext)
