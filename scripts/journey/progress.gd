extends RefCounted
## Import v0.91 once without modifying its file.
const SCHEMA := 6
const Schema = preload("res://scripts/journey/save_schema.gd")
var recovered := false
var protected := false


static func read(target: ConfigFile, path: String) -> bool:
	target.clear()
	if not FileAccess.file_exists(path) or target.load(path) != OK:
		return false
	var version = target.get_value("version", "schema", 1)
	return version is int and version >= 1 and version <= SCHEMA and Schema.valid(target)


func restore(target: ConfigFile, path: String) -> void:
	recovered = false
	protected = false
	for suffix in ["", ".tmp", ".bak"]:
		if read(target, path + suffix):
			Schema.migrate(target)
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
	if protected or not Schema.valid(config):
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
