class_name Ui

const Lang = preload("res://scripts/ui/locale_book.gd")
const CHINESE = preload("res://assets/fonts/NotoSansSC-VF.ttf")
const JAPANESE = preload("res://assets/fonts/NotoSansJP-VF.ttf")

static func use_language(index: Variant) -> void:
	Lang.choose(index)
	var jp := Lang.language==2
	for font: FontVariation in [BODY,HEAD,TITLE]:
		font.base_font = JAPANESE if jp else CHINESE
		font.fallbacks = [CHINESE if jp else JAPANESE]


static var BODY: Font
static var HEAD: Font
static var TITLE: Font
static var LIGHT: Font

static var _base: Font
static var _weights := {}


static func init_font() -> void:
	_base = load("res://assets/fonts/NotoSansSC-VF.ttf")
	if _base is FontFile:

		_base.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_base.hinting = TextServer.HINTING_NORMAL
		_base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_base.generate_mipmaps = true
	if _base == null:

		var sf := SystemFont.new()
		sf.font_names = PackedStringArray([
			"Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "SimHei", "Noto Sans CJK SC",
		])
		_base = sf
	BODY = preload("res://data/ui/body.tres")
	HEAD = preload("res://data/ui/headline.tres")
	TITLE = weight(900, 2)
	LIGHT = BODY


static func _tag(s: String) -> int:
	return (s.unicode_at(0) << 24) | (s.unicode_at(1) << 16) | (s.unicode_at(2) << 8) | s.unicode_at(3)


static func weight(w: int, spacing := 0) -> Font:
	var key := "%d_%d" % [w, spacing]
	if _weights.has(key):
		return _weights[key]
	var fv := FontVariation.new()
	fv.base_font = _base
	if spacing != 0:
		fv.spacing_glyph = spacing

	var ot := {}
	ot[_tag("wght")] = w
	fv.variation_opentype = ot
	_weights[key] = fv
	return fv
