class_name Ambience
extends Node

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
var _elapsed := 0.0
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
	set_motif("title")


func _notification(what: int) -> void:
	if I != self:
		return
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		Sfx.pause_clock(what == NOTIFICATION_PAUSED)


func _exit_tree() -> void:
	_player.stop()
	_outgoing.stop()
	if I == self:
		I = null
		Sfx.beat_clock_stop()


func set_motif(motif_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if motif_name == _motif_name and _player.playing:
		return
	var track := _load_motif(motif_name)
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
	_start_gain = _out_gain * cos(_elapsed / FADE_SECONDS * PI * 0.5) if resume else 0.0
	_out_gain = _in_gain
	_in_gain = _start_gain
	_elapsed = 0.0
	_motif_name = motif_name
	if not resume:
		_player.stop()
		_player.stream = track.stream
	_mix()
	if not resume:
		_player.play()
	Sfx.beat_clock_start(track.bpm, _player.get_playback_position() if resume else 0.0)
	if get_tree().paused:
		Sfx.pause_clock(true)
	set_process(true)


func _process(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, FADE_SECONDS)
	var phase := _elapsed / FADE_SECONDS * PI * 0.5
	_in_gain = sqrt(lerpf(_start_gain * _start_gain, 1.0, sin(phase) ** 2))
	_mix()
	if _elapsed >= FADE_SECONDS:
		_outgoing.stop()
		_outgoing.stream = null
		_out_gain = 0.0
		set_process(false)


func _mix() -> void:
	var master := db_to_linear(BASE_DB) * _volume_scale
	_player.volume_linear = master * _in_gain
	_outgoing.volume_linear = master * _out_gain * maxf(0.0, cos(_elapsed / FADE_SECONDS * PI * 0.5))
