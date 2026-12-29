@tool
extends Resource
## Shared by the Inspector, the live simulation and the development console.
enum Kind { DASH, SPRING, INVERT, PHASE, OUTLINE, TETHER }
@export var kind: Kind:
	set(value):
		kind = value
		notify_property_list_changed()
@export_range(0.05, 1, 0.01) var dash_seconds := 0.16
@export_range(0.1, 5, 0.05) var charge_seconds := 1.0
@export_range(0.1, 8, 0.1) var water_reach := 2.4
@export_range(0.1, 12, 0.1) var memory_seconds := 5.0
@export_range(0.1, 16, 0.1) var brush_reach := 4.0
@export_range(0.1, 12, 0.1) var ink_seconds := 4.0
@export_range(1, 18, 0.1) var tether_reach := 8.0
@export_range(0, 2, 0.01) var glide_seconds := 0.48

func _validate_property(property: Dictionary) -> void:
	var groups := ["dash_seconds","charge_seconds","water_reach","memory_seconds","brush_reach","tether_reach"]
	var field := String(property.name)
	var group := groups.find(field)
	if field=="ink_seconds": group = Kind.OUTLINE
	if field=="glide_seconds": group = Kind.TETHER
	if group>=0 and group!=kind: property.usage &= ~PROPERTY_USAGE_EDITOR
