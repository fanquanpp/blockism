class_name FieldGuide
extends RefCounted
const Story = preload("res://scripts/journey/story.gd")
const HEADINGS := ["同行者","机关与地形","沿途手记","背景图鉴","音乐图鉴","美术馆"]
const Record = preload("res://scripts/art/record_press.gd")
const Gallery = preload("res://scripts/ui/print_gallery.gd")
var exhibition := Gallery.new()
var index_open:=false
var index_kind:=0
var index_cursor:=0
enum Origin { READER, INDEX, ABILITY, MAP }
var origin_page:=Origin.READER

func show_index(ui) -> void:
	index_open=true
	origin_page=Origin.READER
	index_kind=0 if tab==0 else 2 if page<6 else 1
	index_cursor=page-(6 if index_kind==1 else 0)
	exhibition.clean=false
	exhibition.release_drag()
	ui.reset_targets()

func open_item(ui,n:int,source:=Origin.INDEX) -> void:
	if n<0 or n>(5 if index_kind==2 else 6): return
	index_open=false
	choose(0 if index_kind==0 else 5)
	pick(n+(6 if index_kind==1 else 0))
	origin_page=source
	exhibition.clean=tab==5
	command_index=0
	ui.reset_targets()

func index_key(ui,k:int) -> void:
	var total:=6 if index_kind==2 else 7
	match k:
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: open_item(ui,index_cursor)
		KEY_F,KEY_TAB:
			if index_kind!=2: index_kind=1-index_kind
		KEY_LEFT,KEY_A,KEY_Q: index_cursor=posmod(index_cursor-1,total)
		KEY_RIGHT,KEY_D,KEY_E: index_cursor=(index_cursor+1)%total
		KEY_UP,KEY_W: index_cursor=6 if index_cursor<3 and total==7 else posmod(index_cursor-3,6)
		KEY_DOWN,KEY_S: index_cursor=2 if index_cursor==6 else (index_cursor+3)%6
	ui.hot=""
	ui.queue_redraw()

const CREW := [
	["起跳后再跳一次，贴墙按住跳跃向上爬。轻点能力沿输入方向横冲，空中也能用，落地恢复。自动疾跑可在设置中调整。","站在黄的头顶再起跳，越过高墙。遇到火线时，从上方冲刺点火，让橙接力。"],
	["按住跳跃落地会弹得更高。站稳后按住能力一秒进入待命，再按一次就能取消。","同伴在头顶起跳可达两倍高度。待命时，落到头顶就会触发三倍顶弹，随后黄会隐没三秒。"],
	["在地面或顶面按跳跃，翻转重力。水平方向的惯性会保留。","沿顶面触碰蓝色开关。进入静水后按能力可以带同伴一起翻转，再按一次恢复。"],
	["轻点能力切换隐没。隐没时走得慢，能穿过薄墙和单向板，也能避开扫视。","隐没时会看清隐桥。穿过墙后先恢复实体，才能踩下让同伴通行的踏板。"],
	["靠近断线按能力，在四格内描出临时桥面。四秒内踩上去，这条线就会留下。","白始终保持实体。它还可以给隐没的同伴描边，让其他人借力。"],
	["起跳后按能力抓住高桩。顺势向前荡，在空中按跳跃换到下一环。","荡过最低点再按能力，借上升的速度飞出。站在岸边系低环可为同伴架桥。"]
]
# Symbol, name, rule, cooperation or recovery cue. Only placed components appear here.
const ITEMS := [
	["floor","承重梁","连续的米白上沿可以站立，梁侧能挡住身体。","站稳后，梁上的细环记住这名同伴的落点。失足时会从最近的安全梁回来。"],
	["thin","单向纸片","由下向上跳时会穿过，落下时接住实体。","紫可以在板上隐没，落到下层。及时恢复实体，才接得住下一片。"],
	["mark","刻印","悬在岔路上的小菱形。碰到就会立即记入手记。","刻印只记录同行的片段。错过它，旅程依然会继续。"],
	["speed","风轨","六名同伴都能加速。踩过箭头，身后亮起蓝色风纹。","效果只给踩到的同伴。切换后仍保留，到下一段、召回或失足时结束。"],
	["pad","压力板","站稳后亮起。带有几何标记的板只听对应同伴的脚步。","遇到成对踏板，把一名同伴留在第一块上，再换人踩亮另一块。"],
	["lift","回程梯","高处的同伴接通回路后，断线变成踏面。","切回井底的同伴，让它沿亮起的踏面走上来。"],
	["gravity","顶面触点","翻转重力后触碰圆环，释放地面的通路。","蓝沿顶面移动，其他同伴就能从下方通过。"],
	["memory","隐桥","两岸间只有微弱的纸边，站上去却有承重力。","紫隐没时能看清桥面。失足后线会变亮，也可以在设置里常显。"],
	["keys","琴砖","按序号踩响琴砖。亮起的音保留，奏完最后一声才会开闸。","踏错时走开再踩。琴砖的高亮和声音一样能提示进度。"],
	["pigment","同色纸片","看下方的小形体，只有相同形体能落在这片纸上。","让正确的同伴先去点亮纸片，其他人可以走打开的路。"],
	["mover","摆渡台","虚线标出往返轨道。站在平台上就能随它移动。","等移动台靠岸，再起跳。离开移动台时会带上一部分速度。"],
	["timed","节拍桥","金线缩尽时桥面会暂时消失，再出现时从头开始计时。","看见桥面刚亮时上桥，给自己留出下一跳的时间。"],
	["ice","滑带","冰蓝的短线会降低地面摩擦，松手后还会向前滑。","在边缘前提前反向刹车，或直接借惯性跳过缺口。"],
	["wall","薄墙","竖向斜纹之间有穿行符号。实体会被挡住。","紫隐没穿墙，站稳后再恢复。墙内恢复会回到上一个安全位置。"],
	["door","闸门","闸门与同一片区域内的开关相连。通电后门槛会变成薄荷色。","关门时先找压力板、顶面开关或相同颜色的纸片。"],
	["grey","灰幕","进入灰幕会强制隐没，离开时恢复先前选择。","白不受影响。灰幕中的其他同伴无法压住踏板。"],
	["eye","巡查灯","光束左右移动，照到的同伴分别计时。圆环填满时回到记录点。","用紫隐没通过，或赶在锁定前走出光束。"],
	["trace","未完成的桥","白在断线附近描边，桥会出现四秒。即将消失时边缘闪动。","让白亲自踏上去，线会在这里固定下来。"],
	["veil","遗忘幕","经过横纹时，城市与脚边的色块会褪去。","沿着留下的细线走。打开高对比模式能看清承重梁。"],
	["water","静水","蓝靠近水槽时按能力，所有能移动的同伴一起倒转。","离开水槽后再按能力，重力仍能恢复。"],
	["rope","系线桩","橙在八格内可以连接岸边的锚点。橙站稳时线桥才承重。","橙留在原地，换另一位同伴走过线桥。"],
	["swing","摆荡桩","高桩限制绳长。抓紧绳子向前冲，经过最低点后开始上升。","快要越过断口时再按能力，沿松手的方向飞出。"],
	["knot","牵引扣","橙连接牵引扣，移动台就会沿着轨道靠岸。","等它就位，让队友从移动台上跳过去。"],
	["negative","留白框","让紫保持隐没，停在空心方框内。","换白靠近到四格内，按能力给紫描边。方框认出它的轮廓，巡查灯就会熄灭。"],
	["cinder","火线","让红跳向断口，在虚线上方冲刺。亮起的火线能为橙承重六秒。","换橙跳上火线，踩稳后它就不再熄灭。错过时，换红再次冲刺。"],
	["catch","微光","落点会提前亮起。跳上纸台，把黄移到光的正下方。","依次用头顶接住三点光。错过时，已经接住的光不会消失。"],
	["chime","悬铃","碰触悬在半空的铃片，顺序不限。","同一扇门的铃片全部点亮就会开启。漏掉的铃可以折返补上。"],
	["scale","合秤","把两名同伴留在秤面上。","空间不足时，让一名同伴跳到另一名头上。秤也能称到上面的重量。"],
	["stamp","叠印","站在同伴头顶，叠着经过印台。","上层的颜色必须和印台一致。换到底下的同伴带着它走。"],
	["relay","供电板","让同色的同伴留在板上，换人过桥。","同伴一离开，桥就会收起。先找好下一个落点。"],
	["ghost","暗记","让紫隐没，穿过空心的菱框。","框内浮出亮色时，暗记已经留下，可以安全现身。"],
	["bellows","风箱","六位同伴都可以借风箱弹起，分别计时。","在空中调整方向，越过高墙。失手后离开风箱，等两秒再踩。"],
	["fold","折跃门","走上金色门的底边，身体会沿折痕抵达薄荷色出口。","暗门需要先接通回路。一次只能传送一名同伴，其余同伴留在原地。主线可从出口向左穿回。"]
]
# Travel points are drawn at runtime, separate from authored CityPiece kinds.
const ROUTES := [
	["well","井道入口","认准圆轮和向下的箭头。站稳后按 Enter 或方向键下，触屏点上方提示。","每井有六层。沿中间薄台向上跳，从两侧落下。按 M 或点右上角的折页打开井道图。","18 座井道    /    召回可回到原分区"],
	["shortcut","井间近路","带横杆的门连接前后两座井。先到后一井的 5 层，走到右边的金色门前。","穿过金色门，横杆打开，抵达前一井的 3 层。此后两边都能通行，进度随存档保留。","17 条近路    /    从 5 层打开"],
	["wing","同伴侧门","井底左侧的双翼标出所需同伴。初见同伴后，回到对应井道，就能换人解开机关。","黄蓄力让红顶弹，蓝翻转触顶，紫隐没穿墙，白描边落桥，橙系线。开门后可双向走。","9 对侧门    /    井道图可查起点"],
	["skylight","天窗","放射状圆窗连接远处的分区。与窗上标出的同伴相遇后，从井道回到上层天窗所在分区。","带黄回印刷厂屋顶，登上高台，从天窗前往校纸秤。开通后也能从下方返回。","8 条天窗路线    /    从高处打开"]
]
const PAGES := ITEMS + ROUTES
const Atlas = preload("res://scripts/art/folio.gd")
const ROWS := 6
const City = preload("res://scripts/art/paper_city.gd")
const Grey = preload("res://scripts/art/chapter_geometry.gd")
const SWATCHES := ["f85439","ffcd47","5eaffd","c29afe","e8dbba","ff8c42","babdc7"]
const ACTIONS := ["二段跳","顶弹","倒转","隐没","描边","摆荡"]
# Horizontal moves through entries, vertical moves through visible commands.
const COMMANDS := [
	["diagram"],["diagram"],["diagram","memory_map"],
	["gallery","apply_0","apply_1","apply_2","apply_3","apply_4","apply_5","street_book"],
	["music_toggle","music_replay"],
	["art_motion","art_variant","art_clean"]
]
var command_index := 0
var tab := 0
var page := 0
var last := [0,0,0,0,0,0]
var previous_index := -1
var last_time := 0.0
var play_time := 0.0
var paused := false
var previous_age := 0.0

var memory_stage := preload("res://scripts/art/archive/memory_stage.gd").new()
var diagram_paused := [false,false,false]
var diagram_time := [0.0,0.0,0.0]
# Stable track IDs survive changes to the order of the sleeves.
var listening := {}
# The viewer owns these overrides. They must never change the home cover.
static func street_count() -> int:
	return Main.itinerary().size()+PrintArt.Districts.DISTRICTS.size()

var street_page := 0
var panoramas := {}
var sky_paused := false

func remember_sky(index: int, hour: int, seconds: float, frozen: bool) -> void:
	if index<0 or index>=PrintArt.ACT.size()+street_count(): return
	panoramas[index] = [hour,seconds]
	sky_paused = frozen

func bookmark_track(index: int, seconds: float, finished: bool) -> void:
	if index<0 or index>=Record.TRACKS.size(): return
	var key: String = Record.TRACKS[index]
	var value := -1.0 if finished else seconds
	if listening.get(key,0.0)==value: return
	listening[key] = value
	pending_save = 0.7

var pending_save := 0.0
var observed := Vector4i(-1,-1,-1,-1)
var observed_pose := Vector2.ZERO

func restore(cfg: ConfigFile) -> void:
	index_open=false
	origin_page=Origin.READER
	for i in last.size():
		tab = i
		var n = cfg.get_value("archive","page_"+str(i),0)
		last[i] = n if n is int and n>=0 and n<count() else 0
	# Editions with soundscapes saved the last score separately.
	var old_page = cfg.get_value("archive","page_4",0)
	if old_page is int and old_page>=Record.TRACKS.size():
		var previous = cfg.get_value("archive","side_0",0)
		if previous is int and previous>=0 and previous<Record.TRACKS.size(): last[4] = previous
	panoramas.clear()
	var frozen = cfg.get_value("archive","sky_paused",false)
	sky_paused = frozen is bool and frozen
	var saved_street = cfg.get_value("archive","street_page",0)
	street_page = saved_street if saved_street is int and saved_street>=0 and saved_street<street_count() else 0
	for i in PrintArt.ACT.size()+street_count():
		var sky = cfg.get_value("archive","sky_"+str(i),[])
		if not sky is Array or sky.size()!=2: continue
		var hour: int = sky[0] if sky[0] is int and sky[0] in [-1,0,12] else -1
		var seconds: float = sky[1] if sky[1] is float and is_finite(sky[1]) and sky[1]>=0 and sky[1]<1e8 else 0.0
		panoramas[i] = [hour,seconds]
	for i in diagram_time.size():
		var hold = cfg.get_value("archive","hold_"+str(i),false)
		var frame = cfg.get_value("archive","frame_"+str(i),0.0)
		diagram_paused[i] = hold is bool and hold
		diagram_time[i] = frame if frame is float and is_finite(frame) and frame>=0 and frame<4.3 else 0.0
	listening.clear()
	for key in Record.TRACKS:
		var stamp = cfg.get_value("listening",key,0.0)
		if stamp is float and is_finite(stamp) and (stamp==-1.0 or stamp>0 and stamp<86400):
			listening[key] = stamp
	exhibition.load_from(cfg,last[5])
	var selected = cfg.get_value("archive","tab",0)
	tab = selected if selected is int and selected>=0 and selected<last.size() else 0
	page = last[tab]
	if tab<3:
		paused = diagram_paused[tab]
		play_time = diagram_time[tab]
	pending_save = 0
	observed = view_key()
	observed_pose = exhibition.rotation

func write_view(cfg: ConfigFile) -> void:
	pending_save = 0
	last[tab] = page
	cfg.set_value("archive","tab",tab)
	for i in last.size(): cfg.set_value("archive","page_"+str(i),last[i])
	for key in ["side_0","side_1"]:
		if cfg.has_section_key("archive",key): cfg.erase_section_key("archive",key)
	if tab<3:
		diagram_paused[tab] = paused
		diagram_time[tab] = play_time
	for i in diagram_time.size():
		cfg.set_value("archive","hold_"+str(i),diagram_paused[i])
		cfg.set_value("archive","frame_"+str(i),diagram_time[i])
	cfg.set_value("archive","street_page",street_page)
	cfg.set_value("archive","sky_paused",sky_paused)
	for i in panoramas: cfg.set_value("archive","sky_"+str(i),panoramas[i])
	for key in listening: cfg.set_value("listening",key,listening[key])
	exhibition.store(cfg)

func open_series(index: int) -> void:
	if index<0 or index>=Gallery.SERIES.size(): return
	choose(5)
	pick(exhibition.bookmarks[index])

func route_page(key: String) -> void:
	for i in ROUTES.size():
		if ROUTES[i][0]==key:
			choose(1)
			pick(ITEMS.size()+i)
			return

func count() -> int:
	return [Geometries.ALL.size()+1,PAGES.size(),Main.itinerary().size(),PrintArt.ACT.size(),Record.TRACKS.size(),Gallery.START[-1]][tab]

func toggle() -> void:
	pending_save = 0.7
	if SettingsManager.reduced_motion:
		play_time = fposmod(play_time+0.75,4.3)
		return
	paused = not paused
	Sfx.play("ui_toggle_off" if paused else "ui_toggle_on",-7)

func swipe(delta: Vector2) -> bool:
	if index_open: return false
	if absf(delta.x)<72 or absf(delta.y)*1.4>absf(delta.x):
		return false
	turn(1 if delta.x<0 else -1)
	return true

func choose(value: int) -> void:
	index_open=false
	origin_page=Origin.READER
	if tab!=value and value>=0 and value<HEADINGS.size():
		exhibition.clean = false
		exhibition.release_drag()
		command_index = 0
		last[tab] = page
		if tab<3:
			diagram_paused[tab] = paused
			diagram_time[tab] = play_time
		tab = value
		page = last[tab]
		if tab<3:
			paused = diagram_paused[tab]
			play_time = diagram_time[tab]
		if tab==5: exhibition.select(page)

func pick(value: int) -> void:
	if value==page or value<0 or value>=count():
		return
	command_index = 0
	page = value
	if tab<3: play_time = 2.53 if SettingsManager.reduced_motion else 0.0
	if tab==5:
		exhibition.release_drag()
		exhibition.select(page)

func turn(delta: int) -> void:
	if origin_page!=Origin.READER and tab==5:
		var group_id:=Gallery.group(page)
		var first:int=Gallery.START[group_id]
		pick(first+posmod(page-first+delta,Gallery.START[group_id+1]-first))
	else: pick(posmod(page+delta,count()))
	Sfx.play("ui_page",-5)

func switch(delta: int) -> void:
	choose(posmod(tab+delta,HEADINGS.size()))
	Sfx.play("ui_page",-5)

func commands(ui) -> Array:
	if tab==3 and page not in ui.collection.available: return ["gallery","street_book"]
	if tab==4 and ui.music_book.ended: return ["music_toggle"]
	if tab==5 and exhibition.clean: return ["art_clean"]
	return COMMANDS[tab]

func current(ui) -> String:
	var list := commands(ui)
	var n: int = ui.collection.action if tab==3 else command_index
	if tab==3 and n==COMMANDS[3].find("street_book"): return "street_book"
	return list[n] if n>=0 and n<list.size() else list[0]

func draw_focus(ui) -> void:
	if index_open: return
	if (ui.touch() and not ui.keyboard_menu) or ui.pad or (tab==5 and exhibition.clean): return
	Ink.text(ui,Vector2(297,29),"Q / E 换栏      A / D 翻页      W / S 选择操作      Enter 确认",15,Ink.MUTED,true,875)
	var id := current(ui)
	if not ui.widgets.has(id): return
	var r: Rect2 = ui.widgets[id]
	var at := r.position+Vector2(0,r.size.y/2)
	ui.draw_colored_polygon([at+Vector2(-9,-9),at+Vector2(4,0),at+Vector2(-9,9)],Ink.GOLD)
	ui.draw_colored_polygon([at+Vector2(-9,0),at+Vector2(4,0),at+Vector2(-9,9)],Ink.GOLD.darkened(0.32))

func navigate(ui,key: int) -> void:
	if index_open:
		index_key(ui,key)
		return
	if key==KEY_F and tab==0:
		ui.trigger("see_portrait")
		return
	if key==KEY_M and (tab==0 or (tab==5 and page<13 and not exhibition.clean)):
		show_index(ui)
		return
	if tab==5 and exhibition.clean:
		if key in [KEY_Q,KEY_E,KEY_PAGEUP,KEY_PAGEDOWN]:
			turn(-1 if key in [KEY_Q,KEY_PAGEUP] else 1)
			return
		if key==KEY_G or (ui.pad and key==KEY_M):
			ui.trigger("art_medium")
			return
		if ui.pad and key==KEY_R:
			ui.trigger("art_motion")
			return
	if tab==5 and exhibition.clean and exhibition.rotating(page) and key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		exhibition.rotate_by({KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[key]*24)
		return
	match key:
		KEY_Q: switch(-1)
		KEY_E,KEY_TAB: switch(1)
		KEY_LEFT,KEY_A: turn(-1)
		KEY_RIGHT,KEY_D: turn(1)
		KEY_UP,KEY_W,KEY_DOWN,KEY_S:
			var list := commands(ui)
			var step := -1 if key in [KEY_UP,KEY_W] else 1
			var slot := posmod(list.find(current(ui))+step,list.size())
			if tab==3: ui.collection.action = COMMANDS[3].find(list[slot])
			else: command_index = slot
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
			ui.trigger(current(ui))
		KEY_F,KEY_Y:
			match tab:
				2: ui.trigger("memory_map")
				3: ui.trigger("gallery")
				5: ui.trigger("art_variant")
		KEY_R:
			if tab==4: ui.trigger("music_replay")
			elif tab==5: ui.trigger("art_clean")
			elif tab<=2:
				play_time = 0
				paused = false
		KEY_H:
			if tab==5: ui.trigger("art_clean")
		KEY_P:
			if tab==5: ui.trigger("art_motion")

func view_key() -> Vector4i:
	return Vector4i(tab,page,exhibition.variant_id,int(exhibition.stopped)+2*int(paused))

func scrub(at: float, bar: Rect2) -> void:
	play_time = clampf((at-bar.position.x-6.0)/(bar.size.x-12.0),0,1)*4.299
	paused = true
	pending_save = 0.7

func tick(g,dt: float) -> void:
	# Coalesce quick paging and dragging. A running clock never dirties a save.
	var key := view_key()
	if key!=observed or observed_pose!=exhibition.rotation:
		observed = key
		observed_pose = exhibition.rotation
		pending_save = 0.7
	elif pending_save>0 and exhibition.drag_id==-2:
		pending_save = maxf(0,pending_save-dt)
		if pending_save==0: g.game.settings.save_archive(self)
	if tab>2: return
	var still := SettingsManager.reduced_motion
	var code_id := tab*1000+page
	if code_id!=previous_index or g.age<previous_age:
		previous_index = code_id
		if still and play_time==0: play_time = 2.53
		last_time = g.age
	if not still and not paused:
		play_time = fposmod(play_time+clampf(g.age-last_time,0,0.1),4.3)
	previous_age = g.age
	last_time = g.age

func draw(g) -> void:
	if index_open:
		preload("res://scripts/ui/overview.gd").collection(g,self)
		return
	if tab==5 and exhibition.clean:
		exhibition.draw(g,self)
		return
	g.paper_header("纸城档案","PAPER CITY   /   CABINET")
	for i in HEADINGS.size():
		City.link(g,Rect2(296+i*126,41,123,65),HEADINGS[i],"tab"+str(i),Ink.PAPER,i==tab)
	if tab==5:
		exhibition.draw(g,self)
		return
	if tab==4:
		g.music_book.draw(g)
		return
	if tab==3:
		g.collection.draw(g)
		return
	var data: ConfigFile = g.game.settings.cfg
	var still := SettingsManager.reduced_motion
	var memory := Main.itinerary()[page] if tab==2 else 0
	var badge := Color(SWATCHES[page]) if tab==0 else (Ink.GOLD if tab==1 else Color(PrintArt.TINT[PrintArt.act(memory)]))
	var key: String = PAGES[page][0] if tab==1 else ""
	if tab==1:
		badge = Atlas.pigment(key)
	var ink := Ink.PAPER
	if tab==2 and not g.game.wells.reached(page):
		badge = Ink.MUTED
	var rows := 7 if tab==0 else ROWS
	var pitch := 63 if tab==0 else 72
	var off := floori(float(page)/rows)*rows
	for i in range(off,mini(count(),off+rows)):
		var rect := Rect2(63-g.rail_extra,148+(i-off)*pitch,305+g.rail_extra,pitch-5)
		var selected := page==i
		var hovered: bool = g.hot=="entry"+str(i)
		if selected:
			Atlas.cut(g,rect,ink,14)
			g.draw_rect(Rect2(rect.position,Vector2(6,pitch-5)),badge)
			Atlas.cut(g,Rect2(rect.position+Vector2(266+g.rail_extra,6),Vector2(31,47)),badge,7)
			Ink.stamp(g,"play" if paused or SettingsManager.reduced_motion else "pause",rect.position+Vector2(281+g.rail_extra,33),20,Ink.NIGHT)
		else:
			if hovered:
				Atlas.cut(g,rect,Color(ink,0.095),14)
			g.draw_line(rect.position+Vector2(0,pitch-5),rect.end,Color(ink,0.11),1)
		var tint := Ink.NIGHT if selected else ink
		var title := ""
		var spot := rect.position+Vector2(61,32)
		Ink.text(g,rect.position+Vector2(14,38),"%02d" % (i+1),14,Color(tint,0.73))
		match tab:
			0:
				if i==6:
					title = "灰 · 守页人"
					g.draw_arc(spot,12,0,TAU,32,Color("828590"),6,true)
				else:
					title = Geometries.get_def(i).full_name
					Ink.actor(g,i,spot,34)
			1:
				title = PAGES[i][1]
				var dye := tint if selected else Atlas.pigment(PAGES[i][0])
				if i>=ITEMS.size():
					FieldDiagram.route_symbol(g,PAGES[i][0],spot,dye)
				else:
					Ink.stamp(g,PAGES[i][0],spot,31,dye)
			2:
				title = Main.Chapters.data[Main.itinerary()[i]].title
				var found := data.has_section_key("marks",str(Main.itinerary()[i]))
				Ink.stamp(g,"mark",spot,28,(Color("984221") if selected else Ink.GOLD) if found else Color(tint,0.34))
		Ink.text(g,rect.position+Vector2(90,40),title,22,tint,selected,168+g.rail_extra)
		g.register(rect,"entry"+str(i))
	var name_text: String
	var first: String
	var second: String
	var code: String
	var stat: String
	var label: String
	var seen: bool = g.game.wells.reached(page) if tab==2 else false
	if tab==0 and page==6:
		name_text = "灰 · 守页人"
		code = "存在与连接    /    07"
		first = "灰守着纸页之间的边界。她把松动的折痕压平，也会合上她认为危险的路。"
		second = "六位同伴走过以后，试着回望身后的空位。那里还能再站一位吗？"
		label = "守页人"
		stat = "第一章 · 叙事角色，不可操控"
	elif tab==0:
		var geo := Geometries.get_def(page)
		name_text = geo.full_name
		code = geo.role + "    /    " + geo.slug.to_upper()
		first = CREW[page][0]
		second = CREW[page][1]
		label = ACTIONS[page]
		stat = "宽 %.2f   高 %.2f    /    重量 %.2f   承重 %.2f" % [geo.bottom_units(),geo.height_units(),geo.weight,geo.carry]
	elif tab==1:
		name_text = PAGES[page][1]
		code = "纸城构件    /    " + key.to_upper()
		first = PAGES[page][2]
		second = PAGES[page][3]
		label = "动作图解"
		if page>=ITEMS.size():
			code = "纸城路线    /    "+key.to_upper()
			stat = PAGES[page][4]
		else:
			stat = "初见    /    " + str(g.collection.known[key]) if g.collection.known.has(key) else "自由欣赏"
	else:
		var marked := data.has_section_key("marks",str(memory))
		code = "沿途手记    /    MEMORY"
		name_text = Main.Chapters.data[memory].title
		first = g.game.story_line(memory) if seen else "再往前走，纸上的字会慢慢浮现。"
		second = (Story.MARGIN[memory] if memory<34 else Main.Chapters.data[memory].margin) if marked else "找到此处的刻印后，另一行字会显现。"
		stat = "已拾取 %d / %d 枚刻印" % [SettingsManager.Save.count(data,"marks"),count()]
		label = g.game.streets[memory].landmark if seen else "未抵达"
	var frame := Rect2(402,151,808,424)
	Atlas.binding(g,frame,badge,tab,page)
	var center := frame.position+Vector2(199,193)
	var origin := frame.position
	if tab!=2: Atlas.print_sky(g,center,badge,play_time,page+37*tab)
	if tab==0 and page==6:
		Grey.draw(g,6,center+Vector2(0,sin(play_time*TAU/4.3)*5),0.93)
	elif tab==0:
		Atlas.companion(g,center,page,play_time)
	elif tab==1:
		FieldDiagram.draw(g,key,center,play_time)
	else:
		memory_stage.draw(g,origin,memory,first,play_time,badge,seen,data.has_section_key("marks",str(memory)))
	Ink.text(g,origin+Vector2(25,39),label,18,ink,true,206)
	Ink.text(g,origin+Vector2(240,37),"FIG.   %02d" % (page+1),15,Color(ink,0.78),false,133,HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.center(g,origin+Vector2(196,339),stat,16,ink,false,360)
	g.draw_line(origin+Vector2(23,361),origin+Vector2(375,361),Color(ink,0.19))
	var progress := clampf(play_time/4.3,0,1)
	var a := origin+Vector2(65,391)
	preload("res://scripts/ui/fold_meter.gd").draw(g,a,216,progress,badge,ink,0.83)
	var ctrl := "下一帧" if still else ("播放" if paused else "暂停")
	var hot: bool = g.hot=="diagram"
	Ink.stamp(g,"play" if paused or still else "pause",origin+Vector2(34,391),24,ink if hot else badge)
	Ink.center(g,origin+Vector2(338,390),ctrl,17,ink if hot else badge,true,76)
	g.register(Rect2(a-Vector2(6,27),Vector2(228,54)),"diagram_seek")
	g.register(Rect2(origin+Vector2(4,2),Vector2(390,420)),"diagram")
	var paper := Ink.NIGHT
	var text_at := origin+Vector2(434,0)
	Ink.text(g,text_at+Vector2(0,44),code,16,Color("744130"),true,288)
	Ink.text(g,text_at+Vector2(0,103),name_text,40,paper,true,344)
	g.draw_line(text_at+Vector2(0,127),text_at+Vector2(344,127),Color(paper,0.3),1)
	for i in 2:
		var y := 166.0+131*i
		var pin := text_at+Vector2(0,y-17)
		g.draw_colored_polygon([pin,pin+Vector2(9,0),pin+Vector2(5,19),pin+Vector2(0,19)],Color("b53c2e"))
		g.draw_colored_polygon([pin,pin+Vector2(9,0),pin+Vector2(0,9)],Color("e87145"))
		Ink.text(g,text_at+Vector2(14,y),(["原文","刻印"] if tab==2 else (["观察","留白"] if tab==0 and page==6 else ["观察","配合"]))[i],17,Color("913923"),true)
		var copy := Ui.Lang.text([first,second][i])
		var px := 20
		while px>12 and Ui.BODY.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,348,px).y>102:
			px -= 1
		g.draw_multiline_string(Ui.BODY,text_at+Vector2(0,y+29),copy,HORIZONTAL_ALIGNMENT_LEFT,348,px,-1,paper)
	g.divider()
	var footer := "左右翻页    ·    Q / E 切换类别    ·    空格控制图解"
	if g.touch():
		footer = "左右轻扫翻页    ·    轻触插画控制图解"
	elif g.pad:
		footer = g.controller.legend(g,"方向键翻页    ·    LB / RB 切换类别    ·    A 控制图解") if g.game.settings.option("pad_hints") else ""
	if tab==2:
		City.link(g,Rect2(61,622,222,65),"纸城地图","memory_map",Ink.MINT,true)
		var city := floori(page/18.0)
		var tint := Color(City.COLORS[city]).lightened(0.27)
		var at := Vector2(322,655)
		g.draw_colored_polygon([at+Vector2(-11,0),at+Vector2(0,-10),at+Vector2(11,0),at+Vector2(0,10)],tint)
		g.draw_colored_polygon([at+Vector2(-11,0),at+Vector2(0,10),at+Vector2(11,0)],tint.darkened(0.4))
		Ink.text(g,Vector2(347,662),City.NAMES[city],20,tint,true,285)
	elif tab==0:
		City.link(g,Rect2(61,622,230,65),"角色总览","show_index",Ink.MINT)
		City.link(g,Rect2(301,622,230,65),"角色立绘","see_portrait",Ink.GOLD)
	else:
		Ink.text(g,Vector2(66,662),footer,18,Ink.MUTED,false,608)
	Ink.center(g,Vector2(949,655),"%02d  /  %02d" % [page+1,count()],21)
	City.link(g,Rect2(696,621,165,68),"上一页","previous",Ink.MINT)
	City.link(g,Rect2(1039,621,165,68),"下一页","following",Ink.MINT)
