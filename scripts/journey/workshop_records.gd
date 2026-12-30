extends RefCounted
## Timed scores and move counts belong to one ruleset. Discoveries belong to the page.
const RULES = preload("res://data/rule_id.json")
const GROUP := "workshop"
const STABLE := ["done","gold","clean","pin"]

static func prefix(item: Dictionary) -> String:
	var kind: String = item.get("kind","pair")
	var rule := int(RULES.data.board if kind=="board" else RULES.data.skill if kind=="solo" else RULES.data.duet)
	return "%s_v%d_%08x_"%[item.id,item.get("revision",1),rule]

static func key(item: Dictionary,field: String) -> String:
	return item.id+"."+field if field in STABLE else prefix(item)+field

static func value(cfg: ConfigFile,k: String) -> int:
	var n = cfg.get_value(GROUP,k,0)
	return n if n is int and n>0 and n<=0xffffffff else 0

static func migrate(cfg: ConfigFile) -> void:
	if not cfg.has_section(GROUP): return
	# Pre-fingerprint results stay intact as a historical record, never a new target.
	for k in cfg.get_section_keys(GROUP):
		if k.begins_with("duet.") and k.count(".")==1 and value(cfg,k):
			cfg.set_value(GROUP,k+".done",1)
		elif k.begins_with("duet.") and k.ends_with(".clean") and cfg.get_value(GROUP,k) is bool:
			cfg.set_value(GROUP,k,int(cfg.get_value(GROUP,k)))
		var parts := k.rsplit("_",true,2)
		if parts.size()!=3 or not parts[1].begins_with("v") or not parts[1].substr(1).is_valid_int(): continue
		if parts[2] not in ["best","gold","pin","clean"] or not value(cfg,k): continue
		var stable := parts[0]+"."+("done" if parts[2]=="best" else parts[2])
		if not cfg.has_section_key(GROUP,stable): cfg.set_value(GROUP,stable,1)
