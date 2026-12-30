extends RefCounted
## Fixed 10 Hz shadow, four bytes per sample. The run library indexes these samples across courses.
const VERSION := 2
const RULES = preload("res://data/rule_id.json")

func edition(mode := "") -> int:
	if mode=="skill": return int(RULES.data.skill)
	return int(RULES.data.relay) ^ VERSION

func record_key(code: int, mode: String) -> String:
	return "%s_%08x_%08d"%[mode,edition(mode),code]

func read_record(cfg: ConfigFile, code: int, mode: String) -> int:
	var value = preload("res://scripts/journey/score_history.gd").read(cfg,"relay95",record_key(code,mode),0)
	return value if value is int and value>0 else 0

const LIMIT := 18000
var previous := PackedByteArray()
var samples := PackedByteArray()
var best := 0
var path := ""
var archive := ""

func load_best(file: String, code: int, daily: bool) -> void:
	path = file+(".today" if daily else ".last")
	archive = ""
	previous.clear()
	samples.clear()
	best = 0
	if not FileAccess.file_exists(path):
		return
	var data := FileAccess.open(path,FileAccess.READ)
	if not data or data.get_length()<=12 or data.get_length()>LIMIT*4+12 or data.get_length()%4!=0:
		return
	var stored := data.get_32()
	if stored!=edition():
		archive = path+".v%08x"%stored
		return
	if data.get_32()!=code:
		return
	best = data.get_32()
	previous = data.get_buffer(data.get_length()-12)

func sample(player: Player, start: float, cursor: int, t: float) -> void:
	var frame := clampi(floori(t*10),0,LIMIT-1)
	while samples.size()<=frame*4:
		var x := clampi(roundi((player.position.x-start+4)*32),0,4095)
		var y := clampi(roundi((player.position.y+6)*64),0,2047)
		var bits := x | (y<<12) | (player.index<<23) | (cursor<<26) | (int(player.dying)<<29)
		var n := samples.size()
		samples.resize(n+4)
		samples.encode_u32(n,bits)

func save_best(code: int, time_ms: int) -> void:
	if (time_ms>=best and best>0) or samples.is_empty() or samples.size()>=LIMIT*4:
		return
	var data := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not data:
		return
	data.store_32(edition())
	data.store_32(code)
	data.store_32(time_ms)
	data.store_buffer(samples)
	var complete := data.get_position()==12+samples.size() and data.get_error()==OK
	data.close()
	if not complete: return
	if archive:
		if FileAccess.file_exists(archive):
			if FileAccess.get_file_as_bytes(archive)!=FileAccess.get_file_as_bytes(path): return
		elif DirAccess.copy_absolute(path,archive)!=OK:
			return
		archive = ""
	if DirAccess.rename_absolute(path+".tmp",path)==OK:
		best = time_ms

func position(bits: int) -> Vector2:
	return Vector2((bits&4095)/32.0-4, ((bits>>12)&2047)/64.0-6)

func paint(g: Node2D, game: Main, index: int, t: float) -> void:
	var at := floori(t*10)*4
	if at+4>previous.size():
		return
	var bits := previous.decode_u32(at)
	var id := (bits>>23)&7
	if id>5 or ((bits>>26)&7)!=index or (bits & (1<<29)):
		return
	var p := position(bits)
	if at+8<=previous.size():
		var next := previous.decode_u32(at+4)
		if next>>23==bits>>23 and p.distance_to(position(next))<2.0:
			p = p.lerp(position(next),fposmod(t*10,1))
	var loc: Vector2 = game.paper.screen(Vector3(game.section.position.x+p.x,p.y,0))
	Ink.actor(g,id,loc,Geometries.get_def(id).height_units()*game.paper.scale_px,Color(0.9,0.96,1,0.27))
	Ink.center(g,loc-Vector2(0,45),"最佳",15,Color(Ink.PAPER,0.7),true,64)
