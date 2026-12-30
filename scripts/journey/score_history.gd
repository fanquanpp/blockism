extends RefCounted
## The live save keeps a small working set. Numeric records never expire.
const LIMIT := 512
const RETAIN := 384
const GROUPS := ["relay95","split_best"]
const LEGACY := ["last","count","best","daily","date"]
const MODES := ["daily","solo","mini","album","race","standard","baton","team"]

static func date_ok(code: String) -> bool:
	if code.length()!=8 or not code.is_valid_int() or code.to_int()<10000101: return false
	var n := code.to_int()
	var year := floori(n/10000.0)
	var month := (floori(n/100.0))%100
	var leap := year%4==0 and (year%100!=0 or year%400==0)
	return month>=1 and month<=12 and n%100>=1 and n%100<=[31,29 if leap else 28,31,30,31,30,31,31,30,31,30,31][month-1]

static func route(k: String) -> bool:
	var parts := k.split("_")
	if parts.size()!=3 or parts[0] not in MODES: return false
	if parts[1].length()!=8 or not parts[1].is_valid_hex_number(false) or parts[1][0] in ["+","-"]: return false
	if parts[2].length()!=8 or parts[2][0] in ["+","-"]: return false
	if parts[0]=="daily": return date_ok(parts[2])
	return parts[2].length()==8 and parts[2].is_valid_int() and parts[2].to_int()>0

static func valid(group: String,k: String,v) -> bool:
	if group=="relay95":
		if k=="date": return v is String and date_ok(v)
		if not v is int or v<0 or v>0xffffffff: return false
		if k in LEGACY: return k!="last" or v<=99999999
		return v>0 and route(k)
	if not v is Array or v.size()>8 or not v.all(func(ms): return ms is int and ms>0 and ms<=0xffffffff): return false
	if k.begins_with("skill_"):
		var fields := k.split("_")
		return fields.size()==5 and fields[1].length()==8 and fields[1].is_valid_hex_number(false) and fields[2].is_valid_ascii_identifier() and fields[3].begins_with("v") and fields[3].substr(1).is_valid_int() and fields[4]==""
	return route(k)

static func read(cfg: ConfigFile,group: String,key: String,fallback):
	if cfg.has_section_key(group,key): return cfg.get_value(group,key)
	if not cfg.has_meta("scores"): return fallback
	var history: ConfigFile = cfg.get_meta("scores")
	var value = history.get_value(group,key,fallback)
	return value if valid(group,key,value) else fallback

static func attach(cfg: ConfigFile,path: String) -> void:
	if cfg.has_meta("scores"): cfg.remove_meta("scores")
	var history := ConfigFile.new()
	if FileAccess.file_exists(path+".scores") and history.load(path+".scores")==OK:
		cfg.set_meta("scores",history)
	compact(cfg,path)

static func compact(cfg: ConfigFile,path: String) -> void:
	var evict := {}
	for group in GROUPS:
		if not cfg.has_section(group): continue
		var keys := cfg.get_section_keys(group)
		if keys.size()<=LIMIT: continue
		for key in keys:
			if key in LEGACY or cfg.has_section_key("run_library",key): continue
			if not evict.has(group): evict[group]=[]
			evict[group].append(key)
			if evict[group].size()>=keys.size()-RETAIN: break
	if evict.is_empty(): return
	var file := path+".scores"
	var old := ConfigFile.new()
	if FileAccess.file_exists(file) and old.load(file)!=OK: return
	for group in evict:
		for k in evict[group]:
			old.set_value(group,k,cfg.get_value(group,k))
	var check := ConfigFile.new()
	if old.save(file+".tmp")!=OK or check.load(file+".tmp")!=OK: return
	if old.encode_to_text()!=check.encode_to_text() or DirAccess.rename_absolute(file+".tmp",file)!=OK: return
	cfg.set_meta("scores",check)
	for group in evict:
		for k in evict[group]: cfg.erase_section_key(group,k)
