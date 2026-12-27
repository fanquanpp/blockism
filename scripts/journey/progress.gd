extends RefCounted
## Import v0.91 once without modifying its file.
const SCHEMA := 6
const BOOK = preload("res://scripts/journey/chapters.json")
const FLAGS := [
	"notes", "echo", "reveal", "contrast", "reduce", "muted", "fullscreen", "touch", "lefty", "fixed"
]
var recovered := false
var protected := false


static func _number(v, maximum := 1.0e10) -> bool:
	return typeof(v) in [TYPE_FLOAT, TYPE_INT] and is_finite(v) and v >= 0 and v <= maximum


static func _valid(c: ConfigFile) -> bool:
	if not (c.has_section("story") or c.has_section("access") or c.has_section("marks")):
		return false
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


static func read(target: ConfigFile, path: String) -> bool:
	target.clear()
	if not FileAccess.file_exists(path) or target.load(path) != OK:
		return false
	var version = target.get_value("version", "schema", 1)
	return version is int and version >= 1 and version <= SCHEMA and _valid(target)


func restore(target: ConfigFile, path: String) -> void:
	recovered = false
	protected = false
	for suffix in ["", ".tmp", ".bak"]:
		if read(target, path + suffix):
			recovered = not suffix.is_empty()
			return
		var version = target.get_value("version", "schema", 0)
		if version is int and version > SCHEMA:
			protected = true
			break
	target.clear()
	# Never overwrite a save we cannot interpret. An empty installation remains writable.
	protected = protected or FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func commit(config: ConfigFile, path: String) -> bool:
	if protected or not _valid(config):
		return false
	config.set_value("version", "schema", SCHEMA)
	var check := ConfigFile.new()
	var tmp := path + ".tmp"
	var bak := path + ".bak"
	if config.save(tmp) != OK or not read(check, tmp):
		return false
	if read(check, path):
		# Rotate only a verified primary. A bad primary must not poison the backup.
		if DirAccess.copy_absolute(path, bak + ".new") != OK or not read(check, bak + ".new"):
			return false
		if DirAccess.rename_absolute(bak + ".new", bak) != OK:
			return false
	return DirAccess.rename_absolute(tmp, path) == OK


static func count(c: ConfigFile, group: String) -> int:
	return c.get_section_keys(group).size() if c.has_section(group) else 0
