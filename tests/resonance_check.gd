extends "res://tests/traverse.gd"
const STEPS = preload("res://tests/resonance_routes.json")
const Album = preload("res://scripts/journey/resonance.gd")
var errors := 0

func verify(ok: bool,label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func play_fold(id: int) -> void:
	var xp = g.expedition
	var data = Album.BOOK.data[id]
	expected = id
	start = g.section.position.x
	failed = false
	await frames(14)
	for token in STEPS.data[data.id].split(" "):
		if not failed: await step(token)
		if failed:
			print("FAIL ",id," ",data.id," ",token," ",actor.position," ",g.section.circuits)
			errors += 1
			break
	g.controls.clear()
	if not failed: print("PASS ",data.id," ",xp.phase)

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	path = "user://.resonance_%d.cfg"%OS.get_process_id()
	g.save_path = path
	root.add_child(g)
	g.overlay.opening.finish()
	g.overlay.pause_on_blur = false
	var xp = g.expedition
	var all := {}
	var links := {}
	for code in range(2,1002):
		for short_run in [false,true]:
			var seq := Album.sequence(code,short_run)
			verify(seq.size()==(4 if short_run else 8) and seq==Album.sequence(code,short_run),"route")
			for id in seq:
				verify(seq.count(id)==1,"unique")
				all[id] = true
			verify(seq.front()<6 and seq.back()>=21,"bookends")
			xp.course = code
			xp.route.assign(seq)
			xp.perks.clear()
			for checkpoint in ([-1,1] if short_run else [1,3,5]):
				xp.cursor = checkpoint
				xp.album.deal(xp,checkpoint<0)
				verify(xp.picks.size()==3,"three choices")
				var next: int = checkpoint+1
				var live := false
				for gift in xp.picks:
					var eligible := false
					for n in range(next,seq.size()):
						if Album.applies(gift,Album.BOOK.data[seq[n]],xp.perks):
							if n==next: live=true
							eligible=true
					verify(eligible,"each echo has a remaining trigger")
				verify(live,"immediate choice")
				if not short_run and checkpoint==1:
					verify(xp.picks[0] in [0,13,14,15,16,18],"starter has matching follow-up")
				for id in xp.picks:
					verify(id not in xp.perks and xp.picks.count(id)==1,"fresh choices")
				xp.effects.grant(xp.picks[0])
				for n in xp.Effects.PAIRS.size():
					if xp.effects.paired(n): links[n] = true
	verify(all.size()==24,"coverage")
	verify(links.size()==6,"all links reachable")
	print("covered ",links.keys())
	xp.album.opening = false
	xp.perks.clear()
	var args := OS.get_cmdline_user_args()
	for id in 24:
		if args and str(id) not in args: continue
		xp.album.active = true
		g.session.start(g.session.Type.RELAY)
		xp.route.assign([id])
		xp.cursor = 0
		xp.perks.clear()
		xp.phase = "home"
		xp.record_mode = "album"
		xp.library.begin(g.settings.cfg,xp.ghost,"probe",g.overlay)
		xp.album.enter(xp)
		await play_fold(id)
		g.to_title()
		await process_frame
	if args.is_empty():
		for format_name in ["mini","album"]:
			xp.launch(80243,false,-1,format_name)
			var plan: Array = xp.route.duplicate()
			for id in plan:
				if xp.phase=="draft": g.overlay.trigger("xp_skip")
				await play_fold(id)
				if failed: break
			verify(xp.phase=="result" and xp.library.legs.size()==plan.size(),"full run "+format_name)
			verify(xp.perks.is_empty(),"no echo required")
			var key: String = xp.ghost.record_key(80243,format_name)
			var record: Dictionary = xp.library.read(g.settings.cfg,key)
			verify(record.legs.size()==plan.size() and record.shadow.length()==64,"record "+key)
			g.overlay.trigger("xp_retry")
			verify(xp.route==plan and not xp.ghost.previous.is_empty(),"retry same edition")
			if xp.phase=="draft": g.overlay.trigger("xp_gift0")
			verify(xp.perks.size()==int(format_name=="mini"),"starter")
			g.to_title()
			await process_frame
		var ui = g.overlay
		for kind in ["mini","album"]:
			ui.trigger("workshop")
			ui.trigger("xp_resonance")
			if xp.album.compact!=(kind=="mini"): ui.trigger("xp_length")
			ui.trigger("xp_albumcode")
			for digit in "10080243": ui.trigger("xp_"+digit)
			ui.trigger("xp_run")
			verify(xp.album.seed_code==10080243,"code")
			var before = xp.album.sequence(xp.album.seed_code,xp.album.compact)
			ui.trigger("xp_branch")
			verify(before!=xp.album.sequence(xp.album.seed_code,xp.album.compact),"branch")
			if kind=="mini": ui.trigger("xp_branch")
			ui.trigger("xp_bind")
			var plan = xp.route.duplicate()
			for id in plan:
				if xp.phase=="draft": ui.trigger("xp_gift0")
				await play_fold(id)
				if failed: break
			print("Edition ",kind," perks ",xp.perks," time ",xp.elapsed," state ",xp.phase)
			verify(xp.phase=="result","result")
			if not failed: ui.trigger("xp_return")
			else: g.to_title()
			await process_frame
		for i in g.streets.size(): verify(g.streets[i].position==xp.original[i],"main untouched")
		verify(not g.settings.cfg.has_section("seen") and not g.settings.cfg.has_section("marks"),"separate progress")
	g.settings.drain()
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp",".preferences",".preferences.bak"]:
		if FileAccess.file_exists(path+ext): DirAccess.remove_absolute(path+ext)
	print("RESONANCE errors=",errors)
	quit(1 if errors else 0)
