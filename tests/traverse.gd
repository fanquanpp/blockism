extends SceneTree
## Input-only traversal recipes. Run one strip for debugging or all in sequence.
## m = walk, j = jump, d = double jump, a = press ability, h = hold ability.
var g: Main
var failed := false
var start := 0.0
var expected := 0
var path := "user://.route_%d.cfg" % OS.get_process_id()
var tick := 0
var verbose := OS.get_environment("CITY_TRACE")=="1"
var actor: Player:
	get: return g.roster.leader()

const ROUTES := [
	"0 m7 j10.5 m12 j15 m17.7 j21.4 d27 end",
	"0 m5.3 d8 m9.6 j13 m15.3 j17.9 m18.7 d23 end",
	"1 m9.8 0 m8 j9.8 d11.75 m14.2 j18.8 d22 end",
	"2 m4 flip m15 flip flip m23 flip end",
	"2 flip m7.9 1 j2.6 m4.4 0 m3 j6 m9 j12 m15 d16 m18.6 wait38 d23 d26.6 end",
	"1 m6.3 j9.1 m10.7 j13.5 m15.1 j18.4 m20.6 j23.6 end",
	"1 m9.5 h 0 m7.5 j9.5 m10.9 m14.7 end",
	"1 j4 m9.1 0 m7 j9.1 d10.7 m13.2 m15.5 d18.6 wait38 d22 d26 end",
	"2 flip m10.2 1 m18.4 0 m16.4 j18.4 d19.8 end",
	"3 m5 a m9.9 a m12 d15.5 m18.65 j22 end",
	"3 m11.6 0 m10 j13 m15.6 m20 j22.1 end",
	"3 m2.8 a m12.65 a m14.6 j17.5 m19.7 j22 end",
	"3 m4.6 j7.5 m8.3 j11.4 m15.5 a wait32 a m19.6 j22.8 end",
	"3 m3 a m5.48 a m9.7 j12 m16 0 m9.6 j12 m14.9 j18.95 m21.3 d24.6 d27.9 end",
	"2 flip m10.1 flip 3 m8.5 j12 m15.5 a m19.9 a end",
	"3 m2.8 a m15.6 a 0 m13 j17.5 m19.7 d23 end",
	"4 m5.7 a m9.8 a j13 m14.65 a j16.2 m18.7 j22 end",
	"4 m5.7 a m15 3 m13.5 a m19.5 a end",
	"4 m6.6 a m13.35 3 m8.5 j11.3 d14.7 a m16.45 4 a 3 m21.6 a end",
	"4 m6.15 d9.3 m11 d14.7 m16 j19 m21.35 d24.3 end",
	"4 m6.7 a m15.7 0 m13 j17 d19.6 m22.7 d26.9 end",
	"2 m5 a m15 a 4 m13.7 j17 m20 end",
	"0 m6.85 1 m4.4 j8 m9.7 d11.6 m13.6 j15.4 j18.5 j21.3 j24 end",
	"5 m7.1 a 4 m5 j8.6 m17.5 end",
	"5 m6.7 a 4 m5 j8 m16.65 a m24 0 m5 j8 m22 j26.6 end",
	"5 m7.2 a swing m17.6 j20.7 end",
	"5 m5.4 a wait145 0 m3.2 j6.4 d11 d15.8 m17.6 m20.6 wait80 d23.6 d27 end",
	"0 m6.7 b13 5 m6.82 j9.45 d14.8 d16.9 m18.7 d22.6 d28 end",
	"1 m9 0 m7 j9 d10.9 m11.9 d16.8 m18.65 j21.5 m23.6 j26.3 end",
	"0 m7 1 m5 j9 m12.4 2 flip m28 flip end",
	"1 j3.5 m8.65 0 m6.65 j8.65 d10.2 m15 3 m6.6 j10 m13.1 a m18.4 a m19.7 sync d22.5 d26 j29.8 end",
	"4 m5.6 a m14 5 m11.7 j15.67 a 4 m14 j17 m24.6 2 flip m29 flip end",
	"1 m6.5 wait210 m8 d12 wait180 m14 d17.9 wait180 end",
	"0 m5 j8.8 m9.6 j12.7 m13.6 j16.7 m17.6 j20.7 m21.6 j24.7 m25.6 j28 end"
]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.play()
	var args := OS.get_cmdline_user_args()
	var bad := 0
	var continuous := args.is_empty()
	var resets := 0
	if continuous:
		for i in 34:
			args.append(str(i+1))
	for arg in args:
		var n := arg.to_int()-1
		if not continuous or g.index != n or failed:
			g.controls.clear()
			g.enter(n,false)
			if continuous:
				resets += 1
		failed = false
		expected = n
		start = g.section.position.x
		await frames(14)
		for token in ROUTES[n].split(" "):
			if not failed:
				if verbose: print("ACTION ",token," lights=",g.devices.lights)
				await step(token)
			if failed:
				print("FAIL ",n+1," at ",token," x=",snappedf(actor.position.x-start,0.01)," y=",snappedf(actor.position.y,0.01)," id=",actor.index," circuits=",g.section.circuits)
				break
		if not failed and (g.index==n+1 or (n==33 and g.overlay.screen=="ending")):
			print("PASS ",n+1," frame ",tick)
		else:
			bad+=1
		g.controls.clear()
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("ROUTE ",args.size()," strips, ",bad," failed, ",resets," forced restarts")
	quit(1 if bad or resets else 0)

func frames(count: int) -> void:
	for n in count:
		await physics_frame
		tick+=1
		if verbose and tick%10==0:
			print(tick, " x%.2f y%.2f v%.1f "%[actor.position.x-start,actor.position.y,actor.velocity.y],actor.is_on_floor(),g.section.circuits)
		if actor and actor.dying:
			failed = true
			return

func button(key: String) -> void:
	g.controls.press(key,key)
	await frames(1)
	g.controls.release(key)

func step(token: String) -> void:
	if token.is_valid_int():
		for i in g.players.size():
			if g.players[i].index == token.to_int():
				await button("slot"+str(i))
				return
		failed = true
	elif token.begins_with("wait"):
		await frames(token.trim_prefix("wait").to_int())
	elif token == "sync":
		for i in 245:
			if absf(fposmod(g.clock,4.0)-0.43)<0.012:
				break
			await frames(1)
	elif token == "flip":
		await button("jump")
		await frames(65)
	elif token == "jump":
		g.controls.press("jump","jump")
		await frames(21)
		g.controls.release("jump")
	elif token=="a":
		await button("skill")
	elif token=="h":
		g.controls.press("skill","skill")
		await frames(66)
		g.controls.release("skill")
	elif token=="swing":
		g.controls.axis=1
		await frames(102)
		await button("skill")
		await frames(46)
		g.controls.axis=0
	elif token=="end":
		g.controls.axis=1
		for t in 600:
			await frames(1)
			if g.index!=expected or g.overlay.screen in ["ending","expedition"] or failed:
				break
		g.controls.axis=0
		if g.index==expected and g.overlay.screen not in ["ending","expedition"]:
			failed = true
	else:
		var dest := token.substr(1).to_float()
		var leap := token[0] in ["j","d","b"]
		if leap:
			g.controls.press("jump","jump")
		var done := false
		for k in 620:
			if k==(30 if token[0] in ["d","b"] else 22):
				g.controls.release("jump")
			if k==31 and token[0] in ["d","b"]:
				g.controls.press("jump","jump")
			if k==49 and token[0]=="b":
				await button("skill")
			if k==57:
				g.controls.release("jump")
			var delta := start+dest-actor.position.x
			var brake := actor.velocity.x * (0.095 if actor.is_on_floor() else 0.16)
			g.controls.axis=clampf((delta-brake)*4,-1,1)
			if absf(delta)<0.104 and absf(actor.velocity.x)<0.61 and (k>20 or not leap) and actor.is_on_floor() and absf(actor.velocity.y)<0.05:
				done = true
				break
			await frames(1)
			if failed:
				break
		g.controls.axis=0
		g.controls.release("jump")
		if not done:
			failed = true
		await frames(5)
