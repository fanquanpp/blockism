extends RefCounted
## Keys remain the authored Chinese strings. Match whole sentences first,
## then longest segments for composed counters, bindings and room labels.
const TABLE = preload("res://data/ui/locales.json")
const NAMES := ["简体中文","English","日本語"]
static var language := 0
static var by_initial := {}
static var cache := {}

static func initial(cfg: ConfigFile, locale: String) -> int:
	var saved = cfg.get_value("access","language",-1)
	if saved is int and saved>=0 and saved<NAMES.size(): return saved
	var tag := locale.strip_edges().to_lower().replace("-","_").get_slice("_",0)
	var detected := 0 if tag=="zh" else 2 if tag=="ja" else 1
	cfg.set_value("access","language",detected)
	return detected

static func choose(value: Variant) -> void:
	language = value if value is int and value in [0,1,2] else 0
	cache.clear()
	if language!=0 and by_initial.is_empty():
		for key: String in TABLE.data:
			if not by_initial.has(key[0]):
				by_initial[key[0]] = []
			by_initial[key[0]].append(key)
		for words in by_initial.values():
			words.sort_custom(func(a: String,b: String): return a.length()>b.length())

static func text(source: String) -> String:
	if language==0 or source.is_empty():
		return source
	if TABLE.data.has(source):
		return TABLE.data[source][language-1]
	if cache.has(source):
		return cache[source]
	# Bypass segmented lookup for already formatted Latin text and numbers.
	var has_cjk:=false
	for j in source.length():
		if source.unicode_at(j)>=0x4e00 and source.unicode_at(j)<=0x9fff:
			has_cjk=true
			break
	if not has_cjk: return source
	var result := ""
	var i := 0
	var translated := false
	while i<source.length():
		var matched := ""
		for key: String in by_initial.get(source[i],[]):
			if source.substr(i,key.length())==key:
				matched = key
				break
		if language==1 and i>0 and (translated or matched) and source[i] not in " 。，、！？）./:" and source[i-1] not in " （/":
			result += " "
		translated = not matched.is_empty()
		if translated:
			result += TABLE.data[matched][language-1]
			i += matched.length()
		else:
			result += source[i]
			i += 1
	if cache.size()>=768:
		cache.clear()
	cache[source] = result
	return result
