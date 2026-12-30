extends RefCounted
var game: Main
var slot := 0
var base_path := ""

func setup(owner: Main) -> void:
	game = owner
	base_path = game.save_path
	var pref := ConfigFile.new()
	if pref.load(base_path+".profile")==OK:
		var n = pref.get_value("paper","last",0)
		if n is int and n in [1,2]:
			use_slot(n,false)

func slot_file(i: int) -> String:
	return base_path if i==0 else base_path+".%d"%i

func has_journey(c: ConfigFile, i: int) -> bool:
	return c.has_section("workshop") or c.has_section("chapter1") or c.has_section("seen") or c.has_section("marks") or c.has_section("relay95") \
		or c.get_value("story","next",0)!=0 or c.get_value("story","complete",false) \
		or FileAccess.file_exists(slot_file(i)+".today") or FileAccess.file_exists(slot_file(i)+".last")

func clear_slot(i: int) -> bool:
	if game.running or i not in [0,1,2]:
		return false
	game.settings.drain()
	var file := slot_file(i)
	var old := ConfigFile.new()
	var save := SettingsManager.Save.new()
	save.restore(old,file)
	if save.protected:
		return false
	if i==slot:
		old = game.settings.cfg
	if not has_journey(old,i):
		return false
	# A clean primary also prevents re-importing the legacy single-slot save.
	var clean := ConfigFile.new()
	for group in ["access","layout","bindings"]:
		if old.has_section(group):
			for k in old.get_section_keys(group):
				clean.set_value(group,k,old.get_value(group,k))
	clean.set_value("story","next",0)
	clean.set_value("version","schema",SettingsManager.Save.SCHEMA)
	var staged := file+".reset"
	if clean.save(staged)!=OK or not SettingsManager.Save.read(ConfigFile.new(),staged):
		return false
	# Keep the original primary until the last rename. Roll back sidecars on failure.
	var ready := true
	var moved: Array[String] = []
	for ext in [".bak",".tmp",".bak.new",".today",".last",".today.tmp",".last.tmp",".scores",".scores.tmp"]:
		var src := file+str(ext)
		if not FileAccess.file_exists(src):
			continue
		if DirAccess.rename_absolute(src,src+".discard")!=OK:
			ready = false
			break
		moved.append(src)
	# Only publish after every recovery source has been taken out of rotation.
	if ready and DirAccess.rename_absolute(staged,file)==OK:
		for src in moved:
			DirAccess.remove_absolute(src+".discard")
		SettingsManager.Shadows.collect(file,clean)
		if i==slot:
			game.settings.cfg = clean
			game.overlay.reset_collection()
			game.settings.last_saved = clean.encode_to_text()
			game.settings.progress = SettingsManager.Save.new()
			game.settings.failed = false
			game.expedition.ghost = preload("res://scripts/journey/personal_best.gd").new()
		return true
	for src in moved:
		DirAccess.rename_absolute(src+".discard",src)
	DirAccess.remove_absolute(staged)
	return false

func use_slot(i: int, keep := true) -> bool:
	if game.running or i<0 or i>=3:
		return false
	if i!=slot: game.overlay.save_reader()
	var prev := game.settings.cfg
	game.settings.drain()
	var file := slot_file(i)
	var test := ConfigFile.new()
	var save := SettingsManager.Save.new()
	save.restore(test,file)
	if save.protected:
		game.expedition.message = "此存档需要恢复或更新版本，未覆盖文件"
		return false
	if keep and i==slot:
		return true
	SettingsManager.Shadows.migrate(test,file)
	SettingsManager.History.attach(test,file)
	var prefs := game.settings.preferences
	if keep:
		game.settings.preferences_failed = not SettingsManager.WriteJob.write_preferences(prefs,prev)
		for group in SettingsManager.WriteJob.GLOBAL:
			if test.has_section(group): test.erase_section(group)
		if not test.has_section("story"):
			test.set_value("story","next",0)
		if not save.commit(test,file):
			game.expedition.message = "无法写入旅程，仍使用原存档"
			return false
		var pref := ConfigFile.new()
		pref.set_value("paper","last",i)
		if pref.save(base_path+".profile.tmp")!=OK or DirAccess.rename_absolute(base_path+".profile.tmp",base_path+".profile")!=OK:
			game.expedition.message = "切换失败，仍使用原存档"
			return false
	if keep or game.settings.preferences_failed:
		# Carry the active controls across a switch even when the shared file is locked.
		SettingsManager.WriteJob.merge_preferences(prev,test)
	else:
		SettingsManager.WriteJob.read_preferences(prefs,test)
	game.settings.active_slot = i
	game.settings.cfg = test
	game.settings.last_saved = test.encode_to_text() if not save.recovered else ""
	game.settings.progress = save
	game.settings.path = file
	game.settings.failed = false
	game.settings.apply()
	slot = i
	game.overlay.reset_collection()
	game.expedition.message = "已选用旅程 %d"%[slot+1]
	return true
