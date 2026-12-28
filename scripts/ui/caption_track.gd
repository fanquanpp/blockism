extends RefCounted
## One room owns one timeline. Urgent feedback interrupts narration, which
## gets another reading window. Obsolete action prompts never form a backlog.
const STYLE = preload("res://data/ui/presentation.tres")
enum Kind { PLACE, STORY, ACTION }
var text := ""
var kind := Kind.PLACE
var remaining := 0.0
var duration := 0.0
var pending := ""
var factor := 1.0

func clear() -> void:
	text = ""
	pending = ""
	remaining = 0.0
	duration = 0.0

func post(line: String, type := Kind.ACTION) -> void:
	if line.is_empty() or (text==line and remaining>0):
		return
	if type==Kind.ACTION and kind==Kind.STORY and remaining>STYLE.fade:
		pending = text
	text = line
	kind = type
	duration = STYLE.reading_time(Ui.Lang.text(line),factor)
	remaining = duration

func tick(dt: float) -> void:
	remaining = maxf(0,remaining-dt)
	if remaining>0:
		return
	text = ""
	if pending:
		var story := pending
		pending = ""
		post(story,Kind.STORY)

func alpha(quiet: bool) -> float:
	if text.is_empty():
		return 0.0
	if quiet:
		return 1.0
	return smoothstep(0,STYLE.fade,minf(duration-remaining,remaining))
