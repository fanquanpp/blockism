extends RefCounted
## Short, save-specific first encounters. A second look is always available via the book.
const TIPS := {
	"floor":"沿白边落地，细环会记住安全落点",
	"thin":"从下方穿过，落下时站稳",
	"mark":"触碰金色菱形，解开手记第二行",
	"speed":"谁踩谁加速，蓝色风纹持续到下一段",
	"pad":"踩亮踏板，有色标记需要对应同伴",
	"lift":"先接通回路，再踏上虚线桥",
	"gravity":"让蓝倒转，沿顶面触碰圆环",
	"memory":"暗线可以站立，紫隐没后能看清",
	"keys":"按地砖数字从小到大踩响",
	"pigment":"换成板下标出的同伴再落脚",
	"mover":"看准虚线轨迹，等平台靠近再跳",
	"timed":"金线耗尽会落空，等亮起再跳",
	"ice":"冰面会滑，提前反向刹车",
	"wall":"紫隐没能穿过斜纹墙",
	"door":"门上的标记对应还需点亮的机关",
	"grey":"灰幕内会隐没，踏板不再受力",
	"eye":"离开光束可消除锁定，紫能隐没通过",
	"trace":"用白描边，趁亮起时踩稳固化",
	"veil":"颜色褪去后，沿细白边找落点",
	"water":"蓝在水槽旁用能力，全队一起倒转",
	"rope":"橙连接锚点并站稳，换同伴过桥",
	"swing":"橙系住高桩，荡到上升时松手",
	"knot":"用橙系住牵引扣，把平台拉回来",
	"negative":"紫在框内隐没，再用白为它描边",
	"cinder":"红冲刺点火，橙踩稳续接火线",
	"catch":"让黄站在亮点下方，用头接光",
	"chime":"跳过菱形悬铃，漏掉的可以折返",
	"scale":"把同伴都留在秤台，叠起来也算",
	"stamp":"让指定同伴站在另一人头顶过印",
	"relay":"留一人持续供电，换人走过亮桥",
	"ghost":"让紫隐没，穿过空心菱框",
	"bellows":"踩风箱弹起，空中控制落点",
	"fold":"踏入金门，单人抵达薄荷色出口"
}
var focus: CityPiece
var page := -1
var life := 0.0
var last: CityPiece
var delay := 0.0

func superseded(g: Main, part: CityPiece) -> bool:
	if part.kind=="mark":
		return g.expedition.seals.has(g.index) if g.expedition.active else g.settings.cfg.has_section_key("marks",str(g.index))
	if part.kind=="lift" and not part.enabled:
		for pin in g.section.pieces:
			if pin.kind=="rope" and absf(pin.position.y-part.position.y)<0.05 and absf(pin.midpoint().x-part.global_position.x-part.width)<0.65:
				return true
	return part.kind in ["eye","wall","door","catch"] and part.lit

func tick(g: Main, dt: float) -> void:
	if not g.section or not g.settings.option("notes"):
		clear()
		return
	if focus and (focus.get_parent()!=g.section or superseded(g,focus)):
		clear()
	delay -= dt
	life -= dt
	if focus and life>0:
		if life<=2.15:
			g.settings.cfg.set_value("learned",focus.kind,true)
		return
	if focus:
		last=focus
		focus=null
		delay=0.44
	if delay>0 or g.clock<0.35:
		return
	var player := g.roster.leader()
	if not player or player.dying:
		return
	var score := 100.0
	for part in g.section.pieces:
		if not TIPS.has(part.kind) or superseded(g,part) or (part.kind=="floor" and part.position.y>4.0):
			continue
		var gap := part.global_position.x-player.position.x
		if part.kind=="rope" and player.index==5 and not part.lit:
			gap = maxf(0,gap-4.5) if gap>0 else gap
		if gap>7.4 or gap+part.width< -0.5:
			continue
		var known := g.settings.cfg.has_section_key("learned",part.kind)
		if known and (g.still<2.2 or last==part or gap>3 or part.lit or part.kind in ["floor","thin","mark"]):
			continue
		var cost := absf(maxf(gap,0.0)-2.8)+(7 if known else 0)+(5 if part.kind in ["floor","thin"] else 0)
		if cost<score:
			score=cost
			focus=part
	if focus:
		life=3.45
		for i in FieldGuide.ITEMS.size():
			if FieldGuide.ITEMS[i][0]==focus.kind:
				page=i
				break

func clear() -> void:
	life=0
	delay=0
	focus=null
	last=null
	page=-1

func draw(ui, bounds: Rect2, subtitle: Rect2) -> void:
	if not focus or page<0:
		return
	var game: Main = ui.game
	var head := subtitle.get_center().x
	var y := subtitle.end.y - (76 if game.caption_time>0 or (game.clock<4.6 and not game.section.landmark.is_empty()) else 26)
	var size := roundi(18.0*game.settings.option("text_scale"))
	var info: String = FieldGuide.ITEMS[page][1]+"   /   "+TIPS[focus.kind]
	var w := minf(subtitle.size.x,Ui.BODY.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+99)
	var show := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.27,3.45-life)*smoothstep(0,0.22,life)
	var at := Vector2(head-w/2,y-22+(1-show)*7)
	var dye := Color(Ink.GOLD,show)
	var r := Rect2(at,Vector2(w,44))
	PrintArt.face(ui,[at.x,at.y,r.end.x,at.y,r.end.x,r.end.y-11,r.end.x-11,r.end.y,at.x,r.end.y],Color(Ink.NIGHT,0.95*show))
	ui.draw_line(at,at+Vector2(0,44),dye,3)
	ui.draw_line(at+Vector2(0,44),at+Vector2(w*clampf(life/3.45,0,1),44),dye,1.5)
	Ink.stamp(ui,focus.kind,at+Vector2(24,22),24,dye)
	Ink.center(ui,at+Vector2(w/2+10,22),info,size,Color(Ink.PAPER,show),false,w-79)
	Ink.stamp(ui,"book",at+Vector2(w-22,21),17,Color(Ink.PAPER,0.7*show))
	ui.register(r,"inspect")
	var point: Vector2 = game.paper.screen(focus.midpoint())
	if focus.kind in ["door","wall"]:
		point.y+=game.paper.scale_px*focus.height-90
	elif focus.kind=="eye":
		point.x+=focus.sweep_offset()*game.paper.scale_px
	elif focus.kind in ["ghost","chime","mark","gravity"]:
		point.y-=game.paper.scale_px*focus.height/2
	elif focus.kind=="rope":
		point.y-=33
	elif focus.kind in CityPiece.INLAYS:
		point.y+=game.paper.scale_px*0.2
	if point.distance_to(game.paper.screen(game.roster.leader().position))<32:
		return
	var reach := minf(game.paper.scale_px*focus.width*0.5,96)+9.0
	if focus.kind=="floor":
		point.x=clampf(point.x,bounds.position.x+120,bounds.end.x-120)
	for i in [-1,1]:
		var q := point+Vector2(reach*i,0)
		ui.draw_polyline(PackedVector2Array([q+Vector2(-i*6,-9),q+Vector2(0,-9),q+Vector2(0,9),q+Vector2(-i*6,9)]),dye,2,true)
