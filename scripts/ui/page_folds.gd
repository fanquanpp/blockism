extends Node2D
## The interface layer runs while paused. Observe only the final state of each
## frame so rapid input replaces a fold without delaying or queuing actions.
const STYLE = preload("res://data/ui/presentation.tres")
var arrival := -1
var vertical := false
var game: Main
var screen := "title"
var page: Variant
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
	match next:
		"chapter": detail = [game.chapter.mode,game.chapter.log_view,game.chapter.flip,game.chapter.page,game.chapter.puzzle.id]
		"gallery": detail = ui.gallery.current_act
		"help": detail = ui.guide.page
		"settings": detail = Vector2i(ui.prefs.group,ui.prefs.key_page)
		"book": detail = Vector2i(ui.guide.tab,ui.guide.page)
		"expedition": detail = game.expedition.phase
		"atlas","travel": detail = [ui.travel.page,ui.travel.detail,ui.travel.shafts,int(ui.room_view)+2*int(ui.travel.blueprint)]
	var p := game.roster.leader() if next=="play" else null
	var id := p.index if p else -1
	if SettingsManager.reduced_motion or ui.wheel.visible:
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
		reverse = next=="title" or next=="pause" and screen!="play"
		if p and screen in ["title","expedition","ending"]:
			origin = clampf(game.camera.unproject_position(p.global_position).x / maxf(get_viewport_rect().size.x,1),0.16,0.84)
			begin("start",STYLE.opening)
		else:
			begin("turn",STYLE.menu*(0.68 if next=="play" else 1.0))
	elif id!=actor and p:
		begin("swap",STYLE.swap)
	elif page!=detail:
		reverse = false
		if page is Vector2i and detail is Vector2i:
			reverse = detail<page
		elif page is Array and detail is Array and page[0]==detail[0]:
			reverse = detail[3]<page[3] or (page[2] and not detail[2])
		elif page is int and detail is int:
			reverse = detail<page
		begin("tab",STYLE.page)
	elif progress<1:
		progress = minf(1,progress+dt/duration)
		queue_redraw()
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
			var span := remaining*remaining
			draw_rect(area,Color(Ink.NIGHT,0.22*remaining))
			fold(area.size,origin*span,false,game.paper.accent,remaining)
			fold(area.size,(1-origin)*span,true,Ink.PAPER,remaining)
		"seam":
			# An edge turning out of view leaves the route itself unobstructed.
			fold(area.size,0.075*remaining,reverse,game.paper.accent,remaining*0.75)
		"travel":
			var reach := area.size.y*0.28*remaining*remaining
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
			# A staggered fan opens at the margin. No stroke crosses the reading area.
			var tab := effect=="tab"
			var tint := Ink.MINT if screen in ["book","chapter","help","gallery","travel"] else Ink.BLUE
			if not tab: draw_rect(area,Color(Ink.NIGHT,0.14*remaining))
			var radius := minf(area.size.x,area.size.y)*(0.14 if tab else 0.29)
			for i in 3:
				var f := 1.0-smoothstep(i*0.075,0.84+i*0.08,progress)
				if f<0.002: continue
				var length := radius*f*(1-i*0.24)
				var ink: Color = [tint,Ink.PAPER,PrintArt.RED][i]
				draw_set_transform(area.size if not reverse else Vector2.ZERO,PI if not reverse else 0.0)
				var a := Vector2(length*1.42,0)
				var b := Vector2(0,length*1.12)
				var tip := Vector2(length*0.38,length*(0.30+0.25*f))
				draw_colored_polygon(PackedVector2Array([Vector2.ZERO,a,tip,b]),Color(ink,0.58*f))
				draw_colored_polygon(PackedVector2Array([Vector2.ZERO,tip,b]),Color(Ink.NIGHT,0.35*f))
			draw_set_transform(Vector2.ZERO)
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
