@tool
extends Node3D
## Child IDs are stable save keys. Each editable strip declares its own length.
@export_tool_button("按行程顺序拼接", "Snap") var arrange = align_strips

func align_strips() -> void:
	if not Engine.is_editor_hint():
		return
	var editor := Engine.get_singleton("EditorInterface")
	var history = editor.get_editor_undo_redo()
	history.create_action("拼接纸城")
	var distance := 0.0
	for id in Main.itinerary():
		var strip := get_node(NodePath(Main.STREET_IDS.data[id]))
		if strip is CitySection:
			history.add_do_property(strip, "position", Vector3(distance,0,0))
			history.add_undo_property(strip, "position", strip.position)
			distance += strip.length
	history.commit_action()
	editor.mark_scene_as_unsaved()

# Persistent headers serve maps, cameras and saves. Only the current window
# owns SceneTree bodies. A detached illustration never joins the physics world.
const INDEX = preload("res://data/room_index.json")
var resident := {}
var preview: CitySection
var preview_id := -1

func _ready() -> void:
	if Engine.is_editor_hint() or get_child_count(): return
	for key in Main.STREET_IDS.data:
		var data: Dictionary = INDEX.data[key]
		var header := CitySection.new()
		header.name = key
		header.definition = data
		header.position.x = data.x
		header.length = data.length
		header.upper_limit = data.upper
		header.cast = PackedInt32Array(data.cast)
		header.landmark = data.landmark
		header.narration = data.narration
		add_child(header)

func illustration(id: int, header: CitySection) -> CitySection:
	if resident.has(id): return header
	if preview_id!=id:
		clear_preview()
		preview = load(header.definition.path).instantiate()
		preview_id = id
		for part in preview.get_children():
			if part is CityPiece: part.base = part.position
		preview.index_pieces()
	return preview

func clear_preview() -> void:
	if preview: preview.free()
	preview = null
	preview_id = -1

func _exit_tree() -> void:
	clear_preview()

func prepare(g: Main, ids: Array) -> bool:
	var staged := {}
	for id in ids:
		if resident.has(id): continue
		var room := g.street(id)
		var resource := load(room.definition.path) as PackedScene
		var source := resource.instantiate() as CitySection if resource else null
		if not source or source.cast!=room.cast or not is_equal_approx(source.length,room.length):
			for item in staged.values(): item.free()
			if source: source.free()
			return false
		staged[id] = source
	for id in staged:
		var room := g.street(id)
		var source: CitySection = staged[id]
		room.hint = source.hint
		for child in source.get_children():
			child.owner = null
			source.remove_child(child)
			room.add_child(child)
		source.free()
		room.index_pieces()
		resident[id] = room
	return true

func retain(ids: Array) -> void:
	clear_preview()
	for id in resident.keys():
		if id not in ids:
			resident[id].unload()
			resident.erase(id)
