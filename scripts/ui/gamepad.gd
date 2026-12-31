extends RefCounted
## Physical positions are stable. Face swaps affect play only.
const MENU := {
	JOY_BUTTON_A:KEY_SPACE, JOY_BUTTON_B:KEY_ESCAPE, JOY_BUTTON_X:KEY_F, JOY_BUTTON_Y:KEY_R,
	JOY_BUTTON_LEFT_SHOULDER:KEY_Q, JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
	JOY_BUTTON_START:KEY_ESCAPE, JOY_BUTTON_BACK:KEY_B,
	JOY_BUTTON_RIGHT_STICK:KEY_M, JOY_BUTTON_LEFT_STICK:KEY_F1,
	JOY_BUTTON_DPAD_LEFT:KEY_LEFT, JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
	JOY_BUTTON_DPAD_UP:KEY_UP, JOY_BUTTON_DPAD_DOWN:KEY_DOWN
}
const BUTTONS := [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_BACK,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_STICK,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]
const KEYS := ["A","X","Y","LB","RB","View","R3","L3","D-Up","D-Down"]
const ACTIONS := ["jump","skill","recall","prev","next","book","atlas","help","advice","undo"]
const NAMES := ["跳跃 / 翻转","角色能力","召回全队","上一个同伴","下一个同伴","旅程图鉴","纸城地图","操作指南","查看提示","撤销上一步"]
const SYMBOLS := {"A":"×","B":"○","X":"□","Y":"△","LB":"L1","RB":"R1","RT":"R2","View":"Share","Start":"Options"}
const COLORS := {"A":"76e1bf","B":"ff8979","X":"84cbff","Y":"ffcf59"}
var owner := -1
var repeat_key := 0
var repeat_source := ""
var delay := 0.0

func layout(settings: SettingsManager) -> Array:
	var saved = settings.cfg.get_value("access","pad_layout",[])
	if saved is Array and saved.size()==8:
		saved = saved+["advice","undo"]
	if saved is Array and saved.size()==ACTIONS.size():
		var valid := true
		for action in ACTIONS:
			if not saved.has(action):
				valid = false
		if valid:
			return saved
	var defaults := ACTIONS.duplicate()
	if settings.option("swap_buttons"):
		defaults[0] = "skill"
		defaults[1] = "jump"
	return defaults

func play_action(button: int, settings: SettingsManager) -> String:
	if button==JOY_BUTTON_DPAD_LEFT:
		return "left"
	if button==JOY_BUTTON_DPAD_RIGHT:
		return "right"
	var i := BUTTONS.find(button)
	return layout(settings)[i] if i>=0 else ""

func binding(ui, action: String) -> String:
	return label(ui,KEYS[layout(ui.game.settings).find(action)])

func change(ui, row: int, step: int) -> void:
	var settings: SettingsManager = ui.game.settings
	var map := layout(settings).duplicate()
	if row==ACTIONS.size():
		map = ACTIONS.duplicate()
	else:
		var from := map.find(ACTIONS[row])
		var to := posmod(from+step,map.size())
		map[from] = map[to]
		map[to] = ACTIONS[row]
	settings.cfg.set_value("access","pad_layout",map)
	settings.commit()
	ui.aim(row)

func draw(ui) -> void:
	ui.paper_header("手柄映射","CONTROLLER")
	var map := layout(ui.game.settings)
	for i in ACTIONS.size():
		var r := Rect2(63-ui.rail_extra+floori(i/5.0)*(581+ui.rail_extra/2),153+(i%5)*89,562+ui.rail_extra/2,74)
		var key := "bind_pad_"+str(i)
		var chosen: bool = ui.focus==i
		ui.facet(r,Ink.PAPER if chosen else Color("344052" if ui.hot==key else "252b37"),chosen)
		var ink := Ink.NIGHT if chosen else Ink.PAPER
		Ink.text(ui,r.position+Vector2(24,48),NAMES[i],23,ink,true,r.size.x-222)
		var center := Vector2(r.end.x-101,r.get_center().y)
		Ink.stamp(ui,"back",center-Vector2(72,0),22,ink)
		Ink.stamp(ui,"play",center+Vector2(72,0),22,ink)
		Ink.center(ui,center,label(ui,KEYS[map.find(ACTIONS[i])]),24,ink,true,104)
		ui.register(r,key)
	ui.divider()
	Ink.text(ui,Vector2(63-ui.rail_extra,657),"左右换键，按键自动互换。菜单操作不变。",20,Ink.MUTED,false,835)
	ui.chip(Rect2(957,620,250,64),"恢复默认","bind_pad_10",ui.focus==10)

func stop(source := "") -> void:
	if not source or source==repeat_source:
		repeat_key = 0
		repeat_source = ""

func start(ui, source: String, key: int) -> void:
	if ui.screen in ["play","leave","ending","help"] or (ui.screen=="pad_layout" and key in [KEY_LEFT,KEY_RIGHT]) or key not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		return
	repeat_source = source
	repeat_key = key
	delay = 0.4

func tick(ui, dt: float) -> void:
	if not repeat_key:
		return
	if ui.screen=="settings" and repeat_key in [KEY_LEFT,KEY_RIGHT] and ui.actions()[ui.focus] not in SettingsManager.RANGES:
		stop()
		return
	if not ui.pad or ui.prefs.slider or ui.prefs.key_capture or not ui.game.settings.option("pad_repeat"):
		stop()
		return
	delay -= dt
	if delay<=0:
		delay = 0.135
		ui.navigate(repeat_key)

func label(ui, key: String) -> String:
	return SYMBOLS.get(key,key) if ui.game.settings.option("pad_symbols") else key

func legend(ui, text: String) -> String:
	if not ui.game.settings.option("pad_symbols"):
		return text
	var parts := text.split(" ")
	for i in parts.size():
		parts[i] = label(ui,parts[i])
	return " ".join(parts)

func badge(ui, at: Vector2, key: String) -> void:
	if not ui.game.settings.option("pad_hints"):
		return
	var color := Color(COLORS.get(key,"f7efd9"))
	var value := label(ui,key)
	var w := maxf(28,10+value.length()*9)
	ui.draw_rect(Rect2(at-Vector2(w/2,13),Vector2(w,26)),Color("11141c"))
	ui.draw_rect(Rect2(at-Vector2(w/2,13),Vector2(w,26)),Color(color,0.72),false,1.5)
	Ink.center(ui,at,value,16,color,true,w-5)

func hints(ui) -> void:
	if not ui.pad or not ui.game.settings.option("pad_hints") or (ui.screen=="title" and ui.opening.active()):
		return
	var marks := {"back":"B"}
	match ui.screen:
		"chapter","assist":
			marks["sheet_"+str(ui.focus)] = "A"
		"title","pause","leave","settings":
			if ui.prefs.key_capture:
				return
			if ui.screen!="settings":
				marks[ui.actions()[ui.focus]] = "A"
			else:
				marks.defaults = "Y"
				if ui.focus==ui.actions().size()-1: marks.credits = "A"
		"ending":
			marks["travel" if ui.focus else "title"] = "A"
		"quick":
			marks[ui.quick.entries(ui.game)[ui.focus]] = "A"
			marks.back = "B"
		"travel","atlas":
			if ui.travel.blueprint or ui.room_view:
				marks.back = "B"
			elif not ui.travel.shafts:
				marks[("travel_go" if ui.widgets.has("travel_go") else "notes") if ui.travel.detail else "city_open"] = "A"
			marks.travel_back = "B"
			marks.city_art = "R3"
			marks.travel_prev = "LB"
			marks.travel_next = "RB"
			marks.locate = "Y"
			marks["blueprint" if ui.travel.detail else "room"] = "X"
		"expedition":
			var book = ui.expedition.book
			if book.focus>=0 and book.focus<book.controls.size():
				marks["xp_"+book.controls[book.focus]] = "A"
		"book":
			marks["tab"+str(posmod(ui.guide.tab-1,FieldGuide.HEADINGS.size()))] = "LB"
			marks["tab"+str(posmod(ui.guide.tab+1,FieldGuide.HEADINGS.size()))] = "RB"
			if ui.guide.index_open:
				marks.overview_open="A"
				marks.index_switch="X"
			else:
				marks[ui.guide.current(ui)] = "A"
				marks.see_portrait="X"
				marks.show_index="R3"
			if ui.guide.tab==5 and ui.guide.exhibition.clean:
				marks.previous = "LB"
				marks.following = "RB"
				marks.art_variant = "X"
				marks.art_motion = "Y"
				marks.art_medium = "R3"
			elif ui.guide.tab==4:
				if ui.guide.current(ui)!="music_replay": marks.music_replay = "Y"
			elif ui.guide.tab==5 and not ui.guide.exhibition.clean:
				if ui.guide.current(ui)!="art_variant": marks.art_variant = "X"
				if ui.guide.current(ui)!="art_clean": marks.art_clean = "Y"
		"gallery":
			marks.sky_freeze = "X"
			marks.sky_light = "Y"
			if not ui.gallery.clean:
				marks.sky_clean = "A"
		"layout":
			marks.reset = "Y"
	for id in marks:
		if id in ui.widgets:
			var r: Rect2 = ui.widgets[id]
			badge(ui,Vector2(r.end.x-18,r.position.y+3),marks[id])
