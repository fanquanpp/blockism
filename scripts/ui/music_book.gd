extends Node
## Audition the original soundtrack without touching campaign playback or saves.
const Paper = preload("res://scripts/art/paper_city.gd")
const Stock = preload("res://scripts/art/story_print.gd")
const TRACKS := ["title","prologue","act1","act2","act3","act4","act5","act6","relay"]
const NAMES := ["标题曲","序幕主题","第一幕主题","第二幕主题","第三幕主题","第四幕主题","终幕主题","尾声主题","八折共鸣"]
var voice := AudioStreamPlayer.new()
var selected := -1
var pending := -1
var motif: AmbienceMotif
var failed := false
var playing := false
var ui
var active := false

func _ready() -> void:
	ui = get_parent()
	voice.bus = &"Music" if AudioServer.get_bus_index("Music")>=0 else &"Master"
	add_child(voice)
	set_process(false)

func close() -> void:
	if not active: return
	active = false
	playing = false
	voice.stop()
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
		selected = ui.guide.page
		voice.stop()
		voice.stream = null
		motif = null
		failed = false
		if pending<0: request()

func request() -> void:
	if ResourceLoader.load_threaded_request(Ambience.MOTIFS[TRACKS[selected]])==OK:
		pending = selected
	else:
		failed = true
		playing = false
		ui.game.music.audition(false)

func _process(_delta: float) -> void:
	if pending>=0:
		var path: String = Ambience.MOTIFS[TRACKS[pending]]
		var state := ResourceLoader.load_threaded_get_status(path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		var track = ResourceLoader.load_threaded_get(path) if state==ResourceLoader.THREAD_LOAD_LOADED else null
		var old := pending
		pending = -1
		if not active:
			set_process(false)
			return
		if old!=selected:
			request()
			return
		motif = track
		if not motif or not motif.stream:
			failed = true
			playing = false
			ui.game.music.audition(false)
			return
		voice.stream = motif.stream
		if playing: voice.play()
	if active:
		voice.volume_db = ui.game.music.preview_gain()
		if playing and voice.stream and not voice.playing: voice.play()

func control(action: String) -> void:
	sync()
	if not active: return
	if action in ["music_prev","music_next"]:
		ui.guide.turn(-1 if action=="music_prev" else 1)
		sync()
		return
	if failed:
		failed = false
		request()
		if failed: return
	playing = not playing
	ui.game.music.audition(playing)
	if voice.stream:
		if playing and not voice.playing: voice.play()
		voice.stream_paused = not playing

func seek(fraction: float) -> void:
	if not motif or not voice.stream: return
	if not playing: control("music_toggle")
	voice.seek(clampf(fraction,0.0,0.999)*voice.stream.get_length())

func clock(seconds: float) -> String:
	return "%02d:%02d"%[int(seconds)/60,int(seconds)%60]

func draw(g) -> void:
	var page: int = g.guide.page
	var left: float = 64-g.rail_extra
	var tint := Color(Paper.COLORS[page%6])
	var length := voice.stream.get_length() if voice.stream and page==selected else 0.0
	var pos := voice.get_playback_position() if length>0 else 0.0
	var phase := 0.0 if SettingsManager.reduced_motion else pos*0.32
	for i in TRACKS.size():
		var r := Rect2(left,145+i*58,414-left,55)
		var action := "entry"+str(i)
		var ink := Color(Paper.COLORS[i%6]).lightened(0.35)
		if page==i or g.hot==action:
			g.draw_rect(r,Color(ink,0.17))
			g.draw_rect(Rect2(r.position,Vector2(5,55)),ink)
		var at := r.position+Vector2(20,35)
		Ink.text(g,at,"%02d"%(i+1),16,ink,true,35)
		Ink.text(g,at+Vector2(51,0),NAMES[i],21,Ink.PAPER,true,r.size.x-120)
		for j in 3:
			var h := 7.0+(10+7*sin(phase*18+j*2) if page==i and playing else j*3.0)
			g.draw_rect(Rect2(r.end.x-40+j*7,r.end.y-16-h,4,h),ink)
		g.register(r,action)
	var sheet := Rect2(449,148,756,406)
	Stock.sheet(g,sheet,tint,34)
	var hub := Vector2(625,319)
	g.draw_circle(hub,139,Ink.NIGHT,true,-1,true)
	for j in 9:
		g.draw_arc(hub,75+j*7,phase+j,phase+j+5.28,76,Color(Ink.PAPER,0.21),1.3,true)
	for j in 8:
		var dir := Vector2.from_angle(phase+j*PI/4)
		g.draw_colored_polygon([hub,hub+dir*70,hub+dir.rotated(PI/4)*70],tint.darkened((j%3)*0.17))
		g.draw_colored_polygon([hub+dir*88,hub+dir*133,hub+dir.rotated(0.22)*130],Color(tint,0.48))
	g.draw_circle(hub,13,Ink.PAPER)
	g.draw_circle(hub,6,Ink.NIGHT)
	Ink.text(g,Vector2(803,215),"BLOCKISM    /    OST     %02d"%(page+1),17,Stock.VERMILION,true,360)
	Ink.text(g,Vector2(803,277),NAMES[page],33,Ink.NIGHT,true,370)
	var detail := "%d BPM    /    %s"%[roundi(motif.bpm),clock(length)] if motif and length>0 else ("载入失败" if failed else "…")
	Ink.text(g,Vector2(803,327),detail,21,Stock.COBALT,true,351)
	Paper.link(g,Rect2(796,362,326,75),"暂停试听" if playing else "播放试听","music_toggle",tint.lightened(0.38),true)
	var bar := Rect2(490,468,663,63)
	g.draw_rect(Rect2(490,497,663,4),Color(Ink.NIGHT,0.24))
	var x := 663*clampf(pos/maxf(length,1),0,1)
	g.draw_rect(Rect2(490,497,x,4),Ink.NIGHT)
	g.draw_circle(Vector2(490+x,499),8,Stock.VERMILION)
	Ink.text(g,Vector2(490,529),clock(pos),16,Ink.NIGHT,true,122)
	g.register(bar,"music_seek")
	Paper.link(g,Rect2(450,593,222,74),"上一曲","music_prev")
	Ink.center(g,Vector2(824,629),"%02d  /  09"%(page+1),21)
	Paper.link(g,Rect2(977,593,222,74),"下一曲","music_next")
