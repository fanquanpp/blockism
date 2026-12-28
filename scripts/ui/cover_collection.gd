extends RefCounted
## Each journey owns its discoveries and cover. Never copy them with access settings.
const Cover = preload("res://scripts/journey/cover.gd")
const KEYS := ["backdrop","palette","music"]
const LABELS := ["主页背景","主页配色","主页音乐"]
const DEFAULTS := ["轮换已解锁背景","跟随背景","标题曲"]
var available: Array[int] = [0]
var known := {}
var choices := [-1,-1,-1]
var action := 0
var clip := Control.new()
var card := Node2D.new()
var sample := -1
var pigment := -1

func setup(ui) -> void:
	clip.position = Vector2(511,153)
	clip.size = Vector2(690,216)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	clip.hide()
	ui.add_child(clip)
	clip.add_child(card)
	card.position = Vector2(-580,-205)
	card.draw.connect(func(): Cover.print_city(card,sample,pigment))

func refresh(g: Main) -> void:
	available.assign([0])
	known.clear()
	var cfg := g.settings.cfg
	var complete := g.settings.finished()
	for id in Main.itinerary():
		if not complete and not g.wells.reached(int(Main.Chapters.data[id].rank)) and (cfg.has_section("seen") or id!=g.settings.checkpoint()):
			continue
		var act := PrintArt.act(id)
		if act not in available and (act!=6 or complete):
			available.append(act)
		var room: CitySection = g.city.get_child(id)
		for piece in room.pieces:
			if not known.has(piece.kind):
				known[piece.kind] = room.landmark
	available.sort()
	for i in KEYS.size():
		var value = cfg.get_value("cover",KEYS[i],-1)
		choices[i] = value if value is int and value in available else -1
	if not g.running:
		g.music.set_motif(Main.SCORE[choices[2]] if choices[2]>=0 else "title")

func choose(ui, index: int) -> void:
	var act: int = ui.guide.page
	if ui.screen!="book" or ui.guide.tab!=3 or act not in available or index<0 or index>=KEYS.size():
		return
	action = index+1
	var cfg: ConfigFile = ui.game.settings.cfg
	cfg.set_value("cover",KEYS[index],-1 if choices[index]==act else act)
	ui.game.settings.commit()
	refresh(ui.game)
	ui.turn_cover()
	ui.cover_time = 2.0

func update_card(ui) -> void:
	var show: bool = ui.screen=="book" and ui.guide.tab==3 and ui.guide.page in available
	clip.visible = show
	if not show:
		return
	if sample!=ui.guide.page or pigment!=choices[1]:
		sample = ui.guide.page
		pigment = choices[1]
		card.queue_redraw()

func draw(ui) -> void:
	var page: int = ui.guide.page
	for i in PrintArt.ACT.size():
		var unlocked := i in available
		var box := Rect2(63-ui.rail_extra,151+i*63,402+ui.rail_extra,57)
		var title: String = PrintArt.ACT[i] if unlocked else "未解锁"
		ui.chip(box,"%02d    "%(i+1)+title,"entry"+str(i),page==i)
		ui.draw_rect(Rect2(box.position+Vector2(8,10),Vector2(5,37)),Cover.color_for(i) if unlocked else Ink.MUTED)
	if page in available:
		ui.chip(Rect2(511,383,690,58),"全屏欣赏","gallery",action==0)
		ui.register(Rect2(511,153,690,216),"gallery_card")
		for i in KEYS.size():
			var x := 511+i*234
			var current: int = choices[i]
			var label: String = LABELS[i]
			ui.chip(Rect2(x,461,222,58),label,"apply_"+str(i),action==i+1)
			var value: String = PrintArt.ACT[current] if current>=0 else DEFAULTS[i]
			Ink.center(ui,Vector2(x+111,550),value,17,Ink.GOLD if current==page else Ink.MUTED,true,217)
			if current==page:
				ui.draw_rect(Rect2(x,514,222,5),Ink.GOLD)
	else:
		Ink.center(ui,Vector2(855,335),"未解锁",34,Ink.PAPER,true)
		Ink.center(ui,Vector2(855,395),"继续探索，收集沿途的风景。",21,Ink.MUTED,false,650)
	ui.divider()
	Ink.text(ui,Vector2(63-ui.rail_extra,659),"%02d / %02d"%[available.size(),PrintArt.ACT.size()],22,Ink.GOLD,true)
	Ink.text(ui,Vector2(224-ui.rail_extra,659),"再次选择可恢复默认" if ui.touch() else "左右翻页，上下选择，确认应用。再次选择可恢复默认。",18,Ink.MUTED,false,967)
