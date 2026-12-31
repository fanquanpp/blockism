extends RefCounted
## Actions are stable ids. Filtering desktop-only rows never changes saved options.
const NAMES := ["显示与画质","声音","操作手感","触屏布局","辅助功能","键盘映射"]
const ICONS := ["floor","keys","speed","pad","eye","jump"]
const GROUPS := [
	["window_mode","resolution","quality","frames","vsync","ui_scale","ui_margin","cursor_size","cursor_hide","cursor_time"],
	["master","music","sfx","muted","idle_mute","note_volume","adaptive_mix","narrator","ink_update"],
	["deadzone","pad_layout","stick_nav","auto_hide","key_run","pad_run","pad_repeat","pad_hints","pad_symbols","keys_only"],
	["touch","lefty","fixed","touch_sprint","size","alpha","layout"],
	["notes","text_scale","contrast","reveal","echo","reduce","reading","sky_mode","wheel_delay"],
	SettingsManager.KEY_PAGES[0]
]
const LABEL := {
	"keys_only":"桌面输入","narrator":"随行旁白","ink_update":"更新旁白文本",
	"note_volume":"主页琴音","adaptive_mix":"动态配乐","sky_mode":"日月形态","wheel_delay":"长按轮盘时间",
	"undo":"撤销上一步","solo":"单人复位","record":"记录全队","restore":"返回记录点","assist":"同行工具","advice":"查看提示","help":"操作指南","atlas":"纸城地图",
	"p2_left":"向左","p2_right":"向右","p2_jump":"跳跃 / 翻转","p2_skill":"角色能力","p2_next":"切换同伴","p2_sprint":"疾跑",
	"quick_tools":"快捷工具","use_port":"井口通行 / 下穿","soundtrack":"音乐图鉴",
	"pad_layout":"手柄映射",
	"cursor_size":"指针大小","cursor_hide":"自动隐藏指针","cursor_time":"指针停留时间",
	"key_run":"键盘自动疾跑","pad_run":"手柄自动疾跑","pad_repeat":"长按连续浏览","pad_hints":"手柄按键提示","pad_symbols":"使用图形键标",
	"window_mode":"窗口模式","resolution":"窗口分辨率","quality":"渲染品质","frames":"帧率上限","vsync":"垂直同步","ui_scale":"菜单缩放","ui_margin":"屏幕边距",
	"master":"主音量","music":"音乐","sfx":"交互与环境音","muted":"静音","idle_mute":"切到后台时静音",
	"deadzone":"手柄摇杆死区","swap_buttons":"互换手柄跳跃与能力","stick_nav":"左摇杆浏览菜单","auto_hide":"自动隐藏按键提示",
	"touch":"用鼠标模拟触控","lefty":"左手操作","fixed":"固定摇杆","touch_sprint":"自动疾跑","size":"按键大小","alpha":"按键不透明度","layout":"编辑位置和大小",
	"reading":"字幕停留时间","notes":"动作与机关提示","text_scale":"提示文字大小","contrast":"高对比","reveal":"常显隐桥","echo":"失足残影","reduce":"减弱动态",
	"left":"向左","right":"向右","jump":"跳跃 / 翻转","skill":"角色能力","sprint":"疾跑","prev":"上一个同伴","next":"下一个同伴","recall":"召回全队",
	"pause":"暂停","book":"旅程图鉴","hint_bridge":"常显隐桥","hint_echo":"失足残影","toggle_fullscreen":"全屏切换",
	"alt_left":"向左 · 备用","alt_right":"向右 · 备用","alt_jump":"跳跃 / 翻转 · 备用 1","alt_up":"跳跃 / 翻转 · 备用 2","alt_next":"下一个同伴 · 备用"
}
const NOTES := {
	"keys_only":"Ctrl + F8 切换。纯键盘屏蔽鼠标、滚轮和模拟触控，保留真实触屏与手柄。",
	"narrator":"在纸城长旅和远征中显示第三人称旁白。关闭后保留玩法提示。",
	"ink_update":"确认后从 GitHub 更新纸城旁白。只读取文本，离线使用本地版本。",
	"note_volume":"轻触主页上的图形，听听它的声音。",
	"adaptive_mix":"对白时让音乐轻一些，转场时保留前一幕的余音。",
	"sky_mode":"自动跟随设备时间，也可以固定为白天或夜晚。",
	"wheel_delay":"按住换人键超过这段时间后展开轮盘。",
	"pad_layout":"左右换键，按键自动互换。菜单操作不变。",
	"cursor_size":"调整折纸指针大小。箭头尖端为点击位置。",
	"cursor_hide":"静止时隐藏，移动鼠标后重新显示。",
	"cursor_time":"自动隐藏前等待的秒数。",
	"key_run":"移动时自动疾跑，按住疾跑键可慢走。关闭后按住疾跑键加速。",
	"pad_run":"推满左摇杆或按方向键疾跑。轻推慢走，按住右扳机可切换速度。",
	"pad_repeat":"按住方向键或左摇杆连续选择，确认和返回只触发一次。",
	"pad_hints":"按当前页面显示手柄操作提示。",
	"pad_symbols":"切换字母与图形按键提示，按键位置不变。",
	"window_mode":"游戏中按 %s 可在窗口与全屏间切换。",
	"resolution":"调整后进入窗口模式，过大的窗口会按屏幕等比缩小。",
	"quality":"省电降低渲染负担，精细增强边缘抗锯齿与纸面细节。",
	"frames":"固定物理步长。实际帧率还受设备性能与屏幕刷新率限制。",
	"ui_margin":"从安全区四边向内收，松手后应用。0% 恢复默认边距。",
	"ui_scale":"调整菜单、图鉴和井道图的大小。局内按键可在触控设置中单独调整。",
	"vsync":"画面出现撕裂时建议开启，关闭可以减少部分设备的输入延迟。",
	"master":"同时控制配乐、机关、纸张与环境声音。","music":"调整配乐音量。","sfx":"包括跳跃、同伴、机关与城市里的声音。",
	"muted":"保留音量设置，关闭所有声音。","idle_mute":"切回游戏时自动恢复原来的音量。",
	"deadzone":"摇杆松手后仍会移动时，请调高数值。","swap_buttons":"菜单确认键保持不变。","stick_nav":"关闭后，仍可用方向键在菜单中移动。",
	"auto_hide":"进入游戏后自动收起底部操作说明。",
	"touch":"在电脑上显示触屏布局。使用手柄时自动收起。","lefty":"镜像摇杆、动作键与同伴位置。",
	"touch_sprint":"所有同伴使用触屏摇杆时自动疾跑，小幅移动可慢走。关闭后显示独立疾跑键。",
	"fixed":"关闭后，在移动区域按下即可放置摇杆。","size":"摇杆、同伴与动作键将一起调整。","alpha":"调低数值可以让更多场景透过按钮。",
	"layout":"点选按键调整大小，拖动改变位置，松手保存。",
	"reading":"调整字幕与机关提示的停留时间。","notes":"停步片刻会显示当前机关的线索。","text_scale":"调整游戏中字幕与解谜提示的字号。","contrast":"压暗场景背景，突出可站立的边缘。",
	"reveal":"让隐桥始终保持可见。","echo":"显示失足前的轨迹和重跑同路线时的最佳身影。","reduce":"减少视差、漂浮与界面动画。",
}
const PALETTE := [Ink.BLUE,Ink.GOLD,Ink.MINT,Color("eea480"),Color("c6a3ff"),Ink.PAPER]
const PAPER := Ink.PAPER
const DARK := Ink.NIGHT
var group := 0
var saved := {}
var key_capture := ""
var swap_with := ""
var key_page := 0
const KEY_TABS := ["角色","换人","备用","同行","快捷工具","P2"]
var warning := ""
var confirm := 0.0
var repair_until := 0
var repair_message := ""

func repair(g,action: String) -> void:
	var s: SettingsManager = g.game.settings
	if not s.preferences_failed: return
	var view = g.expedition.workshop.View
	var failure: String = view.local("操作失败，原件已保留。","Failed. Originals kept.","失敗。原本を保持しました。")
	if action=="backup_preferences":
		repair_until = 0
		repair_message = view.local("已备份共享设置。","Settings backed up.","設定を保存しました。") if s.backup_preferences() else failure
		if s.preferences_backup and not OS.has_feature("mobile") and DisplayServer.get_name()!="headless":
			OS.shell_show_in_file_manager(ProjectSettings.globalize_path(s.preferences_backup))
	elif repair_until<=Time.get_ticks_msec():
		repair_until = Time.get_ticks_msec()+5000
		repair_message = ""
	else:
		repair_until = 0
		repair_message = view.local("设置已重建，原件已备份。","Settings rebuilt. Originals saved.","設定を再作成。原本は保存済み。") if s.rebuild_preferences() else failure
		g.focus = 0
	g.queue_redraw()
var slider := ""
var finger := -100
var previous := 0.0
var was_muted := false
const TRACK_X := 743.0
const TRACK_LEN := 188.0

func grab(g, action: String, id: int, at: Vector2) -> bool:
	if slider or action not in SettingsManager.RANGES or absf(at.x-TRACK_X-TRACK_LEN/2)>TRACK_LEN/2+14:
		return false
	confirm = 0
	finger = id
	slider = action
	previous = g.game.settings.option(action)
	was_muted = g.game.settings.option("muted")
	drag(g,id,at.x)
	return true

func drag(g, id: int, x: float) -> void:
	if not slider or finger!=id:
		return
	var s: SettingsManager = g.game.settings
	var r: Array = SettingsManager.RANGES[slider]
	var step_value := lerpf(r[0],r[1],clampf((x-TRACK_X)/TRACK_LEN,0,1))
	var v := clampf(snappedf(step_value,r[2]),r[0],r[1])
	if is_equal_approx(s.option(slider),v):
		return
	# Update live sound and hit-test values, but write only on release.
	s.cfg.set_value("access",slider,v)
	if slider in ["master","music","sfx"]:
		s.cfg.set_value("access","muted",false)
		s.apply(slider)
		if slider=="sfx":
			Sfx.play("ui_slider",-4)
	if slider!="sfx":
		Sfx.play("ui_slider",-9)

func release(g, cancel := false) -> void:
	if not slider:
		return
	var s: SettingsManager = g.game.settings
	if cancel:
		s.cfg.set_value("access",slider,previous)
		s.cfg.set_value("access","muted",was_muted)
		s.apply(slider)
	else:
		s.commit()
	slider = ""
	finger = -100

func count() -> int:
	return 6

func change_page(g, page: int) -> void:
	if key_capture or group!=5:
		return
	key_page = posmod(page,SettingsManager.KEY_PAGES.size()-int(OS.has_feature("mobile")))
	confirm = 0
	g.focus = 0
	g.moved = 0
	g.hot = ""
	g.widgets.clear()
	Sfx.play("ui_page",-6)

func actions() -> Array:
	if group==5:
		return SettingsManager.KEY_PAGES[key_page]
	var list: Array = GROUPS[group].duplicate()
	if OS.has_feature("mobile"):
		for key in ["resolution","window_mode","vsync","touch","cursor_size","cursor_hide","cursor_time","key_run","keys_only"]:
			list.erase(key)
	return list

func change_group(g, n: int) -> void:
	if key_capture or slider or n==group:
		return
	saved[group] = g.focus
	confirm = 0
	group = posmod(n,count())
	g.focus = clampi(saved.get(group,0),0,actions().size()-1)
	g.moved = 0
	g.hot = ""
	g.widgets.clear()
	Sfx.play("ui_page",-6)

func reset(g) -> void:
	if confirm<=0:
		confirm = 3
		return
	confirm = 0
	var s: SettingsManager = g.game.settings
	if group==5:
		if s.cfg.has_section("bindings"):
			s.cfg.erase_section("bindings")
	else:
		for key in actions():
			if s.cfg.has_section_key("access",key):
				s.cfg.erase_section_key("access",key)
		if group==2 and s.cfg.has_section_key("access","swap_buttons"):
			s.cfg.erase_section_key("access","swap_buttons")
		if group==0:
			s.cfg.set_value("access","fullscreen",false)
			s.cfg.set_value("access","window_mode",0)
			s.cfg.set_value("access","resolution",1)
	s.apply()
	if group==2:g.input_mode_changed()
	s.commit()
	Sfx.play("ui_toggle_on")

func action_name(key: String) -> String:
	if key.begins_with("slot"):
		return "切换到 "+Geometries.get_def(key.right(1).to_int()).full_name
	return LABEL[key]

func capture(g, code: int) -> void:
	if code==KEY_ESCAPE or g.game.settings.rebind(key_capture,code,swap_with):
		key_capture = ""
		warning = ""
		return
	swap_with = g.game.settings.key_owner(code)
	warning = "按键已被保留，请换一个键"
	if swap_with:
		warning = "再次按下与「"+action_name(swap_with)+"」互换按键"
	Sfx.play("ui_error")

const CHOICES := {
	"sky_mode":["跟随时间","白天","夜晚"],
	"window_mode":["窗口","无边框全屏","独占全屏"],
	"quality":["省电","标准","精细"]
}
var changed_key := ""
var pulse := 0.0

func stop_count(key: String) -> int:
	if key in CHOICES:
		return CHOICES[key].size()
	if key=="resolution":
		return SettingsManager.RESOLUTIONS.size()
	if key=="frames":
		return SettingsManager.CAPS.size()
	if key in SettingsManager.RANGES:
		var r: Array = SettingsManager.RANGES[key]
		return 1+roundi((r[1]-r[0])/r[2])
	return 2 if SettingsManager.DEFAULTS.get(key) is bool else 0

func stop_index(s: SettingsManager, key: String) -> int:
	if key in SettingsManager.RANGES:
		var r: Array = SettingsManager.RANGES[key]
		return roundi((s.option(key)-r[0])/r[2])
	return int(s.option(key))

func marks(g: CanvasItem, center: Vector2, total: int, current: int, tint: Color, emphasis := 0.0) -> void:
	var pitch := floorf(minf(16,180.0/(total+1)))
	var gap := roundf(pitch*0.4)
	var x := roundf(center.x-total*pitch*0.5)
	for i in total:
		var selected := i==current
		var w := pitch if selected else pitch-gap
		var h := 4+2*roundf(emphasis) if selected else 2.0
		g.draw_rect(Rect2(x,roundf(center.y-h*0.5),w,h),tint if selected else Color(Ink.MUTED,0.6))
		x += w+gap

func step(g, key: String, direction: int) -> void:
	confirm = 0
	if key in SettingsManager.KEY_DEFAULTS:
		key_capture = key
		swap_with = ""
		warning = ""
		return
	var s: SettingsManager = g.game.settings
	var value = s.option(key)
	if value is bool:
		value = not value
	elif key in SettingsManager.RANGES:
		var r: Array = SettingsManager.RANGES[key]
		value = clampf(snappedf(value+direction*r[2],r[2]),r[0],r[1])
	else:
		value = posmod(value+direction,stop_count(key))
	if value!=s.option(key):
		changed_key = key
		pulse = 0.16
	s.change(key,value)
	if key=="keys_only":g.input_mode_changed()
	if key=="sfx":
		Sfx.play("ui_slider")

func label(s: SettingsManager, key: String) -> String:
	if key=="keys_only":return "纯键盘" if s.option(key) else "键鼠"
	if key=="ink_update":return "检查更新"
	if key in SettingsManager.KEY_DEFAULTS:
		return s.binding(key)
	if key in ["layout","pad_layout"]:
		return "编辑"
	if key=="cursor_time":
		return "%.1f s"%s.option(key)
	if key=="wheel_delay":
		return "%d ms"%roundi(s.option(key)*1000)
	var v = s.option(key)
	if key in CHOICES:
		return CHOICES[key][v]
	match key:
		"resolution":
			var sz: Vector2i = SettingsManager.RESOLUTIONS[v]
			return "%d × %d"%[sz.x,sz.y]
		"frames":
			return "跟随设备" if v==0 else "%d FPS"%SettingsManager.CAPS[v]
	if v is bool:
		return "开启" if v else "关闭"
	return "%d%%"%roundi(v*100)

func draw(g) -> void:
	var s: SettingsManager = g.game.settings
	var color: Color = PALETTE[group]
	var list := actions()
	g.paper_header("游戏设置","PREFERENCES")
	var shortcut := "LB / RB  分类    方向键  调整    Y  恢复" if g.pad else "Q / E  分类     ← / →  调整     R  恢复"
	if group==5:
		for i in KEY_TABS.size()-int(OS.has_feature("mobile")):
			g.chip(Rect2(347+i*115,47,109,53),KEY_TABS[i],"keypage"+str(i),key_page==i)
	elif not g.touch():
		if not g.pad or s.option("pad_hints"):
			Ink.text(g,Vector2(536,82),g.controller.legend(g,shortcut) if g.pad else shortcut,18,Ink.MUTED,false,494)
	if OS.has_feature("pc") and group==0 and DisplayServer.get_name()!="headless":
		var window := DisplayServer.window_get_size()
		Ink.text(g,Vector2(66-g.rail_extra,593),"当前窗口    %d × %d"%[window.x,window.y],16,Ink.MUTED)
	for i in count():
		var r := Rect2(63-g.rail_extra,145+i*60,274+g.rail_extra,55)
		var action := "group"+str(i)
		var selected := i==group
		var tint: Color = PALETTE[i]
		var text := DARK if selected else PAPER
		g.facet(r,tint if selected else (Color("364052") if g.hot==action else Color("1c222e")),selected)
		Ink.stamp(g,ICONS[i],r.position+Vector2(32,29),27,tint if not selected else DARK)
		Ink.text(g,r.position+Vector2(64,36),NAMES[i],21,text,true,152+g.rail_extra)
		Ink.text(g,r.position+Vector2(227+g.rail_extra,36),"0"+str(i+1),16,Color(text,0.72))
		g.register(r,action)
	var credits_on: bool = g.focus==g.actions().size()-1
	g.chip(Rect2(63-g.rail_extra,510,274+g.rail_extra,62),"制作与致谢","credits",credits_on)
	g.draw_line(Vector2(366,155),Vector2(366,578),Color(color,0.32))
	var index := clampi(g.focus,0,list.size()-1)
	var spacing := minf(74,440.0/list.size())
	for i in list.size():
		var r := Rect2(396,151+i*spacing,812,spacing-8)
		var key: String = list[i]
		var active: bool = g.focus==i
		var tone := Color("303a48") if active else Color("141a25")
		if g.held.values().has(key) or slider==key:
			tone = Color("47546a")
		g.facet(r,tone,active)
		var mid := r.get_center().y
		var x := r.position.x
		if active:
			g.draw_rect(Rect2(x,r.position.y,5,r.size.y),color)
		Ink.text(g,Vector2(x+24,mid+8),action_name(key),22,PAPER,active,TRACK_X-x-42 if key in SettingsManager.RANGES else 490.0)
		var value := label(s,key)
		if key=="ink_update":value=g.teller.status
		var total := stop_count(key)
		var current := stop_index(s,key) if total else -1
		var ink := color if active else PAPER
		var y := mid
		var previous_color := Ink.MUTED
		var next_color := color
		if key in SettingsManager.RANGES:
			var ra: Array = SettingsManager.RANGES[key]
			var p: float = inverse_lerp(ra[0],ra[1],s.option(key))
			preload("res://scripts/ui/fold_meter.gd").draw(g,Vector2(TRACK_X,mid),TRACK_LEN,p,color,PAPER,1.0,total,slider==key)
			if current==0:
				previous_color = Color(Ink.MUTED,0.3)
			if current==total-1:
				next_color = Color(Ink.MUTED,0.3)
		elif total:
			y -= 5
			var bump := pulse/0.16 if key==changed_key and not SettingsManager.reduced_motion else 0.0
			marks(g,Vector2(1071,mid+15),total,current,ink,bump)
		if total:
			Ink.stamp(g,"back",Vector2(975,mid),22,previous_color)
		Ink.stamp(g,"play",Vector2(1168,mid),22,next_color)
		Ink.center(g,Vector2(1071,y),value,20,ink,true,156)
		g.register(r,key)
	g.divider()
	var note: String = NOTES.get(list[index],"← / → 翻页    确认后按新键    Esc 取消    R 恢复全部键位")
	if credits_on: note = "翻开末页，看看这座纸城的来历。"
	elif list[index]=="window_mode":
		note = note%s.binding("toggle_fullscreen")
	if s.preferences_failed:
		var view = g.expedition.workshop.View
		var pending := repair_until>Time.get_ticks_msec()
		note = view.local("仅修复共享设置，旅程不变。","Journey progress is unaffected.","旅の記録は変わりません。")
		if pending: note = view.local("保留原件，用当前设置重建。","Keep originals and use current settings.","原本を残し、現在の設定を使用。")
		Ink.text(g,Vector2(66-g.rail_extra,660),repair_message if repair_message else note,19,Ink.GOLD,false,506+g.rail_extra)
		g.chip(Rect2(586,624,174,62),view.local("备份设置","Back up","バックアップ"),"backup_preferences",g.focus==list.size())
		g.chip(Rect2(770,624,188,62),view.local("确认重建","Confirm","確認") if pending else view.local("重建设置","Rebuild","再作成"),"repair_preferences",pending or g.focus==list.size()+1)
	else:
		Ink.text(g,Vector2(66-g.rail_extra,660),repair_message if repair_message else note,19,Ink.MUTED,false,876+g.rail_extra)
	g.chip(Rect2(967,624,240,62),"确定恢复本组" if confirm>0 else "恢复本组默认","defaults",confirm>0)
	if key_capture:
		g.draw_rect(Rect2(-1000,-900,3400,2600),Color(DARK,0.86))
		g.facet(Rect2(320,230,640,251),Color("28313e"),true)
		Ink.center(g,Vector2(640,296),"为「"+action_name(key_capture)+"」按下新按键",26,PAPER,true,580)
		Ink.center(g,Vector2(640,356),warning if warning else "按 Esc 取消",20,Ink.GOLD,false,555)
		g.widgets.clear()
		g.chip(Rect2(546,394,188,59),"取消","cancel_capture")
