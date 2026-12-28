@tool
extends Node2D
## F6 previews the same icon resources and paper strips used by the HUD.
const LIBRARY = preload("res://data/ui/icons.tres")
const STYLE = preload("res://data/ui/presentation.tres")
@export var typeface: Font
@export_range(0,32) var tip_index := 4:
	set(value):
		tip_index = value
		refresh()
@export_range(260,620,10) var width := 480:
	set(value):
		width = value
		refresh()
@export_range(0.9,1.3,0.1) var text_scale := 1.0:
	set(value):
		text_scale = value
		refresh()
@export var dye := Color("ffcd47"):
	set(value):
		dye = value
		refresh()
@export_multiline var story := "图纸上，这里本来没有它。":
	set(value):
		story = value
		refresh()

func _ready() -> void:
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not Engine.is_editor_hint():
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			tip_index = posmod(tip_index+(1 if event.keycode==KEY_RIGHT else -1),STYLE.tips.size())

func selected() -> String:
	return STYLE.tips.keys()[tip_index%STYLE.tips.size()]

func refresh() -> void:
	if not is_node_ready() or STYLE.tips.is_empty():
		return
	var key := selected()
	var tip = $Hint
	var subtitle = $Subtitle
	for strip in [tip,subtitle]:
		strip.sample_width = width
	tip.font_size = roundi(18*text_scale)
	tip.sample_icon = key
	tip.accent = dye
	tip.sample = STYLE.tips[key]
	subtitle.font_size = roundi(23*text_scale)
	subtitle.sample = story
	queue_redraw()

func label(at: Vector2, text: String, px: int, color: Color, span: float) -> void:
	draw_string(typeface,at,text,HORIZONTAL_ALIGNMENT_CENTER,span,px,color)

func _draw() -> void:
	if not typeface or STYLE.tips.is_empty():
		return
	var paper := Color("f6eedc")
	var muted := Color("abb5c4")
	var key := selected()
	draw_rect(Rect2(-1200,-800,3800,2320),Color("171b24"))
	draw_rect(Rect2(36,34,7,42),dye)
	draw_string(typeface,Vector2(59,64),"图鉴   /   BLOCKISM     +     PAPER LIBRARY",HORIZONTAL_ALIGNMENT_LEFT,-1,23,paper)
	label(Vector2(714,59),"HUD    /    %03d   ·   %d px    /    %d%%"%[tip_index+1,width,roundi(text_scale*100)],18,dye,528)
	for i in LIBRARY.icons.size():
		var id: String = LIBRARY.icons.keys()[i]
		var anchor := Vector2(36+83*(i%8),108+82*floori(i/8.0))
		var tint := dye if id==key else paper
		draw_rect(Rect2(anchor,Vector2(78,77)),Color("353444") if id==key else Color("202631"))
		draw_texture_rect(LIBRARY.icons[id],Rect2(anchor+Vector2(21,9),Vector2(36,36)),false,Color.WHITE if id.ends_with("_print") else tint)
		label(anchor+Vector2(0,66),id,12,dye if id==key else muted,78)
	draw_rect(Rect2(718,108,526,569),Color("292e3a"))
	draw_circle(Vector2(981,245),99,Color(dye,0.11))
	draw_texture_rect(LIBRARY.icons[key],Rect2(917,181,128,128),false,dye)
	label(Vector2(718,375),key.to_upper(),22,paper,526)
	label(Vector2(718,651),"LEFT  /  RIGHT     ·     %02d   /   %02d"%[tip_index+1,STYLE.tips.size()],15,muted,526)
