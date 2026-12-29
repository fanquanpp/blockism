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
# Visual ownership never changes who can collide with a surface.
var trail_color := -1
var circuit_role := -1
var joined_left := false
var joined_right := false

var lit := false
var enabled := true
var timer := 0.0
var progress := 0.0
var occupants := 0
var preview: MeshInstance3D
var caption: Label3D
var last_stamp := ""
const LOCK_TIME := 0.75
const CATCH_RADIUS := 0.28
const CATCH_START := 0.62
var exposure := {}

func role() -> int:
	if pigment>=0:
		return pigment
	match kind:
		"gravity","water": return 2
		"ghost","wall": return 3
		"trace": return 4
		"rope","swing","knot": return 5
	return circuit_role

func dye(fallback: Color) -> Color:
	var id := role()
	return Geometries.get_def(id).color.lightened(0.16) if id>=0 else fallback

# Fixed pupil above the authored midpoint. Only the footprint sweeps.
func sweep_offset() -> float:
	return travel.x * progress

func illuminated(p: Player) -> bool:
	var half := p.def.size * 0.005
	var d := p.global_position - midpoint()
	if d.y+half.y<=0 or d.y-half.y>=height:
		return false
	# Clip the triangle to the body's vertical span before testing its
	# horizontal projection. Both edges may lean in the same direction.
	var near_tip := maxf(0,1-(d.y+half.y)/height)
	var near_floor := minf(1,1-(d.y-half.y)/height)
	var left := sweep_offset()-width*0.5
	var right := sweep_offset()+width*0.5
	if d.x+half.x<=minf(left*near_tip,left*near_floor) or d.x-half.x>=maxf(right*near_tip,right*near_floor):
		return false
	if p.def.shape in [GeometryDef.Shape.DIAMOND, GeometryDef.Shape.NOTCHED]:
		return silhouette_hit(p,Vector2(d.x,d.y),PackedVector2Array([Vector2(0,height),Vector2(left,0),Vector2(right,0)]))
	return true

# Ignore the transparent corners of White and the open side of Orange.
# Local coordinates avoid precision loss far along the journey.
func silhouette_hit(p: Player, center: Vector2, sensor: PackedVector2Array) -> bool:
	var outline := PackedVector2Array()
	var half := p.def.size * 0.005
	if p.def.shape==GeometryDef.Shape.DIAMOND:
		for point in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
			outline.append(center+point*half)
	else:
		var x := 2*GeometryDef.NOTCH_X
		var y := 2*GeometryDef.NOTCH_Y
		for point in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,-y),Vector2(x,-y),Vector2(x,y),Vector2(1,y),Vector2(1,1),Vector2(-1,1)]:
			outline.append(center+point*half)
	return not Geometry2D.intersect_polygons(sensor,outline).is_empty()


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
	var stamp := str([width, height, kind, pigment, circuit, note, order, travel])
	if stamp == last_stamp:
		return
	last_stamp = stamp
	var solid := kind in SOLID
	var inset := kind in INLAYS
	var depth := (0.53 if kind=="water" else 0.4) if inset else height
	if kind in ["eye","mark","chime","ghost"]:
		# Front elevation and sweep extremes for hand placement in the editor.
		var lines := ImmediateMesh.new()
		lines.surface_begin(Mesh.PRIMITIVE_LINES)
		var points := PackedVector3Array()
		if kind=="eye":
			for slide in [-travel.x,0.0,travel.x]:
				points.append_array([Vector3(0,depth,0),Vector3(slide-width/2,0,0),Vector3(slide+width/2,0,0),Vector3(0,depth,0)])
		else:
			points.append_array([Vector3(0,depth,0),Vector3(width/2,depth/2,0),Vector3.ZERO,Vector3(-width/2,depth/2,0),Vector3(0,depth,0)])
		for i in range(1,points.size()):
			lines.surface_add_vertex(points[i-1])
			lines.surface_add_vertex(points[i])
		lines.surface_end()
		preview.mesh = lines
		preview.position = Vector3(width/2,0,0.5)
		preview.material_override.albedo_color = PrintArt.RED if kind=="eye" else Ink.GOLD
		caption.position = Vector3(width/2,depth+0.24,1.12)
		caption.text = kind+" / "+circuit
		return
	if not preview.mesh is BoxMesh:
		preview.mesh = BoxMesh.new()
	preview.mesh.size = Vector3(width,depth,1.81 if inset else 1.0)
	preview.position = Vector3(width / 2, depth * (-0.5 if solid or inset else 0.5), 0.5)
	preview.material_override.albedo_color = Ink.BLUE if inset else (Color("375067") if solid else Color("ee9e44"))
	caption.position = Vector3(width/2, 0.23, 1.12)
	caption.text = kind + (" / " + circuit if circuit else "") + (" · " + str(pigment) if pigment >= 0 else "")

func set_solid(on: bool) -> void:
	enabled = on
	if collider:
		var layer := (4 if kind == "wall" else 1) if on else 0
		if collider.collision_layer!=layer:
			collider.collision_layer = layer

func midpoint() -> Vector3:
	return global_position + Vector3(width / 2, 0, 0.5)

func inside(p: Player, margin := 0.0) -> bool:
	var delta := p.global_position - global_position
	var half := p.def.size * 0.005
	# Fog occupies the entire column, including open sky and the fall zone.
	if kind=="veil":
		return delta.x> -half.x-margin and delta.x<width+half.x+margin
	if kind in ["mark","chime","ghost"]:
		var x := maxf(0,absf(delta.x-width/2)-half.x-margin)
		var y := maxf(0,absf(delta.y-height/2)-half.y-margin)
		if x/(width/2)+y/(height/2)>1.0:
			return false
		if margin==0 and p.def.shape in [GeometryDef.Shape.DIAMOND,GeometryDef.Shape.NOTCHED]:
			var sensor := PackedVector2Array([Vector2(0,height/2),Vector2(width/2,0),Vector2(width,height/2),Vector2(width/2,height)])
			return silhouette_hit(p,Vector2(delta.x,delta.y),sensor)
		return true
	if delta.x<=-half.x-margin or delta.x>=width+half.x+margin or delta.y<=-half.y-margin or delta.y>=height+half.y+margin:
		return false
	if p.def.shape in [GeometryDef.Shape.DIAMOND,GeometryDef.Shape.NOTCHED]:
		var box := Rect2(0,0,width,height).grow(margin)
		return silhouette_hit(p,Vector2(delta.x,delta.y),PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]))
	return true

func touches(p: Player) -> bool:
	var delta := p.global_position - global_position
	var half := p.def.size * 0.005
	var foot := delta.y - half.y * p.gravity_dir
	# A diamond rests on its tip. Other silhouettes have a flat sole.
	var sole := p.def.sole_half()
	return delta.x > -sole and delta.x < width + sole and absf(foot) < 0.055 and p.is_on_floor()

func catch_center() -> Vector3:
	return midpoint()+Vector3.UP*(1.02+4.8*(1.0-progress*progress))

func catches(p: Player) -> bool:
	if p.index!=1 or p.dying or p.hidden_body() or p.gravity_dir<0 or progress<CATCH_START:
		return false
	var gap := catch_center()-p.global_position
	var dx := maxf(0,absf(gap.x)-p.def.size.x*0.005)
	var dy := gap.y-p.def.height_units()*0.5
	return dx*dx+dy*dy<=CATCH_RADIUS*CATCH_RADIUS

func update_passage(p: Player) -> void:
	if kind not in THIN:
		return
	var foot := p.global_position.y - p.def.height_units() / 2
	var pass_through := (trail_color==0 and p.index==0) or p.hidden_body() or p.gravity_dir < 0 or foot < global_position.y - 0.055 or p.velocity.y > 0.15 or (pigment >= 0 and p.index != pigment)
	p.set_passage(collider,pass_through)
