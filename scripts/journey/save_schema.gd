extends RefCounted
## Read legacy journeys before upgrading to schema 7. Validate durable progress
## separately from disposable positions and unfinished chapter encounters.
const STREETS = preload("res://data/streets.json")
const ROOMS = preload("res://data/story_rooms.json")
const BOOK = preload("res://scripts/journey/chapters.json")
const FLAGS := [
	"notes", "echo", "reveal", "contrast", "reduce", "muted", "fullscreen", "touch", "lefty", "fixed"
]
static func _number(v, maximum := 1.0e10) -> bool:
	return typeof(v) in [TYPE_FLOAT, TYPE_INT] and is_finite(v) and v >= 0 and v <= maximum


static func valid(c: ConfigFile) -> bool:
	if not (c.has_section("story") or c.has_section("access") or c.has_section("marks")):
		return false
	var revision = c.get_value("version","revision",0)
	if not revision is int or revision<0 or revision>9007199254740991: return false
	var index = c.get_value("story", "next", 0)
	if not index is int or index < 0 or index >= BOOK.data.size():
		return false
	if not c.get_value("story", "complete", false) is bool:
		return false
	for k in FLAGS:
		if not c.get_value("access", k, true) is bool:
			return false
	for k in ["music", "sfx"]:
		if not _number(c.get_value("access", k, 1.0), 1.0):
			return false
	for section in ["marks","seen"]:
		if not c.has_section(section):
			continue
		for k in c.get_section_keys(section):
			if str(k.to_int()) != k or k.to_int() < 0 or k.to_int() >= BOOK.data.size():
				return false
			var value = c.get_value(section, k)
			if not value is bool or not value:
				return false
	return true


static func migrate(c: ConfigFile) -> void:
	preload("res://scripts/journey/quest_log.gd").migrate(c)
	preload("res://scripts/journey/workshop_records.gd").migrate(c)
	for section in ["passages","wells","cover","bindings","together","relay95","split_best"]:
		if not c.has_section(section): continue
		for k in c.get_section_keys(section):
			var v = c.get_value(section,k)
			var ok := true
			match section:
				"passages": ok = v is bool
				"bindings": ok = v is int and v>0 and v<=0x1FFFFFF
				"cover": ok = v is int and v>=-1 and v<=6
				"together": ok = v is int and v>=0
				"relay95","split_best": ok = preload("res://scripts/journey/score_history.gd").valid(section,k,v)
				"wells":
					if k=="at": ok = v is Vector2i and v.x>=0 and v.x<18 and v.y>=0 and v.y<=8
					elif k=="legacy": ok = v is int and v>=-1 and v<STREETS.data.size()
					else: ok = v is bool
			if not ok: c.erase_section_key(section,k)
	var street: int = c.get_value("story","next",0)
	if c.has_section("resume"):
		var key: String = STREETS.data[street]
		var saved = c.get_value("resume","street",key)
		if not saved is String or saved!=key:
			c.erase_section("resume")
		else:
			c.set_value("resume","street",key)
			var offset = c.get_value("resume","offset",0.0)
			var role = c.get_value("resume","role",0)
			if not _number(offset,80) or not role is int or role<0 or role>=6 or not c.get_value("resume","floor","") is String:
				for field in ["role","offset","floor"]:
					if c.has_section_key("resume",field): c.erase_section_key("resume",field)
			if not c.get_value("resume","back",false) is bool: c.erase_section_key("resume","back")
	if not c.has_section("chapter1"): return
	for field in c.get_section_keys("chapter1"):
		var value = c.get_value("chapter1",field)
		match field:
			"street":
				if not value is int or value!=street: c.erase_section_key("chapter1",field)
			"read","stage":
				var limit := ROOMS.data.size()-int(field=="stage")
				if not value is int or value<0 or value>limit: c.erase_section_key("chapter1",field)
			_:
				if (field in ["seat","finished"] or field.begins_with("fold")) and not value is bool:
					c.erase_section_key("chapter1",field)
