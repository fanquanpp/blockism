extends RefCounted
## Wire compatibility is independent of save schema and release label.
const TEAM := 0x42501803
const RACE := 0x424c9903
const TEAM_BYTES := 64
const RACE_BYTES := 28
const RULES = preload("res://data/rule_id.json")
const ROOMS = preload("res://data/duet_rooms.json")

class ActorFrame:
	var flags: int
	var movement: int
	var occupants: int
	var velocity: Vector3
	var phase: float
	var status: int
	var silence: float
	var rush: float
	var charge: float

class TeamFrame:
	var stage: int
	var epoch: int
	var flags: int
	var charge: float
	var trace: bool
	var actions: int
	var anchor: int
	var origin: float
	var points: Array[Vector2]
	var actors: Array[ActorFrame] = []

static func decode_team(b: PackedByteArray) -> TeamFrame:
	var points := positions(b)
	if points.is_empty(): return null
	var data := TeamFrame.new()
	data.points = points
	data.stage = b[5]
	data.epoch = b.decode_u16(50)
	data.flags = b[6]
	data.charge = b[7]/255.0
	data.trace = b[32]!=0
	data.actions = b[33]
	data.anchor = b[60]
	data.origin = b.decode_u16(61)*0.01
	if data.anchor>2 or data.origin>22 or data.actions>63: return null
	for i in 2:
		var actor := ActorFrame.new()
		actor.flags = b[16+i*12]
		actor.movement = b[18+i*12]
		actor.occupants = b[17+i*12]
		actor.velocity = Vector3(b.decode_s16(34+4*i),b.decode_s16(36+4*i),0)*0.01
		if actor.occupants>63 or absf(actor.velocity.x)>30 or absf(actor.velocity.y)>30: return null
		actor.phase = b[44+i]/255.0
		actor.status = b[46+i]
		actor.silence = b[48+i]*3.0/255
		actor.rush = b[42+i]*0.17/255.0
		actor.charge = b[19+i*12]/255.0
		data.actors.append(actor)
	return data


static func newer(candidate: int, previous: int, mask: int) -> bool:
	var distance := (candidate-previous)&mask
	return distance>0 and distance<=(mask>>1)

static func positions(frame: PackedByteArray) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if frame.size()!=TEAM_BYTES or frame[4]!=4 or frame[6]>31 or frame[5]>=ROOMS.data.size(): return points
	var room: Dictionary = ROOMS.data[frame[5]]
	var bounds := Rect2(room.x,room.y,room.width,room.height).grow(3)
	for i in 2:
		var point := Vector2(frame.decode_float(8+i*12),frame.decode_float(12+i*12))
		if frame[32]>1 or frame[16+i*12]>15 or frame[18+i*12]>15 or frame[46+i]>31: return []
		if not point.is_finite() or not bounds.has_point(point):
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
