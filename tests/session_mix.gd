extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func progress(c: ConfigFile) -> String:
	var copy := ConfigFile.new()
	for section in ["story","marks","seen","chapter1","resume","wells","learned","workshop","relay95","run_library","split_best"]:
		if c.has_section(section):
			for k in c.get_section_keys(section): copy.set_value(section,k,c.get_value(section,k))
	return copy.encode_to_text()

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	g.save_path = "user://.mix_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.overlay.pause_on_blur=false
	g.overlay.opening.finish()
	var rng=RandomNumberGenerator.new()
	rng.seed=81921
	for i in 1000:
		var old=g.arrival
		if not g.expedition.use_slot(rng.randi_range(0,2)):
			print("slot fail ",i)
			quit(1)
			return
		var before := progress(g.settings.cfg)
		var kind=rng.randi_range(1,8)
		var xp := g.expedition
		var w := xp.workshop
		match kind:
			1:
				g.play()
				g.enter(rng.randi_range(0,107),false)
			2:
				g.overlay.trigger("expedition")
				g.overlay.trigger("xp_network")
				g.overlay.trigger("xp_pair_local")
			3:
				g.expedition.launch(21706825)
			4: w.start(g,w.lookup("spring"))
			5: xp.launch(rng.randi_range(1,99999999),false,-1,"album")
			6: w.start(g,w.lookup("relay"))
			7:
				xp.launch(rng.randi_range(1,99999999),false,-1,"mini")
				g.overlay.trigger("xp_gift0")
			8:
				w.start(g,w.lookup("cut"))
				g.overlay.trigger("xp_hint")
				g.overlay.back()
				g.to_title()
				assert(progress(g.settings.cfg)==before and not paused)
				continue
		assert(g.session.session_type==[0,1,2,3,3,3,2,3][kind] and g.running and not g.session.changing)
		assert(g.session.room_key.get_slice("/",0)==["","journey","duet","relay","skill","resonance","pair","resonance"][kind])
		assert(g.roster.leader().is_active and (g.helpers.partner!=null)==(kind in [2,6]))
		var ref: WeakRef = weakref(g.section) if kind in [2,4,5,6,7] else null
		assert(not g.session.submit(g,old,g.to_title))
		if i%2==0: g.roster.leader().die()
		g.overlay.open("pause")
		assert(paused)
		g.overlay.open("play")
		assert(not paused)
		if i%10==0: await physics_frame
		g.to_title()
		assert(not g.running and g.players.is_empty() and g.city.resident.is_empty() and not paused)
		assert(not g.section and not g.session.room_key and not w.live and not xp.album.active)
		assert(not g.helpers.partner and g.devices.footholds.is_empty())
		if kind!=1: assert(progress(g.settings.cfg)==before)
		if ref:
			await process_frame
			assert(not ref.get_ref())
		if i%100==0: print("mix ",i)
	print("MIX 1000 PASS")
	var base := g.save_path
	g.free()
	for slot in ["",".1",".2",".preferences",".profile"]:
		for ext in ["",".bak",".tmp"]:
			if FileAccess.file_exists(base+slot+ext): DirAccess.remove_absolute(base+slot+ext)
	quit()
