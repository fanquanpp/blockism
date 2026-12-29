extends RefCounted
## Only already visited streets are destinations. A shortcut never unlocks its neighbours.
const COUNT := 12
var stops: Array[int] = []
var cursor := 0
var page := 0
var source := "pause"

func allowed(g: Main) -> bool:
	return g.running and not g.chapter.active and not g.duet.active and not g.expedition.active and not g.wells.inside

func begin(ui) -> void:
	var g: Main = ui.game
	if not allowed(g): return
	stops.clear()
	for id in Main.itinerary():
		if g.wells.reached(int(Main.Chapters.data[id].rank)): stops.append(id)
	if stops.is_empty(): return
	source = "ending" if ui.screen=="ending" else "pause"
	ui.open("travel")
	select(ui,maxi(0,stops.find(g.index)))

func select(ui, at: int) -> void:
	if stops.is_empty(): return
	cursor = clampi(at,0,stops.size()-1)
	if page!=cursor/COUNT:
		ui.widgets.clear()
		ui.held.clear()
	page = cursor/COUNT
	ui.aim(cursor)

func turn(ui, step: int) -> void:
	var count := ceili(float(stops.size())/COUNT)
	if count>1: select(ui,posmod(page+step,count)*COUNT+cursor%COUNT)

func go(ui) -> void:
	var g: Main = ui.game
	if ui.screen!="travel" or not allowed(g) or cursor>=stops.size(): return
	var dest := stops[cursor]
	if not g.wells.reached(int(Main.Chapters.data[dest].rank)): return
	if dest!=g.index or source=="ending":
		g.enter(dest,false)
		Sfx.play("paper")
	ui.open("play")

func key(ui,k: int) -> void:
	match k:
		KEY_LEFT,KEY_A: select(ui,cursor-1)
		KEY_RIGHT,KEY_D: select(ui,cursor+1)
		KEY_UP,KEY_W: select(ui,cursor-4)
		KEY_DOWN,KEY_S: select(ui,cursor+4)
		KEY_HOME: select(ui,0)
		KEY_END: select(ui,stops.size()-1)
		KEY_Q,KEY_PAGEUP: turn(ui,-1)
		KEY_E,KEY_PAGEDOWN: turn(ui,1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: go(ui)

func draw(ui) -> void:
	ui.draw_rect(Rect2(-1600,-900,4800,2700),Color("171c26f9"))
	ui.paper_orbit(Vector2(436,71),64,Ink.MINT)
	var width := minf(1520,ui.bounds.size.x/ui.scale.x-104)
	var left := 640-width/2
	var span := (width+16)/4
	var count := ceili(float(stops.size())/COUNT)
	Ink.text(ui,Vector2(left,93),"快速到达",38,Ink.PAPER,true,width-630)
	ui.chip(Rect2(left+width-168,44,168,68),"返回","travel_back")
	if count>1:
		ui.chip(Rect2(left+width-610,44,140,68),"上一组","travel_prev")
		Ink.center(ui,Vector2(left+width-396,78),"%02d / %02d"%[page+1,count],21,Ink.MINT,true,120)
		ui.chip(Rect2(left+width-324,44,140,68),"下一组","travel_next")
	var current: int = ui.game.index
	for j in COUNT:
		var i := page*COUNT+j
		if i>=stops.size(): break
		var id := stops[i]
		var pos := Vector2(left+(j%4)*span,150+(j/4)*131)
		var r := Rect2(pos,Vector2(span-16,116))
		var active := i==cursor
		var action := "stop_"+str(i)
		ui.facet(r,Ink.PAPER if active else Color("364354" if ui.hot==action else "292f3c"),active)
		var ink := Ink.NIGHT if active else Ink.PAPER
		var accent := PrintArt.RED if active else Ink.MINT
		ui.draw_rect(Rect2(pos,Vector2(6,116)),accent)
		Ink.text(ui,pos+Vector2(23,36),"%03d"%(int(Main.Chapters.data[id].rank)+1),20,accent,true)
		Ink.text(ui,pos+Vector2(23,85),Main.Chapters.data[id].title,24,ink,true,r.size.x-44)
		if id==current: Ink.stamp(ui,"mark",Vector2(r.end.x-36,pos.y+32),30,accent)
		if ui.game.settings.cfg.get_value("marks",str(id),false):
			Ink.stamp(ui,"stamp",Vector2(r.end.x-76,pos.y+32),25,ink)
		ui.register(r,action)
	var dest := stops[cursor]
	var room: CitySection = ui.game.city.get_child(dest)
	var x := left
	for id in room.cast:
		Ink.actor(ui,id,Vector2(x+26,590),36)
		x += 48
	Ink.text(ui,Vector2(left,650),room.landmark,23,Ink.PAPER,true,width-395)
	ui.chip(Rect2(left+width-354,568,354,84),"继续行走" if dest==current and source!="ending" else "传送至入口","travel_go",true)
