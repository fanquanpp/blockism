extends SubViewport
## Orthographic reprint of the original mesh. Update only when its pose changes.
const Contour = preload("res://scripts/art/contour_mesh.gd")
var lens := Camera3D.new()
var figure := MeshInstance3D.new()
var ink := ShaderMaterial.new()
var last_pose := Vector3.INF
var role := -1
var separated := false

func _ready() -> void:
	size = Vector2i(512,512)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = UPDATE_DISABLED
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 1.70
	lens.position.z = 4
	add_child(lens)
	ink.shader=preload("res://shaders/portrait_stock.gdshader")
	ink.set_shader_parameter("fibres",preload("res://assets/ink/rag_stock.png"))
	# This viewport updates once per requested pose, outside the physics clock.
	figure.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	figure.material_override=ink
	add_child(figure)

func pose(index:int, angle:Vector3, split:bool) -> void:
	if role==index and separated==split and angle.is_equal_approx(last_pose): return
	var changed := role!=index or separated!=split
	separated = split
	var geo:=Geometries.get_def(index)
	role=index
	last_pose=angle
	if changed:
		figure.mesh=Contour.get_print(geo.model)
		ink.set_shader_parameter("dye",geo.color)
		var gap := 0.17 if split else 0.0
		ink.set_shader_parameter("separation",gap)
		var aspect:=geo.size.x/geo.size.y
		figure.scale=Vector3(aspect,1,aspect)
		# Bound the complete orbit, including the detached printing plate.
		var box := figure.mesh.get_aabb()
		var radius := (box.position.abs().max(box.end.abs()+Vector3.BACK*gap)*figure.scale).length()
		lens.size=maxf(1.56,2.08*radius)
	figure.rotation=angle
	render_target_update_mode=UPDATE_ONCE
