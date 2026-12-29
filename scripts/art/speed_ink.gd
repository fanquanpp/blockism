extends RefCounted
## Canvas strips live on the paper plane, below the 3D actors. IDs are stable
## even when the authored order of a party changes.
const SHADER = preload("res://shaders/distance.gdshader")
var strips: Dictionary[int,ColorRect] = {}

func update(g, actors: Array[Player]) -> void:
	var shown := 0
	if not g.quiet and g.quality>0:
		for p in actors:
			if p.dying or p.hidden_body() or not (p.sprinting or p.speed_buffed or p.rush_time>0):
				continue
			var motion := p.motion()
			if motion.x<0.05:
				continue
			var wake: ColorRect = strips.get(p.index)
			if not wake:
				wake = ColorRect.new()
				wake.name = "Wake"+str(p.index)
				wake.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var paint := ShaderMaterial.new()
				paint.shader = SHADER
				wake.material = paint
				g.add_child(wake)
				strips[p.index] = wake
			var unit: float = g.scale_px
			var pos: Vector2 = g.screen(p.get_global_transform_interpolated().origin)
			var extent := p.extent*unit
			var length := unit*(0.56+motion.x*1.08+motion.w*0.95)
			var heading := Vector2.from_angle(-motion.y)
			var span := Vector2(extent.x,extent.y)
			var height := minf(unit*1.18,heading.orthogonal().abs().dot(span)*1.34)
			wake.size = Vector2(length,height)
			wake.pivot_offset = Vector2(length,height*0.5)
			wake.position = pos-heading*heading.abs().dot(span)*0.32-wake.pivot_offset
			wake.rotation = -motion.y
			var mat := wake.material as ShaderMaterial
			var dye := p.def.color.lerp(g.accent,0.16)
			if p.speed_buffed:
				dye = Ink.BLUE.lerp(Ink.MINT,0.45).lerp(g.accent,0.12)
			mat.set_shader_parameter("pigment",dye)
			mat.set_shader_parameter("edge",dye.lerp(Ink.PAPER,0.8))
			mat.set_shader_parameter("phase",motion.z)
			mat.set_shader_parameter("strength",motion.x)
			mat.set_shader_parameter("burst",motion.w)
			shown |= 1<<p.index
	for id in strips:
		strips[id].visible = bool(shown & (1<<id))
