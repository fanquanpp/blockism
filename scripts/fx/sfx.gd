class_name Sfx



const NOTE := {
	"C2": 65.41, "D2": 73.42, "E2": 82.41, "F2": 87.31, "G2": 98.0, "A2": 110.0, "B2": 123.47,
	"C3": 130.81, "D3": 146.83, "E3": 164.81, "F3": 174.61, "G3": 196.0, "A3": 220.0, "B3": 246.94,
	"C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "A4": 440.0, "B4": 493.88,
	"C5": 523.25, "D5": 587.33, "E5": 659.26, "F5": 698.46, "G5": 784.0, "A5": 880.0, "B5": 987.77,
	"C6": 1046.5, "D6": 1174.66, "E6": 1318.51, "F6": 1396.91, "G6": 1567.98, "A6": 1760.0,
	"B6": 1975.53,
}
const NOTE_LETTERS := ["C", "D", "E", "F", "G", "A", "B"]

## 分池隔离交互、玩法与结算，避免连续滑动或落地抢占提示音。
const VOICES := {"ui": 4, "world": 10, "cue": 3}
const COOLDOWN_MS := {
	"ski": 240, "recall": 90, "key_press": 45, "ui_hover": 70, "ui_slider": 65, "ui_click": 35, "ui_page": 55,
	"land": 36, "climb": 70, "bridge_on": 80, "bridge_off": 80, "paper": 180,
}
static var _players := {}
static var _pool_next := {}
static var _last_play := {}
static var _volume_scale := 1.0


static var _note_streams := {}
static var _note_pool: Array = []
static var _note_next := 0


static var _beat_bpm := 0.0
static var _beat_origin := 0
static var _paused_at := -1


static func set_volume_scale(scale: float) -> void:
	_volume_scale = clampf(scale, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		AudioServer.set_bus_mute(idx, _volume_scale <= 0.001)
		AudioServer.set_bus_volume_db(idx,
			linear_to_db(maxf(_volume_scale, 0.0001)) if _volume_scale > 0.001 else -80.0)


static func note_freq(note_name: String) -> float:
	return NOTE.get(note_name, 440.0)


static func note_shift(note_name: String, steps: int) -> String:
	var letter := note_name.substr(0, 1)
	var octave := note_name.substr(1).to_int()
	var li := NOTE_LETTERS.find(letter)
	if li < 0:
		return "C4"
	var total := li + steps + octave * 7
	@warning_ignore("integer_division")
	return "%s%d" % [NOTE_LETTERS[total % 7], total / 7]


static func note_for_height(y: float, level_height: float) -> String:
	var k := 1.0 - clampf(y / maxf(level_height, 1.0), 0.0, 1.0)
	var index := roundi(k * 20.0)
	return "%s%d" % [NOTE_LETTERS[index % 7], 3 + floori(index / 7.0)]


static func beat_clock_start(bpm: float, offset := 0.0) -> void:
	_beat_bpm = bpm
	_paused_at = -1
	_beat_origin = Time.get_ticks_msec() - roundi(offset * 1000.0)


static func beat_clock_stop() -> void:
	_beat_bpm = 0.0
	_paused_at = -1


static func pause_clock(paused: bool) -> void:
	if paused and _paused_at < 0:
		_paused_at = Time.get_ticks_msec()
	elif not paused and _paused_at >= 0:
		_beat_origin += Time.get_ticks_msec() - _paused_at
		_paused_at = -1


static func beat_period() -> float:
	return 60.0 / _beat_bpm if _beat_bpm > 0.0 else 0.0


static func beat_time() -> float:
	if _beat_bpm <= 0.0:
		return 0.0
	var now := _paused_at if _paused_at >= 0 else Time.get_ticks_msec()
	return (now - _beat_origin) / 1000.0


const SPECS := {
	"ski": "res://data/sfx/ski.tres",
	"recall": "res://data/sfx/recall.tres",
	"key_press": "res://data/sfx/key_press.tres",
	"bridge_on": "res://data/sfx/bridge_on.tres",
	"bridge_off": "res://data/sfx/bridge_off.tres",
	"paper": "res://data/sfx/paper.tres",
	"jump": "res://data/sfx/jump.tres",
	"jump2": "res://data/sfx/jump2.tres",
	"bounce": "res://data/sfx/bounce.tres",
	"land": "res://data/sfx/land.tres",
	"climb": "res://data/sfx/climb.tres",
	"swap": "res://data/sfx/swap.tres",
	"buff": "res://data/sfx/buff.tres",
	"die": "res://data/sfx/die.tres",
	"enter": "res://data/sfx/enter.tres",
	"arrive": "res://data/sfx/arrive.tres",
	"switch": "res://data/sfx/switch.tres",
	"complete": "res://data/sfx/complete.tres",
	"fanfare": "res://data/sfx/fanfare.tres",
	"ui_click": "res://data/sfx/ui_click.tres",
	"ui_hover": "res://data/sfx/ui_hover.tres",
	"ui_open": "res://data/sfx/ui_open.tres",
	"ui_close": "res://data/sfx/ui_close.tres",
	"ui_page": "res://data/sfx/ui_page.tres",
	"ui_error": "res://data/sfx/ui_error.tres",
	"pause": "res://data/sfx/pause.tres",
	"resume": "res://data/sfx/resume.tres",
	"start": "res://data/sfx/start.tres",
	"restart": "res://data/sfx/restart.tres",
	"ui_back": "res://data/sfx/ui_back.tres",
	"ui_toggle_on": "res://data/sfx/ui_toggle_on.tres",
	"ui_toggle_off": "res://data/sfx/ui_toggle_off.tres",
	"ui_slider": "res://data/sfx/ui_slider.tres",
}
static var _spec_cache := {}


static func _load_spec(id: String) -> SfxSpec:
	if _spec_cache.has(id):
		return _spec_cache[id]
	if not SPECS.has(id):
		return null
	var res: SfxSpec = load(SPECS[id])
	_spec_cache[id] = res
	return res


## 主场景可在同一进程内卸载再创建，静态池不能继续持有旧节点。
static var _owner: Node


static func _release_owner(parent: Node) -> void:
	if _owner != parent:
		return
	_owner = null
	_players.clear()
	_pool_next.clear()
	_last_play.clear()
	_note_pool.clear()
	_note_streams.clear()
	_note_next = 0


static func init(parent: Node) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(parent) or parent == _owner:
		return
	if is_instance_valid(_owner):
		_release_owner(_owner)
	_owner = parent
	parent.tree_exiting.connect(_release_owner.bind(parent), CONNECT_ONE_SHOT)

	for group: String in VOICES:
		var pool: Array[AudioStreamPlayer] = []
		for i in VOICES[group]:
			var voice := AudioStreamPlayer.new()
			voice.bus = _bus_name("SFX")
			voice.process_mode = Node.PROCESS_MODE_ALWAYS
			parent.add_child(voice)
			pool.append(voice)
		_players[group] = pool
		_pool_next[group] = 0
	for id: String in SPECS:
		_load_spec(id)

	# 音符声部池随 init 一并落树:懒建路径在 Main._ready 窗口首次响起,
	# root 正忙(ready 传播中)add_child 直接失败,池节点永不入树,
	# 此后每次 play() 都打「Playback can only happen …」错误。
	_ensure_note_pool(parent)
	for def in Geometries.ALL:
		_note_streams[def.note+"|s"] = _note_stream(def.note,false)


static func _ensure_note_pool(parent: Node) -> void:
	if not _note_pool.is_empty():
		return
	for i in 8:
		var np := AudioStreamPlayer.new()
		np.bus = _bus_name("SFX")
		np.volume_db = -6.0
		np.process_mode = Node.PROCESS_MODE_ALWAYS
		parent.add_child(np)
		_note_pool.append(np)


static func _bus_name(want: String) -> StringName:
	return StringName(want) if AudioServer.get_bus_index(want) >= 0 else &"Master"


static func play(sfx_name: String, vol_offset := 0.0, pitch := 1.0) -> void:
	if _players.is_empty() or _volume_scale <= 0.001:
		return
	var spec := _load_spec(sfx_name)
	if spec == null or spec.stream == null:
		return
	if COOLDOWN_MS.has(sfx_name):
		var now := Time.get_ticks_msec()
		if now - int(_last_play.get(sfx_name, -1000)) < int(COOLDOWN_MS[sfx_name]):
			return
		_last_play[sfx_name] = now
	var group := "world"
	if sfx_name.begins_with("ui_") or sfx_name in ["key_press", "paper", "pause", "resume"]:
		group = "ui"
	elif sfx_name in ["complete", "fanfare", "arrive", "start", "restart"]:
		group = "cue"
	var voice := _pick_voice(group)
	voice.stop()
	voice.stream = spec.stream
	voice.volume_db = spec.base_db + vol_offset + float({"jump":-5.5,"jump2":-6.0,"bounce":-6.5,"switch":-4.0,"climb":-5.0,"bridge_on":-3.0}.get(sfx_name,0.0))
	voice.pitch_scale = clampf(pitch * (1.0 + randf_range(-spec.jitter, spec.jitter)), 0.25, 4.0)
	voice.play()


## 声部轮换(同 _note_player 模式):先取没在响的一枚,全忙时轮替最旧。
static func _pick_voice(group: String) -> AudioStreamPlayer:
	var pool: Array = _players[group]
	var n: int = pool.size()
	if n == 0:
		return null
	var i: int = int(_pool_next.get(group, 0))
	for k in n:
		var cand: AudioStreamPlayer = pool[(i + k) % n]
		if not cand.playing:
			_pool_next[group] = (i + k + 1) % n
			return cand
	var oldest: AudioStreamPlayer = pool[i]
	_pool_next[group] = (i + 1) % n
	return oldest


static func note_ratio(note_name: String) -> float:
	return note_freq(note_name) / note_freq("C4")


static func play_note(note_name: String, long := false, vol := 1.0) -> void:
	if vol <= 0.0 or _volume_scale <= 0.001:
		return
	var p := _note_player(note_name, long)
	if p == null or not p.is_inside_tree():
		return
	p.volume_db = -9.0 + linear_to_db(clampf(vol, 0.001, 1.0))
	p.play()


static func play_chord(notes: Array, vol := 1.0) -> void:
	var gain := vol / sqrt(maxi(1, notes.size()))
	for n in notes:
		play_note(str(n), false, gain)


static func _note_player(note_name: String, long: bool) -> AudioStreamPlayer:
	if _note_pool.is_empty():
		return null
	var key := "%s|%s" % [note_name, "l" if long else "s"]
	if not _note_streams.has(key):
		_note_streams[key] = _note_stream(note_name, long)
	var p: AudioStreamPlayer = _note_pool[_note_next]
	_note_next = (_note_next + 1) % _note_pool.size()
	p.stream = _note_streams[key]
	p.pitch_scale = 1.0
	p.stop()
	return p


static func _note_stream(note_name: String, long: bool) -> AudioStream:
	var key := note_name if NOTE.has(note_name) else "A4"
	return load("res://assets/audio/notes/%s_%s.wav" % [key, "long" if long else "short"])
