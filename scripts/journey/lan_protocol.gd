extends RefCounted
## Wire compatibility is independent of save schema and release label.
const TEAM := 0x42501803
const RACE := 0x424c9903
const TEAM_BYTES := 64
const RACE_BYTES := 28
const RULES = preload("res://data/rule_id.json")
const FIELD := Rect2(-65,-5,22,17)


static func newer(candidate: int, previous: int, mask: int) -> bool:
	var distance := (candidate-previous)&mask
	return distance>0 and distance<=(mask>>1)

static func positions(frame: PackedByteArray) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if frame.size()!=TEAM_BYTES or frame[4]!=4 or frame[6]>15: return points
	for i in 2:
		var point := Vector2(frame.decode_float(8+i*12),frame.decode_float(12+i*12))
		if frame[32]>1 or frame[16+i*12]>15 or frame[18+i*12]>15 or frame[46+i]>31: return []
		if not point.is_finite() or not FIELD.grow(3).has_point(point):
			points.clear()
			return points
		points.append(point)
	return points

static func local(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.count(".")!=3:
		return false
	var a := ip.split(".")
	return a[0] in ["10","127"] or (a[0]=="192" and a[1]=="168") or (a[0]=="172" and int(a[1]) in range(16,32))

static func addresses() -> String:
	var items: Array[String] = []
	for ip in IP.get_local_addresses():
		if local(ip) and not ip.begins_with("127."):
			items.append(ip)
	return "   ".join(items.slice(0,3)) if items else "未检测到局域网地址"
