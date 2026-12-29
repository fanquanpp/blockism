extends RefCounted
const BODY := ["position","velocity","safe_point","gravity_dir","up_direction","rider_of","facing","phase","forced_phase","outlined","armed","charging","silence","dash","dash_ready","rush_direction","rush_time","wind","spring_jump","speed_buffed","wind_start","collision_mask","collision_layer","_air_jumps_left","_swap_air","_swap_cd","_was_on_floor","_coyote","settling","_climb_budget","_climb_side","_climbing","_climb_tick","_jump_cut","extra_flip","last_touch","motion_phase","skiing","contact_force"]
const PIECE := ["position","lit","timer","progress","occupants","sparked","exposure"]
const DEVICE := ["footholds","sequence","launch_times","fold_guard","lights","caught","insight","veiled"]

const SKILLS := ["owner","anchor","radius","glide","chorus","still_water","fading","shadow_dash","violet_path"]
const VERSION := 1
var valid := true
var lookup := {}

# Only this short-lived codec owns references. The stored data uses role
# numbers and local node names, including keys in nested timer dictionaries.
func refs(value, reading: bool):
	if value is Dictionary:
		var result := {}
		for key in value:
			var mapped = refs(key,reading)
			result[mapped] = refs(value[key],reading)
		return result
	if reading and value is NodePath:
		if not lookup.has(value): valid = false
		return lookup.get(value)
	if value is Player: return NodePath("role/"+str(value.index))
	if value is CityPiece: return NodePath("piece/"+str(value.name))
	if value is Object: valid = false
	return value

func decode(g: Main, stored: Dictionary) -> Dictionary:
	if stored.get("version")!=VERSION or stored.get("room")!=g.arrival: return {}
	if not stored.has_all(["lead","partner","devices","skills","time","circuits","bodies","parts","trails","line","extra"]): return {}
	for key in ["devices","skills","circuits","bodies","parts","extra"]:
		if not stored[key] is Dictionary: return {}
	if not stored.lead is int or not stored.partner is int or not stored.trails is Array: return {}
	if not stored.devices.has_all(DEVICE) or not stored.skills.has_all(SKILLS): return {}
	for p in g.players: lookup[refs(p,false)] = p
	for part in g.section.pieces: lookup[refs(part,false)] = part
	var data: Dictionary = refs(stored,true)
	if not valid: return {}
	for p in g.players:
		var body = data.bodies.get(p)
		if not body is Dictionary or not body.has_all(BODY): return {}
		if not body.position is Vector3 or not body.position.is_finite(): return {}
		if not body.velocity is Vector3 or not body.velocity.is_finite(): return {}
	for item in g.section.pieces:
		var part = data.parts.get(item)
		if not part is Array or part.size()!=2 or not part[0] is Dictionary or not part[0].has_all(PIECE): return {}
	if data.line and (not data.skills.owner is Player or not data.skills.anchor is CityPiece): return {}
	return data

func capture(obj: Object, fields: Array) -> Dictionary:
	var data := {}
	for k in fields:
		var value = obj.get(k)
		data[k] = value.duplicate(true) if value is Dictionary or value is Array else value
	return data

func apply(obj: Object, data: Dictionary) -> void:
	for k in data:
		obj.set(k,data[k].duplicate(true) if data[k] is Dictionary or data[k] is Array else data[k])
