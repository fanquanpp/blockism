extends SceneTree
const Log = preload("res://scripts/journey/quest_log.gd")
const Env = preload("res://scripts/world/environment.gd")
const Dialogue = preload("res://scripts/ui/street_dialogue.gd")
const ScriptData = preload("res://scripts/journey/chapter_one.json")
var errors := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("chapter1","read",4)
	Log.migrate(cfg)
	check(cfg.get_section_keys("quests").size()==1,"no forged earlier stamps")
	cfg.set_value("quests","bad",true)
	cfg.set_value("quests","ch01.page.intro/seat",true)
	cfg.set_value("quests","ch01.page.echo","bad")
	Log.migrate(cfg)
	check(cfg.get_section_keys("quests").size()==1,"sanitize invalid stamps")
	var last := "ch01.page.connection"
	check(Log.record(cfg,last,"seat") and not Log.record(cfg,last,"seat"),"optional once")
	check(not Log.record(cfg,last,"step1"),"no partial achievement")
	var copy := ConfigFile.new()
	copy.parse(cfg.encode_to_text())
	Log.migrate(copy)
	check(copy.get_value("quests",last+"/seat",false),"saved optional")
	copy.set_value("marks","1",true)
	copy.set_value("chapter1","fold1",true)
	copy.set_value("chapter1","fold1",true)
	check(Log.counters(copy)=={"pages":1,"marks":1,"folds":1},"isolated, unique counters")
	check(Log.counters(cfg)=={"pages":1,"marks":0,"folds":0},"other slot unaffected")
	var last_launch := {}
	check(Env.launch(last_launch,0,1,false),"launch")
	check(not Env.launch(last_launch,0.1,1,true),"held")
	check(Env.launch(last_launch,0.1,2,false),"independent")
	var cooldown: float = Env.RULES.data.bellows.recharge
	if cooldown>0:
		check(not Env.launch(last_launch,cooldown/2,1,false),"cooldown")
		check(is_equal_approx(Env.refill(last_launch,cooldown/2,1),0.5),"refill display")
	check(Env.launch(last_launch,cooldown,1,false),"rearm")
	var count := 0
	for lang in 3:
		Ui.Lang.choose(lang)
		for i in Log.ROOMS.data.size():
			var page: Dictionary = Log.ROOMS.data[i]
			var cues: Dictionary = Log.EVENTS.data[page.id].cues
			var lines: Array = ScriptData.data[int(page.dialogue)].lines
			var offset := 0
			var d := Dialogue.new()
			for trigger in ["enter","fold","step1","step2","step3","clear"]:
				if not cues.has(trigger): continue
				var cue: Dictionary = cues[trigger]
				while offset<int(cue.end):
					d.enqueue(lines[offset],i,cue)
					offset += 1
					count += 1
				while not d.pending.is_empty():
					d.advance(1)
					check(d.speaker in range(7) and d.words!="" and d.duration>0,"valid line")
					check(d.variation==i and d.plate==d.PLATES.find(cue.plate) and d.motion==cue.motion,"cue metadata")
			check(offset==lines.size(),"all script lines")
			d.clear()
			check(d.idle(),"empty queue")
	print("PRODUCTION errors=",errors," lines=",count)
	quit(errors)
