extends "res://tests/team_check.gd"
const Cache = preload("res://scripts/journey/shadow_store.gd")
const Ledger = preload("res://scripts/journey/run_library.gd")
const Record = preload("res://scripts/journey/workshop_records.gd")

func run() -> void:
	var base := "user://.large_%d.cfg"%OS.get_process_id()
	var cfg := ConfigFile.new()
	cfg.set_value("story","next",2)
	cfg.set_value("marks","2",true)
	cfg.set_value("workshop","spring_v1_best",100)
	cfg.set_value("workshop","cut_v1_pin",1)
	cfg.set_value("workshop","duet.seals",200)
	cfg.set_value("workshop","duet.seals.clean",true)
	cfg.set_value("access","music",0.35)
	var pins := []
	var recent := []
	var bytes := PackedByteArray()
	bytes.resize(Cache.MAX_BYTES)
	for i in 70:
		var key := "solo_000003df_%08d"%(i+1)
		bytes.encode_u32(0,i)
		cfg.set_value("run_library",key,{"item":"","edition":991,"mode":"solo","code":i+1,"score":1000+i,
			"raw":1000+i,"legs":[1000+i],"best":[1000],"device":"PAD","gifts":[],"guided":false,
			"samples":Marshalls.raw_to_base64(bytes)})
		cfg.set_value("relay95",key,1000+i)
		if i<50: pins.append(key)
		else: recent.append(key)
	cfg.set_value("run_library","pins",pins)
	cfg.set_value("run_library","recent",recent)
	var original_size := cfg.encode_to_text().length()
	check(cfg.save(base)==OK,"write legacy fixture")
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = base
	var started := Time.get_ticks_usec()
	root.add_child(g)
	var load_us := Time.get_ticks_usec()-started
	cfg = g.settings.cfg
	var w := g.expedition.workshop
	var skill := w.item_at(w.lookup("spring"))
	check(w.record(cfg,skill)==0 and w.record(cfg,skill,"done")==1,"legacy completion only")
	check(w.record(cfg,w.item_at(w.lookup("cut")),"pin")==1,"pin survives")
	check(w.record(cfg,g.duet.Protocol.ROOMS.data[0],"clean")==1,"duet completion")
	check(Record.prefix(skill)!=Record.prefix({"kind":"board","id":skill.id,"revision":skill.revision}),"domains")
	var revised := skill.duplicate()
	revised.revision += 1
	check(Record.prefix(skill)!=Record.prefix(revised),"revision")
	check(Ledger.entries(cfg).size()==70 and not Ledger.toggle(cfg,recent[0]),"capacity")
	for i in 70:
		var id: String = (pins+recent)[i]
		var row := Ledger.read(cfg,id)
		bytes.encode_u32(0,i)
		check(not row.has("samples") and Cache.fetch(base,id,row.get("shadow",""))==bytes,"exact bytes %d"%i)
	var compact := cfg.encode_to_text().length()
	check(compact<64000 and Cache.used(DirAccess.open(base+".shadows"))==70*Cache.MAX_BYTES,"binary storage")
	g.settings.commit()
	g.settings.advance(3,true)
	g.settings.drain()
	check(not g.settings.failed,"save full library")
	var rotation_us := g.settings.write_us
	for n in 5:
		g.settings.advance(3,true)
		g.settings.cfg.set_value("resume","offset",float(n))
		g.settings.drain()
	var write_us := g.settings.write_us
	started = Time.get_ticks_usec()
	check(g.expedition.use_slot(1) and not Ledger.entries(g.settings.cfg),"empty second slot")
	check(g.expedition.use_slot(0),"switch back")
	var switch_us := Time.get_ticks_usec()-started
	cfg = g.settings.cfg
	check(Ledger.entries(cfg).size()==70 and g.settings.checkpoint()==3 and cfg.get_value("marks","2"),"round trip")
	check(is_equal_approx(g.settings.option("music"),0.35),"preferences")
	var oldest: String = recent.back()
	var hash: String = Ledger.read(cfg,oldest).shadow
	Ledger.touch(cfg,pins[0],pins)
	g.settings.commit()
	Cache.collect(base,cfg)
	check(not Cache.fetch(base,oldest,hash).is_empty(),"backup still references evicted file")
	g.settings.commit()
	Cache.collect(base,cfg)
	check(Cache.fetch(base,oldest,hash).is_empty() and cfg.get_value("relay95",oldest)==1069,"unreferenced only")
	var pinned: String = Ledger.read(cfg,pins[0]).shadow
	check(Cache.fetch(base,pins[0],pinned).size()==Cache.MAX_BYTES,"pin survived")
	var bad := FileAccess.open(base+".shadows/"+Cache.filename(pins[0],pinned),FileAccess.WRITE)
	bad.store_32(9)
	bad.close()
	check(Cache.fetch(base,pins[0],pinned).is_empty() and Ledger.read(cfg,pins[0]).score==1000,"corrupt replay")
	cfg.set_value("run_library","pins",123)
	cfg.set_value("run_library","recent","bad")
	check(Ledger.entries(cfg).is_empty() and Ledger.toggle(cfg,pins[1]),"bad arrays")
	check(not Ledger.toggle(cfg,"../bad") and Cache.filename("../bad",hash)=="","invalid key")
	var fallback := ConfigFile.new()
	fallback.set_value("run_library",pins[0],{"samples":Marshalls.raw_to_base64(bytes)})
	Cache.migrate(fallback,base+"/missing")
	check(fallback.get_value("run_library",pins[0]).has("samples"),"retry when file unavailable")
	for i in 600:
		var key := "mini_000003df_%08d"%(i+1)
		cfg.set_value("relay95",key,1234+i)
		cfg.set_value("split_best",key,[234+i])
	SettingsManager.History.compact(cfg,base)
	check(cfg.get_section_keys("relay95").size()<=512,"bounded primary")
	g.settings.commit()
	check(g.expedition.use_slot(1) and g.expedition.use_slot(0),"reload scores")
	cfg=g.settings.cfg
	check(SettingsManager.History.read(cfg,"relay95","mini_000003df_00000001",0)==1234,"archived score")
	check(SettingsManager.History.read(cfg,"split_best","mini_000003df_00000001",[])==[234],"archived split")
	check(not SettingsManager.History.route("daily_000003df_20250229"),"date")
	check(g.expedition.clear_slot(0) and not DirAccess.dir_exists_absolute(base+".shadows") and not FileAccess.file_exists(base+".scores"),"slot reset")
	g.free()
	for slot in ["",".1",".preferences",".profile"]:
		for ext in ["",".bak",".tmp"]:
			if FileAccess.file_exists(base+slot+ext): DirAccess.remove_absolute(base+slot+ext)
	print("LIBRARY bytes ",original_size," -> ",compact," init_us=",load_us," rotation_us=",rotation_us," write_us=",write_us," round_trip_us=",switch_us," errors=",errors)
	quit(errors)
