class_name Geometries


const UNIT_PX := 100.0


const PATHS: Array[String] = [
	"res://data/characters/dash.tres",
	"res://data/characters/spring.tres",
	"res://data/characters/fall.tres",
	"res://data/characters/phase.tres",
	"res://data/characters/chalk.tres",
	"res://data/characters/knot.tres",
]

static var ALL: Array[GeometryDef] = []


static func _static_init() -> void:
	for i in PATHS.size():
		var def: GeometryDef = load(PATHS[i])
		def.index = i
		ALL.append(def)


static func get_def(index: int) -> GeometryDef:
	return ALL[clampi(index, 0, ALL.size() - 1)]
