extends RefCounted
const Save = preload("res://scripts/journey/progress.gd")
const GLOBAL := ["access","layout","bindings"]
class SaveResult:
	var path: String
	var slot: int
	var revision := 0
	var ok := false
	var preferences_ok := true
	var error := OK

var file: String
var profile: String
var slot := 0
var snapshot: String
var result := SaveResult.new()
var elapsed_us := 0

static func merge_preferences(source: ConfigFile, target: ConfigFile) -> void:
	for group in GLOBAL:
		if target.has_section(group): target.erase_section(group)
		if source.has_section(group):
			for key in source.get_section_keys(group):
				target.set_value(group,key,source.get_value(group,key))

static func read_preferences(profile_path: String, target: ConfigFile) -> bool:
	var prefs := ConfigFile.new()
	var store := Save.new()
	store.restore(prefs,profile_path)
	if store.protected or not prefs.has_section("version"): return false
	merge_preferences(prefs,target)
	return true

static func write_preferences(profile_path: String, source: ConfigFile) -> bool:
	var prefs := ConfigFile.new()
	var store := Save.new()
	store.restore(prefs,profile_path)
	if store.protected: return false
	var before := prefs.encode_to_text()
	merge_preferences(source,prefs)
	prefs.set_value("story","next",0)
	if before==prefs.encode_to_text() and not store.recovered: return true
	return store.commit(prefs,profile_path)

func write() -> void:
	var started := Time.get_ticks_usec()
	result = SaveResult.new()
	var copy := ConfigFile.new()
	result.path = file
	result.slot = slot
	result.error = copy.parse(snapshot)
	if result.error==OK:
		result.ok = persist(copy)
		if not result.ok: result.error = ERR_FILE_CANT_WRITE
	elapsed_us = Time.get_ticks_usec()-started

func persist(copy: ConfigFile) -> bool:
	# A damaged or newer profile is read-only. Never let it veto the checkpoint.
	if profile:
		result.preferences_ok = write_preferences(profile,copy)
		for group in GLOBAL:
			if copy.has_section(group): copy.erase_section(group)
	if not copy.has_section("story"): copy.set_value("story","next",0)
	if not Save.new().commit(copy,file): return false
	result.revision = copy.get_value("version","revision",0)
	return true
