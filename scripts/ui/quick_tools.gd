extends RefCounted
const Paper = preload("res://scripts/art/paper_city.gd")
const Stock = preload("res://scripts/art/story_print.gd")
const LABELS := {"atlas":"纸城地图","travel":"快速到达","book":"旅程图鉴","music":"音乐图鉴","assist":"同行工具","help":"操作指南"}
var source := "play"

func available(g: Main) -> bool:
	return g.running and not g.duet.active and not g.expedition.active and not g.chapter.active

func entries(g: Main) -> Array:
	var result := ["atlas","book","music","help"]
	if g.session.can_travel(g): result.insert(1,"travel")
	if g.helpers.available(): result.insert(result.size()-1,"assist")
	return result

func open(ui) -> void:
	if ui.screen not in ["play","pause"] or not available(ui.game): return
	source = ui.screen
	ui.open("quick")

func choose(ui,action: String) -> void:
	if action not in entries(ui.game): return
	match action:
		"music":
			ui.open("book")
			ui.guide.choose(4)
		"atlas": ui.travel.begin(ui,true)
		"travel": ui.travel.begin(ui)
		"assist": ui.open("assist")
		_: ui.open(action)

func key(ui,code: int) -> void:
	var list := entries(ui.game)
	match code:
		KEY_LEFT,KEY_A: ui.aim(posmod(ui.focus-1,list.size()))
		KEY_RIGHT,KEY_D,KEY_TAB: ui.aim(posmod(ui.focus+1,list.size()))
		KEY_UP,KEY_DOWN,KEY_W,KEY_S: ui.aim(posmod(ui.focus+list.size()/2,list.size()))
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: choose(ui,list[ui.focus])

func hud(ui) -> void:
	var v: Rect2 = ui.bounds
	for i in 4:
		var at := Vector2(v.end.x-391-i*74,v.position.y+56)
		if ui.touch() and not ui.deck.clear_space("quick",at): continue
		var box := Rect2(at-Vector2(32,32),Vector2(64,64))
		ui.facet(box,Color("202735ee"),ui.hot=="quick")
		for j in 3:
			var p := at+Vector2(0,(j-1)*10)
			ui.draw_colored_polygon([p+Vector2(-17,-5),p+Vector2(0,1),p+Vector2(17,-5),p+Vector2(0,8)],Ink.MINT if j==1 else Ink.PAPER)
		ui.register(box,"quick")
		return

func draw(ui) -> void:
	ui.draw_rect(Rect2(-1400,-900,4200,2600),Color("0f1321bd"))
	Stock.sheet(ui,Rect2(175,153,930,419),Ink.MINT,42)
	Ink.text(ui,Vector2(222,225),"快捷工具",33,Ink.NIGHT,true,380)
	Ink.text(ui,Vector2(225,256),"BLOCKISM     /     INDEX",15,Stock.COBALT,true,342)
	Paper.link(ui,Rect2(866,183,176,73),"返回","back")
	var list := entries(ui.game)
	var columns := list.size()/2
	for i in list.size():
		var label: String = list[i]
		var gap := 840.0/columns
		var r := Rect2(219+(i%columns)*gap,291+(i/columns)*112,gap-12,96)
		var ink := Color(Paper.COLORS[i]).lightened(0.28)
		Paper.link(ui,r,LABELS[label],label,ink,i==ui.focus)
