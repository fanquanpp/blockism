@tool
class_name CityPiece
extends Node3D
## Platforms start at their upper left. Sensor origins sit on the ground.
@export_enum("floor","thin","wall","grey","memory","trace","mover","ice","timed","speed","keys","pad","gravity","door","eye","rope","swing","pigment","veil","catch","mark","water","lift","knot","negative","cinder","chime","scale","bellows","stamp","relay","ghost","fold") var kind := "floor"
@export_range(0.05, 80, 0.05) var width := 1.0
@export_range(0.05, 16, 0.05) var height := 0.3
@export var circuit := ""
@export_range(-1, 5) var pigment := -1
@export var travel := Vector2.ZERO
@export_range(0.5, 12, 0.1) var period := 4.0
@export var note := "C4"
@export_range(0, 8) var order := 0
@export var instruction := ""

const INLAYS := ["pad","keys","water","ice","speed","stamp","scale","relay","bellows"]
const SOLID := ["floor","thin","memory","trace","mover","timed","wall","door","pigment","lift","cinder"]
const THIN := ["thin","trace","pigment","memory","lift","timed","cinder"]
var collider: PhysicsBody3D
var base: Vector3
var sparked := -1.0
var lit := false
var enabled := true
var timer := 0.0
var progress := 0.0
var occupants := 0
var preview: MeshInstance3D
var caption: Label3D
var last_stamp := ""

func _ready() -> void:
	base = position
	if Engine.is_editor_hint():
		preview = MeshInstance3D.new()
		preview.mesh = BoxMesh.new()
		preview.material_override = StandardMaterial3D.new()
		add_child(preview)
		caption = Label3D.new()
		caption.pixel_size = 0.006
		caption.font_size = 32
		add_child(caption)
		return
	set_process(false)
	if kind not in SOLID:
		return
	if kind == "mover":
		collider = AnimatableBody3D.new()
		(collider as AnimatableBody3D).sync_to_physics = false
	else:
		collider = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(width, height, 1.6)
	shape.position = Vector3(width / 2, -height / 2, 0.5)
	collider.add_child(shape)
	collider.collision_mask = 0
	add_child(collider)
	set_solid(kind not in ["trace","lift","cinder"])

func _process(_dt: float) -> void:
	if not Engine.is_editor_hint():
		return
	var stamp := str([width, height, kind, pigment, circuit, note, order])
	if stamp == last_stamp:
		return
	last_stamp = stamp
	var solid := kind in SOLID
	var inset := kind in INLAYS
	var depth := (0.53 if kind=="water" else 0.4) if inset else height
	preview.mesh.size = Vector3(width,depth,1.81 if inset else 1.0)
	preview.position = Vector3(width / 2, depth * (-0.5 if solid or inset else 0.5), 0.5)
	preview.material_override.albedo_color = Ink.BLUE if inset else (Color("375067") if solid else Color("ee9e44"))
	caption.position = Vector3(width/2, 0.23, 1.12)
	caption.text = kind + (" / " + circuit if circuit else "") + (" · " + str(pigment) if pigment >= 0 else "")

func set_solid(on: bool) -> void:
	enabled = on
	if collider:
		collider.collision_layer = (4 if kind == "wall" else 1) if on else 0

func midpoint() -> Vector3:
	return global_position + Vector3(width / 2, 0, 0.5)

func inside(p: Player, margin := 0.0) -> bool:
	var delta := p.global_position - global_position
	var half := p.def.size * 0.005
	return delta.x > -half.x - margin and delta.x < width + half.x + margin and delta.y > -half.y - margin and delta.y < height + half.y + margin

func touches(p: Player) -> bool:
	var delta := p.global_position - global_position
	var half := p.def.size * 0.005
	var foot := delta.y - half.y * p.gravity_dir
	return delta.x > -half.x and delta.x < width + half.x and absf(foot) < 0.055 and p.is_on_floor()

func update_passage(p: Player) -> void:
	if kind not in THIN:
		return
	var foot := p.global_position.y - p.def.height_units() / 2
	var pass_through := p.hidden_body() or p.gravity_dir < 0 or foot < global_position.y - 0.055 or p.velocity.y > 0.15 or (pigment >= 0 and p.index != pigment)
	if pass_through != p.get_collision_exceptions().has(collider):
		if pass_through:
			p.add_collision_exception_with(collider)
		else:
			p.remove_collision_exception_with(collider)
