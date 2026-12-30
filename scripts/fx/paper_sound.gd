extends Node
## Fades physical city ambience independently of score changes.
const BEDS := [0,1,2,3,4,5,6]
var beds: Array[AudioStreamPlayer] = []
var voices: Array[AudioStreamPlayer2D] = []
var clips := {}
var target := -1
var veil := 0.0
var next := 0
var damp := 0.0

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		return
	for id in ["leaf","brush","latch","lamp","rush","flutter"]:
		clips[id] = load("res://assets/audio/paper/"+id+".wav")
	for i in BEDS.size():
		var track := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load("res://assets/audio/paper/air%d.ogg"%i)
		stream.loop = true
		track.stream = stream
		track.bus = &"SFX"
		track.volume_db = -80
		add_child(track)
		beds.append(track)
	for i in 10:
		var v := AudioStreamPlayer2D.new()
		v.bus = &"SFX"
		v.max_distance = 4000
		v.panning_strength = 0.86
		add_child(v)
		voices.append(v)

@onready var game: Main = get_parent() as Main

func play(id: String, x: float, db: float, pitch := 1.0) -> void:
	if voices.is_empty():
		return
	var v := voices[next]
	next = (next+1)%voices.size()
	var center := get_viewport().get_visible_rect().size*0.5
	v.position = center+Vector2(clampf((x-game.camera.position.x)*66,-center.x,center.x),0)
	v.volume_db = db
	v.pitch_scale = pitch
	v.stream = clips[id]
	v.play()

func _process(dt: float) -> void:
	if beds.is_empty():
		return
	var p := game.roster.leader()
	veil = move_toward(veil,1.0 if p and p.hidden_body() else 0.0,dt*4.0)
	target = BEDS[PrintArt.act(game.wells.scenery())] if game.running else -1
	var water := 0.0
	if game.running and p:
		for tile: CityPiece in game.section.by_kind.get("water",[]):
			water = maxf(water,1.0-smoothstep(0,5,p.position.distance_to(tile.midpoint())))
	damp = move_toward(damp,water,dt*1.75)
	var low := AudioServer.get_bus_effect(AudioServer.get_bus_index("Music"),0) as AudioEffectLowPassFilter
	if low:
		low.cutoff_hz = lerpf(17000-damp*6900,1450,1.0-pow(1.0-veil,3))
	for i in beds.size():
		var track := beds[i]
		var level := db_to_linear(-25.0+damp*3.0-veil*5.0) if i==target else 0.0
		if i==target and not track.playing:
			track.play()
		track.volume_linear = move_toward(track.volume_linear,level,dt*0.065)
		if track.volume_linear<0.0001 and i!=target and track.playing:
			track.stop()
