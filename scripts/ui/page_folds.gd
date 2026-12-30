extends Node2D
## Only root destinations and discontinuous world travel own the full viewport.
## Sample the committed destination once, after synchronous route changes.
const STYLE = preload("res://data/ui/presentation.tres")
var game: Main
var screen := "title"
var room := ""
var phase := ""
var arrival := -1
var actor := -1
var running := false
var effect := ""
var progress := 1.0
var duration := 0.0
var reverse := false
var memory := preload("res://scripts/ui/page_memory.gd").new()
var skipping := false

func _ready() -> void:
	memory.show_behind_parent = true
	add_child(memory)
	game.overlay.navigation.interacted.connect(cancel)

func cancel() -> void:
	game.overlay.navigation.revealing_root = false
	if memory.visible or memory.capture: memory.release()
	if progress>=1: return
	progress = 1.0
	effect = ""
	queue_redraw()

func _process(dt: float) -> void:
	var ui = game.overlay
	var next: String = ui.screen
	var section: String = game.expedition.phase if next=="expedition" else ""
	var p := game.roster.leader() if next=="play" else null
	var id := p.index if p else -1
	var skip: bool = next=="title" and ui.opening.skip_time>=0
	var changed := next!=screen
	var arrived := game.arrival!=arrival
	var world_changed := game.session.room_key!=room
	var live: bool = game.duet.active or game.expedition.in_race
	if SettingsManager.reduced_motion or ui.wheel.visible:
		cancel()
	elif next=="play" and (arrived or changed) and live:
		cancel()
	elif next=="play" and p and (not running or screen in ["title","ending"] or (screen=="expedition" and world_changed)):
		begin("start",STYLE.opening,false)
	elif next=="play" and arrived and world_changed and not game.crossed_seam:
		begin("travel",STYLE.travel,game.returning)
	elif changed:
		if ui.navigation.major_transition(screen,next,phase,section,running and not game.running):
			begin("turn",STYLE.menu,next=="title")
		else:
			cancel()
	elif skip and not skipping:
		cancel()
		memory.remember(0.23)
	elif section!=phase or id!=actor or arrived:
		cancel()
	elif progress<1:
		progress = minf(1,progress+minf(dt/duration,0.095))
		if progress>=1:
			game.overlay.navigation.revealing_root = false
			effect = ""
		queue_redraw()
	skipping = skip
	running = game.running
	arrival = game.arrival
	room = game.session.room_key
	screen = next
	phase = section
	actor = id

func begin(kind: String, seconds: float, backwards: bool) -> void:
	cancel()
	game.overlay.navigation.revealing_root = kind=="turn"
	effect = kind
	reverse = backwards
	duration = maxf(0.05,seconds)
	memory.remember(duration*0.45)
	progress = 0.0
	queue_redraw()

func _draw() -> void:
	if progress>=1 or SettingsManager.reduced_motion or game.overlay.screen!=screen: return
	var tint: Color = game.paper.accent if screen=="play" else Ink.MINT
	if screen=="book": tint = Color(game.overlay.guide.SWATCHES[game.overlay.guide.tab])
	if screen=="expedition": tint = Ink.GOLD if phase=="studio" else Ink.MINT
	unfold(get_viewport_rect().size,tint)

# One continuous sheet, a lit return edge and a cast shadow. The trailing
# edge only lifts after the leading edge has passed the far corner.
func unfold(size: Vector2, dye: Color) -> void:
	var t := progress
	var h := size.y+4.0
	var bias := size.y*0.155
	var span := size.x+2*bias
	var front := -bias+span*smoothstep(0,0.465,t)
	var tail := -bias+span*smoothstep(0.535,1,t)
	var width := front-tail
	if width<0.2: return
	if reverse: draw_set_transform(Vector2(size.x,0),0,Vector2(-1,1))
	var a := Vector2(tail+bias*0.5,-2)
	var b := a+Vector2(width,0)
	var d := a+Vector2(-bias,h)
	var c := d+Vector2(width,0)
	var stock := Color("202636").lerp(dye.darkened(0.73),0.24)
	var lift := sin(PI*t)
	var curl := minf(width*0.45,size.y*(0.10+0.18*lift))
	var ridge := b-Vector2(curl*0.64,0)
	var foot := c-Vector2(curl,0)
	var shade := Vector2(curl*0.42,0)
	draw_polygon([b,b+shade,c+shade,c],[Color(Ink.NIGHT,0.65),Color(Ink.NIGHT,0),Color(Ink.NIGHT,0),Color(Ink.NIGHT,0.65)])
	draw_colored_polygon([a,b,c,d],stock)
	draw_polygon([a,ridge,foot,d],[stock.darkened(0.24),stock.lightened(0.045),stock,stock.darkened(0.12)])
	draw_polygon([ridge,b,c,foot],[stock.darkened(0.55),dye.darkened(0.47),dye.darkened(0.53),stock.darkened(0.42)])
	draw_colored_polygon([a,b,c,d],Color(1,1,1,0.072),[Vector2.ZERO,Vector2(width/h,0),Vector2(width/h,1),Vector2.DOWN],preload("res://assets/ink/rag_stock.png"))
	draw_line(ridge,foot,Color(Ink.PAPER,0.5),1.6,true)
	draw_line(b,c,Color(Ink.PAPER,0.9),3.0,true)
	draw_line(a,d,Color(PrintArt.RED,0.92),5.0,true)
	draw_set_transform(Vector2.ZERO)
	var alpha := smoothstep(0.34,0.49,t)*(1-smoothstep(0.54,0.69,t))
	if alpha>0 and size.x>450:
		var font_size := clampi(roundi(size.y*0.041),18,52)
		var title := "B L O C K I S M"
		var w := Ui.TITLE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		draw_string(Ui.TITLE,(size*0.5+Vector2(-w/2,font_size*0.34)).round(),title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(Ink.PAPER,alpha))
