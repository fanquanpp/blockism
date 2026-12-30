extends RefCounted
## Immutable samples. Only a verified file may be published by a save snapshot.
const MAX_BYTES := preload("res://scripts/journey/personal_best.gd").LIMIT*4
const BUDGET := 16*1024*1024
const SECTION := "run_library"

static func digest(bytes: PackedByteArray) -> String:
	var checksum := HashingContext.new()
	checksum.start(HashingContext.HASH_SHA256)
	checksum.update(bytes)
	return checksum.finish().hex_encode()

static func valid(bytes: PackedByteArray) -> bool:
	return not bytes.is_empty() and bytes.size()<=MAX_BYTES and bytes.size()%4==0

static func filename(id: String, checksum: String) -> String:
	# Never use a path supplied by a save. The key includes mode, rules and route.
	if id.length()>96 or not id.replace("_","").is_valid_ascii_identifier(): return ""
	if checksum.length()!=64 or not checksum.is_valid_hex_number(false): return ""
	return id+"."+checksum+".bin"

static func fetch(file: String,id: String,checksum: String) -> PackedByteArray:
	var name := filename(id,checksum)
	if not name or not file: return PackedByteArray()
	var f := FileAccess.open(file+".shadows/"+name,FileAccess.READ)
	if not f or f.get_length()>MAX_BYTES: return PackedByteArray()
	var bytes := f.get_buffer(f.get_length())
	return bytes if valid(bytes) and digest(bytes)==checksum else PackedByteArray()

static func references(cfg: ConfigFile,keep: Dictionary) -> void:
	if not cfg.has_section(SECTION): return
	for id in cfg.get_section_keys(SECTION):
		var row = cfg.get_value(SECTION,id)
		if row is Dictionary and row.get("shadow") is String:
			keep[filename(id,row.shadow)] = true

# Called with the slot writer drained. Retain both committed generations, even
# when the live library just evicted a route or improved a pinned time.
static func collect(file: String,live: ConfigFile) -> void:
	var dir := DirAccess.open(file+".shadows")
	if not dir: return
	var keep := {}
	references(live,keep)
	for suffix in ["",".bak"]:
		if not FileAccess.file_exists(file+suffix): continue
		var old := ConfigFile.new()
		if old.load(file+suffix)!=OK: return
		references(old,keep)
	for name in dir.get_files():
		var parts := name.trim_suffix(".tmp").split(".")
		if parts.size()==3 and parts[2]=="bin" and filename(parts[0],parts[1])==name.trim_suffix(".tmp") and not keep.has(name):
			dir.remove(name)
	if dir.get_files().is_empty(): DirAccess.remove_absolute(file+".shadows")

static func used(dir: DirAccess) -> int:
	var total := 0
	for name in dir.get_files():
		var f := FileAccess.open(dir.get_current_dir().path_join(name),FileAccess.READ)
		if not f: return BUDGET
		total += f.get_length()
	return total

static func put(file: String,id: String,bytes: PackedByteArray,cfg: ConfigFile) -> String:
	if not valid(bytes) or not file: return ""
	var checksum := digest(bytes)
	var name := filename(id,checksum)
	if not name: return ""
	var folder := file+".shadows"
	var path := folder.path_join(name)
	if FileAccess.file_exists(path) and fetch(file,id,checksum)==bytes: return checksum
	if not DirAccess.dir_exists_absolute(file.get_base_dir()): return ""
	if DirAccess.make_dir_recursive_absolute(folder)!=OK: return ""
	var dir := DirAccess.open(folder)
	if not dir: return ""
	if used(dir)+bytes.size()>BUDGET:
		collect(file,cfg)
		if used(dir)+bytes.size()>BUDGET or DirAccess.make_dir_recursive_absolute(folder)!=OK: return ""
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return ""
	var ok := f.store_buffer(bytes)
	f.close()
	if not ok or FileAccess.get_sha256(path+".tmp")!=checksum or DirAccess.rename_absolute(path+".tmp",path)!=OK:
		DirAccess.remove_absolute(path+".tmp")
		return ""
	return checksum

static func legacy(text: String) -> PackedByteArray:
	if not text or text.length()>96000 or text.length()%4: return PackedByteArray()
	var bytes := Marshalls.base64_to_raw(text)
	return bytes if valid(bytes) else PackedByteArray()

static func migrate(cfg: ConfigFile,file: String) -> void:
	if not cfg.has_section(SECTION): return
	for id in cfg.get_section_keys(SECTION):
		var row = cfg.get_value(SECTION,id)
		if not row is Dictionary or not row.get("samples") is String: continue
		var bytes := legacy(row.samples)
		if valid(bytes):
			var checksum := put(file,id,bytes,cfg)
			if not checksum: continue # Retry on next load. Never lose a valid inline replay.
			row.shadow = checksum
		row.erase("samples")
		cfg.set_value(SECTION,id,row)
