extends RefCounted
## Only earned stamps persist. Live steps always come from reversible puzzle state.
const SIDE = preload("res://data/side_tasks.json")
const EVENTS = preload("res://data/story_events.json")
const ROOMS = preload("res://data/story_rooms.json")

static func migrate(cfg: ConfigFile) -> void:
	if cfg.has_section("quests"):
		for key in cfg.get_section_keys("quests"):
			var id := key.get_slice("/",0)
			var valid: bool = EVENTS.data.has(id) and cfg.get_value("quests",key) is bool and cfg.get_value("quests",key)
			if valid and key!=id:
				valid = key.count("/")==1 and EVENTS.data[id].quest.get("optional",{}).has(key.get_slice("/",1))
			if not valid: cfg.erase_section_key("quests",key)
	elif not cfg.has_section_key("version","quest_log"):
		# Legacy read is a high-water mark, not proof of each intermediate solve.
		var n = cfg.get_value("chapter1","read",0)
		if n is int and n>0 and n<=ROOMS.data.size():
			cfg.set_value("quests",ROOMS.data[n-1].id,true)
		if cfg.get_value("chapter1","seat",false) is bool and cfg.get_value("chapter1","seat",false):
			cfg.set_value("quests","ch01.page.connection/seat",true)
	cfg.set_value("version","quest_log",1)

static func record(cfg: ConfigFile,id: String,signal_id: String) -> bool:
	if not EVENTS.data.has(id): return false
	var key := id
	if signal_id!="clear":
		if not EVENTS.data[id].quest.get("optional",{}).has(signal_id): return false
		key += "/"+signal_id
	if cfg.get_value("quests",key,false)==true: return false
	cfg.set_value("quests",key,true)
	cfg.set_value("version","quest_log",1)
	return true

static func label(id: String,folded: bool,progress: int,opened: bool,seat: bool) -> String:
	var task: Dictionary = EVENTS.data[id].quest
	var title: String = task.title[Ui.Lang.language]
	if opened and task.has("optional") and not seat:
		return "◇  "+str(task.optional.seat[Ui.Lang.language])
	var count := 0
	for step in task.steps:
		if opened or (step=="fold" and folded) or (step.begins_with("step") and progress>=step.to_int()):
			count += 1
	return ("◆  "+title) if opened else "%s   %d / %d"%[title,count,task.steps.size()]

## Counters read existing slot records. Replaying a puzzle cannot farm progress.
static func counters(cfg: ConfigFile) -> Dictionary:
	var result := {"marks":0,"folds":0,"pages":0}
	if cfg.has_section("marks"):
		for k in cfg.get_section_keys("marks"):
			if cfg.get_value("marks",k): result.marks += 1
	for i in 6:
		if cfg.get_value("chapter1","fold%d"%i,false): result.folds += 1
	for id in EVENTS.data:
		if cfg.get_value("quests",id,false): result.pages += 1
	return result

static func objective(source: String) -> String:
	match source:
		"marks": return ["在不同街区拾取刻印。","Collect seals in different streets.","別々の街区で刻印を集める。"][Ui.Lang.language]
		"folds": return ["在错页册中解开不同的折页。","Solve different folds in the archive.","手帳で別々の折り紙の謎を解く。"][Ui.Lang.language]
	return ["完成不同纸页的主线任务。","Complete objectives on different pages.","別々のページで目標を達成する。"][Ui.Lang.language]
