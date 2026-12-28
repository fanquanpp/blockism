extends ColorRect
## A single unshaded sheet over the canvas with no back buffer copy or time-based noise.
@export_range(0,0.3,0.005) var fibre_weight := 0.115
@export_range(0.5,3.0,0.05) var transition := 1.25
@onready var game: Main = $"../.."
@onready var ink: ShaderMaterial = material
var previous := -2
var age := 100.0
var light := PrintArt.PAPER
var previous_quality := -1
var prev_pos := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name()=="headless":
		set_process(false)
		hide()

func _process(dt: float) -> void:
	var quality := int(game.settings.option("quality"))
	var contrast: bool = game.settings.option("contrast")
	var quiet := SettingsManager.reduced_motion
	visible = quality>0 and not contrast
	if not visible:
		previous = -2
		age = 100
		return
	if previous_quality!=quality:
		previous_quality = quality
		ink.set_shader_parameter(&"weight",fibre_weight*(1.17 if quality==2 else 1.0))
		ink.set_shader_parameter(&"rich",quality==2)
	var act: int = game.paper.current_act if game.running else -1
	if act!=previous:
		age = 0 if previous>=0 and act>=0 and not quiet else 100
		previous = act
		light = PrintArt.PAPER.lerp(Color(PrintArt.TINT[act]),0.67) if act>=0 else Color("ffab73")
		ink.set_shader_parameter(&"sunlight",light)
		ink.set_shader_parameter(&"fold",-1.0)
	var playing: bool = game.running and not get_tree().paused
	var origin := Vector2(0.736,0.44)
	if game.running and game.paper.sky:
		var sun: Vector2 = game.paper.dial.position
		origin = (game.paper.sky.position + sun*game.paper.sky.scale)/size.maxf(1.0)
	if prev_pos!=origin:
		prev_pos = origin
		ink.set_shader_parameter(&"source",origin)
	if quiet:
		if age<transition:
			age = 100
			ink.set_shader_parameter(&"fold",-1.0)
		return
	if playing and age<transition:
		age += dt
		ink.set_shader_parameter(&"fold",lerpf(-0.45,1.32,smoothstep(0,transition,age)))
