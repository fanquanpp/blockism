extends Node2D
## The interface layer runs while paused. Observe only the final state of each
## frame so rapid input replaces a fold without delaying or queuing actions.
const STYLE = preload("res://data/ui/presentation.tres")
var arrival := -1
var vertical := false
var game: Main
var screen := "title"
var page: Variant
var subpage: Variant
var initialized := false
var actor := -1
var effect := ""
var progress := 1.0
var duration := 0.0
var origin := 0.5
var reverse := false

func _process(dt: float) -> void:
	var ui = game.overlay
	var next: String = ui.screen
	var detail: Variant
	var panel: Variant
	match next:
		"play":
			if game.duet.active: detail = Vector2i(game.duet.index,int(game.duet.finished))
		"title": detail = Vector2i(Ui.Lang.language,ui.cover_act)
		"chapter":
			var ch := game.chapter
			detail = [ch.mode,ch.log_view,ch.flip,ch.page,ch.puzzle.id,ch.shelf,ch.puzzle.done]
		"assist": detail = game.helpers.report
		"gallery":
			detail = ui.gallery.current_act
			panel = [ui.gallery.clean,ui.gallery.preview_hour,ui.gallery.frozen]
		"settings":
			detail = Vector2i(ui.prefs.group,ui.prefs.key_page)
			panel = [ui.prefs.key_capture,ui.prefs.swap_with,ui.prefs.confirm>0,Ui.Lang.language]
		"book":
			detail = Vector2i(ui.guide.tab,ui.guide.page)
			if ui.guide.tab==3:
				panel = [ui.collection.sky.duplicate(),ui.collection.choices.duplicate()]
		"expedition":
			detail = game.expedition.phase
			var book = game.expedition.book
			panel = [book.pending,book.prompt,book.team]
		"atlas","travel":
			var map = ui.travel
			detail = Vector2i(map.page,map.cursor if map.detail else -1)
			panel = Vector2i(int(map.shafts)+2*int(ui.room_view)+4*int(map.blueprint),game.wells.selected if map.shafts else -1)
		"leave": detail = ui.discard_warning
		"layout": detail = ui.deck.selected
	var p := game.roster.leader() if next=="play" else null
	var id := p.index if p else -1
	if (not initialized and next=="title") or SettingsManager.reduced_motion or ui.wheel.visible:
		if progress<1:
			progress = 1.0
			queue_redraw()
	elif p and arrival!=game.arrival and screen not in ["title","expedition","ending"]:
		reverse = game.returning
		vertical = game.wells.inside
		if game.crossed_seam:
			begin("seam",STYLE.seam)
		else:
			begin("travel",STYLE.travel)
	elif next!=screen:
		reverse = next in ["title","play"] or (next=="pause" and screen!="play") or screen in ["gallery","leave","layout","pad_layout","help"] or (screen=="book" and next in ["atlas","travel"])
		if p and screen in ["title","expedition","ending"]:
			origin = clampf(game.camera.unproject_position(p.global_position).x / maxf(get_viewport_rect().size.x,1),0.16,0.84)
			begin("start",STYLE.opening)
		else:
			begin("turn",STYLE.menu*(0.84 if next=="play" else 1.0))
	elif id!=actor and p:
		begin("swap",STYLE.swap)
	elif page!=detail or panel!=subpage:
		reverse = false
		if panel is Vector2i and subpage is Vector2i and panel!=subpage:
			reverse = panel<subpage
		elif page is Vector2i and detail is Vector2i:
			reverse = detail<page
		elif next=="chapter" and page is Array:
			reverse = detail[3]<page[3] or (page[2] and not detail[2]) or detail[0]=="menu"
		elif page is int and detail is int:
			reverse = detail<page
		elif next=="expedition":
			reverse = detail=="home" or (detail=="network" and page!="home")
		if next=="play": begin("travel",STYLE.travel)
		else: begin("tab",STYLE.page)
	elif progress<1:
		progress = minf(1,progress+minf(dt,0.08)/duration)
		queue_redraw()
	# Modulate the incoming sheet without moving its touch targets.
	var amount := 0.0
	if progress<1 and next not in ["play","layout"]:
		amount = (0.32 if effect=="turn" else 0.16)*(1-smoothstep(0.0,0.91,progress))
	var tint := Color.WHITE.lerp(Color("242838"),amount)
	if ui.modulate!=tint: ui.modulate = tint
	initialized = true
	subpage = panel
	arrival = game.arrival
	screen = next
	page = detail
	actor = id

func begin(kind: String, seconds: float) -> void:
	effect = kind
	duration = seconds
	progress = 0.0
	queue_redraw()

func _draw() -> void:
	if progress>=1 or SettingsManager.reduced_motion or game.overlay.screen!=screen:
		return
	var area := get_viewport_rect()
	var remaining := 1.0-smoothstep(0,1,progress)
	match effect:
		"start":
			# The split is centred on the actual starting geometry. Keep it
			# visible from the first frame, even on a wide phone display.
			var span := remaining
			draw_rect(area,Color(Ink.NIGHT,0.22*remaining))
			fold(area.size,origin*span,false,game.paper.accent,remaining)
			fold(area.size,(1-origin)*span,true,Ink.PAPER,remaining)
		"seam":
			# An edge turning out of view leaves the route itself unobstructed.
			fold(area.size,0.075*remaining,reverse,game.paper.accent,remaining*0.75)
		"travel":
			var reach := area.size.y*0.28*remaining
			if reach<0.5:
				return
			draw_rect(area,Color(Ink.NIGHT,0.24*remaining))
			for side in 2:
				if side==1:
					draw_set_transform(area.size,PI)
				var edge := reach*(1.0 if vertical==(side==0) else 0.55)
				var w := area.size.x
				PrintArt.face(self,[0,0,w,0,w,edge*0.33,w*0.42,edge,0,edge*0.62],Color(Ink.NIGHT,0.92*remaining))
				PrintArt.face(self,[0,edge*0.62,w*0.42,edge,w*0.29,edge*0.52],Color(game.paper.accent,0.55*remaining))
				PrintArt.face(self,[w*0.42,edge,w,edge*0.33,w*0.73,edge*0.39],Color(Ink.PAPER,0.32*remaining))
			draw_set_transform(Vector2.ZERO)
		"turn","tab":
			var tab := effect=="tab"
			var tint := Ink.MINT if screen in ["book","chapter","help","gallery","travel","atlas"] else Ink.BLUE
			if screen in ["travel","atlas"]:
				tint = Color(game.overlay.travel.City.COLORS[game.overlay.travel.page])
			if screen!="play":
				pleat(area.size,tint,tab)
			elif remaining>0.002:
				fold(area.size,0.11*remaining,reverse,tint,remaining*0.68)
		"swap":
			var p := game.roster.leader()
			if p and not p.dying and p.index==actor:
				var center: Vector2 = game.paper.screen(p.get_global_transform_interpolated().origin)
				center.y -= (p.def.height_units()*game.paper.scale_px*0.5+15)*p.gravity_dir
				var radius: float = (0.46+0.56*(1.0-remaining))*game.paper.scale_px
				var tint := Color(p.def.color.lightened(0.22),remaining*0.7)
				for j in 4:
					var angle := j*PI/2+progress*0.6
					var a := center+Vector2.from_angle(angle)*radius
					var b := center+Vector2.from_angle(angle+0.42)*radius
					var c := center+Vector2.from_angle(angle+0.26)*(radius+6)
					draw_colored_polygon(PackedVector2Array([a,b,c]),tint)
				for dir in [-1,1]:
					var tip := center+Vector2(dir*(10+22*remaining),0)
					var end := tip+Vector2(dir*10,0)
					draw_colored_polygon(PackedVector2Array([tip,end+Vector2.UP*6,end+Vector2.DOWN*6]),Color(p.def.color.lightened(0.35),remaining))
					draw_line(tip,end+Vector2.UP*6,Color(Ink.PAPER,remaining),2,true)

func fold(size: Vector2, portion: float, right: bool, dye: Color, alpha: float) -> void:
	if portion<0.001:
		return
	var width := size.x*portion
	var bottom := Vector2.DOWN*size.y
	var a := Vector2(width,0)
	var b := bottom+Vector2(width*0.68,0)
	var crease := (a+b)*0.5-Vector2(width*0.25,0)
	if right:
		draw_set_transform(size,PI)
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,a,b,bottom]),Color(Ink.NIGHT,0.94*alpha))
	draw_colored_polygon(PackedVector2Array([a,b,crease]),Color(dye,0.23*alpha))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,a,crease]),Color(dye,0.06*alpha))
	draw_line(a,b,Color(dye,0.92*alpha),3,true)
	draw_set_transform(Vector2.ZERO)


# A translucent ridge travels over the new page. Keep text visible while
# the stacked edges retract, even if the player turns another page midway.
func pleat(size: Vector2, tint: Color, tab: bool) -> void:
	if reverse: draw_set_transform(size,PI)
	var t := smoothstep(0.0,1.0,progress)
	var dx := size.x*(0.16 if tab else 0.23)
	var x := lerpf(-dx*1.6,size.x+dx*1.6,t)
	var a := Vector2(x+dx*0.44,0)
	var b := Vector2(x-dx*0.44,size.y)
	var w := Vector2(dx,0)
	var weight := 0.085 if tab else 0.14
	var clear := Color(Ink.PAPER,0)
	var shine := Color(Ink.PAPER,weight)
	var shade := Color(Ink.NIGHT,weight*1.45)
	draw_polygon([a-w,a,b,b-w],[clear,shine,shine,clear])
	draw_polygon([a,a+w,b+w,b],[shade,Color(shade,0),Color(shade,0),shade])
	for i in 3:
		var rest := 1.0-smoothstep(i*0.09,0.80+i*0.1,progress)
		if rest<0.01: continue
		var reach := size.y*rest*(0.19 if tab else 0.32)*(1-i*0.24)
		var side := Vector2(reach*1.35,0)
		var foot := Vector2(0,reach)
		var tip := Vector2(0.54,0.41+0.16*rest)*reach
		var ink: Color = [tint,Ink.PAPER,Ink.NIGHT][i]
		draw_colored_polygon([Vector2.ZERO,side,tip],Color(ink,0.68*rest))
		draw_colored_polygon([Vector2.ZERO,tip,foot],Color(ink.darkened(0.48),0.83*rest))
	draw_set_transform(Vector2.ZERO)
