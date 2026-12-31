extends RefCounted
## Each journey owns its discoveries and cover. Never copy them with access settings.
const City = preload("res://scripts/art/paper_city.gd")
const Cover = preload("res://scripts/journey/cover.gd")
const SKY_KEYS := ["time","sun","moon"]
const SKY_LABELS := ["主页日夜","日轮样式","月轮样式"]
const SKY_VALUES := [["跟随设置","白天","夜晚"],["日轮","折光","日食"],["弯月","满月","星环"]]
var settings: SettingsManager
var sky := [0,0,0]
var preview := -1
var sample_clock := -1
var next_clock_read := 0

func hour(sample_only := false) -> float:
	var mode: int = preview if sample_only and preview>=0 else sky[0]
	if mode==0: return Cover.Daylight.local_hour(settings.option("sky_mode") if settings else 0)
	return 12.0 if mode==1 else 0.0

const KEYS := ["backdrop","palette","music"]
const LABELS := ["主页背景","主页配色","主页音乐"]
const Press = preload("res://scripts/art/record_press.gd")
const DEFAULTS := ["轮换已解锁背景","跟随背景",Press.NAMES[0]]
var available: Array[int] = [0]
var known := {}
var choices := [-1,-1,-1]
var action := 0
var clip := Control.new()
var card := Node2D.new()
var sample := -1
var pigment := -1

func setup(ui) -> void:
	settings = ui.game.settings
	clip.position = Vector2(396,149)
	clip.size = Vector2(810,286)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	clip.hide()
	ui.add_child(clip)
	clip.add_child(card)
	card.scale = Vector2.ONE*0.635
	card.position = Vector2(-196,-60)
	card.draw.connect(func(): Cover.print_city(card,sample,pigment,hour(true),sky[1],sky[2]))

func refresh(g: Main) -> void:
	available.assign([0])
	known.clear()
	var cfg := g.settings.cfg
	var complete := g.settings.finished()
	sample = -1
	for i in SKY_KEYS.size():
		var saved = cfg.get_value("cover",SKY_KEYS[i],0)
		sky[i] = saved if saved is int and saved in [0,1,2] else 0
	for id in Main.itinerary():
		if not complete and not g.wells.reached(int(Main.Chapters.data[id].rank)) and (cfg.has_section("seen") or id!=g.settings.checkpoint()):
			continue
		var act := PrintArt.act(id)
		if act not in available and (act!=6 or complete):
			available.append(act)
		var room: CitySection = g.streets[id]
		for kind in room.definition.kinds:
			if not known.has(kind):
				known[kind] = room.landmark
	available.sort()
	for i in KEYS.size():
		var value = cfg.get_value("cover",KEYS[i],-1)
		choices[i] = value if value is int and value in available else -1
	if not g.running:
		g.music.set_motif(Main.SCORE[choices[2]] if choices[2]>=0 else "title")

func choose(ui, index: int) -> void:
	var act: int = ui.guide.page
	if ui.screen!="book" or ui.guide.tab!=3 or act not in available or index<0 or index>=KEYS.size()+SKY_KEYS.size():
		return
	action = index+1
	var cfg: ConfigFile = ui.game.settings.cfg
	if index>=3:
		var part := index-3
		sky[part] = (sky[part]+1)%3
		preview = part if part>0 else -1
		cfg.set_value("cover",SKY_KEYS[part],sky[part])
		ui.game.settings.commit()
		card.queue_redraw()
		ui.plate.queue_redraw()
		return
	choices[index] = -1 if choices[index]==act else act
	cfg.set_value("cover",KEYS[index],choices[index])
	ui.game.settings.commit()
	match index:
		0: ui.turn_cover()
		1:
			pigment = choices[1]
			card.queue_redraw()
			ui.plate.queue_redraw()
		2:
			if not ui.game.running: ui.game.music.set_motif(Main.SCORE[act] if choices[2]>=0 else "title")

func update_card(ui) -> void:
	var show: bool = ui.screen=="book" and ui.guide.tab==3 and ui.guide.page<PrintArt.ACT.size()
	clip.visible = show
	if not show:
		return
	# Move the cached print without regenerating the skyline.
	var t: float = 0 if SettingsManager.reduced_motion else ui.elapsed
	card.position = Vector2(-196+13*sin(t*0.39),-60+6*sin(t*0.61))
	var minute := sample_clock
	if Time.get_ticks_msec()>=next_clock_read:
		next_clock_read = Time.get_ticks_msec()+10000
		minute = floori(hour(true)*60)
	if sample!=ui.guide.page or pigment!=choices[1] or sample_clock!=minute:
		sample_clock = minute
		if sample>=0 and sample!=ui.guide.page: preview = -1
		sample = ui.guide.page
		pigment = choices[1]
		card.queue_redraw()

func draw(ui) -> void:
	var page: int = ui.guide.page
	var left: float = 64-ui.rail_extra
	for i in PrintArt.ACT.size():
		var unlocked := i in available
		var at := Vector2(left,150+i*64)
		var box := Rect2(at,Vector2(300+ui.rail_extra,61))
		var tint := Cover.color_for(i) if unlocked else Ink.MUTED
		var active := page==i
		var id := "entry"+str(i)
		if active or ui.hot==id:
			preload("res://scripts/ui/fold_print.gd").leaf(ui,box,Ink.NIGHT.lerp(tint,0.18),tint,active)
		var phase: float = ui.elapsed*0.75+i
		var sun := at+Vector2(39,29)
		if unlocked and not SettingsManager.reduced_motion:
			sun += Vector2(6*cos(phase),4*sin(phase))
			ui.draw_arc(sun,20,phase,phase+3.3,22,Color(tint,0.61),1.4,true)
		ui.draw_circle(sun,16,tint,true,-1,true)
		for j in 5:
			var edge := at+Vector2(8+j*10,52)
			var h := 6+posmod(i*19+j*13,26)
			ui.draw_colored_polygon(PackedVector2Array([edge,edge+Vector2(10,-h),edge+Vector2(16,0)]),tint.darkened(0.4+j*0.09))
		Ink.text(ui,at+Vector2(81,39),PrintArt.ACT[i],22,Ink.PAPER if active else Ink.MUTED,true,box.size.x-133)
		Ink.center(ui,Vector2(box.end.x-24,at.y+30),"%02d"%(i+1),16,tint,true,44)
		ui.register(box,id)
	ui.register(Rect2(clip.position,clip.size),"gallery_card")
	if page not in available and ui.guide.current(ui)!="street_book": action = 0
	City.link(ui,Rect2(392,615,249,66),"全屏欣赏","gallery",Ink.MINT,action==0)
	City.link(ui,Rect2(657,615,255,66),"街景索引","street_book",Ink.GOLD,ui.guide.current(ui)=="street_book")
	if page in available:
		for i in 6:
			var x := 394+(i%3)*274
			var y := 446+(floori(i/3.0))*78
			var r := Rect2(x,y,260,73)
			var id := "apply_"+str(i)
			var on: bool = action==i+1 or ui.hot==id
			var selected: bool = choices[i]==page if i<3 else sky[i-3]!=0
			var color := Ink.GOLD if selected else Ink.MINT
			if on: preload("res://scripts/ui/fold_print.gd").leaf(ui,r,Ink.NIGHT.lerp(color,0.12),color,true)
			ui.draw_line(r.position,r.position+Vector2(260,0),color if on else Color(Ink.PAPER,0.21),2)
			Ink.text(ui,r.position+Vector2(12,26),LABELS[i] if i<3 else SKY_LABELS[i-3],16,Ink.MUTED,false,220)
			var value: String = SKY_VALUES[i-3][sky[i-3]] if i>=3 else (PrintArt.ACT[choices[i]] if choices[i]>=0 else DEFAULTS[i])
			if i==2 and choices[i]>=0: value=Press.NAMES[Press.TRACKS.find(Main.SCORE[choices[i]])]
			Ink.text(ui,r.position+Vector2(12,57),value,21,color if on or selected else Ink.PAPER,true,211)
			Ink.stamp(ui,"play",r.position+Vector2(239,40),16,color)
			ui.register(r,id)
	else:
		Ink.center(ui,Vector2(805,493),"自由欣赏",34,Ink.PAPER,true)
		Ink.center(ui,Vector2(805,549),"在旅程中抵达这一幕后，可设为主页背景。",21,Ink.MUTED,false,650)
	Ink.text(ui,Vector2(left,658),"%02d / %02d"%[available.size(),PrintArt.ACT.size()],23,Ink.GOLD,true)
	Ink.text(ui,Vector2(936,656),"%02d × 7    /    %03d"%[PrintArt.Districts.DISTRICTS.size(),FieldGuide.street_count()],20,Ink.MUTED,true,258)
