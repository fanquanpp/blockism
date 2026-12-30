extends ColorRect
## A single unshaded sheet over the canvas with no back buffer copy or time-based noise.
@export_range(0,0.3,0.005) var fibre_weight := 0.115
@onready var game: Main = $"../.."
@onready var ink: ShaderMaterial = material
var previous := -2
var light := PrintArt.PAPER
var previous_quality := -1
var prev_pos := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.set_shader_parameter(&"rag",preload("res://assets/ink/rag_stock.png"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name()=="headless":
		set_process(false)
		hide()

func _process(_dt: float) -> void:
	var quality := int(game.settings.option("quality"))
	var contrast: bool = game.settings.option("contrast")
	# The portrait gallery prints grain beneath the opaque model instead.
	visible = quality>0 and not contrast and game.overlay.portrait==null
	if not visible:
		previous = -2
		return
	if previous_quality!=quality:
		previous_quality = quality
		ink.set_shader_parameter(&"weight",fibre_weight*(1.17 if quality==2 else 1.0))
		ink.set_shader_parameter(&"rich",quality==2)
	var act: int = game.paper.current_act if game.running else -1
	if act!=previous:
		previous = act
		light = PrintArt.PAPER.lerp(Color(PrintArt.TINT[act]),0.67) if act>=0 else Color("ffab73")
		ink.set_shader_parameter(&"sunlight",light)
	var origin := Vector2(0.736,0.44)
	if game.running and game.paper.sky:
		var sun: Vector2 = game.paper.dial.position
		origin = (game.paper.sky.position + sun*game.paper.sky.scale)/size.maxf(1.0)
	if prev_pos!=origin:
		prev_pos = origin
		ink.set_shader_parameter(&"source",origin)
