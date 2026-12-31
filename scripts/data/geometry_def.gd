class_name GeometryDef
extends Resource


enum Shape { SQUARE, RECT, OCTAHEDRON, TETRAHEDRON, PRISM }


const MAX_JUMPS := 2
# Fractions of full mesh size, measured from the centred local origin.
const TIP_HALF := 0.04

func pointed() -> bool:
	return shape in [Shape.OCTAHEDRON,Shape.TETRAHEDRON]

# Same support vertices as the orthographic meshes. The two opposite edges
# of the regular tetrahedron are one over sqrt(2) units apart.
func vertices() -> PackedVector3Array:
	if shape==Shape.PRISM:
		var h:=sqrt(3.0)/4.0
		var edges:=PackedVector3Array()
		for y in [-0.5,0.5]:
			edges.append_array(PackedVector3Array([Vector3(-0.5,y,-h),Vector3(0.5,y,-h),Vector3(0,y,h)]))
		return edges
	var z:=sqrt(2.0)/4.0
	if shape==Shape.TETRAHEDRON:
		return PackedVector3Array([Vector3(0,0.5,z),Vector3(0,-0.5,z),Vector3(-0.5,0,-z),Vector3(0.5,0,-z)])
	return PackedVector3Array([Vector3.UP*0.5,Vector3.DOWN*0.5,Vector3.LEFT*0.5,Vector3.RIGHT*0.5,Vector3.FORWARD*0.5,Vector3.BACK*0.5])

const Ability = preload("res://scripts/data/ability_def.gd")
@export var ability: Ability
@export var index: int = 0
@export var name: String = ""
@export var full_name: String = ""
@export var slug: String = ""
@export var note: String = "C4"
@export var shape: Shape = Shape.SQUARE
@export var model: ArrayMesh
@export var color: Color = Color.WHITE
@export var role: String = ""
@export var traits: Array = []


@export var size: Vector2 = Vector2.ZERO
@export var gravity_dir: int = 1
@export var can_jump: bool = true
@export var can_swap: bool = false
@export var can_climb: bool = false
@export var jump_units: float = 0.0


@export var base_speed: float = 1.0
@export var sprint_speed: float = 1.0
@export var buff_sprint_speed: float = 1.5
@export var can_sprint: bool = true
@export var bounce: float = 1.0
@export var weight: float = 1.0
@export var carry: float = 1.0


@export var can_top_boost := false



var jump_v: float:
	get:
		return jump_v_for(jump_units) if can_jump else 0.0


static func jump_v_for(units: float) -> float:
	return sqrt(2.0 * MovementTuning.I.gravity * units * Geometries.UNIT_PX)


func bottom_units() -> float:
	return size.x / Geometries.UNIT_PX


func sole_half() -> float:
	return bottom_units()*(TIP_HALF if pointed() else 0.5)

func height_units() -> float:
	return size.y / Geometries.UNIT_PX
