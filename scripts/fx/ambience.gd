class_name Ambience
extends Node
const GameTime = preload("res://scripts/core/game_time.gd")

const BASE_DB := -4.0
const FADE_SECONDS := 2.35
const MOTIFS := {
	"title": "res://data/music/title.tres",
	"prologue": "res://data/music/prologue.tres",
	"act1": "res://data/music/act1.tres",
	"act2": "res://data/music/act2.tres",
	"act3": "res://data/music/act3.tres",
	"act4": "res://data/music/act4.tres",
	"act5": "res://data/music/act5.tres",
	"act6": "res://data/music/act6.tres",
	"relay": "res://data/music/relay.tres",
}
static var _motif_cache := {}


static func _load_motif(id: String) -> AmbienceMotif:
	if _motif_cache.has(id):
		return _motif_cache[id]
	if not MOTIFS.has(id):
		return null
	var res: AmbienceMotif = load(MOTIFS[id])
	# Keep only the requested resource. The outgoing player owns its fading stream.
	_motif_cache.clear()
	_motif_cache[id] = res
	return res


static var I: Ambience
static var _volume_scale := 1.0
var _motif_name := ""
var _wanted := ""
var _loading := ""
var _primed := ""
var _next_track: AmbienceMotif
var _elapsed := 0.0
var depth := 1.0
var adaptive := true
var _length := FADE_SECONDS
var remembered := {}

func soundstage(dt: float, dialogue: bool, wheel: bool, enabled: bool) -> void:
	adaptive = enabled
	var goal := (0.56 if dialogue else 0.73 if wheel else 1.0) if enabled else 1.0
	if depth!=goal:
		depth = move_toward(depth,goal,dt*(2.6 if goal<depth else 0.9))
		_mix()

var previewing := false

func audition(enabled: bool) -> void:
	previewing = enabled
	_mix()

func preview_gain() -> float:
	return linear_to_db(maxf(0.00001,db_to_linear(BASE_DB)*_volume_scale))

var _out_gain := 0.0
var _in_gain := 0.0
var _start_gain := 0.0
@onready var _player: AudioStreamPlayer = $Music
@onready var _outgoing: AudioStreamPlayer = $Outgoing


static func set_volume_scale(scale: float) -> void:
	_volume_scale = clampf(scale, 0.0, 1.0)
	if is_instance_valid(I):
		I._mix()


func _ready() -> void:
	I = self
	for voice: AudioStreamPlayer in [_player, _outgoing]:
		voice.bus = &"Music" if AudioServer.get_bus_index("Music") >= 0 else &"Master"
	set_process(false)
	if DisplayServer.get_name()=="headless":
		return
	_start_track("title",_load_motif("title"))
	_wanted = "title"
	_prime("prologue")


func _notification(what: int) -> void:
	if I != self:
		return
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		Sfx.pause_clock(what == NOTIFICATION_PAUSED)


func _exit_tree() -> void:
	if _loading:
		# Consume the outstanding resource request on teardown only.
		ResourceLoader.load_threaded_get(MOTIFS[_loading])
		_loading = ""
	_player.stop()
	_outgoing.stop()
	if I == self:
		I = null
		Sfx.beat_clock_stop()


func set_motif(motif_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_wanted = motif_name
	if motif_name == _motif_name and _player.playing:
		return
	if motif_name==_primed:
		_start_track(motif_name,_next_track)
	elif _loading.is_empty():
		_prime(motif_name)

func _prime(id: String) -> void:
	if not MOTIFS.has(id) or not _loading.is_empty() or DisplayServer.get_name()=="headless":
		return
	if ResourceLoader.load_threaded_request(MOTIFS[id])==OK:
		_loading = id
		set_process(true)

func _poll_track() -> void:
	if _loading.is_empty():
		return
	var path: String = MOTIFS[_loading]
	var status := ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var id := _loading
	_loading = ""
	if status==ResourceLoader.THREAD_LOAD_LOADED:
		_next_track = ResourceLoader.load_threaded_get(path)
		_primed = id
		if id==_wanted:
			_start_track(id,_next_track)
	else:
		push_warning("Unable to load music: "+id)
	if _wanted!=id and _wanted!=_motif_name:
		_prime(_wanted)

func _start_track(motif_name: String, track: AmbienceMotif) -> void:
	if track == null or track.stream == null or track.bpm <= 0:
		push_error("Missing music track %s" % motif_name)
		return

	# 快速往返同一对曲目时反向淡化，保留原播放位置。
	if track.stream is AudioStreamOggVorbis:
		track.stream.loop = true
	var resume := _outgoing.playing and _outgoing.stream == track.stream
	var previous := _player
	_player = _outgoing
	_outgoing = previous
	_start_gain = _out_gain * cos(_elapsed / _length * PI * 0.5) if resume else 0.0
	if _motif_name and _outgoing.playing:
		remembered[_motif_name] = _outgoing.get_playback_position()
	_length = (1.2 if motif_name=="relay" else clampf(240.0/track.bpm,1.6,3.2)) if adaptive else FADE_SECONDS
	_out_gain = _in_gain
	_in_gain = _start_gain
	_elapsed = 0.0
	_motif_name = motif_name
	_primed = ""
	_next_track = null
	if not resume:
		_player.stop()
		_player.stream = track.stream
	_mix()
	if not resume:
		_player.play(float(remembered.get(motif_name,0.0)) if adaptive else 0.0)
	Sfx.beat_clock_start(track.bpm, _player.get_playback_position())
	if get_tree().paused:
		Sfx.pause_clock(true)
	set_process(true)
	var act := Main.SCORE.find(motif_name)
	if act>=0 and act+1<Main.SCORE.size():
		_prime(Main.SCORE[act+1])

func _process(delta: float) -> void:
	_poll_track()
	_elapsed = minf(_elapsed + GameTime.realtime(delta), _length)
	var phase := _elapsed / _length * PI * 0.5
	_in_gain = sqrt(lerpf(_start_gain * _start_gain, 1.0, sin(phase) ** 2))
	_mix()
	if _elapsed >= _length:
		_outgoing.stop()
		_outgoing.stream = null
		_out_gain = 0.0
		set_process(not _loading.is_empty())


func _mix() -> void:
	var master := 0.0 if previewing else db_to_linear(BASE_DB) * _volume_scale * depth
	_player.volume_linear = master * _in_gain
	_outgoing.volume_linear = master * _out_gain * maxf(0.0, cos(_elapsed / _length * PI * 0.5))
