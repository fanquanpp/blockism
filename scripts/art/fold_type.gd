extends RefCounted
## One optical box for all three scripts. Keep the type upright as the ink settles.
static func point_size(localized: String) -> int:
	var size: int = [94,79,74][Ui.Lang.language]
	var width := Ui.TITLE.get_string_size(localized,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	return floori(size*474.0/width) if width>474 else size

static func wordmark(g: CanvasItem, baseline: Vector2, phase: float, localized: String) -> void:
	var size := point_size(localized)
	var origin := (baseline+Vector2(0,8*(1-phase))).round()
	for layer in [3,1,0]:
		var color := Ink.PAPER if layer==0 else (Color("b6a383") if layer==1 else Color("a03f31"))
		g.draw_string(Ui.TITLE,origin+Vector2(-1 if layer==3 else 0,layer),localized,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color,phase))

static func width_for(localized: String) -> float:
	return Ui.TITLE.get_string_size(localized,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size(localized)).x
