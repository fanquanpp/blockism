@tool
extends Node2D
## Anchored at bottom centre. Shape once per text or viewport change.
const LIBRARY = preload("res://data/ui/icons.tres")
@export_multiline var sample := "图纸上，这里本来没有它。":
	set(value):
		sample = value
		queue_redraw()
@export var sample_icon := "":
	set(value):
		sample_icon = value
		queue_redraw()
@export_range(150,1000) var sample_width := 480:
	set(value):
		sample_width = value
		queue_redraw()
@export var font: Font:
	set(value):
		font = value
		queue_redraw()
@export var paper := Color("f6eedc"):
	set(value):
		paper = value
		queue_redraw()
@export var stock := Color("11141ef5"):
	set(value):
		stock = value
		queue_redraw()
@export var accent := Color("f34932"):
	set(value):
		accent = value
		queue_redraw()
@export_range(14,40) var font_size := 23:
	set(value):
		font_size = value
		queue_redraw()
@export_range(4,24) var padding := 8:
	set(value):
		padding = value
		queue_redraw()
var paragraph := TextParagraph.new()
var box := Rect2()
var icon := ""
var progress := -1.0
var last := []
var inset := 0.0

func layout(value: String, width: float, face: Font, px: int, symbol: String) -> void:
	var key := [value,width,face,px,symbol,padding]
	if last==key:
		return
	last = key
	icon = symbol
	inset = 46.0 if icon else 23.0
	var available := maxf(1,width-inset*2)
	paragraph.clear()
	paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var longest := 0.0
	for line in value.split("\n"):
		longest = maxf(longest,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
	paragraph.width = minf(available,ceilf(longest)+2)
	paragraph.add_string(value,face,px)
	var size := Vector2(paragraph.width+inset*2,maxf(42,ceilf(paragraph.get_size().y)+padding*2))
	box = Rect2(Vector2(-size.x/2,-size.y),size)

func present(value: String, anchor: Vector2, width: float, scale_text: float, dye: Color, opacity: float, symbol := "", ratio := -1.0) -> Rect2:
	layout(Ui.Lang.text(value),width,font,roundi(font_size*scale_text),symbol)
	visible = true
	position = anchor.round()
	modulate.a = opacity
	if not SettingsManager.reduced_motion:
		position.y += roundf((1.0-opacity)*5.0)
	accent = dye
	progress = ratio
	queue_redraw()
	return Rect2(position+box.position,box.size)

func _draw() -> void:
	if Engine.is_editor_hint() or last.is_empty():
		if not font:
			return
		layout(sample,sample_width,font,font_size,sample_icon)
	var a := box.position
	var b := box.end
	var notch := 11.0
	draw_colored_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b-Vector2(0,notch),b-Vector2(notch,0),Vector2(a.x,0)]),stock)
	draw_rect(Rect2(a,Vector2(4,box.size.y)),accent)
	draw_colored_polygon(PackedVector2Array([b-Vector2(0,notch),b-Vector2(notch,notch),b-Vector2(notch,0)]),accent.darkened(0.25))
	if progress>=0:
		preload("res://scripts/ui/fold_meter.gd").draw(self,Vector2(a.x+5,-3),box.size.x-notch-9,progress,accent,paper,0.42)
	if icon and LIBRARY.icons.has(icon):
		draw_texture_rect(LIBRARY.icons[icon],Rect2(a.x+12,box.get_center().y-12,24,24),false,accent)
		draw_texture_rect(LIBRARY.icons["book"],Rect2(b.x-34,box.get_center().y-10,20,20),false,Color(paper,0.75))
	paragraph.draw(get_canvas_item(),(a+Vector2(inset,(box.size.y-paragraph.get_size().y)/2)).round(),paper)
