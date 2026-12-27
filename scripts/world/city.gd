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
		var strip := get_child(id)
		if strip is CitySection:
			history.add_do_property(strip, "position", Vector3(distance,0,0))
			history.add_undo_property(strip, "position", strip.position)
			distance += strip.length
	history.commit_action()
	editor.mark_scene_as_unsaved()
