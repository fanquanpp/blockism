extends RefCounted
const Film = preload("res://scripts/art/paper_cinema.gd")
## Ambient conversation never consumes a gameplay button. Urgent cues borrow
## the caption lane and pause the reading clock, as do the wheel and menus.
const STYLE = preload("res://data/ui/presentation.tres")
const Print = preload("res://scripts/art/story_print.gd")
const NAMES := "红黄蓝紫白橙灰"
const PLATES := ["roof","letter","seed","shoot","bloom","sea","mill","fold","ticket","trace","fibres","city","ring","layers"]
# Keep metadata with its translated fragment even when the street changes.
class Card:
	var name_id: int
	var source: String
	var text: String
	var stage: int
	var art: int
	var entrance: String
	var pace: float

	func _init(who: int, original: String, row: String, page: int, cue: Dictionary) -> void:
		name_id = who
		source = original
		text = row
		stage = page
		art = PLATES.find(cue.get("plate","auto"))
		entrance = cue.get("motion","still")
		pace = clampf(cue.get("pace",1.0),0.7,2.0)

var current: Card
var variation := 0
var plate := -1
var motion := ""
var pending: Array[Card] = []
var speaker := -1
var words := ""
var age := 0.0
var duration := 1.0
var elapsed := 0.0
var lane := Rect2()
var muted := false
var occluded := false

func clear() -> void:
	pending.clear()
	current = null
	age = 0
	occluded = false
	words = ""
	speaker = -1
	elapsed = 0
	lane = Rect2()

func enqueue(utterance: String,stage := 0,cue := {}) -> void:
	if utterance.length()<3 or not NAMES.contains(utterance[0]): return
	var source := utterance.substr(2).trim_prefix("“").trim_suffix("”")
	var body := Ui.Lang.text(source)
	for row in wrap_lines(body,38 if Ui.Lang.language==1 else 23,1,true):
		pending.append(Card.new(NAMES.find(utterance[0]),source,row,stage,cue))

static func wrap_lines(body: String, width: int, size: int, by_count := false) -> Array[String]:
	var rows: Array[String] = []
	while body:
		var end := mini(width,body.length()) if by_count else body.length()
		while not by_count and end>1 and Ui.BODY.get_string_size(body.left(end),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			end -= 1
		if end<body.length():
			if body[end] in "。，、！？：；」.,!?": end = maxi(1,end-1)
			for j in range(end-1,int(end*0.36),-1):
				if body[j] in (" 。！？；，、.!?," if by_count else " "):
					end = j+1
					break
		rows.append(body.left(end).strip_edges())
		body = body.substr(end).strip_edges()
	return rows

var original := ""

func advance(factor: float) -> void:
	age = 0
	if pending.is_empty():
		words = ""
		speaker = -1
		return
	current = pending.pop_front()
	variation = current.stage
	plate = current.art
	motion = current.entrance
	speaker = current.name_id
	original = current.source
	words = current.text
	duration = maxf(2.3,STYLE.reading_time(words,1.0))*factor*current.pace

func idle() -> bool:
	return muted or (not words and pending.is_empty())

func tick(g: Main, dt: float) -> void:
	if occluded or muted or g.overlay.wheel.visible or g.captions.text or g.overlay.screen!="play":
		return
	elapsed += dt
	if elapsed<0.42:
		return
	age += dt
	if age>=duration or (not words and not pending.is_empty()):
		advance(g.settings.option("reading"))

func visible(g: Main) -> bool:
	return not muted and not words.is_empty() and not g.captions.text and not g.overlay.wheel.visible

func clear_lane(ui, rect: Rect2, scale: float) -> bool:
	if not ui.bounds.encloses(rect): return false
	var g: Main = ui.game
	for p in g.players:
		if rect.grow(27*scale).has_point(g.camera.unproject_position(p.position)):
			return false
	if not ui.touch(): return true
	if g.helpers.local_pair():
		for key in ui.pair_deck.boxes:
			if rect.intersects(key): return false
		return true
	var deck: TouchDeck = ui.deck
	var count := g.players.size()
	for key in deck.NAMES:
		if key=="sprint" and not deck.show_sprint: continue
		if key=="team" and count<2: continue
		var padded := rect.grow(deck.radii[key]+8)
		for i in (count if key=="team" else 1):
			var at: Vector2 = deck.team_pos(i,count) if key=="team" else deck.positions[key]
			if padded.has_point(at): return false
	return true

func fallback(ui, size: Vector2, scale: float) -> Rect2:
	var v: Rect2 = ui.bounds
	# Try the top, then either shoulder. Use the actual measured card,
	# including its wrapped lines, for every touch and actor clearance check.
	for row in [0.0,1.0]:
		var y: float = v.position.y+112*scale+row*(size.y+10)
		for x in [v.get_center().x-size.x/2,v.position.x+18,v.end.x-size.x-18]:
			var rect := Rect2(Vector2(x,y).round(),size)
			if clear_lane(ui,rect,scale): return rect
	return Rect2()

func draw(ui, band: Rect2) -> void:
	var g: Main = ui.game
	lane = Rect2()
	if not visible(g):
		return
	# Until a valid lane is actually drawn, do not consume any reading time.
	occluded = true
	var v: Rect2 = ui.bounds
	var scale := clampf(minf(v.size.x/1280.0,v.size.y/720.0),0.74,1.55)
	var narrow := band.size.x<maxf(262,438*scale)
	var w := minf(646*scale,v.size.x-36 if narrow else band.size.x-22)
	if w<240: return
	var font_size := roundi(22.0*scale*float(g.settings.option("text_scale")))
	var h := 103*scale
	var border := 6*scale
	var art_w := (h-2*border)*1.6
	if w<520*scale:
		art_w = minf(art_w,w*0.27)
	var margin := art_w+26*scale
	var available := w-margin-26*scale
	font_size = clampi(font_size,14,34)
	var wrapped := wrap_lines(words,int(available),font_size)
	while wrapped.size()>2 and font_size>14:
		font_size -= 1
		wrapped = wrap_lines(words,int(available),font_size)
	var rows := wrapped.size()
	var pitch := font_size+4*scale
	h = maxf(h,44*scale+rows*pitch)
	var bottom := minf(band.end.y-6,v.end.y-(25 if ui.touch() else 54)*scale)
	lane = Rect2(roundf(band.get_center().x-w/2),roundf(bottom-h),w,h)
	if narrow or not clear_lane(ui,lane,scale):
		lane = fallback(ui,lane.size,scale)
		if not lane.has_area(): return
	occluded = false
	var ink := Geometries.get_def(speaker).color if speaker<6 else Color("797c83")
	var pos := lane.position
	var tint := ink.darkened(0.23) if speaker not in [1,4] else (Color("916007") if speaker==1 else Print.BLACK)
	Print.sheet(ui,lane,ink,18*scale)
	var image_rect := Rect2(pos+Vector2(border,(h-art_w/1.6)*0.5),Vector2(art_w,art_w/1.6))
	if not SettingsManager.reduced_motion:
		var ease_out: float = pow(1.0-clampf(age/0.65,0,1),3)
		if motion=="lift": image_rect.position.y += border*ease_out
		if motion=="unfold":
			var inset := image_rect.size.x*0.12*ease_out
			image_rect.position.x += inset
			image_rect.size.x -= inset
	Film.Players.classic(ui,image_rect,clampi(variation,0,9),age,speaker)
	var crease := pos.x+art_w+border*2
	for i in 9:
		var t := Vector2(crease,pos.y+(i+0.45)*h/9)
		ui.draw_line(t,t+Vector2(0,4*scale),Color(Print.BLACK,0.32),scale)
	var x := pos.x+margin
	var base := pos.y+23*scale
	var badge := Vector2(x+10*scale,base)
	if speaker==6:
		ui.draw_arc(badge,8*scale,0,TAU,36,ink,4*scale,true)
	else:
		Ink.actor(ui,speaker,badge,21*scale)
	Ink.text(ui,Vector2(x+28*scale,base+6*scale),NAMES[speaker],roundi(17*scale),tint,true,54*scale)
	var guide := Vector2(x+88*scale,base)
	var span := lane.end.x-22*scale-guide.x
	ui.draw_line(guide,guide+Vector2(span,0),Color(Print.BLACK,0.22),scale)
	var frac := 1.0 if SettingsManager.reduced_motion else clampf(age/duration,0,1)
	ui.draw_line(guide,guide+Vector2(span*frac,0),tint,scale*1.8)
	for j in 3:
		var tick_at := Vector2(lane.end.x-(26+j*5)*scale,base)
		ui.draw_line(tick_at+Vector2(-2,4)*scale,tick_at+Vector2(2,-4)*scale,tint,1.5*scale)
	var yy := pos.y+36*scale+(h-40*scale-rows*pitch)*0.5+font_size
	for i in rows:
		var at := Vector2(x,yy+i*pitch)
		ui.draw_string(Ui.BODY,at.round(),wrapped[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Print.BLACK)
