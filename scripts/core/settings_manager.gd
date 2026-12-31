class_name SettingsManager
extends RefCounted

const History = preload("res://scripts/journey/score_history.gd")
const Shadows = preload("res://scripts/journey/shadow_store.gd")
const Save = preload("res://scripts/journey/progress.gd")
const PATH := "user://city.cfg"
const DEFAULTS := {
	"keys_only":false,"narrator":true,
	"note_volume":0.85,"adaptive_mix":true,"sky_mode":0,"wheel_delay":0.24,
	"key_run":true,"pad_run":true,"pad_repeat":true,"pad_hints":true,"pad_symbols":false,
	"cursor_size":1.0,"cursor_hide":true,"cursor_time":2.0,
	"music": 0.8, "sfx": 0.8, "reduce": false, "contrast": false, "reveal": false,
	"echo": true, "notes": true, "touch": false, "lefty": false, "size": 1.0,
	"alpha": 0.8, "fixed": false, "touch_sprint": true, "fullscreen": false, "muted": false,
	"ui_scale": 1.0, "ui_margin": 0.0, "window_mode": 0, "resolution": 1, "frames": 0, "vsync": true, "quality": 1,
	"master": 1.0, "deadzone": 0.20, "swap_buttons": false, "auto_hide": true,
	"reading": 1.0, "text_scale": 1.0, "idle_mute": true, "stick_nav": true
}
const RESOLUTIONS := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
const CAPS := [0,30,60,90,120,144,165,240]
const RANGES := {
	"note_volume":[0,1,0.05],"wheel_delay":[0.14,0.44,0.02],
	"cursor_size":[0.65,2.0,0.05],"cursor_time":[0.5,5.0,0.5],
	"ui_scale":[0.8,1.05,0.05], "ui_margin":[0.0,0.08,0.01],
	"size":[0.8,1.2,0.1],"alpha":[0.4,1.0,0.1],"deadzone":[0.05,0.40,0.05],
	"reading":[0.8,2.0,0.2],"text_scale":[0.9,1.3,0.1],"music":[0,1,0.05],"master":[0,1,0.05],"sfx":[0,1,0.05]
}
const KEY_PAGES := [
	["left","right","jump","skill","sprint","recall","pause","book"],
	["prev","next","slot0","slot1","slot2","slot3","slot4","slot5"],
	["alt_left","alt_right","alt_jump","alt_up","alt_next","hint_bridge","hint_echo","toggle_fullscreen"],
	["undo","solo","record","restore","assist","advice","help","atlas"],
	["quick_tools","use_port","soundtrack"],
	["p2_left","p2_right","p2_jump","p2_skill","p2_next","p2_sprint"]
]
const KEY_DEFAULTS := {
	"left":KEY_A,"right":KEY_D,"jump":KEY_SPACE,"skill":KEY_F,"sprint":KEY_SHIFT,
	"recall":KEY_R,"pause":KEY_P,"book":KEY_B,"prev":KEY_Q,"next":KEY_E,
	"slot0":KEY_1,"slot1":KEY_2,"slot2":KEY_3,"slot3":KEY_4,"slot4":KEY_5,"slot5":KEY_6,
	"alt_left":KEY_LEFT,"alt_right":KEY_RIGHT,"alt_jump":KEY_W,"alt_up":KEY_UP,"alt_next":KEY_TAB,
	"hint_bridge":KEY_H,"hint_echo":KEY_G,"toggle_fullscreen":KEY_F11,
	"undo":KEY_Z,"solo":KEY_X,"record":KEY_F5,"restore":KEY_F9,"assist":KEY_F2,"advice":KEY_C,"help":KEY_F1,"atlas":KEY_M,
	"p2_left":KEY_J,"p2_right":KEY_L,"p2_jump":KEY_I,"p2_skill":KEY_K,"p2_next":KEY_U,"p2_sprint":KEY_O,
	"quick_tools":KEY_F3,"use_port":KEY_S,"soundtrack":KEY_F4
}
const ALIASES := {"alt_left":"left","alt_right":"right","alt_jump":"jump","alt_up":"jump","alt_next":"next"}
var unfocused := false
static var reduced_motion := false
var progress := Save.new()
var cfg := ConfigFile.new()
var path: String
var failed := false
var preferences_failed := false
var last_saved := ""

# Only the main thread touches live settings. Each worker owns a serialized
# snapshot and its own ConfigFile. At most one writer can rotate the backup.
const WriteJob = preload("res://scripts/core/save_job.gd")
var writer: WriteJob
var last_result: WriteJob.SaveResult
var active_slot := 0
var preferences := ""

var preferences_backup := ""

func backup_preferences() -> bool:
	drain()
	preferences_backup = ""
	var dst := preferences+".saved-%d-%d"%[int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	for suffix in ["",".bak"]:
		var src: String = preferences+suffix
		if not FileAccess.file_exists(src): continue
		var copy: String = dst+suffix
		if FileAccess.file_exists(copy) or DirAccess.copy_absolute(src,copy)!=OK: return false
		if not FileAccess.get_sha256(src) or FileAccess.get_sha256(src)!=FileAccess.get_sha256(copy): return false
	preferences_backup = dst
	return true

func rebuild_preferences() -> bool:
	if not preferences_failed or not backup_preferences(): return false
	var revision := 0
	for suffix in ["",".bak"]:
		var old := ConfigFile.new()
		if old.load(preferences+suffix)!=OK: continue
		var version = old.get_value("version","schema",1)
		if version is int and version>Save.SCHEMA: return false
		if Save.Schema.valid(old): revision = maxi(revision,old.get_value("version","revision",0))
	var fresh := ConfigFile.new()
	WriteJob.merge_preferences(cfg,fresh)
	fresh.set_value("story","next",0)
	fresh.set_value("version","revision",revision)
	var staged := preferences_backup+".new"
	if not Save.new().commit(fresh,staged): return false
	if DirAccess.rename_absolute(staged,preferences)!=OK: return false
	preferences_failed = not WriteJob.read_preferences(preferences,ConfigFile.new())
	return not preferences_failed

func prepare_write(snapshot: String) -> WriteJob:
	var job := WriteJob.new()
	job.file = path
	job.profile = preferences
	job.slot = active_slot
	job.snapshot = snapshot
	return job

func finish_write(job: WriteJob) -> void:
	last_result = job.result
	write_us = job.elapsed_us
	failed = not last_result.ok
	preferences_failed = not last_result.preferences_ok
	if not failed:
		last_saved = job.snapshot
		saved_at = Time.get_ticks_msec()
var task := -1
var write_us := 0
var saved_at := -5000
var queued := false

func _collect() -> void:
	if task<0:
		return
	WorkerThreadPool.wait_for_task_completion(task)
	finish_write(writer)
	task = -1
	writer = null

func poll_save() -> void:
	if task<0 or not WorkerThreadPool.is_task_completed(task):
		return
	_collect()
	if queued:
		save_progress()

func save_progress() -> void:
	if progress.protected:
		failed = true
		return
	if task>=0:
		queued = true
		return
	queued = false
	cfg.set_value("version","schema",Save.SCHEMA)
	var snapshot := cfg.encode_to_text()
	if not failed and not preferences_failed and snapshot==last_saved:
		return
	writer = prepare_write(snapshot)
	task = WorkerThreadPool.add_task(writer.write,false,"Journey checkpoint")

func drain() -> void:
	_collect()
	if queued:
		commit()

func restore(file := PATH) -> void:
	drain()
	path = file
	active_slot = 0
	preferences = file+".preferences"
	last_saved = ""
	if file == PATH and not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak") and not FileAccess.file_exists(path + ".tmp"):
		import_journey("user://journey_v04.cfg")
	else:
		progress.restore(cfg, path)
		if not progress.protected:
			Shadows.migrate(cfg,path)
			History.attach(cfg,path)
	preferences_failed = not WriteJob.read_preferences(preferences,cfg) and (FileAccess.file_exists(preferences) or FileAccess.file_exists(preferences+".bak"))
	# Older saves may already own a newly introduced default. Keep that mapping.
	var used := {}
	for name in KEY_DEFAULTS:
		var code := physical(name)
		if used.has(code):
			for candidate in [KEY_V,KEY_N,KEY_T,KEY_Y,KEY_F3,KEY_F4,KEY_F6,KEY_F7,KEY_F8,KEY_F10,KEY_F12,KEY_7,KEY_8,KEY_9,KEY_0,KEY_COMMA,KEY_PERIOD]:
				if not used.has(candidate) and not key_owner(candidate):
					cfg.set_value("bindings",name,candidate)
					code = candidate
					break
		used[code] = true
	failed = progress.protected
	initial_language()
	apply()

func initial_language() -> int:
	var stored = cfg.get_value("access","language",-1)
	if stored is int and stored>=0 and stored<Ui.Lang.NAMES.size(): return stored
	var language := Ui.Lang.initial(cfg,OS.get_locale())
	# The shared preference file must not create a journey or change its checkpoint.
	if not preferences_failed and not progress.protected:
		preferences_failed = not WriteJob.write_preferences(preferences,cfg)
	return language

func import_journey(source: String) -> void:
	# Import progress by narrative beat. Obsolete mode data stays in the original.
	var old := ConfigFile.new()
	Save.new().restore(old,source)
	for group in ["story","seen","marks","access"]:
		if not old.has_section(group):
			continue
		for key in old.get_section_keys(group):
			if group == "story" and key not in ["complete","next"]:
				continue
			if group == "access" and not DEFAULTS.has(key):
				continue
			cfg.set_value(group,key,old.get_value(group,key))

func option(key: String):
	if key=="window_mode" and not cfg.has_section_key("access",key):
		return int(option("fullscreen"))
	var value = cfg.get_value("access", key, DEFAULTS[key])
	if typeof(DEFAULTS[key]) == TYPE_BOOL:
		return value if value is bool else DEFAULTS[key]
	if not (value is float or value is int) or not is_finite(value):
		return DEFAULTS[key]
	match key:
		"resolution": return clampi(int(value),0,RESOLUTIONS.size()-1)
		"sky_mode","window_mode","quality": return clampi(int(value),0,2)
		"frames": return clampi(int(value),0,CAPS.size()-1)
	if key in RANGES:
		return clampf(value,RANGES[key][0],RANGES[key][1])
	return clampf(value,0,1)

func change(key: String, value) -> void:
	if key=="fullscreen":
		key = "window_mode"
		value = int(value)
	if key=="window_mode":
		cfg.set_value("access","fullscreen",value!=0)
	if key=="resolution":
		cfg.set_value("access","fullscreen",false)
		cfg.set_value("access","window_mode",0)
	if key in ["master","music","sfx"]:
		cfg.set_value("access","muted",false)
	cfg.set_value("access",key,value)
	apply(key)
	commit()

func physical(action: String) -> int:
	var n = cfg.get_value("bindings",action,KEY_DEFAULTS[action])
	return n if n is int and n>0 and n<=0x1FFFFFF else KEY_DEFAULTS[action]

func binding(action: String) -> String:
	var code := physical(action)
	return "空格" if code==KEY_SPACE else OS.get_keycode_string(code)

func key_owner(code: int) -> String:
	for action in KEY_DEFAULTS:
		if physical(action)==code:
			return action
	return ""

func rebind(action: String, physical_code: int, swap_with := "") -> bool:
	if action not in KEY_DEFAULTS or physical_code in [0,KEY_ESCAPE,KEY_META,KEY_ALT,KEY_UNKNOWN]:
		return false
	var owner := key_owner(physical_code)
	if owner and owner!=action:
		if owner!=swap_with:
			return false
		cfg.set_value("bindings",owner,physical(action))
	cfg.set_value("bindings",action,physical_code)
	commit()
	return true

func mapped_key(code: int) -> String:
	var owner := key_owner(code)
	return ALIASES.get(owner,owner)

func apply(key := "") -> void:
	reduced_motion = option("reduce")
	Ambience.set_volume_scale(0.0 if option("muted") else option("music"))
	Sfx.set_volume_scale(0.0 if option("muted") else option("sfx"))
	mix()
	if DisplayServer.get_name()=="headless":
		return
	if key in ["","frames"]:
		Engine.max_fps = CAPS[option("frames")]
	var tree := Engine.get_main_loop() as SceneTree
	if tree and key in ["","quality"]:
		var quality: int = option("quality")
		var mobile := OS.has_feature("mobile")
		var window := tree.root
		if mobile:
			# Bound both canvas and 3D fill cost on high-density phones.
			# Logical coordinates stay at 720 high in all three presets.
			window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if quality<2 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][maxi(0,quality-int(mobile))]
		window.scaling_3d_scale = [0.75,0.9,1.0][quality] if mobile else (0.8 if quality==0 else 1.0)
		if mobile and quality==2:
			# Bound 3D fill on high-DPI devices. Keep HUD and touch mapping native.
			var size := DisplayServer.window_get_size()
			window.scaling_3d_scale = minf(1.0,1080.0/maxi(1,mini(size.x,size.y)))
	if not OS.has_feature("pc"):
		return
	if key in ["","vsync"]:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if option("vsync") else DisplayServer.VSYNC_DISABLED)
	if Engine.is_embedded_in_editor(): return
	if key not in ["","window_mode","resolution"]:
		return
	var window_type: int = option("window_mode")
	if key=="" and not cfg.has_section_key("access","window_mode") and not cfg.has_section_key("access","resolution") and window_type==0:
		return
	var mode: DisplayServer.WindowMode = [DisplayServer.WINDOW_MODE_WINDOWED,DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][window_type]
	if DisplayServer.window_get_mode()!=mode:
		DisplayServer.window_set_mode(mode)
	if window_type==0:
		var work := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var chosen := fit_resolution(option("resolution"),work.size)
		DisplayServer.window_set_size(chosen)
		DisplayServer.window_set_position(work.position+Vector2i(Vector2(work.size-chosen)*0.5))

static func fit_resolution(index: int, area: Vector2i) -> Vector2i:
	var target: Vector2i = RESOLUTIONS[index]
	var available := area-Vector2i(32,70)
	var factor := minf(1,minf(float(available.x)/target.x,float(available.y)/target.y))
	return Vector2i(Vector2(target)*factor).max(Vector2i(960,540))

func mix() -> void:
	var volume: float = option("master")
	AudioServer.set_bus_mute(0,option("muted") or volume<=0.001 or (unfocused and option("idle_mute")))
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.0001)))

func commit() -> void:
	_collect()
	queued = false
	if not cfg.has_section("story"):
		cfg.set_value("story", "next", 0)
	if progress.protected:
		failed = true
		return
	cfg.set_value("version","schema",Save.SCHEMA)
	var job := prepare_write(cfg.encode_to_text())
	job.write()
	finish_write(job)

func flush() -> bool:
	drain()
	if not failed and not preferences_failed and (cfg.get_sections().is_empty() or (last_saved==cfg.encode_to_text() and FileAccess.file_exists(path))):
		return true
	commit()
	return not failed

# Bookmarks follow journey slots, never the shared input/display profile.
func restore_archive(guide) -> void:
	guide.restore(cfg)

func save_archive(guide) -> void:
	if progress.protected: return
	guide.write_view(cfg)
	save_progress()

func checkpoint() -> int:
	return cfg.get_value("story", "next", 0)

func finished() -> bool:
	return cfg.get_value("story", "complete", false)

func advance(index: int, background := false) -> void:
	cfg.set_value("story","next",index % Main.Chapters.data.size())
	if index >= Main.Chapters.data.size():
		cfg.set_value("story","complete",true)
	if background:
		save_progress()
	else:
		commit()

func claim_return_line(street:String) -> bool:
	if not option("narrator") or cfg.has_section_key("return_voice",street):return false
	cfg.set_value("return_voice",street,true)
	return true
