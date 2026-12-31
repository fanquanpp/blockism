extends RefCounted
## Saved per journey. Pointer capture, fullscreen and GPU resources stay transient.
const SERIES := ["悬浮纸城","角色立绘","故事版画","双人剪影"]
const START := [0,6,13,27,45]
var bookmarks := START.slice(0,SERIES.size())
var active_page := 0
var variant_id := 0
var rotation := Vector2.ZERO
var clock := 0.0
var stopped := false
var clean := false
var flat_print := false
var plates := {}

static func group(page: int) -> int:
	for i in SERIES.size():
		if page<START[i+1]: return i
	return 0

static func folio_number(page: int) -> String:
	var series := group(page)
	return "%02d  /  %02d"%[page-START[series]+1,START[series+1]-START[series]]

func remember() -> void:
	bookmarks[group(active_page)] = active_page
	plates[active_page] = [variant_id,rotation,clock]

func select(page: int) -> void:
	if page==active_page or page<0 or page>=START[-1]: return
	remember()
	restore_page(page)

func restore_page(page: int) -> void:
	active_page = page
	bookmarks[group(page)] = page
	var state: Array = plates.get(page,[0,Vector2.ZERO,0.0])
	variant_id = state[0]
	rotation = state[1]
	clock = state[2]

func load_from(cfg: ConfigFile, page: int) -> void:
	bookmarks = START.slice(0,SERIES.size())
	plates.clear()
	clean = false
	flat_print = cfg.get_value("atelier","flat_print",false)==true
	var pause_value = cfg.get_value("atelier","paused",false)
	stopped = pause_value is bool and pause_value
	for i in SERIES.size():
		var mark = cfg.get_value("atelier","series_"+str(i),START[i])
		if mark is int and mark>=START[i] and mark<START[i+1]: bookmarks[i] = mark
	for i in START[-1]:
		var row = cfg.get_value("atelier","plate_"+str(i),[])
		if not row is Array or row.size()!=3: continue
		var edition: int = row[0] if row[0] is int and row[0] in [0,1,2] else 0
		var pose: Vector2 = row[1] if row[1] is Vector2 and row[1].is_finite() else Vector2.ZERO
		var t: float = row[2] if row[2] is float and is_finite(row[2]) and row[2]>=0 and row[2]<1e8 else 0.0
		plates[i] = [edition,pose.clamp(Vector2(-PI,-1.35),Vector2(PI,1.35)),t]
	restore_page(page)

func store(cfg: ConfigFile) -> void:
	remember()
	cfg.set_value("atelier","paused",stopped)
	cfg.set_value("atelier","flat_print",flat_print)
	for i in SERIES.size(): cfg.set_value("atelier","series_"+str(i),bookmarks[i])
	for i in plates:
		var key:="plate_"+str(i)
		if plates[i]==[0,Vector2.ZERO,0.0]:
			if cfg.has_section_key("atelier",key): cfg.erase_section_key("atelier",key)
		elif cfg.get_value("atelier",key,[])!=plates[i]:
			cfg.set_value("atelier",key,plates[i])
