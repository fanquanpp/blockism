extends Node2D
## The interface layer runs while paused. Observe only the final state of each
## frame so rapid input replaces a fold without delaying or queuing actions.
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
		"settings": detail = Vector2i(ui.prefs.group,ui.prefs.key_page)
		"book": detail = Vector2i(ui.guide.tab,ui.guide.page)
		"expedition": detail = game.expedition.phase
	var p := game.roster.leader() if next=="play" else null
	var id := p.index if p else -1
	if SettingsManager.reduced_motion:
		if progress<1:
			progress = 1.0
			queue_redraw()
	elif next!=screen:
		reverse = next=="title" or next=="pause" and screen!="play"
		if p and screen in ["title","expedition","ending"]:
			origin = clampf(game.camera.unproject_position(p.global_position).x / maxf(get_viewport_rect().size.x,1),0.16,0.84)
			begin("start",0.34)
		else:
			begin("turn",0.22 if next!="play" else 0.15)
	elif id!=actor and p:
		begin("swap",0.33)
	elif page!=detail:
		begin("tab",0.16)
	elif progress<1:
		progress = minf(1,progress+dt/duration)
		queue_redraw()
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
		"turn":
			draw_rect(area,Color(Ink.NIGHT,0.36*remaining))
			fold(area.size,0.16*remaining,reverse,Ink.GOLD,remaining*0.73)
		"tab":
			var left: Vector2 = game.overlay.to_global(Vector2(63,127))
			var right: Vector2 = game.overlay.to_global(Vector2(1207,127))
			var point := left.lerp(right,1-remaining)
			var tail: Vector2 = point-Vector2(10,0)*game.overlay.scale
			var wing: Vector2 = Vector2(0,5)*game.overlay.scale
			draw_line(left,point,Color(Ink.GOLD,remaining*0.72),2,true)
			draw_colored_polygon(PackedVector2Array([point,tail-wing,tail+wing]),Color(Ink.PAPER,remaining))
		"swap":
			var p := game.roster.leader()
			if p and not p.dying and p.index==actor:
				var center: Vector2 = game.paper.screen(p.get_global_transform_interpolated().origin)
				center.y -= (p.def.height_units()*game.paper.scale_px*0.5+15)*p.gravity_dir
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
