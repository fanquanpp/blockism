extends Node2D
const PauseSheet = preload("res://scripts/ui/pause_sheet.gd")
const FoldPrint = preload("res://scripts/ui/fold_print.gd")
const GameplayHUD = preload("res://scripts/ui/gameplay_hud.gd")
const GameTime = preload("res://scripts/core/game_time.gd")
const Machines = preload("res://scripts/art/paper_machines.gd")
const Cover = preload("res://scripts/journey/cover.gd")
const PAPER := Ink.PAPER
const DARK := Ink.NIGHT
const BLUE := Ink.BLUE
const LABELS := ["冲刺","蓄力","翻转","隐没","描边","系线"]
var wheel := preload("res://scripts/ui/companion_wheel.gd").new()
var prefs := preload("res://scripts/ui/preferences.gd").new()
var remembered := {}
var moved := 1.0
var opening := preload("res://scripts/journey/opening.gd").new()
var nav_state := Vector2i.ZERO
var swipe_from := {}
var pad_idle := 0.0
var teller:=preload("res://scripts/journey/ink_teller.gd").new()
var pointer_distance:=0.0
var pointer_anchor := Vector2(-200,-200)
var assist_from := "pause"
var help_from := "title"
var travel := preload("res://scripts/ui/fast_travel.gd").new()
var pair_deck := preload("res://scripts/ui/pair_deck.gd").new()
var book_from := "title"
var expedition:
	get: return game.expedition
var game: Main
var screen := "title"
var leave_from := ""
var quit_app := false
var discard_warning := false
var blocked_keys := {}
var last_back_ms := -1000
var rt_down := {}

var focus := 0
var elapsed := 0.0
var idle_draw := 0.0
var next_sky_refresh := 0
const FIBRES = preload("res://assets/ink/rag_stock.png")
var age := 0.0
var hot := ""
var widgets := {}
var held := {}
var touch_origins := {}

# Contacts outlive a page. A gesture notification never starts a second press.
func filter_contact(e: InputEventScreenTouch) -> bool:
	var id := e.index
	if e.canceled or not e.pressed:
		# Android may carry long_press on the matching UP as well.
		return not touch_origins.erase(id)
	if e.long_press: return true
	if touch_origins.has(id):
		if screen!="play" or e.position.distance_to(touch_origins[id])<32: return true
		deck.release(id)
		held.erase(id)
		swipe_from.erase(id)
	if not touch_origins.is_empty() and screen!="play" and not fighting():
		if screen!="title" or not held.is_empty() or over(to_local(e.position),true)!="": return true
	touch_origins[id] = e.position
	return false
var deck := TouchDeck.new()
@onready var story_strip = $Subtitle
@onready var hint_strip = $Hint
var hint_offset := 0.0
var prompt_age := 0.0
var prompt_port := -1
var encounter := preload("res://scripts/ui/encounter.gd").new()
var guide := FieldGuide.new()
var miniature:SubViewport
var relief:SubViewport
var portrait: SubViewport
var controller := preload("res://scripts/ui/gamepad.gd").new()
var cursor := preload("res://scripts/ui/paper_cursor.gd").new()
var room_view := false
var pad := false:
	set(value):
		if pad!=value:
			pad_idle = 0
			controller.stop()
		pad = value
var detected := false
var keyboard_menu := false
var bounds := Rect2()
var quick := preload("res://scripts/ui/quick_tools.gd").new()
var music_book := preload("res://scripts/ui/music_book.gd").new()
var gallery := preload("res://scripts/ui/scenery_book.gd").new()
var plate := Node2D.new()
var collection := preload("res://scripts/ui/cover_collection.gd").new()
var cover_act := 0
var cover_time := 0.0
var cover_rng := RandomNumberGenerator.new()
var taps: Array[Vector3] = []

func save_reader() -> void:
	if screen not in ["book","gallery"]: return
	if screen=="gallery": gallery.remember()
	music_book.remember()
	game.settings.save_archive(guide)

func reset_collection() -> void:
	music_book.close()
	guide = FieldGuide.new()
	game.settings.restore_archive(guide)
	collection.action = 0
	collection.preview = -1
	collection.refresh(game)
	turn_cover()
	# A fading skyline from another slot must never appear over a locked page.
	gallery.hide()
	gallery.queue_free()
	gallery = preload("res://scripts/ui/scenery_book.gd").new()
	gallery.hide()
	gallery.show_behind_parent = true
	add_child(gallery)

func cover_palette() -> int:
	return collection.choices[1] if collection.choices[1]>=0 else cover_act

func turn_cover() -> void:
	var pool := collection.available
	if collection.choices[0]>=0:
		cover_act = collection.choices[0]
	elif pool.size()==1:
		cover_act = pool[0]
	else:
		cover_act = pool[posmod(pool.find(cover_act)+cover_rng.randi_range(1,pool.size()-1),pool.size())]
	cover_time = 0
	plate.queue_redraw()

func impression(point: Vector2) -> void:
	if taps.size()>=8:
		taps.pop_front()
	taps.append(Vector3(point.x,point.y,0))

func draw_taps() -> void:
	for tap in taps:
		var center := to_local(Vector2(tap.x,tap.y))
		var t := tap.z/0.32
		var fade := 1.0-smoothstep(0.1,1,t)
		var radius := 12.0 if SettingsManager.reduced_motion else 5+28*(1-pow(1-t,3))
		for i in 4:
			var v := Vector2.from_angle(PI*0.5*i+0.36)
			var point := center+v*radius
			var wing := v.orthogonal()*3.4
			var tint := PAPER if i%2 else Ink.GOLD
			draw_colored_polygon(PackedVector2Array([point+wing,point-wing,point+v*9]),Color(DARK,fade*0.8))
			draw_colored_polygon(PackedVector2Array([point+wing-v,point-wing-v,point+v*7]),Color(tint,fade))



func connect_game(main: Main) -> void:
	game = main
	game.settings.restore_archive(guide)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	deck.setup(self)
	detected = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	Input.joy_connection_changed.connect(_on_pad)
	cover_rng.randomize()
	collection.setup(self)
	add_child(music_book)
	gallery.hide()
	gallery.show_behind_parent = true
	add_child(gallery)
	add_child(plate)
	plate.show_behind_parent = true
	plate.draw.connect(func():
		plate.draw_rect(Rect2(-1400,-900,4000,2700),DARK)
		Cover.print_city(plate,cover_act,cover_palette(),collection.hour(),collection.sky[1],collection.sky[2]))
	open("title")
	adjust()

func keys_only() -> bool:
	return not OS.has_feature("mobile") and game.settings.option("keys_only")

func input_mode_changed() -> void:
	hot=""
	held.erase(-1)
	swipe_from.erase(-1)
	deck.release(-1)
	if prefs.slider and prefs.finger==-1:prefs.release(self,true)
	if music_book.drag_id==-1:music_book.drag_id=-2
	guide.exhibition.release_drag()
	wheel.cancel()
	if fighting():
		var b=game.chapter.trail.battle
		b.view.controls.mode="keys"
		for id in [-1,"mouse1","mouse2","mouse3"]:b.held.erase(id)
		b.keys.clear()
	keyboard_menu=keys_only()
	cursor.idle=0
	pointer_distance=0
	queue_redraw()

func touch() -> bool:
	return (detected or (not keys_only() and game.settings.option("touch"))) and not pad

# Extra logical width goes to navigation lists and longer localized labels.
var rail_extra := 0.0
var safe_until := 0
var safe_view := Vector2.ZERO
var safe_bounds := Rect2()
var layout_screen := ""
var layout_fit := -1.0
var layout_bounds := Rect2()
var layout_rail := false

func adjust() -> void:
	var v := get_viewport_rect().size
	bounds = Rect2(Vector2.ZERO,v)
	if OS.has_feature("mobile"):
		var now := Time.get_ticks_msec()
		if v!=safe_view or now>=safe_until or screen!=layout_screen:
			safe_view = v
			safe_until = now+250
			var safe := Rect2(DisplayServer.get_display_safe_area())
			var ratio := v / Vector2(DisplayServer.window_get_size()).maxf(1.0)
			safe_bounds = bounds.intersection(Rect2(safe.position*ratio,safe.size*ratio))
		if safe_bounds.has_area(): bounds = safe_bounds
	# A physical inset relative to the shorter side keeps identical edge distances.
	var margin: float = prefs.previous if prefs.slider=="ui_margin" else game.settings.option("ui_margin")
	var inset := roundf(minf(bounds.size.x,bounds.size.y)*margin)
	if inset>0: bounds = bounds.grow(-inset)
	var preferred := float(game.settings.option("ui_scale")) if screen not in ["play","layout","gallery"] else 1.0
	var rail := screen in ["settings","help","pad_layout"]
	if screen=="book": rail=not guide.index_open and not (guide.tab==5 and guide.exhibition.clean)
	if screen=="expedition": rail=expedition.phase in ["home","files"]
	if layout_screen==screen and layout_bounds==bounds and layout_fit==preferred and rail==layout_rail and not prefs.slider:
		if screen in ["play","layout"]: deck.layout(bounds)
		return
	layout_screen = screen
	layout_fit = preferred if not prefs.slider else -1.0
	layout_bounds = bounds
	layout_rail = rail
	rail_extra = 0.0
	if screen in ["play","layout"]:
		position = Vector2.ZERO
		scale = Vector2.ONE
		deck.layout(bounds)
	else:
		var fit := minf(bounds.size.x/1280,bounds.size.y/720)
		# Keep the slider under the pointer until release.
		if prefs.slider in ["ui_scale","ui_margin"]:
			fit = scale.x
		elif screen!="gallery":
			# Maintain safe margins for the outer controls on 4:3 and cutout devices.
			fit = minf(fit*preferred,minf(bounds.size.x/1216.0,bounds.size.y/698.0))
		scale = Vector2.ONE*fit
		position = bounds.get_center() - Vector2(640,360)*fit
		if rail:
			rail_extra = clampf(roundf((bounds.size.x/fit-1280)*0.5),0,164)
			position.x += rail_extra*fit*0.5

var navigation := preload("res://scripts/ui/page_router.gd").new()

func open(next: String) -> void:
	navigation.enter(self,next)

func ask_leave(quit: bool) -> void:
	if screen=="leave":
		return
	if screen=="play": remembered["pause"] = 0
	leave_from = "pause" if screen=="play" else screen
	quit_app = quit
	discard_warning = false
	open("leave")
	game.settings.flush()
	Sfx.play("ui_open",-5)

func finish_leave() -> void:
	if screen!="leave":
		return
	if not discard_warning and not game.settings.flush():
		discard_warning = true
		focus = 0
		hot = ""
		held.clear()
		widgets.clear()
		Sfx.play("ui_error")
		return
	if quit_app:
		get_tree().quit()
	else:
		game.to_title()

func back() -> void:
	navigation.back(self)

func reset_targets() -> void:
	widgets.clear()
	held.clear()
	swipe_from.clear()
	hot=""
	queue_redraw()

func register(rect: Rect2, action: String) -> void:
	widgets[action] = rect

# Large illustrations can contain an entire swipe. Cancel a tap even when
# the finger returns to the original tile. Readers and the atlas keep paging.
func overview_taps() -> bool:
	return screen=="quick" or (screen=="book" and guide.index_open) or (screen=="expedition" and expedition.phase in ["studio","cabinet","skills","pairs"])

func cancel_tile_drag(id:int,point:Vector2) -> void:
	if swipe_from.has(id) and overview_taps() and point.distance_squared_to(swipe_from[id])>32.0*32.0:
		held.erase(id)
		swipe_from.erase(id)
		queue_redraw()

func over(at: Vector2, finger := false) -> String:
	# Exact targets always win. Expand into empty gutters only, including on
	# cutout screens where the canvas is scaled and shifted inside safe bounds.
	var closest := ""
	var distance := 14.0
	var allow_margin := finger and screen not in ["play","layout","gallery"] and not (screen=="book" and guide.exhibition.clean)
	for action in widgets:
		var rect: Rect2 = widgets[action]
		if rect.has_point(at):
			return action
		if allow_margin:
			var d := at.distance_to(at.clamp(rect.position,rect.end))
			if d<distance:
				closest = action
				distance = d
	if closest!="": return closest
	if screen=="book" and guide.tab==5 and guide.exhibition.clean: return "art_surface"
	return "sky_surface" if screen=="gallery" and gallery.clean else ""

func trigger(action: String, step := 1) -> void:
	if action: navigation.interacted.emit()
	if action=="overview_open":
		if screen=="expedition": action="xp_"+expedition.book.options()[expedition.book.focus]
		elif screen=="quick": action=quick.entries(game)[focus]
		elif screen=="book" and guide.index_open: action="island_"+str(guide.index_cursor)
	if screen=="book":
		if action=="show_index":
			guide.show_index(self)
			return
		if action=="see_portrait":
			guide.index_kind=1
			guide.open_item(self,guide.page,FieldGuide.Origin.ABILITY)
			return
		if guide.index_open and action!="back":
			if action.begins_with("island_"):
				guide.open_item(self,action.trim_prefix("island_").to_int())
				return
			if action in ["following","previous"]:
				guide.index_key(self,KEY_RIGHT if action=="following" else KEY_LEFT)
				return
			if action=="index_switch":
				guide.index_key(self,KEY_F)
				return
			guide.index_open=false
		if action=="art_clean" and guide.exhibition.clean and guide.origin_page!=FieldGuide.Origin.READER:
			back()
			return
	if screen=="gallery" and gallery.index_open and action.begins_with("street_"):
		gallery.select_index(action)
		return
	if screen in ["book","gallery"]: queue_redraw()
	if screen=="book" and (action.begins_with("tab") or action.begins_with("entry") or action in ["following","previous"]):
		if action.begins_with("tab"): guide.choose(action.right(1).to_int())
		elif action.begins_with("entry"): guide.pick(action.trim_prefix("entry").to_int())
		else: guide.turn(1 if action=="following" else -1)
		music_book.sync()
		music_book.drag_id = -2
		held.clear()
		swipe_from.clear()
		widgets.clear()
		queue_redraw()
		return
	if screen=="book" and guide.tab==5 and action.begins_with("art_"):
		var before := guide.page
		guide.exhibition.command(guide,action)
		if action in ["art_clean","art_medium"] or before!=guide.page:
			guide.command_index = 0
			swipe_from.clear()
			held.clear()
			widgets.clear()
			queue_redraw()
		return
	if screen=="expedition" and expedition.phase=="board" and action.begins_with("tile_"):
		action = "xp_"+action.trim_prefix("tile_")
	if screen in ["title","pause"] and action in actions():
		focus = actions().find(action)
	if action=="quick":
		quick.open(self)
		return
	if screen=="quick" and action!="back":
		quick.choose(self,action)
		return
	if screen in ["travel","atlas"]:
		travel.trigger(self,action)
		return
	if action=="memory_map" and screen=="book":
		if book_from in ["atlas","travel"]:
			open(book_from)
			travel.select(self,guide.page)
			travel.detail = true
			travel.change(self)
		else:
			travel.begin(self,true,guide.page)
		return
	if screen=="play" and action.begins_with("portal_"):
		game.wells.request(action.trim_prefix("portal_").to_int())
		return
	if action=="team_exit":
		game.to_title()
		return
	if game.duet.active and action in ["atlas","book","assist"]:
		return

	if action == "":
		return
	if action.begins_with("xp_") or action in ["back","diagram","following","previous"] or action.begins_with("group"):
		pass # These controls play their own confirmation or rejection.
	elif SettingsManager.DEFAULTS.get(action) is bool:
		Sfx.play("ui_toggle_off" if game.settings.option(action) else "ui_toggle_on",-4)
	elif action in SettingsManager.RANGES or action in ["smaller","larger"]:
		if action!="sfx":
			Sfx.play("ui_slider",-5)
	elif action in ["settings","book","layout","help","expedition"]:
		Sfx.play("ui_open",-5)
	else:
		Sfx.play("ui_click",-3)
	# Settings rows can share names with live commands (recall, pause, book, slots).
	if screen=="settings":
		if action in ["backup_preferences","repair_preferences"] and not prefs.key_capture:
			prefs.repair(self,action)
			return
		if prefs.key_capture and action not in ["cancel_capture","back"]:
			return
		if action=="ink_update":
			teller.check(self)
			return
		if action=="credits":
			focus = actions().find("credits")
			prefs.confirm = 0
			open("credits")
			return
		if action in SettingsManager.KEY_DEFAULTS:
			prefs.step(self,action,step)
			return
		if action.begins_with("keypage"):
			prefs.change_page(self,action.right(1).to_int())
			return
	if screen=="title" and action in ["language","language_back"]:
		Ui.use_language(posmod(Ui.Lang.language+(-1 if action=="language_back" else 1),Ui.Lang.NAMES.size()))
		game.settings.cfg.set_value("access","language",Ui.Lang.language)
		game.settings.commit()
		queue_redraw()
		return
	if screen in ["assist","chapter"] and action.begins_with("sheet_"):
		game.chapter.choose(self,int(action.trim_prefix("sheet_")))
		return
	match action:
		"inspect":
			var entry := encounter.page
			open("book")
			if entry>=0 and screen=="book":
				guide.choose(1)
				guide.pick(entry)
		"music_toggle","music_replay","music_next","music_prev","music_disc": music_book.control(action)
		"gallery","gallery_card","street_book":
			gallery.streets = action=="street_book"
			gallery.index_open = gallery.streets
			open("gallery")
		"street_index": gallery.show_index()
		"apply_0","apply_1","apply_2","apply_3","apply_4","apply_5": collection.choose(self,action.right(1).to_int())
		"sky_prev","sky_next": gallery.turn(1 if action=="sky_next" else -1)
		"sky_light": gallery.daylight()
		"sky_freeze":
			gallery.frozen = not gallery.frozen
			guide.pending_save = 0.7
		"sky_clean","sky_surface":
			gallery.clean = not gallery.clean
			widgets.clear()
			held.clear()
			queue_redraw()
		"cabinet": expedition.workshop.show(game,"cabinet")
		"slots":
			expedition.workshop.direct_files = true
			expedition.book.page(self,"files")
			expedition.book.focus = expedition.slot
			open("expedition")
		"archive": game.chapter.menu()
		"lesson":
			expedition.workshop.guidance = (expedition.workshop.guidance+1)%4
			expedition.workshop.assisted = true
			queue_redraw()
		"workshop":
			if game.running: game.to_title()
			expedition.workshop.route_parent = ""
			expedition.workshop.show(game,"studio")
		"start": game.play()
		"assist": open("assist")
		"resume": open("play")
		"passage": game.wells.request()
		"atlas":
			if game.running and screen=="play":
				if game.chapter.active: open("atlas")
				else: travel.begin(self,true)
		"travel": travel.begin(self)
		"frontier":
			var destination := game.frontier()
			if destination!=game.index:
				game.enter(destination,false)
				open("play")
		"exit": ask_leave(true)
		"stay": back()
		"depart": finish_leave()
		"title": ask_leave(false)
		"recall":
			game.recall()
			open("play")
		"book","settings","layout","pad_layout","pause","help","expedition": open(action)
		"cancel_capture": prefs.capture(self,KEY_ESCAPE)
		"defaults": prefs.reset(self)
		"diagram": guide.toggle()
		"smaller","larger": deck.resize_step(1 if action=="larger" else -1)
		"reset":
			deck.layout_size = -1.0
			if game.settings.cfg.has_section("layout"):
				game.settings.cfg.erase_section("layout")
			game.settings.commit()
		"back": back()
		_:
			if screen=="pad_layout" and action.begins_with("bind_pad_"):
				controller.change(self,action.trim_prefix("bind_pad_").to_int(),step)
			elif action.begins_with("group"):
				prefs.change_group(self,action.right(1).to_int())
			elif action.begins_with("xp_") and expedition:
				expedition.trigger(self,action)
			elif action.begins_with("slot"):
				game.roster.switch_to(action.right(1).to_int())
			elif action in SettingsManager.DEFAULTS:
				prefs.step(self,action,step)

## Offline playback tools can run in the background without consuming the next
## simulated gameplay event as a menu selection. Normal windows always pause.
var pause_on_blur := true

func _exit_tree() -> void:
	cursor.restore()

func fighting() -> bool:
	return screen=="chapter" and game.chapter.mode=="trail" and game.chapter.trail.panel=="battle" and game.chapter.trail.battle.page=="fight"

func _notification(what: int) -> void:
	if not game or not is_inside_tree():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if fighting():game.chapter.trail.leave(self,game.chapter)
		touch_origins.clear()
		held.clear()
		swipe_from.clear()
		pair_deck.clear()
		game.helpers.second.clear()
		deck.clear()
		prefs.release(self,true)
		guide.exhibition.release_drag()
		hot = ""
		wheel.cancel()
		music_book.drag_id = -2
		cursor.restore()
		controller.stop()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		ask_leave(true)
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var now := Time.get_ticks_msec()
		var fresh := now-last_back_ms>480
		last_back_ms = now
		if fresh:
			if screen=="title" and opening.active():
				opening.skip()
			else:
				back()
		return
	if (pause_on_blur and what == NOTIFICATION_APPLICATION_FOCUS_OUT) or what == NOTIFICATION_APPLICATION_PAUSED:
		prefs.release(self,true)
		guide.exhibition.release_drag()
		save_reader()
		if game.running or screen in ["book","gallery"]:
			game.settings.flush()
		blocked_keys.clear()
		rt_down.clear()
		game.settings.unfocused = true
		game.settings.mix()
		deck.clear()
		held.clear()
		swipe_from.clear()
		nav_state = Vector2i.ZERO
		hot = ""
		if screen == "play":
			open("pause")
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		game.settings.unfocused = false
		game.settings.mix()

func _on_pad(_id: int,connected: bool) -> void:
	if not connected and game.helpers.pad1==_id:
		game.helpers.pad1 = -1
		game.controls.axis = 0
	if not connected and game.helpers.pad2==_id:
		game.helpers.pad2 = -1
		game.helpers.second.clear()
		game.toast("P2  ·  手柄已断开，可用键盘继续")
	if not connected:
		if wheel.port==_id:
			wheel.cancel()
		rt_down.erase(_id)
		game.controls.release("rt"+str(_id))
		for source in blocked_keys.keys():
			if str(source).begins_with("pad"+str(_id)+"."):
				blocked_keys.erase(source)
		for source in game.controls.holds.keys():
			if str(source).begins_with("pad"+str(_id)+"."):
				game.controls.release(source)
	if not connected and controller.owner==_id:
		game.controls.axis = 0
		controller.stop()
		controller.owner = -1
		nav_state = Vector2i.ZERO
		if not pad:
			return
		deck.clear()
		pad = false
		nav_state = Vector2i.ZERO
		if screen=="play":
			open("pause")

func aim(index: int) -> void:
	if focus==index:
		return
	focus = index
	moved = 0
	Sfx.play("ui_hover",-5)

func pointer(at: Vector2, dragged := false) -> void:
	# Keyboard and pointer update one persistent focus. A gutter has no opinion.
	var item := over(at)
	if hot!=item: queue_redraw()
	hot = item
	if dragged or prefs.slider or item=="":
		return
	if screen=="book" and guide.index_open and item.begins_with("island_"):
		guide.index_cursor=item.trim_prefix("island_").to_int()
		return
	if screen=="quick":
		var tool := quick.entries(game).find(item)
		if tool>=0: aim(tool)
		return
	if screen=="expedition" and expedition and item.begins_with("xp_"):
		var entry: int = expedition.book.options().find(item.trim_prefix("xp_"))
		if entry>=0 and entry!=expedition.book.focus:
			expedition.book.focus = entry
			Sfx.play("ui_hover",-6)
		return
	if screen in ["chapter","assist"] and item.begins_with("sheet_"):
		aim(int(item.trim_prefix("sheet_")))
		return
	if screen=="pad_layout" and item.begins_with("bind_pad_"):
		aim(item.trim_prefix("bind_pad_").to_int())
		return
	if screen not in ["title","pause","settings","leave"]:
		return
	var index := actions().find(item)
	if index>=0:
		aim(index)

func ease_in() -> float:
	return 1.0 if SettingsManager.reduced_motion else smoothstep(0.0,0.42,moved)

func joystick(e: InputEventJoypadMotion) -> void:
	if e.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_TRIGGER_RIGHT]:
		return
	var threshold: float = game.settings.option("deadzone") if screen=="play" and e.axis==JOY_AXIS_LEFT_X else 0.55
	if controller.owner!=e.device and absf(e.axis_value)<=threshold and not (e.axis==JOY_AXIS_TRIGGER_RIGHT and rt_down.has(e.device)):
		return
	if absf(e.axis_value)>threshold:
		controller.owner = e.device
		pad = true
	if e.axis==JOY_AXIS_TRIGGER_RIGHT:
		var source := "rt"+str(e.device)
		if e.axis_value<0.28:
			rt_down.erase(e.device)
			game.controls.release(source)
		elif e.axis_value>0.55 and not rt_down.has(e.device):
			rt_down[e.device] = true
			pad = true
			if screen=="play":
				game.controls.press(source,"sprint")
		return
	var x := e.axis_value
	var axis := int(e.axis)
	var zone: float = game.settings.option("deadzone")
	if screen=="play" and axis==0:
		game.controls.axis = signf(x)*clampf((absf(x)-zone)/(0.85-zone),0,1)
		if is_zero_approx(game.controls.axis):
			game.controls.blocked_axis = false
	var stem := "axis%d.%d"%[e.device,axis]
	if absf(x)<0.34:
		nav_state[axis] = 0
		controller.stop(stem)
	if absf(x)<0.59:
		return
	pad = true
	hot = ""
	if nav_state[axis]==signi(roundi(x)):
		return
	nav_state[axis] = signi(roundi(x))
	if screen!="play" and not prefs.key_capture and not prefs.slider and game.settings.option("stick_nav"):
		var key := (KEY_LEFT if x<0 else KEY_RIGHT) if axis==0 else (KEY_UP if x<0 else KEY_DOWN)
		controller.start(self,stem,key)
		navigate(key)

func button_source(e: InputEvent) -> String:
	if e is InputEventJoypadButton:
		return "pad"+str(e.device)+"."+str(e.button_index)
	return "key"+str(e.physical_keycode if e.physical_keycode else e.keycode)

func _input(e: InputEvent) -> void:
	if not game:
		return
	if e is InputEventKey and e.ctrl_pressed and e.keycode==KEY_F8 and not prefs.key_capture and not OS.has_feature("mobile"):
		if e.pressed and not e.echo:
			game.settings.change("keys_only",not keys_only())
			input_mode_changed()
			game.toast("纯键盘" if keys_only() else "键鼠")
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouse:
		if keys_only() or e.device==InputEvent.DEVICE_ID_EMULATION:
			get_viewport().set_input_as_handled()
			return
		if e is InputEventMouseMotion and (keyboard_menu or pad) and e.button_mask==0:
			pointer_distance+=e.relative.length()
			if pointer_distance<12:return
		keyboard_menu=false
	if e is InputEventKey and e.pressed and not e.echo:pointer_distance=0
	if e is InputEventScreenTouch and filter_contact(e): return
	if e is InputEventScreenDrag and not touch_origins.has(e.index): return
	if fighting() and game.chapter.trail.battle.view.input(self,game.chapter.trail.battle,e):
		if (e is InputEventKey or e is InputEventJoypadButton) and not e.pressed:
			var released:=button_source(e)
			blocked_keys.erase(released)
			controller.stop(released)
			game.controls.release(released)
		get_viewport().set_input_as_handled()
		return
	if e.is_pressed() and not e.is_echo() and (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton):
		navigation.interacted.emit()
	if screen=="play" and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		if game.helpers.local_pair():
			if pair_deck.input(self,e): return
			if e is InputEventScreenTouch and e.pressed and not over(to_local(e.position)): return
		elif deck.route_action(self,e):
			return
	if screen=="play" and game.helpers.input(e):
		if e is InputEventKey or e is InputEventJoypadButton:
			if not e.pressed: blocked_keys.erase(button_source(e))
		return
	if screen=="play" and not game.duet.active and not (game.helpers.local_pair() and e is InputEventScreenTouch) and wheel.handle(self,e):
		return
	if e is InputEventMouseButton or (e is InputEventMouseMotion and not e.relative.is_zero_approx()):
		cursor.idle = 0
	if screen=="title" and opening.active():
		if e is InputEventScreenTouch and e.pressed:
			detected = true
			pad = false
			opening.skip()
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			pad = false
			opening.skip()
		elif (e is InputEventKey or e is InputEventJoypadButton) and e.pressed and not e.is_echo():
			pad = e is InputEventJoypadButton
			blocked_keys[button_source(e)] = true
			opening.skip()
		elif (e is InputEventKey or e is InputEventJoypadButton) and not e.pressed:
			blocked_keys.erase(button_source(e))
		return
	if e is InputEventJoypadMotion:
		joystick(e)
		return
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		var local := to_local(e.position)
		var pointer_id: int = e.index if e is InputEventScreenDrag else -1
		if e is InputEventScreenDrag: cancel_tile_drag(pointer_id,local)
		if screen=="book" and guide.tab==5 and guide.exhibition.drag(pointer_id,local):
			queue_redraw()
			return
		if held.get(pointer_id,"")=="diagram_seek" and widgets.has("diagram_seek"):
			guide.scrub(local.x,widgets.diagram_seek)
			queue_redraw()
			return
		if held.get(pointer_id,"")=="music_seek" and widgets.has("music_seek"):
			music_book.scrub(pointer_id,local.x,widgets.music_seek)
			return
		deck.move(pointer_id,local)
		if prefs.slider and prefs.finger==pointer_id:
			prefs.drag(self,pointer_id,local.x)
			return
		if e is InputEventScreenDrag or e.position.distance_to(pointer_anchor)>(4.0 if pad else 1.0):
			pointer_anchor = e.position
			if e is InputEventMouseMotion and e.relative.is_zero_approx():
				return
			pad = false
			pointer(local,e is InputEventScreenDrag or not held.is_empty())
		return
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		var point := to_local(e.position)
		var id := -1
		if e is InputEventScreenTouch:
			id = e.index
			keyboard_menu = false
			detected = true
			pad = false
		elif e.button_index != MOUSE_BUTTON_LEFT:
			if screen=="gallery" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				gallery.turn(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			if screen in ["travel","atlas"] and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				travel.turn(self,1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			if screen=="chapter" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				game.chapter.turn_page(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			if screen == "book" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				trigger("following" if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else "previous")
			return
		pad = false
		var pointer_action := over(point,e is InputEventScreenTouch)
		if screen=="book" and guide.tab==5 and guide.exhibition.clean and guide.exhibition.rotating(guide.page):
			if e.pressed:
				if guide.exhibition.drag_id!=-2: return
				if pointer_action=="art_surface": guide.exhibition.grab(id,point)
			elif guide.exhibition.drop(id):
				held.erase(id)
				swipe_from.erase(id)
				return
		if screen=="play" and touch() and (pointer_action.begins_with("portal_") or pointer_action=="passage" or pointer_action=="quick"):
			if deck.hit(point,game.players.size(),false) not in ["","stick"] or point.distance_to(deck.positions.stick)<deck.radii.stick*1.22:
				pointer_action = ""
		if e.pressed and screen=="title" and not pointer_action and opening.play_at(point,game.settings.option("note_volume")):
			held.erase(id)
			return
		if e.pressed:
			if screen=="book" and music_book.drag_id!=-2: return
			pointer(point)
			if pointer_action not in ["art_surface","sky_surface"] and (screen!="play" or pointer_action or (touch() and deck.positions.has("stick") and deck.hit(point,game.roster.slots.size(),false)!="")):
				impression(e.position)
				Sfx.play("key_press",-13 if screen=="play" else -9)
			if screen=="settings" and (prefs.slider or prefs.grab(self,pointer_action,id,point)):
				return
			var paging := screen in ["book","gallery","chapter","travel","atlas"]
			if screen=="book" and guide.tab==5 and guide.exhibition.clean: paging=pointer_action=="art_surface"
			if e is InputEventScreenTouch and (paging or overview_taps()):
				swipe_from[id] = point
			if pointer_action=="diagram_seek":
				guide.scrub(point.x,widgets.diagram_seek)
				held[id]=pointer_action
				swipe_from.erase(id)
				queue_redraw()
				return
			if pointer_action=="music_seek":
				if music_book.drag_id!=-2: return
				music_book.scrub(id,point.x,widgets.music_seek)
			if pointer_action:
				held[id] = pointer_action
			elif screen == "layout" or (screen == "play" and touch()):
				deck.press(self,id,point,screen == "layout")
		else:
			if e.canceled and deck.drag_id==id: deck.clear()
			else: deck.release(id)
			if prefs.slider and prefs.finger==id:
				if not e.canceled: prefs.drag(self,id,point.x)
				prefs.release(self,e.canceled)
				return
			if held.get(id,"")=="diagram_seek":
				if not e.canceled and widgets.has("diagram_seek"): guide.scrub(point.x,widgets.diagram_seek)
				held.erase(id)
				queue_redraw()
				return
			if held.get(id,"")=="music_seek":
				var bar: Rect2 = widgets.get("music_seek",Rect2())
				if music_book.drag_id==id and bar.has_area() and not e.canceled and absf(point.y-bar.get_center().y)<60:
					music_book.seek((point.x-bar.position.x)/bar.size.x)
				if music_book.drag_id==id:
					music_book.drag_id=-2
					queue_redraw()
				held.erase(id)
				swipe_from.erase(id)
				return
			if e is InputEventScreenTouch: cancel_tile_drag(id,point)
			if swipe_from.has(id):
				var origin: Vector2 = swipe_from[id]
				swipe_from.erase(id)
				if not e.canceled and screen in ["travel","atlas"] and absf(point.x-origin.x)>maxf(70,absf(point.y-origin.y)*1.4):
					travel.turn(self,1 if point.x<origin.x else -1)
					held.erase(id)
					return
				if not e.canceled and screen=="chapter" and game.chapter.mode in ["book","trail"] and absf(point.x-origin.x)>maxf(64,absf(point.y-origin.y)*1.4):
					game.chapter.turn_page(1 if point.x<origin.x else -1)
					held.erase(id)
					return
				if not e.canceled and screen=="gallery" and absf(point.x-origin.x)>maxf(65,absf(point.y-origin.y)):
					gallery.turn(1 if point.x<origin.x else -1)
					held.erase(id)
					return
				if not e.canceled and screen=="book" and guide.swipe(point-origin):
					music_book.sync()
					held.clear()
					swipe_from.clear()
					widgets.clear()
					queue_redraw()
					return
			var pressed: String = held.get(id,"")
			if e is InputEventScreenTouch and screen not in ["play","layout","gallery"] and pointer_action in ["","sky_surface"] and widgets.has(pressed):
				var target: Rect2 = widgets[pressed]
				if target.grow(19).has_point(point): pointer_action = pressed
			if pressed == pointer_action and pointer_action != "" and not e.canceled:
				if pointer_action in ["sky_surface","art_surface"]:
					held.erase(id)
					if pointer_action=="sky_surface" and gallery.clean: trigger("sky_clean")
					return
				var rect: Rect2 = widgets[pointer_action]
				var split := 0.705
				if screen=="settings":
					split = 0.83
				elif screen=="pad_layout":
					split = 1.0-101.0/rect.size.x
				trigger(pointer_action,-1 if point.x < rect.position.x + rect.size.x*split else 1)
			held.erase(id)
		return
	if not (e is InputEventKey or e is InputEventJoypadButton) or e.is_echo():
		return
	var using_pad := e is InputEventJoypadButton
	var key: int
	if using_pad:
		key = controller.MENU.get(e.button_index,0)
	else:
		key = e.keycode if e.keycode else e.physical_keycode
	var source := button_source(e)
	if not e.pressed:
		controller.stop(source)
		blocked_keys.erase(source)
		game.controls.release(source)
		return
	if blocked_keys.has(source):
		return
	var action := "" if using_pad else game.settings.mapped_key(e.physical_keycode if e.physical_keycode else key)
	if using_pad or prefs.key_capture or key in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or action in ["book","pause","toggle_fullscreen","hint_bridge","hint_echo"]:
		blocked_keys[source] = true
	pad = using_pad
	keyboard_menu = not using_pad
	if using_pad:
		controller.owner = e.device
		controller.start(self,source,key)
	else:
		controller.stop()
	hot = ""
	if prefs.slider:
		if key==KEY_ESCAPE:
			prefs.release(self,true)
		return
	if prefs.key_capture:
		if not using_pad:
			prefs.capture(self,e.physical_keycode if e.physical_keycode else key)
		elif key==KEY_ESCAPE:
			prefs.capture(self,KEY_ESCAPE)
		return
	if screen in ["chapter","assist","travel"]:
		if key==KEY_ESCAPE:
			back()
		else:
			navigate(key)
		return
	if screen=="leave":
		if key==KEY_ESCAPE:
			back()
		else:
			navigate(key)
		return
	# Remaps govern gameplay. Menu navigation retains an independent fallback
	# when a shortcut is assigned to Enter, a direction or a page key.
	var reserved := key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S,KEY_Q,KEY_E,KEY_TAB,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_R,KEY_O,KEY_K]
	if screen in ["book","gallery","atlas"] and key in [KEY_F,KEY_H,KEY_P,KEY_Y,KEY_G,KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN]:
		reserved = true
	var shortcut := screen=="play" or not reserved
	if action=="toggle_fullscreen" and OS.has_feature("pc") and shortcut and screen!="expedition":
		trigger("fullscreen")
		return
	if key==KEY_ESCAPE or (action=="pause" and shortcut and screen in ["play","pause"]):
		back()
		return
	if using_pad and screen=="help" and key==KEY_F1:
		back()
		return
	if using_pad and screen=="play":
		if e.button_index==JOY_BUTTON_DPAD_DOWN and game.wells.port>=0 and not game.chapter.active and not expedition.active:
			trigger("passage")
			return
		action = controller.play_action(e.button_index,game.settings)
		if action in ["undo","advice"]:
			if game.helpers.available() and not game.duet.active:
				if action=="undo": game.helpers.restore()
				else: game.helpers.request_hint()
			return
		if action in ["atlas","help","book"]:
			trigger(action)
			return
		if action:
			game.controls.press(source,action)
			return
	if screen=="expedition":
		navigate(key)
		return
	if ((using_pad and key==KEY_B) or (action=="book" and shortcut)) and screen in ["title","play","pause","book"]:
		if screen == "book":
			back()
		else:
			open("book")
		return
	if screen=="help" and action=="help" and shortcut and not using_pad:
		back()
		return
	if screen=="atlas" and ((using_pad and key==KEY_M) or (not using_pad and action=="atlas" and shortcut)):
		back()
		return
	if (screen=="play" or (screen=="pause" and shortcut)) and action=="soundtrack" and quick.available(game):
		open("book")
		guide.choose(4)
		return
	if (screen=="play" or (screen=="pause" and (shortcut or using_pad))) and (action=="quick_tools" or (screen=="pause" and using_pad and key==KEY_R)):
		trigger("quick")
		return
	if screen == "play":
		if game.duet.active and game.duet.finished and key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			game.to_title()
			return
		if game.chapter.dialogue.visible(game) and not action and key in [KEY_ENTER,KEY_KP_ENTER]:
			game.chapter.dialogue.advance(game.settings.option("reading"))
			return
		if action in ["help","atlas"]:
			trigger(action)
			return
		if action.begins_with("p2_"):
			return
		if action in ["undo","solo","record","restore","assist","advice"]:
			if game.helpers.available() and not game.duet.active and not e.is_echo():
				if action=="assist":
					open("assist")
				else:
					match action:
						"undo": game.helpers.restore()
						"solo": game.helpers.solo_reset()
						"record":
							game.helpers.remember(true)
							game.toast("已记录全队" if game.helpers.checkpoint else "等待同伴归队后记录")
						"restore": game.helpers.restore(true)
						"advice": game.helpers.request_hint()
			return
		if not expedition.active and (not action or action=="use_port"):
			if (action=="use_port" or key in [KEY_ENTER,KEY_KP_ENTER,KEY_DOWN]) and game.session.can_use_port(game):
				game.wells.request()
				return
		if action=="hint_bridge":
			trigger("reveal")
		elif action=="hint_echo":
			trigger("echo")
		elif action and action!="toggle_fullscreen":
			game.controls.press(source,action)
		return
	navigate(key)

func navigate(key: int) -> void:
	navigation.interacted.emit()
	if screen=="pause" and key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_A,KEY_S,KEY_D]:
		aim(PauseSheet.neighbor(focus,actions().size(),key))
		return
	if screen=="credits":
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: back()
		return
	if screen=="quick":
		if not pad and key==game.settings.physical("quick_tools") and key not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S,KEY_ENTER,KEY_SPACE,KEY_TAB]:
			back()
			return
		quick.key(self,key)
		return
	if screen in ["travel","atlas"] and not travel.shafts:
		travel.key(self,key)
		return
	if screen in ["assist","chapter"]:
		game.chapter.navigate(self,key)
		return
	if screen=="pad_layout":
		match key:
			KEY_UP,KEY_W: aim(posmod(focus-1,11))
			KEY_DOWN,KEY_S: aim(posmod(focus+1,11))
			KEY_Q,KEY_E,KEY_TAB: aim((focus+5)%10)
			KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
				if focus<10:
					controller.change(self,focus,-1 if key in [KEY_LEFT,KEY_A] else 1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: controller.change(self,focus,1)
		return
	if screen=="gallery":
		if gallery.index_open:
			gallery.index_key(key)
			return
		match key:
			KEY_UP,KEY_DOWN,KEY_W,KEY_S,KEY_I:
				if gallery.streets and not gallery.clean: gallery.show_index()
			KEY_LEFT,KEY_A,KEY_Q: trigger("sky_prev")
			KEY_RIGHT,KEY_D,KEY_E: trigger("sky_next")
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_H: trigger("sky_clean")
			KEY_F,KEY_P: trigger("sky_freeze")
			KEY_R,KEY_Y,KEY_TAB: trigger("sky_light")
		return
	if screen in ["atlas","travel"]:
		if key in [KEY_F,KEY_TAB]:
			trigger("room")
			return
		if key==KEY_R and not expedition.active:
			trigger("locate")
			return
		if room_view:
			if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
				back()
			return
		var i := game.wells.selected
		var row := floori(i/6.0)
		var col := i%6 if row%2==0 else 5-i%6
		match key:
			KEY_LEFT,KEY_A: col = maxi(0,col-1)
			KEY_RIGHT,KEY_D: col = mini(5,col+1)
			KEY_UP,KEY_W: row = mini(2,row+1)
			KEY_DOWN,KEY_S: row = maxi(0,row-1)
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: back()
		game.wells.selected = row*6+(col if row%2==0 else 5-col)
		return
	if screen=="leave":
		if key in [KEY_LEFT,KEY_A,KEY_UP]:
			aim(0)
		elif key in [KEY_RIGHT,KEY_D,KEY_DOWN]:
			aim(1)
		elif key==KEY_TAB:
			aim(1-focus)
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			trigger(actions()[focus])
		return
	if screen == "book":
		var old := Vector2i(guide.tab,guide.page)
		guide.navigate(self,key)
		if old!=Vector2i(guide.tab,guide.page):
			held.clear()
			swipe_from.clear()
			widgets.clear()
			music_book.drag_id = -2
		music_book.sync()
		queue_redraw()
		return
	if screen=="expedition":
		if expedition:
			expedition.key(self,key)
		return
	if screen=="ending":
		if key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_TAB]: aim(1-focus)
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: trigger("travel" if focus==1 else "title")
		return
	if screen in ["help","layout"]:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			back()
		elif screen=="layout" and key in [KEY_LEFT,KEY_RIGHT]:
			deck.resize_step(1 if key==KEY_RIGHT else -1)
		elif screen=="layout" and key in [KEY_UP,KEY_DOWN,KEY_TAB]:
			deck.selected = deck.NAMES[posmod(deck.NAMES.find(deck.selected)+(-1 if key==KEY_UP else 1),deck.NAMES.size())]
		elif key==KEY_R and screen=="layout":
			trigger("reset")
		return
	if screen=="title" and key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		if focus>=4 and focus<actions().size()-1:
			aim(4+posmod(focus-4+(1 if key in [KEY_RIGHT,KEY_D] else -1),actions().size()-5))
			return
		trigger("language" if key in [KEY_RIGHT,KEY_D] else "language_back")
		return
	var menu := actions()
	focus = clampi(focus,0,menu.size()-1)
	if screen=="settings":
		if key in [KEY_TAB,KEY_Q,KEY_E]:
			prefs.change_group(self,prefs.group+(-1 if key==KEY_Q else 1))
			return
		if key==KEY_R:
			prefs.reset(self)
			return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		trigger(menu[focus])
	elif key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_TAB]:
		aim(posmod(focus+(-1 if key in [KEY_UP,KEY_W] else 1),menu.size()))
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] and screen == "settings":
		if prefs.group==5:
			prefs.change_page(self,prefs.key_page+(1 if key in [KEY_RIGHT,KEY_D] else -1))
		elif menu[focus] in SettingsManager.DEFAULTS:
			trigger(menu[focus],1 if key in [KEY_RIGHT,KEY_D] else -1)
	elif key == KEY_O and screen!="settings":
		open("settings")
	elif key == KEY_K and screen!="settings":
		open("help")

func actions() -> Array:
	if screen=="leave":
		return ["stay","depart"]
	if screen == "pause":
		var menu := ["resume","recall","settings","title"]
		if expedition.workshop.live: return ["resume","recall","lesson","workshop","settings","title"]
		if game.duet.guest: menu.erase("recall")
		if game.helpers.available() and not game.duet.active:
			menu.insert(2,"assist")
		if expedition.active:
			menu.insert(2,"expedition")
		if game.session.street: menu.insert(menu.size()-2,"workshop")
		if quick.available(game): menu.insert(menu.size()-2,"quick")
		if travel.allowed(game): menu.insert(2,"travel")
		if travel.allowed(game) and game.frontier()!=game.index:
			menu.insert(2,"frontier")
		return menu
	if screen=="settings":
		return prefs.actions()+(["backup_preferences","repair_preferences"] if game.settings.preferences_failed else [])+["credits"]
	if screen=="credits": return ["back"]
	var list := ["start","workshop","cabinet","settings","slots","help"]
	if not OS.has_feature("mobile"):
		list.append("exit")
	list.append("language")
	return list

func _process(dt: float) -> void:
	if game:
		# The interface keeps ticking in menus, so sample windows stay bounded there.
		if game.samples: game.samples.render(game)
		adjust()
		wheel.tick(self,dt)
		var dialogue_up: bool = screen=="play" and (not game.captions.text.is_empty() or (game.chapter.dialogue.visible(game)))
		game.music.soundstage(GameTime.realtime(dt),dialogue_up,wheel.visible,game.settings.option("adaptive_mix"))
		controller.tick(self,dt)
		cursor.tick(self,dt)
		for i in range(taps.size()-1,-1,-1):
			taps[i].z += dt
			if taps[i].z>=0.32:
				taps.remove_at(i)
		collection.update_card(self)
		if screen=="chapter" and game.chapter.mode=="trail":
			var live:=fighting()
			game.chapter.trail.tick(dt,game)
			if game.chapter.trail.panel=="battle" and not live and not SettingsManager.reduced_motion:queue_redraw()
			if live:
				queue_redraw()
				if not fighting():
					focus=1
					widgets.clear()
					game.settings.save_progress()
					game.chapter.trail.battle.dirty=false
		preload("res://scripts/ui/expedition/presentation.gd").update(self)
		if screen=="book" and guide.tab==5:
			guide.exhibition.update(self,guide,dt)
		elif portrait:
			portrait.queue_free()
			portrait=null
		if screen=="book": music_book.sync()
		if screen=="title" and Time.get_ticks_msec()>=next_sky_refresh:
			next_sky_refresh = Time.get_ticks_msec()+30000
			plate.queue_redraw()
		if screen=="title" and not SettingsManager.reduced_motion and collection.choices[0]<0 and collection.available.size()>1:
			cover_time += dt
			if cover_time>=27.0:
				turn_cover()
		age += dt
		if screen=="book": guide.tick(self,dt)
		elif screen=="gallery" and guide.pending_save>0:
			guide.pending_save = maxf(0,guide.pending_save-dt)
			if guide.pending_save==0: save_reader()
		if screen=="expedition" and expedition.phase in ["board","proof"]: expedition.workshop.board.age += dt
		if screen=="title":
			for i in opening.impulses.size():
				opening.impulses[i] = maxf(0,opening.impulses[i]-dt*1.65)
		if screen=="title" and opening.active():
			opening.quiet = SettingsManager.reduced_motion
			opening.tick(dt)
			if opening.t>=opening.END:
				cover_time = maxf(cover_time,1.1)
		moved += dt
		prefs.confirm = maxf(0,prefs.confirm-dt)
		prefs.pulse = maxf(0,prefs.pulse-dt)
		if screen=="play":
			pad_idle += dt
			if SettingsManager.reduced_motion or not hint_strip.visible:
				hint_offset = 0.0
			elif game.captions.text.is_empty():
				hint_offset *= exp(-dt*16.0)
			if game.wells.port!=prompt_port:
				prompt_port = game.wells.port
				prompt_age = 0
			prompt_age += dt
			game.chapter.dialogue.tick(game,dt)
			if not game.chapter.active and not expedition.workshop.live and not expedition.album.active:
				encounter.tick(game,dt)
		if not SettingsManager.reduced_motion:
			elapsed += dt
		# Idle menus have only slow paper drift. Input, gameplay and entry stay full rate.
		idle_draw += dt
		var resting := (screen=="book" and guide.tab==4 and not music_book.playing and music_book.drag_id==-2 and music_book.pending<0) or (screen=="gallery" and (gallery.index_open or gallery.frozen or SettingsManager.reduced_motion))
		if screen=="book" and guide.tab==5 and guide.exhibition.drag_id==-2:
			resting = guide.exhibition.stopped or SettingsManager.reduced_motion
		var period := 0.10 if resting else 1.0/40.0
		var overview:bool=(screen=="expedition" and expedition.phase in ["studio","cabinet","skills","pairs"]) or (screen=="book" and guide.index_open) or screen in ["quick","atlas","travel"]
		if overview: period=0.2 if SettingsManager.reduced_motion else 1.0/30.0
		var animated_plate := screen=="book" and not overview and ((guide.tab<3 and not guide.paused and not SettingsManager.reduced_motion) or (guide.tab==5 and not resting))
		if (screen=="expedition" and not overview) or screen in ["play","title","layout"] or animated_plate or (screen=="gallery" and not resting) or (screen=="ending" and age<2.4) or (screen=="chapter" and game.chapter.mode=="puzzle") or age<0.6 or moved<0.4 or not taps.is_empty() or not held.is_empty() or prefs.slider or idle_draw>=period:
			idle_draw = 0
			queue_redraw()

func _draw() -> void:
	if not game:
		return
	var started := Time.get_ticks_usec() if game.samples else 0
	widgets.clear()
	if screen!="play" or game.players.is_empty():
		story_strip.hide()
		hint_strip.hide()
	match screen:
		"chapter","assist": game.chapter.draw(self)
		"title": title()
		"gallery": gallery.controls(self)
		"play":
			GameplayHUD.draw(self)
			if wheel.visible:
				story_strip.hide()
				hint_strip.hide()
			else:
				game.helpers.draw(self)
			if game.chapter.active and not wheel.visible:
				game.chapter.hud(self)
			wheel.draw(self)
		"travel": travel.draw(self)
		"atlas": travel.draw(self)
		"book":
			guide.draw(self)
			guide.draw_focus(self)
		"quick": quick.draw(self)
		"pause": pause_panel()
		"leave": leave_panel()
		"settings": preferences()
		"credits": preload("res://scripts/ui/credits_page.gd").draw(self)
		"pad_layout": controller.draw(self)
		"expedition":
			if expedition:
				expedition.draw(self)
		"help": help()
		"layout":
			draw_rect(bounds, Color(DARK,0.82))
			var hub := bounds.get_center()
			Ink.center(self,hub-Vector2(0,181),"点选调大小  ·  拖动调位置  ·  自动保存",21,PAPER,true,470)
			chip(Rect2(hub+Vector2(-201,-138),Vector2(74,68)),"缩小","smaller")
			chip(Rect2(hub+Vector2(127,-138),Vector2(74,68)),"放大","larger")
			var caption: String = deck.CAPTIONS[deck.NAMES.find(deck.selected)]
			Ink.center(self,hub-Vector2(0,110),caption+"   "+str(roundi(deck.scale_for(deck.selected)*100))+"%",25,Ink.GOLD,true,240)
			prefs.marks(self,hub-Vector2(0,85),deck.scale_stops(),deck.scale_index(),Ink.GOLD)
			chip(Rect2(bounds.get_center()-Vector2(204,36),Vector2(188,72)),"恢复默认","reset")
			chip(Rect2(bounds.get_center()+Vector2(14,-36),Vector2(188,72)),"完成","back",true)
			deck.draw(self,true)
		"ending":
			draw_rect(Rect2(-600,-500,2480,1720),Color(DARK,0.96))
			var t := 8.0 if SettingsManager.reduced_motion else age
			var petals := mini(6,1+floori(t*3))
			var center := Vector2(640,229)
			for i in 3:
				draw_arc(center,134+13*i,0,TAU,128,Color(Ink.GOLD,0.26-0.06*i),1,true)
			Machines.flower(self,center,0.88,t,petals)
			for i in petals:
				var angle := PI/3*i-PI/2
				var pos := center+Vector2.from_angle(angle)*174
				var bloom := smoothstep(0,0.38,t-i/3.0)
				Ink.actor(self,i,center.lerp(pos,0.8+0.2*bloom),42,Color(Color.WHITE,bloom))
			Ink.center(self,Vector2(640,456),"纸边开出了一朵花。",42,PAPER,true,960)
			var marks := SettingsManager.Save.count(game.settings.cfg,"marks")
			Ink.center(self,Vector2(640,519),"六位同行者     /     %d 枚刻印     /     谢谢你接住了它" % marks,20,Ink.GOLD,false,860)
			chip(Rect2(330,575,294,72),"返回标题","title",focus==0)
			chip(Rect2(656,575,294,72),"快速到达","travel",focus==1)
	if screen=="play" and expedition.workshop.instance: expedition.workshop.View.hud(self,false)
	controller.hints(self)
	draw_taps()
	if screen=="play" and not expedition.workshop.live and not expedition.active and not game.settings.failed and Time.get_ticks_msec()-game.settings.saved_at<950:
		Ink.center(self,bounds.position+Vector2(bounds.size.x-115,130 if pad else 111),"自动存档",16,PAPER,true,158)
	if game.settings.failed:
		Ink.center(self,Vector2(640,24),"无法写入进度，已保护原存档",19,Ink.GOLD,true,480)
	elif game.settings.preferences_failed and screen in ["title","pause","settings"]:
		Ink.center(self,Vector2(640,24),"共享设置不可用，本次调整仅在当前会话生效",17,Ink.GOLD,true,720)
	if game.samples: game.samples.ui.append(Time.get_ticks_usec()-started)

func facet(r: Rect2, bg: Color, raised := false) -> void:
	var v := r.position
	var w := r.end
	var c := minf(r.size.y*0.34,17)
	if screen not in ["play","layout"] and r.size.y>=45:
		var shift := Vector2(-2,4 if raised else 2)
		draw_colored_polygon([v+shift,Vector2(w.x-c,v.y)+shift,w+shift,Vector2(v.x,w.y)+shift],bg.darkened(0.38))
	if raised and not SettingsManager.reduced_motion:
		c *= 0.88+0.12*cos(elapsed*2.6)+0.28*(1-ease_in())
	var points := PackedVector2Array([v,Vector2(w.x-c,v.y),Vector2(w.x,v.y+c),w,Vector2(v.x,w.y)])
	if raised:
		draw_set_transform(Vector2(5,6))
		draw_colored_polygon(points,Color("090c1399"))
		draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(points,bg)
	if raised and r.size.x>90:
		var diagonal := Vector2(v.x+r.size.x*0.72,v.y)
		var base := Vector2(v.x+r.size.x*0.43,w.y)
		draw_colored_polygon([v,diagonal,base],Color(PAPER,0.07))
		draw_colored_polygon([base,diagonal,w],Color(DARK,0.085))
		draw_line(base,diagonal,Color(PAPER,0.16),1.0,true)
	var uv := PackedVector2Array()
	for pt in points:
		uv.append((pt-v)/Vector2(maxf(1,r.size.x),maxf(1,r.size.y)*3))
	draw_colored_polygon(points,Color(Color.WHITE,0.088 if raised else 0.036),uv,FIBRES)
	draw_line(v,Vector2(w.x-c,v.y),Color(PAPER,0.18 if raised else 0.055),1,true)
	var tip := Vector2(w.x-c,v.y)
	var corner := Vector2(w.x,v.y+c)
	draw_colored_polygon([tip,corner,tip+Vector2(-4,c+4)],Color(DARK,0.43))
	draw_colored_polygon([tip,tip+Vector2(0,c),corner],bg.lightened(0.33) if bg.get_luminance()<0.5 else bg.darkened(0.22))
	draw_line(tip,corner,Color(PAPER,0.69),1.0,true)

func chip(r: Rect2, name_text: String, action: String, selected := false) -> void:
	if printed_page() and r.size.y>=55 and r.size.x>=120:
		FoldPrint.button(self,r,name_text,action,selected)
		return
	var down := held.values().has(action)
	var over_button := hot==action
	var bg := PAPER if selected else Color("282e3a")
	if down:
		bg = Ink.GOLD
	elif over_button and not selected:
		bg = Color("384456")
	var visible_rect := r
	if not SettingsManager.reduced_motion:
		if navigation.revealing_root:
			var delay := clampf(r.position.y/720.0,0,1)*0.09
			visible_rect.position.y += 9.0*(1.0-smoothstep(delay,delay+0.68,age))
		if selected and not down:
			visible_rect.position.y -= 4.0*ease_in()
	if down:
		visible_rect.position += Vector2(2,2)
	facet(visible_rect,bg,not down and (selected or over_button))
	if selected:
		draw_rect(Rect2(visible_rect.position,Vector2(4,r.size.y)),PrintArt.RED)
	Ink.center(self,visible_rect.get_center(),name_text,22,DARK if selected or down else PAPER,true,r.size.x-22)
	register(r,action)

func paper_orbit(center: Vector2, radius: float, ink: Color) -> void:
	var phase := 0.0 if SettingsManager.reduced_motion else elapsed*0.38
	for i in 3:
		var a := (phase if i!=1 else -phase)+i*2.1
		var r := radius*(0.6+0.18*i)
		draw_arc(center,r,a,a+3.56,30,Color(ink,0.15),1.3,true)
		var p := center+Vector2.from_angle(a)*r
		var v := Vector2.from_angle(a)*5
		draw_colored_polygon(PackedVector2Array([p+v,p-v,p+v.orthogonal()*1.6]),Color(ink,0.45))

func printed_page() -> bool:
	return screen=="expedition" and expedition.phase not in ["home","files","delete"]

func paper_header(name_text: String, english: String) -> void:
	if printed_page():
		FoldPrint.header(self,name_text,english)
		return
	draw_rect(Rect2(-1300,-1000,3900,2800),Color("0c0f16") if screen=="settings" else DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-20),Vector2(1180,-20),Vector2(890,130),Vector2(-10,130)]),Color("1a1e28"))
	if screen!="book": paper_orbit(Vector2(923,43),78,Ink.MINT)
	var right := 284.0 if screen=="book" else 335.0 if screen=="settings" else 509.0
	FoldPrint.masthead(self,name_text,english,right,rail_extra)
	if screen in ["book","atlas","travel"]:
		preload("res://scripts/art/paper_city.gd").link(self,Rect2(1053,41,154,65),"返回","back")
	else:
		chip(Rect2(1053,41,154,65),"返回","back")
	draw_line(Vector2(63-rail_extra,127),Vector2(1207,127),Color(PAPER,0.2))

func divider() -> void:
	if printed_page():
		FoldPrint.footer(self)
		return
	draw_line(Vector2(63-rail_extra,602),Vector2(1207,602),Color(PAPER,0.2))

func title_left() -> float:
	# Use the safe inset on wide phones instead of centering a 16:9 menu.
	return clampf(to_local(bounds.position).x+54,-170,76)

func title() -> void:
	if not SettingsManager.reduced_motion:
		for i in 12:
			var pos := Vector2(692+i*47+sin(elapsed*0.43+i)*12,610-fposmod(i*137.0+elapsed*(7+i%5),535))
			var glow := 0.16+0.14*sin(i+elapsed*1.1)
			draw_set_transform(pos,elapsed*0.27+i)
			draw_rect(Rect2(-3,-1,6,2),Color(PAPER,glow))
		draw_set_transform(Vector2.ZERO)
	if not opening.quiet and opening.t<2.06:
		opening.draw(self,cover_act,elapsed)
		return
	var mobile := OS.has_feature("mobile")
	var left := title_left()
	var width := minf(554,558-left) if mobile else minf(510,558-left)
	var top := 52 if mobile else 70
	for i in 6:
		var corner := Vector2(left+i*12,top)
		draw_colored_polygon([corner,corner+Vector2(10,0),corner+Vector2(6,24)],opening.tint(i))
		draw_colored_polygon([corner,corner+Vector2(6,24),corner+Vector2(-3,24)],opening.tint(i).darkened(0.33))
	var imprint := "P A P E R   C I T Y" if Ui.Lang.language==1 else "B L O C K I S M"
	Ink.text(self,Vector2(left+83,top+19),imprint,18,PAPER,true,164)
	Ink.text(self,Vector2(left+249,top+19),"存在与连接",17,Ink.MUTED,false,235)
	Ink.text(self,Vector2(left+2,top+196),"六位同行者，一起把纸上的路走完。",22 if mobile else 20,Ink.MUTED,false,width)
	var next := game.settings.checkpoint()
	var go := "再次出发" if game.settings.finished() and next==0 else ("继续旅程" if next>0 or game.settings.cfg.has_section("seen") else "开始旅程")
	var view = expedition.workshop.View
	var labels := [go,view.name_text(),view.local("纸城档案","City Archive","紙の街の記録"),"游戏设置",view.local("旅程存档","Save slots","セーブ")+"  0%d"%(expedition.slot+1),"操作指南","退出游戏"]
	var extra := [expedition.book.location(game.settings.cfg),"WORKSHOP","ARCHIVE","SETTINGS","SAVE","CONTROLS","QUIT"]
	var icons := ["play","knot","book","settings","paper","jump","exit"]
	var list := actions()
	var pitch := 68 if mobile else 62
	for i in list.size()-1:
		var section_gap := 0 if i<4 else 18
		var r := Rect2(left,(271 if mobile else 294)+i*pitch+section_gap,width,pitch-6)
		if i>=4:
			var columns := 2 if mobile else 3
			r = Rect2(left+(i-4)*(width+10)/columns,(271 if mobile else 294)+4*pitch+section_gap,(width+10)/columns-10,68)
			var selected_tool: bool = i==focus or hot==list[i]
			facet(r,PAPER if selected_tool else Color("282e3a"),selected_tool)
			Ink.center(self,r.get_center(),labels[i],18,DARK if selected_tool else PAPER,true,r.size.x-12)
			register(r,list[i])
			continue
		if i==3:
			draw_rect(Rect2(r.position+Vector2(0,-10),Vector2(36,3)),Ink.GOLD if i==3 else Ink.MUTED)
		var active := i==focus
		var color := DARK if active else (Ink.GOLD if i==0 else PAPER)
		var offset := Vector2.ZERO
		if active:
			offset.x = 6*(1-ease_in())
			if held.values().has(list[i]):
				offset.y = 2
			var face := Rect2(r.position+offset,r.size)
			facet(face,Ink.GOLD if offset.y or i==0 else PAPER,true)
			draw_rect(Rect2(face.position,Vector2(6,r.size.y)),PrintArt.RED)
			draw_rect(Rect2(face.position+Vector2(-13,8),Vector2(4,r.size.y-16)),PrintArt.RED)
		else:
			draw_line(r.end-Vector2(width,0),r.end,Color(PAPER,0.16))
		Ink.stamp(self,icons[i],r.position+Vector2(38 if mobile else 34,r.size.y/2)+offset,30 if mobile else 26,color)
		Ink.text(self,r.position+Vector2(77 if mobile else 69,r.size.y/2+9)+offset,labels[i],27 if mobile else 23,color,true,210 if mobile else 185)
		if Ui.Lang.language!=1 or i<2:
			var side := 290 if mobile else 257
			var px := (16 if i>0 else 18)+(3 if mobile else 0)
			Ink.text(self,r.position+Vector2(side,r.size.y/2+7)+offset,extra[i],px,Color(color,0.72),false,width-side-29,HORIZONTAL_ALIGNMENT_RIGHT)
		register(Rect2(r.position,Vector2(r.size.x+12,pitch)),list[i])
	opening.draw(self,cover_act,elapsed)
	if opening.active():
		widgets.clear()
		return
	var size := Vector2(206,62) if mobile else Vector2(184,54)
	var lang := Rect2(to_local(bounds.end)-size-Vector2(42,42),size)
	var selected := focus==list.size()-1
	var ink := DARK if selected else PAPER
	facet(lang,PAPER if selected else Color("282e3a"),selected)
	var globe := lang.position+Vector2(31,31) if mobile else lang.position+Vector2(27,27)
	draw_arc(globe,12,0,TAU,36,ink,1.6,true)
	draw_line(globe-Vector2(12,0),globe+Vector2(12,0),ink,1.6,true)
	draw_set_transform(globe,0,Vector2(0.46,1))
	draw_arc(Vector2.ZERO,12,0,TAU,36,ink,2,true)
	draw_set_transform(Vector2.ZERO)
	Ink.center(self,lang.get_center()+Vector2(6,0),Ui.Lang.NAMES[Ui.Lang.language],22 if mobile else 19,ink,true,122 if mobile else 102)
	var arrow := lang.get_center()+Vector2(lang.size.x/2-19,0)
	draw_polyline(PackedVector2Array([arrow+Vector2(-6,-6),arrow,arrow+Vector2(-6,6)]),ink,2,true)
	register(lang,"language")
	Ink.center(self,Vector2(lang.get_center().x,lang.end.y+16),"BETA   /   "+str(ProjectSettings.get_setting("application/config/version")),15,Ink.MUTED,false,lang.size.x)
	if pad and game.settings.option("pad_hints"):
		Ink.text(self,Vector2(left,711),controller.legend(self,"A   确认         B   返回         方向键   选择"),16,Ink.MUTED,false,482)

func leave_panel() -> void:
	draw_rect(Rect2(-1400,-900,4096,2700),Color(DARK,0.97))
	var verb := "退出游戏" if quit_app else "返回标题"
	var note := "共享设置不可用，本次调整仅在当前会话生效" if game.settings.preferences_failed else "设置已保存"
	if game.running:
		note = "主线已保存，继续时从最近的安全落点出发。" if leave_from!="ending" else "主线已完成，刻印和图鉴会保留。"
	if expedition.active:
		note = "本局挑战将结束，主线进度保留。"
	if expedition.in_race:
		note = "将离开房间，本局竞速无法继续。"
	if game.settings.failed:
		note = "存档写入失败，离开会失去未保存的进度。"
	Ink.center(self,Vector2(640,198),"确认"+verb+"？",40,PAPER,true,900)
	Ink.center(self,Vector2(640,281),note,23,Ink.GOLD if game.settings.failed or expedition.active else Ink.MUTED,false,1000)
	if game.settings.failed:
		verb = "仍然"+verb if discard_warning else "重试保存"
	chip(Rect2(306,369,305,78),"取消","stay",focus==0)
	chip(Rect2(667,369,305,78),verb,"depart",focus==1)
	draw_rect(Rect2(667,369,5,78),PrintArt.RED)
	Ink.center(self,Vector2(640,518),"返回可取消" if touch() else (controller.legend(self,"B   取消") if pad else "Esc   取消"),18,Ink.MUTED)

func pause_panel() -> void:
	PauseSheet.draw(self)

func preferences() -> void:
	prefs.draw(self)

func help() -> void:
	paper_header("操作指南","CONTROLS")
	var bind := game.settings
	var rows := [
		["移动",bind.binding("left")+" / "+bind.binding("right")+"   或   "+bind.binding("alt_left")+" / "+bind.binding("alt_right"),"左摇杆","移动摇杆"],
		["跳跃 / 翻转",bind.binding("jump")+" / "+bind.binding("alt_jump")+" / "+bind.binding("alt_up"),"A","跳跃主键"],
		["角色能力",bind.binding("skill"),"X","跳跃旁的副键"],
		["疾跑",("自动疾跑" if bind.option("key_run") else "按住 "+bind.binding("sprint")),("自动疾跑" if bind.option("pad_run") else "按住 RT"),"摇杆自动疾跑" if bind.option("touch_sprint") else "按住三箭头"],
		["长按换人轮盘",bind.binding("prev")+" / "+bind.binding("next")+"   或   "+bind.binding("alt_next"),"LB / RB","轻触换人 / 长按拖选"],
		["召回全队",bind.binding("recall"),"Y","回转箭头"],
		["纸城地图",bind.binding("atlas"),"R3","纸城地图"],
		["井口通行",bind.binding("use_port")+" / Enter","方向键下","点按"],
		["快捷工具",bind.binding("quick_tools"),"Start + Y","快捷工具"],
		["图鉴 / 暂停",bind.binding("book")+" / "+bind.binding("pause")+"   或   Esc","Back / Start","书页 / 暂停"]
	]
	rows[1][2] = controller.binding(self,"jump")
	rows[2][2] = controller.binding(self,"skill")
	rows[4][2] = controller.binding(self,"prev")+" / "+controller.binding(self,"next")
	rows[5][2] = controller.binding(self,"recall")
	rows[6][2] = controller.binding(self,"atlas")
	rows[9][2] = controller.binding(self,"book")+" / Start"
	var columns := [86-rail_extra,370-rail_extra*0.6,730-rail_extra*0.3,972-rail_extra*0.15]
	for i in 4:
		Ink.text(self,Vector2(columns[i],184),["动作","键盘","手柄","触屏"][i],20,BLUE,true)
	for j in rows.size():
		FoldPrint.leaf(self,Rect2(63-rail_extra,197+j*40,1144+rail_extra,36),Color("222833") if j%2==0 else Color("1c212c"),Color("536271"),false)
		for i in 4:
			Ink.text(self,Vector2(columns[i],224+j*40),controller.legend(self,rows[j][i]) if i==2 else rows[j][i],21,PAPER,false,[260,345,214,225][i])
	divider()
	Ink.text(self,Vector2(68-rail_extra,657),"短按低跳，长按高跳。只能切换在场同伴，换人后原同伴仍能承重。可从跳跃滑向能力。",21,Ink.MUTED,false,1144)

func cable_hint() -> String:
	if not game.session.street or game.index!=23 or game.section.opened("A"):
		return ""
	var orange := game.roster.member(5)
	var white := game.roster.member(4)
	if not orange or not white or orange.dying or white.dying:
		return ""
	var bank := game.section.get_node("floor_3") as CityPiece
	var right := bank.global_position.x
	if white.position.x>=right:
		return "换白踩下右岸的白色踏板，固定桥面。"
	if orange.position.x>=right-0.3:
		return "橙已过岸。暂停后选「召回全队」，再从左岸系线。"
	if game.abilities.line and game.abilities.line.enabled:
		return "橙留在原地，换白沿线桥走到右岸。"
	if orange.position.x>=game.section.position.x+5.8:
		return "橙停在左岸，按能力键系线。先别跳过去。"
	return "让橙走到左岸边，系线给白搭桥。"
