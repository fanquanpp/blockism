extends RefCounted
## Short, save-specific first encounters. A second look is always available via the book.
const STYLE = preload("res://data/ui/presentation.tres")
var focus: CityPiece
var page := -1
var life := 0.0
var duration := 0.0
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
	if not g.section or not g.settings.option("notes") or g.wells.port>=0:
		clear()
		return
	var player := g.roster.leader()
	if not player or player.dying or player.armed or player.silence>0 or (g.index==32 and not g.wells.inside and not g.devices.caught):
		clear()
		return
	var direction := signf(player.velocity.x) if absf(player.velocity.x)>0.45 else (-1.0 if g.returning else 1.0)
	if focus and (focus.get_parent()!=g.section or superseded(g,focus) or distance_to_piece(focus,player)>8.0):
		clear()
	delay -= dt
	life -= dt
	if focus and life>0:
		if g.session.journey and duration-life>=minf(1.3,duration*0.5) and not g.settings.cfg.has_section_key("learned",focus.kind):
			g.settings.cfg.set_value("learned",focus.kind,true)
		return
	if focus:
		last=focus
		focus=null
		delay=0.44
	if delay>0 or g.clock<0.35:
		return
	var score := 100.0
	for part in g.section.pieces:
		if not STYLE.tips.has(part.kind) or superseded(g,part) or (part.kind=="floor" and part.position.y>4.0):
			continue
		var gap := part.global_position.x-player.position.x
		if direction<0:
			gap = -gap-part.width
		var dy := vertical_gap(part,player)
		if dy>3.2:
			continue
		if part.kind=="rope" and player.index==5 and not part.lit:
			gap = maxf(0,gap-4.5) if gap>0 else gap
		if gap>7.4 or gap+part.width< -0.5:
			continue
		var known := g.settings.cfg.has_section_key("learned",part.kind)
		if known and (g.still<2.2 or last==part or gap>3 or part.lit or part.kind in ["floor","thin","mark"]):
			continue
		var cost := dy*0.85+absf(maxf(gap,0.0)-2.8)+(7 if known else 0)+(5 if part.kind in ["floor","thin"] else 0)
		if cost<score:
			score=cost
			focus=part
	if focus:
		duration = maxf(STYLE.tip_seconds,STYLE.reading_time(Ui.Lang.text(STYLE.tips[focus.kind]),1.0))*g.settings.option("reading")
		life = duration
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

func vertical_gap(part: CityPiece, player: Player) -> float:
	var top := part.global_position.y
	var foot := player.position.y
	if part.kind in ["wall","door"]:
		return absf(foot-clampf(foot,top-part.height,top))
	return absf(foot-top)

func distance_to_piece(part: CityPiece, player: Player) -> float:
	var left := part.global_position.x
	var dx := player.position.x-clampf(player.position.x,left,left+part.width)
	return Vector2(dx,vertical_gap(part,player)).length()

func draw(ui, bounds: Rect2, band: Rect2, bottom: float) -> void:
	if not focus or page<0:
		return
	var game: Main = ui.game
	var info: String = FieldGuide.ITEMS[page][1]+"   /   "+STYLE.tips[focus.kind]
	var show := 1.0 if SettingsManager.reduced_motion else smoothstep(0,STYLE.fade,minf(duration-life,life))
	var dye := Color(focus.dye(Ink.GOLD),show)
	var anchor := Vector2(band.get_center().x,bottom)
	var r: Rect2 = ui.hint_strip.present(info,anchor,band.size.x,game.settings.option("text_scale"),focus.dye(Ink.GOLD),show,focus.kind,clampf(life/duration,0,1))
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
