extends RefCounted
## The atlas and fast travel share one selection and use journey ranks, never scene order.
const Clock = preload("res://scripts/art/daylight.gd")
const City = preload("res://scripts/art/paper_city.gd")
const Well = preload("res://scripts/world/wells.gd")
const Print = preload("res://scripts/art/story_print.gd")
const POINTS := [Vector2(190,244),Vector2(598,203),Vector2(957,232),Vector2(344,498),Vector2(697,467),Vector2(1084,486)]
const ZOOM := [0.81,0.91,0.82,0.90,0.75,0.87]
const COUNT := 18
var source := "pause"
var page := 0
var cursor := 0
var detail := false
var shafts := false
var blueprint := false
var stops: Array[int] = []
var city_prints := {}
var counts := PackedInt32Array()
var marks := PackedInt32Array()
var since := 0.0
var hover := PackedFloat32Array([0,0,0,0,0,0])
var last_frame := 0.0
var sky_refresh := 0
var daylight := 0.0
var sky_mode := -1

func allowed(g: Main) -> bool:
	return g.session.can_travel(g)

func begin(ui, atlas := false, rank := -1) -> void:
	var g: Main = ui.game
	if not atlas and not allowed(g): return
	source = ui.screen
	refresh(g)
	shafts = false
	blueprint = false
	detail = rank>=0
	ui.room_view = g.expedition.active
	ui.open("atlas" if atlas else "travel")
	since = ui.elapsed
	var street := g.index if g.session.journey else g.settings.checkpoint()
	select(ui,rank if rank>=0 else int(Main.Chapters.data[street].rank))

func refresh(g: Main) -> void:
	stops.clear()
	counts.resize(6)
	marks.resize(6)
	counts.fill(0)
	marks.fill(0)
	for id in Main.itinerary():
		var i := int(Main.Chapters.data[id].rank)
		if g.wells.reached(i):
			stops.append(id)
			counts[floori(i/float(COUNT))]+=1
			if g.settings.cfg.get_value("marks",str(id),false): marks[floori(i/float(COUNT))]+=1

func select(ui, rank: int) -> void:
	cursor = clampi(rank,0,Main.itinerary().size()-1)
	page = floori(cursor/float(COUNT))
	ui.game.wells.selected = floori(cursor/6.0)
	ui.aim(cursor)

func change(ui) -> void:
	ui.reset_targets()
	since=ui.elapsed

func city(ui, n: int, enter: bool) -> void:
	if n<0 or n>=6: return
	var rank := n*COUNT
	if n==page: rank = cursor
	elif ui.game.session.journey and floori(int(Main.Chapters.data[ui.game.index].rank)/float(COUNT))==n: rank = int(Main.Chapters.data[ui.game.index].rank)
	elif counts[n]>0:
		while Main.itinerary()[rank] not in stops: rank+=1
	select(ui,rank)
	if detail or enter:
		detail = enter
		change(ui)
	else:
		ui.hot = ""

func turn(ui, step: int) -> void:
	if ui.room_view or shafts or blueprint: return
	city(ui,posmod(page+step,6),detail)

func back(ui) -> void:
	if blueprint: blueprint = false
	elif ui.room_view and not ui.game.expedition.active: ui.room_view = false
	elif shafts: shafts = false
	elif detail and source!="book": detail = false
	else:
		ui.open(source)
		return
	change(ui)

func go(ui) -> void:
	var g: Main = ui.game
	if blueprint or shafts or ui.room_view or not detail or not allowed(g) or source=="book": return
	var dest := Main.itinerary()[cursor]
	if dest not in stops or not g.wells.reached(cursor): return
	if dest!=g.index or source=="ending":
		g.enter(dest,false)
		Sfx.play("paper")
	ui.open("play")

func trigger(ui,action: String) -> void:
	match action:
		"back","travel_back": back(ui)
		"travel_go": go(ui)
		"city_open": city(ui,page,true)
		"travel_prev": turn(ui,-1)
		"travel_next": turn(ui,1)
		"blueprint":
			if detail and Main.itinerary()[cursor] in stops:
				blueprint = true
				change(ui)
		"shafts":
			ui.room_view = false
			shafts = true
			ui.game.wells.selected = floori(cursor/6.0)
			change(ui)
		"locate":
			var street: int = ui.game.index if ui.game.session.journey else ui.game.settings.checkpoint()
			select(ui,int(Main.Chapters.data[street].rank))
			ui.game.wells.selected = ui.game.wells.district()
			ui.room_view = false
		"room":
			if not ui.game.expedition.active:
				ui.room_view = not ui.room_view
				change(ui)
		"city_art":
			if not detail or source=="book" or shafts or blueprint or ui.room_view: return
			ui.book_from=ui.screen
			ui.open("book")
			if ui.screen=="book":
				ui.guide.index_kind=2
				ui.guide.open_item(ui,page,FieldGuide.Origin.MAP)
		"notes":
			if not detail or Main.itinerary()[cursor] not in stops: return
			if source!="book": ui.book_from = ui.screen
			ui.open("book")
			ui.guide.choose(2)
			ui.guide.pick(cursor)
		_:
			if action.begins_with("city_"): city(ui,action.trim_prefix("city_").to_int(),true)
			elif action.begins_with("stop_"): select(ui,action.trim_prefix("stop_").to_int())
			elif action.begins_with("well_"): ui.game.wells.selected = clampi(action.trim_prefix("well_").to_int(),0,17)

func key(ui,k: int) -> void:
	if blueprint:
		if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F,KEY_TAB]: back(ui)
		return
	if k in [KEY_Y,KEY_M] and detail:
		trigger(ui,"city_art")
		return
	if k==KEY_F and detail and not ui.room_view:
		trigger(ui,"blueprint")
		return
	if k in [KEY_F,KEY_TAB] and source not in ["book","ending"]:
		trigger(ui,"room")
		return
	if k==KEY_R and not ui.game.expedition.active and source not in ["book","ending"]:
		trigger(ui,"locate")
		return
	if ui.room_view:
		if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: back(ui)
		return
	if k in [KEY_Q,KEY_PAGEUP,KEY_E,KEY_PAGEDOWN]:
		turn(ui,-1 if k in [KEY_Q,KEY_PAGEUP] else 1)
		return
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if not detail: city(ui,page,true)
		elif source=="book" or not allowed(ui.game):
			if Main.itinerary()[cursor] in stops: trigger(ui,"notes")
		else: go(ui)
		return
	if k in [KEY_HOME,KEY_END] and not stops.is_empty():
		select(ui,int(Main.Chapters.data[stops[0 if k==KEY_HOME else -1]].rank))
		detail = true
		change(ui)
		return
	if k==KEY_G and source not in ["book","ending"]:
		trigger(ui,"shafts")
		return
	var step := 0
	match k:
		KEY_LEFT,KEY_A: step = -1
		KEY_RIGHT,KEY_D: step = 1
		KEY_UP,KEY_W: step = -6 if detail else -3
		KEY_DOWN,KEY_S: step = 6 if detail else 3
		_: return
	if detail:
		select(ui,page*COUNT+posmod(cursor%COUNT+step,COUNT))
		ui.held.clear()
		ui.widgets.clear()
		ui.queue_redraw()
	else: city(ui,posmod(page+step,6),false)

func art(i: int):
	return model(i,counts[i]==0)

func model(i:int,faded:bool):
	var print_key := i+(6 if faded else 0)
	if not city_prints.has(print_key): city_prints[print_key]=City.new(i,faded)
	return city_prints[print_key]

func draw(ui) -> void:
	if counts.is_empty(): refresh(ui.game)
	if blueprint:
		ui.paper_header("分区图纸","PAPER CITY   /   %03d"%(cursor+1))
		preload("res://scripts/art/room_plan.gd").draw(ui,ui.game,ui.game.illustration(Main.itinerary()[cursor]))
		return
	if ui.room_view or shafts:
		ui.game.well_art.atlas(ui)
		return
	var t: float = ui.elapsed if not SettingsManager.reduced_motion else 0.0
	var now := Time.get_ticks_msec()
	if now>=sky_refresh or sky_mode!=ui.game.settings.option("sky_mode"):
		sky_mode = ui.game.settings.option("sky_mode")
		daylight = Clock.light(Clock.local_hour(sky_mode))
		sky_refresh = now+10000
	var extra := clampf((ui.bounds.size.x/ui.scale.x-1280)*0.5,-20,172)
	var high := clampf((ui.bounds.size.y/ui.scale.y-720)*0.5,-12,96)
	var left := 54-extra
	var right := 1280-left
	var top := 48-high
	var foot := 661+high
	preload("res://scripts/ui/overview.gd").paper(ui,t)
	var tint := Color(City.COLORS[page]).lightened(0.24)
	var title: String = City.NAMES[page] if detail else ("快速到达" if ui.screen=="travel" else "纸城地图")
	Ink.text(ui,Vector2(left,top+26),title,35,Ink.PAPER,true,440)
	Ink.text(ui,Vector2(left,top+52),"BLOCKISM    /    01    +    %02d"%(page+1),15,tint,true,410)
	if source not in ["book","ending"]:
		City.link(ui,Rect2(right-550,top-15,158,62),"房间总览","room",tint)
		City.link(ui,Rect2(right-385,top-15,126,62),"井道图","shafts",tint)
		City.link(ui,Rect2(right-255,top-15,135,62),"定位","locate",tint)
	City.link(ui,Rect2(right-110,top-15,110,62),"返回","travel_back",Ink.PAPER,true)
	if detail and source!="book":
		City.link(ui,Rect2(right-741,top-15,181,62),"悬浮纸城","city_art",tint)
	if not detail:
		var dt := clampf(t-last_frame,0,0.1)
		last_frame = t
		for i in 6:
			var v: Vector2 = POINTS[i]
			v.x += (v.x-640)*extra/620
			v.y += high*(0.52 if i>=3 else -0.48)
			var box := Rect2(v-Vector2(150,96),Vector2(300,220))
			var id := "city_"+str(i)
			var active: bool = page==i or ui.hot==id
			var target := 1.0 if active else 0.0
			hover[i] = target if SettingsManager.reduced_motion else lerpf(hover[i],target,1-exp(-dt*11))
			var appear := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.81,t-since-i*0.044)
			var zoom: float = ZOOM[i]*(0.93+0.07*appear)+0.043*hover[i]
			var drift := 0.0 if SettingsManager.reduced_motion else sin(t*(0.86+i*0.089)+i*1.72)*8
			art(i).draw(ui,v+Vector2(drift*0.42,drift-12+12*(1-appear)),zoom,t,active,daylight)
			var color := Color(City.COLORS[i]).lightened(0.32) if counts[i]>0 else Ink.MUTED
			var tag := v+Vector2(0,111)
			Ink.center(ui,tag,"%02d  "%(i+1)+Ui.Lang.text(City.NAMES[i])+"   %02d/18"%counts[i],20,color if active else Ink.PAPER,true,294)
			if active: ui.draw_line(tag+Vector2(-42,22),tag+Vector2(42,22),color,3,true)
			if ui.game.session.journey and floori(int(Main.Chapters.data[ui.game.index].rank)/float(COUNT))==i:
				Ink.stamp(ui,"mark",v+Vector2(-113,-76),26,Ink.MINT)
			ui.register(box,id)
		Ink.text(ui,Vector2(left,foot+18),"选择纸城，展开分区",20,Ink.MUTED,false,420)
		City.link(ui,Rect2(right-270,foot-26,270,65),"展开纸城","city_open",tint,true)
		return
	var room: CitySection = ui.game.illustration(Main.itinerary()[cursor])
	var seen := Main.itinerary()[cursor] in stops
	var x := left+328
	var w := right-x
	var mid := 260.0-high*0.27
	var lift := 0.0 if SettingsManager.reduced_motion else 18*(1-smoothstep(0,0.74,t-since))
	art(page).draw(ui,Vector2(left+142,mid-8+lift+sin(t*1.28)*7),0.94,t,true,daylight)
	Ink.center(ui,Vector2(left+145,mid+137),"%02d / 18    ·    "%counts[page]+Ui.Lang.text("刻印")+"  %02d"%marks[page],19,Ink.PAPER,true,307)
	for row in 3:
		var y := mid+(row-1)*(95+high*0.25)
		var first := page*18+row*6
		Ink.text(ui,Vector2(x,y+7),Well.NAMES[floori(first/6.0)],20,Ink.PAPER,true,147)
		var gap := (w-210)/5
		var start := Vector2(x+178,y)
		for j in 6:
			var rank := first+j
			var id := Main.itinerary()[rank]
			var at := start+Vector2(gap*j,(1 if j%2==0 else -1)*13)
			var open := id in stops
			if j>0:
				var prev := at+Vector2(-gap,26 if j%2 else -26)
				ui.draw_line(prev,at,Color(tint,0.65 if open and Main.itinerary()[rank-1] in stops else 0.16),2,true)
				if open and Main.itinerary()[rank-1] in stops and not SettingsManager.reduced_motion:
					var f := fposmod(t*0.62-j*0.22+row*0.3,1.0)
					ui.draw_line(prev.lerp(at,f*0.88),prev.lerp(at,f*0.88+0.12),tint,3,true)
		for j in 6:
			var rank := first+j
			var id := Main.itinerary()[rank]
			var at := start+Vector2(gap*j,(1 if j%2==0 else -1)*13)
			var action := "stop_"+str(rank)
			var selected := cursor==rank
			var ink := tint if selected else (Ink.PAPER if id in stops else Color("434856"))
			var pulse := sin(t*3.0)*2 if selected else 0.0
			var a := Vector2(33+pulse,0)
			var b := Vector2(0,27+pulse)
			if selected or ui.hot==action:
				ui.draw_polyline(PackedVector2Array([at-a,at-b,at+a,at+b,at-a]),Color(tint,0.42),9,true)
			ui.draw_colored_polygon(PackedVector2Array([at-a,at-b,at+a,at+b]),ink)
			ui.draw_colored_polygon(PackedVector2Array([at-a,at+b,at+a]),Color(Ink.NIGHT,0.14))
			Ink.center(ui,at,"%03d"%(rank+1),17,Ink.NIGHT if selected or id in stops else Ink.MUTED,true,52)
			if ui.game.settings.cfg.get_value("marks",str(id),false): Ink.stamp(ui,"stamp",at+Vector2(27,-20),18,Ink.GOLD)
			if ui.game.session.street and id==ui.game.index: ui.draw_circle(at+Vector2(0,29),4,Ink.MINT)
			ui.register(Rect2(at-Vector2(39,32),Vector2(78,64)),action)
	var paper := Rect2(left,433-high*0.36,right-left,159+high*1.14)
	Print.sheet(ui,paper,Color(City.COLORS[page]),28)
	var label: String = Main.Chapters.data[Main.itinerary()[cursor]].title if seen else "未抵达"
	Ink.text(ui,paper.position+Vector2(26,49),"%03d    "%(cursor+1)+Ui.Lang.text(label),25,Ink.NIGHT,true,318)
	if seen:
		Ink.text(ui,paper.position+Vector2(26,85),room.landmark,18,Print.COBALT,true,307)
		for i in room.cast.size(): Ink.actor(ui,room.cast[i],paper.position+Vector2(44+i*46,122),34)
		preview(ui,room,Rect2(paper.position+Vector2(370,15),paper.size-Vector2(418,33)))
	else: Ink.center(ui,paper.get_center(),"继续探索，图鉴会记录新的发现。",21,Ink.NIGHT,false,410)
	City.link(ui,Rect2(left,foot-33,152,66),"上一城","travel_prev",tint)
	City.link(ui,Rect2(left+165,foot-33,152,66),"下一城","travel_next",tint)
	if seen:
		ui.register(paper,"blueprint")
		City.link(ui,Rect2(right-711,foot-33,176,66),"分区图纸","blueprint",tint)
		City.link(ui,Rect2(right-522,foot-33,208,66),"沿途手记","notes",tint)
		if allowed(ui.game) and source!="book":
			var same: bool = ui.game.index==Main.itinerary()[cursor] and source!="ending"
			City.link(ui,Rect2(right-300,foot-33,300,66),"继续行走" if same else "传送至入口","travel_go",tint,true)

func preview(ui,room: CitySection,box: Rect2) -> void:
	var scale := minf(box.size.x/room.length,box.size.y/maxf(7,room.upper_limit))
	var origin := box.get_center()+Vector2(-room.length*scale/2,box.size.y*0.42)
	for k in room.pieces:
		var p := origin+Vector2(k.base.x,-k.base.y)*scale
		if not box.has_point(p): continue
		var width := minf(box.end.x-p.x,maxf(3,k.width*scale))
		if k.kind in CityPiece.SOLID:
			var edge := p+Vector2(width,0)
			var color := Print.COBALT if k.kind in ["thin","lift","trace"] else Ink.NIGHT
			ui.draw_line(p,edge,color,4,true)
			ui.draw_colored_polygon(PackedVector2Array([p,edge,p+Vector2(width*0.32,7)]),Color(color,0.55))
		elif k.kind=="mark": Ink.stamp(ui,"mark",p,17,Print.VERMILION)
		else: ui.draw_circle(p,3,Print.VERMILION)
	ui.draw_line(origin,origin+Vector2(room.length*scale,0),Color(Ink.NIGHT,0.16),1)
