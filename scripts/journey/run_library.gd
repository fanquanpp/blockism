extends RefCounted
## Split clocks always use raw time. Ranking can use a separate adjusted score.
const Shadow = preload("res://scripts/journey/personal_best.gd")
const History = preload("res://scripts/journey/score_history.gd")
const SECTION := "run_library"
const KEEP := 20
const PIN_LIMIT := 50
var key := ""
var legs: Array[int] = []
var prior: Array = []
var at := 0
var saved := false
var flash := 0.0
var device := ""

const Shadows = preload("res://scripts/journey/shadow_store.gd")
var file := ""

static func index_list(cfg: ConfigFile,name: String) -> Array:
	var ids = cfg.get_value(SECTION,name,[])
	var result := []
	if ids is Array:
		var limit := PIN_LIMIT if name=="pins" else KEEP
		for id in ids.slice(0,limit):
			if id is String and id not in result and read(cfg,id): result.append(id)
	return result

static func entries(cfg: ConfigFile) -> Array:
	var output := index_list(cfg,"pins")
	for id in index_list(cfg,"recent"):
		if id not in output: output.append(id)
	return output

static func read(cfg: ConfigFile,id: String) -> Dictionary:
	var data = cfg.get_value(SECTION,id,{})
	if not data is Dictionary or not data.get("score") is int or data.score<=0: return {}
	if not data.get("mode") in ["skill","daily","solo","album","mini"] or not data.get("code") is int: return {}
	if not data.get("item") is String or not data.get("edition") is int: return {}
	if not data.get("raw") is int or not data.get("gifts") is Array: return {}
	if not data.get("shadow","") is String or not data.get("samples","") is String: return {}
	if not data.get("device") is String or data.device.length()>32: return {}
	if not data.get("guided",false) is bool or data.gifts.size()>19: return {}
	if data.edition<0 or data.edition>0xffffffff or data.code<0 or data.code>99999999: return {}
	if data.score>0xffffffff or data.raw<0 or data.raw>0xffffffff: return {}
	if data.mode=="skill":
		if data.code!=0 or not data.item.is_valid_ascii_identifier(): return {}
		if not preload("res://data/workshop.json").data.any(func(r): return r.id==data.item and r.kind=="solo"): return {}
		var prefix := "skill_%08x_%s_v"%[data.edition,data.item]
		if not id.begins_with(prefix) or not id.ends_with("_") or not id.trim_prefix(prefix).trim_suffix("_").is_valid_int(): return {}
	elif not History.route(id) or data.code==0 or id!="%s_%08x_%08d"%[data.mode,data.edition,data.code]: return {}
	if not data.get("best") is Array or not data.get("legs") is Array: return {}
	if data.legs.size()>8 or data.best.size()!=data.legs.size(): return {}
	for ms in data.best+data.legs:
		if not ms is int or ms<0 or ms>0xffffffff: return {}
	for field in ["adjustments","triggers"]:
		var counts = data.get(field,{})
		if not counts is Dictionary or counts.size()>6: return {}
		for k in counts:
			if not counts[k] is int or counts[k]<-0xffffffff or counts[k]>0xffffffff: return {}
			if field=="triggers" and (not k is int or k<0 or k>=6 or counts[k]<0): return {}
			if field=="adjustments" and k not in ["seal","chain","guard","circuit","goal","fall"]: return {}
	for gift in data.gifts:
		if not gift is int or gift<0 or gift>=19: return {}
	return data

static func toggle(cfg: ConfigFile,id: String) -> bool:
	if not read(cfg,id): return false
	var pins := index_list(cfg,"pins")
	if id in pins:
		pins.erase(id)
		touch(cfg,id,pins)
	elif pins.size()<PIN_LIMIT: pins.append(id)
	else: return false
	cfg.set_value(SECTION,"pins",pins)
	return true

static func touch(cfg: ConfigFile,id: String,pins: Array) -> void:
	var recent := index_list(cfg,"recent")
	recent.erase(id)
	recent.push_front(id)
	while recent.size()>KEEP:
		var expired = recent.pop_back()
		if expired is String and expired not in pins and cfg.has_section_key(SECTION,expired):
			cfg.erase_section_key(SECTION,expired)
	cfg.set_value(SECTION,"recent",recent)

# Import the two pre-library caches before a new course can replace either.
static func import_pair(cfg: ConfigFile,save_path: String) -> void:
	for suffix in [".today",".last"]:
		var path: String = save_path+suffix
		if not FileAccess.file_exists(path): continue
		var f := FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()<=12 or f.get_length()>Shadow.LIMIT*4+12 or f.get_length()%4: continue
		var edition := f.get_32()
		var code := f.get_32()
		var score := f.get_32()
		if not code or code>99999999 or not score: continue
		var mode := "daily" if suffix==".today" else "solo"
		var id := "%s_%08x_%08d"%[mode,edition,code]
		if cfg.has_section_key(SECTION,id) or not History.route(id): continue
		var bytes := f.get_buffer(f.get_length()-12)
		var checksum := Shadows.put(save_path,id,bytes,cfg)
		if not checksum: continue
		cfg.set_value(SECTION,id,{"item":"","edition":edition,"mode":mode,"code":code,"score":score,
			"raw":0,"legs":[],"best":[],"device":"—","gifts":[],"guided":false,"shadow":checksum})
		touch(cfg,id,index_list(cfg,"pins"))

func begin(cfg: ConfigFile,ghost,id: String,ui) -> void:
	key = id
	file = ui.game.settings.path
	device = "PAD" if ui.pad else ("TOUCH" if ui.touch() else "KB")
	at = 0
	legs.clear()
	flash = 0
	saved = false
	var data := read(cfg,key)
	var history = History.read(cfg,"split_best",key,[])
	prior = history if history is Array and history.size()<=8 else []
	if not prior.all(func(v): return v is int and v>0): prior = []
	if data and (ghost.best==0 or data.score<=ghost.best):
		var bytes := PackedByteArray()
		if data.get("shadow") is String: bytes = Shadows.fetch(file,key,data.shadow)
		elif data.get("samples") is String: bytes = Shadows.legacy(data.samples)
		if bytes:
			ghost.previous = bytes
			ghost.best = data.score
		else:
			data.erase("shadow")

func mark(ms: int) -> void:
	legs.append(maxi(1,ms-at))
	at = ms
	flash = 1.65

func delta(i: int) -> String:
	if i>=prior.size() or i>=legs.size(): return "—"
	return "%+.2f"%[(legs[i]-prior[i])*0.001]

func store(cfg: ConfigFile,ghost,mode: String,code: int,score: int,gifts: Array,item := "",guided := false,effects = null) -> void:
	if saved: return
	saved = true
	var best := legs.duplicate()
	for i in mini(prior.size(),legs.size()): best[i] = mini(prior[i],legs[i])
	cfg.set_value("split_best",key,best)
	History.compact(cfg,file)
	if mode in ["race","standard","baton"]: return
	var data := read(cfg,key)
	if not data or score<data.score or (score==data.score and not data.get("shadow") and not data.get("samples")):
		var bytes: PackedByteArray = ghost.samples
		if ghost.best>0 and ghost.best<score and ghost.previous:
			bytes = ghost.previous
			score = ghost.best
			data = {"raw":0,"legs":[],"device":"—","gifts":[],"guided":false}
		else:
			data = {"raw":at,"legs":legs.duplicate(),"device":device,"gifts":gifts.duplicate(),"guided":guided}
		if effects and data.raw>0:
			data.adjustments = effects.adjustments.duplicate()
			data.triggers = effects.triggers.duplicate()
		data.merge({"item":item,"mode":mode,"code":code,"score":score,"edition":ghost.edition(mode),
			"shadow":Shadows.put(file,key,bytes,cfg)},true)
	if data.legs.size()==legs.size(): data.best = best
	elif data.legs.is_empty(): data.best = []
	cfg.set_value(SECTION,key,data)
	touch(cfg,key,index_list(cfg,"pins"))
