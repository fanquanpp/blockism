extends Node
## Audition the original soundtrack without touching campaign playback or saves.
const Paper = preload("res://scripts/art/paper_city.gd")
const Stock = preload("res://scripts/art/story_print.gd")
const Press = preload("res://scripts/art/record_press.gd")
const TRACKS = Press.TRACKS
const NAMES = Press.NAMES
var voice := AudioStreamPlayer.new()
var selected := -1
var pending := -1
var motif: AmbienceMotif
var failed := false
var playing := false
var cursor := 0.0
var ended := false
var drag_id := -2
var preview := 0.0
var ui
var active := false

func _ready() -> void:
	ui = get_parent()
	voice.bus = &"Music" if AudioServer.get_bus_index("Music")>=0 else &"Master"
	add_child(voice)
	voice.finished.connect(finish_track)
	set_process(false)

func remember() -> void:
	if active and selected>=0:
		ui.guide.bookmark_track(selected,cursor,ended)

func close() -> void:
	if not active: return
	remember()
	active = false
	playing = false
	voice.stop()
	cursor = 0.0
	ended = false
	drag_id = -2
	voice.stream = null
	motif = null
	selected = -1
	ui.game.music.audition(false)
	set_process(pending>=0)

func sync() -> void:
	if ui.screen!="book" or ui.guide.tab!=4:
		close()
		return
	if not active:
		active = true
		set_process(true)
	if selected!=ui.guide.page:
		remember()
		selected = ui.guide.page
		var stamp: float = ui.guide.listening.get(TRACKS[selected],0.0)
		cursor = maxf(stamp,0.0)
		ended = stamp<0 and not playing
		drag_id = -2
		voice.stop()
		voice.stream = null
		motif = null
		failed = false
		if pending<0: request()

func path_for(index:int) -> String:
	return Ambience.MOTIFS[TRACKS[index]]

func _exit_tree() -> void:
	# The loader must finish resolving external streams before the engine exits.
	if pending>=0:
		ResourceLoader.load_threaded_get(path_for(pending))
		pending=-1

func request() -> void:
	if ResourceLoader.load_threaded_request(path_for(selected))==OK:
		pending = selected
	else:
		failed = true
		playing = false
		ui.game.music.audition(false)

func _process(_delta: float) -> void:
	if pending>=0:
		var path: String = path_for(pending)
		var state := ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		var track = ResourceLoader.load_threaded_get(path)
		var old := pending
		pending = -1
		if not active:
			set_process(false)
			return
		if old!=selected:
			request()
			return
		motif = track as AmbienceMotif
		voice.stream = motif.stream if motif else track as AudioStream
		if not voice.stream:
			failed = true
			playing = false
			ui.game.music.audition(false)
			return
		# Keep the campaign's shared resource looping. Auditions end once.
		if voice.stream is AudioStreamOggVorbis:
			var copy := voice.stream.duplicate() as AudioStreamOggVorbis
			copy.loop = false
			voice.stream = copy
		var duration := voice.stream.get_length()
		if ended: cursor = duration
		elif cursor>=duration: cursor = 0.0
		if playing:
			voice.volume_db = ui.game.music.preview_gain()
			voice.play(cursor)
		ui.queue_redraw()
	if active and playing:
		voice.volume_db = ui.game.music.preview_gain()
		if voice.playing: cursor = voice.get_playback_position()

func finish_track() -> void:
	if not active or not playing or not voice.stream or voice.playing: return
	cursor = voice.stream.get_length()
	ended = true
	remember()
	ui.queue_redraw()
	ui.guide.command_index = 0
	playing = false
	ui.game.music.audition(false)

func control(action: String) -> void:
	sync()
	if not active: return
	if action in ["music_prev","music_next"]:
		ui.guide.turn(-1 if action=="music_prev" else 1)
		sync()
		return
	if action not in ["music_disc","music_toggle","music_replay"]: return
	drag_id = -2
	if failed:
		failed = false
		request()
		if failed: return
	if action=="music_replay" or ended:
		cursor = 0.0
		ended = false
		playing = true
	elif playing:
		if voice.playing: cursor = voice.get_playback_position()
		voice.stop()
		playing = false
	else:
		playing = true
	remember()
	ui.game.music.audition(playing)
	if playing and voice.stream:
		voice.volume_db = ui.game.music.preview_gain()
		voice.play(cursor)

func seek(fraction: float) -> void:
	if not active or not voice.stream or selected!=ui.guide.page: return
	ui.queue_redraw()
	cursor = clampf(fraction,0.0,0.999)*voice.stream.get_length()
	ended = false
	remember()
	if playing: voice.play(cursor)

func scrub(id: int, x: float, bar: Rect2) -> void:
	if not active or not voice.stream or drag_id not in [-2,id] or bar.size.x<=0: return
	ui.queue_redraw()
	drag_id = id
	preview = clampf((x-bar.position.x)/bar.size.x,0,1)

func clock(seconds: float) -> String:
	return "%02d:%02d"%[floori(int(seconds)/60.0),int(seconds)%60]

func draw(g) -> void:
	var page: int = g.guide.page
	var left: float = 64-g.rail_extra
	var tint := Color(Press.COLORS[page])
	var length := voice.stream.get_length() if voice.stream and page==selected else 0.0
	var pos := (preview*length if drag_id!=-2 else cursor) if length>0 else 0.0
	var phase := 0.0 if SettingsManager.reduced_motion else pos*0.88
	for i in TRACKS.size():
		var r := Rect2(left,139+i*61,414-left,58)
		var action := "entry"+str(i)
		var ink := Color(Press.COLORS[i]).lightened(0.35)
		if page==i or g.hot==action:
			preload("res://scripts/ui/fold_print.gd").leaf(g,r,Ink.NIGHT.lerp(ink,0.21),ink,page==i)
		var at := r.position+Vector2(20,39)
		Ink.text(g,at,"%02d"%(i+1),16,ink,true,35)
		Ink.text(g,at+Vector2(51,0),NAMES[i],21,Ink.PAPER,true,r.size.x-120)
		for j in 3:
			var h := 7.0+(10+7*sin(phase*18+j*2) if page==i and playing and not SettingsManager.reduced_motion else j*3.0)
			g.draw_rect(Rect2(r.end.x-40+j*7,r.end.y-16-h,4,h),ink)
		g.register(r,action)
	Press.sleeve(g,page,phase,playing,clampf(pos/maxf(length,1),0,1))
	g.register(Rect2(463,158,315,305),"music_disc")
	Ink.text(g,Vector2(803,277),NAMES[page],33,Ink.NIGHT,true,370)
	var detail := "%d BPM    /    %s"%[roundi(motif.bpm),clock(length)] if motif and length>0 else ("载入失败" if failed else "…")
	Ink.text(g,Vector2(803,327),detail,21,Stock.COBALT,true,351)
	Paper.link(g,Rect2(796,351,354 if ended else 205,75),"暂停试听" if playing else ("重播" if ended else ("继续试听" if cursor>0 else "播放试听")),"music_toggle",tint.lightened(0.38),true)
	if not ended: Paper.link(g,Rect2(1010,351,140,75),"重播","music_replay",Stock.COBALT)
	var bar := Rect2(490,468,663,63)
	preload("res://scripts/ui/fold_meter.gd").draw(g,Vector2(bar.position.x,494),bar.size.x,pos/maxf(length,1),Stock.VERMILION,Ink.NIGHT,1.18,0,drag_id!=-2)
	Ink.text(g,Vector2(1069,529),clock(length),18,Ink.NIGHT,true,84,HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.text(g,Vector2(490,529),clock(pos),18,Ink.NIGHT,true,122)
	g.register(bar,"music_seek")
	Paper.link(g,Rect2(450,593,222,74),"上一曲","music_prev")
	Ink.center(g,Vector2(824,629),"%02d  /  %02d"%[page+1,TRACKS.size()],21)
	Paper.link(g,Rect2(977,593,222,74),"下一曲","music_next")
