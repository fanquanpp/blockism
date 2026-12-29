class_name Ink
extends RefCounted
## One library for controls, diegetic signs and the field guide.
const LIBRARY = preload("res://data/ui/icons.tres")
const PAPER := PrintArt.PAPER
const NIGHT := PrintArt.DARK
const GOLD := PrintArt.GOLD
const MINT := Color("88edd6")
const BLUE := Color("68d4ed")
const MUTED := Color("b7b9c5")

static func asset(id: String) -> Texture2D:
	return LIBRARY.icons.get(id,LIBRARY.icons.get("mark"))

static func stamp(g: CanvasItem, id: String, at: Vector2, size: float, tint := PAPER) -> void:
	var s := Vector2.ONE * size
	g.draw_texture_rect(asset(id),Rect2(at - s / 2,s),false,tint)

static func actor(g: CanvasItem, id: int, at: Vector2, size: float, tint := Color.WHITE) -> void:
	stamp(g,Geometries.get_def(id).slug + "_print",at,size,tint)

static var audit_text := Callable()

static func text(g: CanvasItem, at: Vector2, value: String, size := 20, color := PAPER, bold := false, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	value = Ui.Lang.text(value)
	var font := Ui.HEAD if bold else Ui.BODY
	if width > 0:
		var w := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		if w > width:
			size = maxi(13, floori(size * width / w))
	if audit_text.is_valid(): audit_text.call(value,font,size,width)
	g.draw_string(font,at.round(),value,align,width,size,color)

static func center(g: CanvasItem, at: Vector2, value: String, size := 20, color := PAPER, bold := false, width := 220.0) -> void:
	text(g,at + Vector2(-width/2,size*0.36),value,size,color,bold,width,HORIZONTAL_ALIGNMENT_CENTER)

static func dash(g: CanvasItem, a: Vector2, b: Vector2, color: Color, weight := 2.0) -> void:
	g.draw_dashed_line(a,b,color,weight,7,true,true)
