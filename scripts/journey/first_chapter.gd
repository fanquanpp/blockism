extends RefCounted
## Each story fold is a continuation of one street. Save the street ID, never its rank.
const STREETS := [0,2,3,9,16,18,23,26,29,32]
var preview := -1
const SCRIPT = preload("res://scripts/journey/chapter_one.json")
const Print = preload("res://scripts/art/story_print.gd")
const ShapeArt = preload("res://scripts/art/chapter_geometry.gd")
const TEAMS := [[0],[1,0],[2,0,1],[3,2,0,1],[4,3,2,0],[2,4,0,1],[5,4,3],[3,4,2,5],[0,1,2,3,4,5],[0,1,2,3,4,5]]
const SCENERY := [0,1,4,7,10,13,19,24,26,30]
const HINTS := [
	"空格起跳，再按一次二段跳。冲刺穿过屋脊，碰响旗上的铃。",
	"让黄在高台前蓄力，换红踩上去。也可以沿左边的纸阶走。",
	"蓝在顶板下翻转，碰亮反面的蓝印，再翻回地面。",
	"紫隐没穿过薄墙，经过菱形暗记。恢复实体，再登高取信。",
	"白在岸边描出虚线。也可借上方纸阶跳过缺口，再压下水印。",
	"先走过旧门牌。折回后踩亮检收板，两个纸层就会重合。",
	"橙在岸边向右系线，让白过桥，踩亮票根。白也可以固定绳桥。",
	"在左侧踏板停留两秒后换人，让复写的轨迹与右侧踏板同时亮起。",
	"依次在色纤维、压纸台、街区剖层停留，观察纸页怎样叠成城市。",
	"让三对不同的几何体站在各自的色印上。每一对都会点亮一层原纸。"]
var game: Main
var active := false
var stage := 0
var mode := ""
var dialogue := preload("res://scripts/ui/street_dialogue.gd").new()
var spoken := 0
var collected := false
var log_view := false
var page := 0
var flip := false
var pages: Array = []
var room: CitySection
var past: Array[Vector3] = []
var playback: Array[Vector3] = []
var last_actor := -1
var last_echo := 0
var frame := 0
var ghost := Vector3.ZERO
var folded := false
var fold_time := -1.0
var progress := 0
var pads: Array[CityPiece] = []

var from_menu := false
var puzzle := preload("res://scripts/journey/page_game.gd").new()
var seat_time := -1.0
var seat_armed := true

func menu() -> void:
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true
	stage = clampi(int(game.settings.cfg.get_value("chapter1","stage",0)),0,9)
	show("menu")

func approach(n: int) -> void:
	dialogue.clear()
	preview = STREETS.find(n)
	if preview<0 or game.returning or game.wells.inside: return
	stage = preview
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true
	dialogue.enqueue(SCRIPT.data[stage].lines[0])

func cross(n: int, resume := false) -> bool:
	var next := STREETS.find(n)
	if next<0 or game.expedition.active or game.wells.inside: return false
	stage = next
	game.settings.cfg.set_value("chapter1","street",n)
	var carry := not resume and preview==stage and not game.returning
	preview = -1
	game.wells.leave()
	game.running = true
	active = true
	game.crossed_seam = false
	game.returning = false
	begin(carry)
	return true

func start() -> void:
	cross(STREETS[stage],true)

func continue_street() -> void:
	var n := Main.following(STREETS[stage])
	var left: Array[String] = dialogue.pending.duplicate()
	if dialogue.words:
		left.push_front(dialogue.NAMES[dialogue.speaker]+dialogue.words+"\n"+dialogue.original)
	game.settings.cfg.erase_section_key("chapter1","street")
	game.controls.clear()
	stop()
	game.enter(n,false)
	dialogue.pending.assign(left)
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true

func show(kind: String) -> void:
	mode = kind
	game.overlay.open("chapter")

func begin(carry := false) -> void:
	game.settings.cfg.set_value("chapter1","stage",stage)
	game.settings.commit()
	if not carry: dialogue.clear()
	dialogue.muted = game.settings.cfg.get_value("access","quiet_story",false)==true
	spoken = 1 if carry else 0
	collected = false
	build()
	say_until([1,3,4,4,5,0,4,0,5,3][stage])

func say_until(end: int) -> void:
	var script: Array = SCRIPT.data[stage].lines
	for i in range(spoken,mini(end,script.size())):
		dialogue.enqueue(script[i])
	spoken = maxi(spoken,mini(end,script.size()))

func stop() -> void:
	if not active:
		return
	active = false
	dialogue.clear()
	pads.clear()
	if is_instance_valid(room):
		room.queue_free()
	room = null
	game.section = null
	game.paper.current_act = -1
	game.index = game.settings.checkpoint()

func piece(kind: String, x: float, y: float, width: float, height := 0.2, circuit := "", id := -1) -> CityPiece:
	var item := CityPiece.new()
	item.kind = kind
	item.position = Vector3(x,y,0)
	item.width = width
	item.height = height
	item.circuit = circuit
	item.pigment = id
	room.add_child(item)
	return item

func build() -> void:
	mode = "play"
	if is_instance_valid(room):
		room.queue_free()
	pads.clear()
	past.clear()
	playback.clear()
	last_actor = -1
	frame = 0
	folded = false
	fold_time = -1
	progress = 0
	seat_time = -1.0
	seat_armed = true

	room = CitySection.new()
	room.position.x = -65
	room.cast = PackedInt32Array(TEAMS[stage])
	room.length = 20
	room.landmark = SCRIPT.data[stage].title
	room.hint = HINTS[stage]
	if stage==0 and (game.overlay.touch() or game.overlay.pad):
		room.hint = "起跳后再跳一次，冲过屋脊，碰响旗上的铃。"
	if game.duet.active:
		game.duet.build(self)
	else:
		piece("floor",-2,0,10 if stage in [4,5,6,7] else 24,1.3)
		if stage in [4,5,6,7]:
			piece("floor",14,0,8,1.3)
		piece("floor",-1,7,24,0.5)
		piece("floor",21,7,1,7)
		match stage:
			0:
				piece("thin",5,1,3)
				piece("thin",9,2,3)
				piece("chime",10,2.2,1,1,"A")
			1:
				piece("thin",4,1.2,1.6)
				piece("thin",6.2,2.55,1.6)
				piece("thin",9,4,4)
				piece("pad",10,4,2,0.2,"A",0)
			2:
				piece("water",4,0,1.5)
				piece("gravity",7,5.7,2,0.9,"A",2)
				piece("floor",11,2.5,1,2.5)
			3:
				piece("wall",6,6.5,0.4,6.5,"B")
				piece("ghost",8,0,1,1.3,"B",3)
				piece("thin",11,1.4,3)
				piece("chime",12,1.5,1,1,"A")
			4:
				piece("trace",8,0,6)
				piece("thin",6,1.5,1.6)
				piece("thin",10,2.5,1.8)
				piece("pad",15,0,2,0.2,"A")
			5:
				pads.append(piece("pad",3,0,1.6))
				piece("lift",8,0,3,0.18,"A")
				piece("lift",11,0,3,0.18,"A")
			6:
				piece("rope",13.8,0,0.4)
				piece("pad",15,0,2,0.2,"A",4)
			7:
				pads.append(piece("pad",3.7,0,1.3))
				pads.append(piece("pad",6.3,0,1.3))
				piece("lift",8,0,6,0.2,"A")
				piece("swing",10.7,4,0.6)
			8:
				for j in 3:
					pads.append(piece("pad",4.0+4*j,0,2,0.2,"layer"+str(j)))
					piece("lift",4.0+4*j,1.6+j,3,0.18,"layer"+str(j))
			9:
				for j in 6:
					pads.append(piece("pad",4.0+j*2,0,1.45,0.2,"",j))
				for j in 3:
					piece("lift",5+j*2,1.25+j*1.12,4.8,0.18,"layer"+str(j))
				piece("lift",13.8,3.49,3.2,0.2,"seat")
	piece("door",17.5,6.5,0.5,6.5,"A")
	game.add_child(room)
	game.index = SCENERY[game.duet.index+1] if game.duet.active else STREETS[stage]
	game.reset_room(room)
	game.roster.assemble(room.cast,room.position,false)
	# Keep the active shape in front. No parked teammate blocks the first step.
	for i in game.players.size():
		var mate := game.players[i]
		var rank := 5-mate.index if stage==9 else i
		var x := 1.45+maxi(0,game.players.size()-3)*0.66-rank*0.66
		if game.duet.active: x = 1.1+i*1.25
		mate.spawn_pos.x = room.position.x+x
		mate.recall_to(mate.spawn_pos)
	game.helpers.reset()
	game.follow.reset()
	game.camera.position = Vector3(room.position.x+8,2.15,16)
	game.camera.reset_physics_interpolation()
	game.paper.refresh()
	game.music.set_motif(Main.SCORE[PrintArt.act(game.index)])
	if game.overlay.screen!="play":
		game.overlay.open("play")
	else:
		# Keep movement held across consecutive rooms, including a live touch stick.
		game.overlay.deck.subtitle_count = -1

func snapshot() -> Dictionary:
	if not active:
		return {}
	return {"past":past.duplicate(),"playback":playback.duplicate(),"last_actor":last_actor,"last_echo":last_echo,"frame":frame,"folded":folded,"fold_time":fold_time,"seat_armed":seat_armed,"seat_time":seat_time,"progress":progress,"ghost":ghost}

func restore(data: Dictionary) -> void:
	for k in data:
		set(k,data[k].duplicate() if data[k] is Array else data[k])

func step(_dt: float) -> void:
	var p := game.roster.leader()
	var x := p.position.x-room.position.x
	if stage==5 and not room.opened("A"):
		if x>7.2 and not folded:
			game.helpers.remember()
			p.recall_to(p.spawn_pos)
			game.follow.reset()
			folded = true
			say_until(4)
			game.toast("同一座门牌。检收记录写着「结构未稳定」。")
		elif folded and pads[0].occupants and fold_time<0:
			fold_time = game.clock
			Sfx.play("paper")
		if fold_time>=0 and (SettingsManager.reduced_motion or game.clock-fold_time>=0.55):
			room.seal("A")
			game.toast("纸层沿折痕合拢了。门牌背面有一道圆环印。")
	if stage==7 and not room.opened("A"):
		if last_actor!=p.index:
			last_echo = maxi(0,last_actor)
			playback = past.duplicate()
			past.clear()
			frame = 0
			last_actor = p.index
		past.append(p.position)
		if past.size()>Engine.physics_ticks_per_second*5:
			past.pop_front()
		if frame<playback.size():
			ghost = playback[frame]
			frame += 1
			var on_left := absf(ghost.x-pads[0].midpoint().x)<0.86 and absf(ghost.y)<0.9
			if on_left and pads[1].occupants:
				room.seal("A")
				game.toast("这一页还有另一边。")
		if pads[0].occupants and pads[1].occupants:
			room.seal("A")
	if stage==8 and progress<3 and pads[progress].occupants:
		game.toast(["不同颜色的细纤维沉积下来。","工序模型把薄薄的纤维压成纸。","街道的剖面里，也是层层叠叠的纸。"][progress])
		progress += 1
		if progress==3:
			room.seal("A")
	if stage==9 and progress<3:
		var i := progress*2
		if pads[i].occupants and pads[i+1].occupants:
			game.helpers.connect_pair(game.roster.member(i),game.roster.member(i+1))
			room.seal("layer"+str(progress))
			progress+=1
			say_until([6,10,18][progress-1])
			game.toast(["细丝在透光台上聚拢。","纤维交织，纸面有了厚度。","六种颜色汇进同一张原纸。"][progress-1])
			if progress==3:
				room.seal("A")
	if stage==9 and progress==3 and not room.opened("seat"):
		# The upper landing is optional. The lower exit remains open throughout.
		var on_fold := x>12.4 and x<13.83 and p.is_on_floor() and p.gravity_dir>0 and absf(p.position.y-p.def.height_units()*0.5-3.49)<0.25
		if not on_fold:
			seat_armed = true
		if seat_time<0 and seat_armed and on_fold:
			seat_armed = false
			game.helpers.remember()
			seat_time = game.clock
			Sfx.play("paper")
		if seat_time>=0 and (SettingsManager.reduced_motion or game.clock-seat_time>=0.55):
			room.seal("seat")
			game.toast("这里还可以站一位。")
	if room.opened("A") and not game.helpers.checkpoint and p.is_on_floor():
		game.helpers.remember(true)
	if room.opened("A") and not collected:
		say_until(SCRIPT.data[stage].lines.size())
		collected = true
		game.settings.cfg.set_value("chapter1","read",maxi(stage+1,int(game.settings.cfg.get_value("chapter1","read",0))))
		game.settings.save_progress()
	if x>19 and p.is_on_floor() and not p.hidden_body() and p.gravity_dir>0 and room.opened("A"):
		if stage==9:
			game.settings.cfg.set_value("chapter1","seat",room.opened("seat"))
			game.settings.cfg.set_value("chapter1","finished",true)
			Sfx.play("complete",-6)
		continue_street()

func read_book() -> void:
	from_poster = game.overlay.screen=="chapter" and mode=="poster"
	from_menu = game.overlay.screen=="pause"
	log_view = false
	load_pages()
	show("book")

func load_pages() -> void:
	pages = []
	for i in clampi(int(game.settings.cfg.get_value("chapter1","read",0)),0,10):
		if log_view:
			pages.append_array(SCRIPT.data[i].lines)
		else:
			pages.append_array(SCRIPT.data[i].notes)
	if log_view and active and stage>=int(game.settings.cfg.get_value("chapter1","read",0)):
		pages.append_array(SCRIPT.data[stage].lines.slice(0,spoken))
	if not pages:
		pages.append("屋顶   先碰碰旗子上的铃，看看风送来了什么。")
	flip = false
	page = pages.size()-1 if log_view and active else 0

func back(ui) -> void:
	if ui.screen=="assist" and game.helpers.report:
		game.helpers.report = false
		ui.focus = 6
		return
	if ui.screen=="assist":
		ui.open("pause")
	elif mode=="menu":
		ui.open("title")
	elif mode=="puzzle":
		show("book")
	elif mode=="book" and from_poster:
		show("poster")
	elif mode=="book" and not active:
		menu()
	elif mode=="book":
		mode = "play"
		ui.open("pause" if from_menu else "play")
	elif mode=="poster":
		game.to_title()
	else:
		ui.ask_leave(false)

func partner_legend() -> String:
	var s := game.settings
	return "P2   %s / %s 移动   %s 跳跃   %s 能力   %s 换人   %s 疾跑"%[s.binding("p2_left"),s.binding("p2_right"),s.binding("p2_jump"),s.binding("p2_skill"),s.binding("p2_next"),s.binding("p2_sprint")]

func options(ui) -> Array:
	if ui.screen=="assist":
		if game.helpers.report: return ["返回"]
		return ["撤销上一步","单人复位","记录全队","返回记录点","关闭双人" if game.helpers.coop else "本地双人","提示","同行记录","返回"]
	if mode=="puzzle":
		return puzzle.options()
	match mode:
		"menu":
			if game.settings.cfg.get_value("chapter1","finished",false):
				return ["错页册","查看纪念页","返回"]
			return ["错页册","对话记录","返回"]
		"poster": return ["返回标题","对话记录","错页册"]
	var actions := ["上一张",("从头回看" if log_view else "翻面"),"下一张","合上","错页册" if log_view else "对话记录","显示对白" if dialogue.muted else "隐藏对白"]
	if not log_view and game.settings.cfg.get_value("chapter1","read",0)>0:
		actions.append("重玩折页" if game.settings.cfg.get_value("chapter1","fold%d"%(page%6),false) else "玩折页")
	return actions

func navigate(ui, key: int) -> void:
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		choose(ui,ui.focus)
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S,KEY_TAB]:
		ui.aim(posmod(ui.focus+(-1 if key in [KEY_LEFT,KEY_UP,KEY_A,KEY_W] else 1),options(ui).size()))

func choose(ui, i: int) -> void:
	if ui.screen=="assist":
		var h := game.helpers
		if h.report:
			back(ui)
			return
		if i==6:
			h.report = true
			ui.focus = 0
			ui.widgets.clear()
			return
		if i==7:
			ui.open("pause")
			return
		ui.open("play")
		match i:
			0: h.restore()
			1: h.solo_reset()
			2:
				h.remember(true)
				game.toast("已记录全队" if h.checkpoint else "等待同伴归队后记录")
			3: h.restore(true)
			4:
				h.pad2 = -1
				h.coop = not h.coop
				h.partner = null
				h.second.clear()
				if h.coop:
					h.cycle()
					game.toast(partner_legend() if h.partner else "第二名同伴到场后开启双人")
			5: h.request_hint()
		return
	match mode:
		"menu":
			match i:
				0: read_book()
				1:
					if game.settings.cfg.get_value("chapter1","finished",false):
						show("poster")
					else:
						read_book()
						log_view = true
						load_pages()
				2: back(ui)
		"puzzle":
			if i==4 or (puzzle.done and i==0):
				back(ui)
			elif puzzle.act(i):
				game.settings.cfg.set_value("chapter1","fold%d"%puzzle.id,true)
				game.settings.commit()
				Sfx.play("paper")
		"book":
			if i==6:
				puzzle.reset(page%6)
				show("puzzle")
			elif i==5:
				dialogue.muted = not dialogue.muted
				game.settings.cfg.set_value("access","quiet_story",dialogue.muted)
				game.settings.commit()
			elif i==4:
				log_view = not log_view
				load_pages()
			elif i==3:
				if from_poster:
					show("poster")
				else:
					back(ui)
			elif i==1 and log_view:
				page = 0
			elif i==1:
				flip = not flip
			else:
				page = posmod(page+(-1 if i==0 else 1),pages.size())
				flip = false
		"poster":
			if i==0:
				game.to_title()
			else:
				read_book()
				from_poster = true
				log_view = i==1
				load_pages()

var from_poster := false

func draw_room(ink) -> void:
	var unit: float = ink.scale_px
	var anchor: Vector2 = ink.screen(room.position)
	if stage==0:
		var flag := anchor+Vector2(10.5,-3.45)*unit
		ink.draw_line(flag,flag-Vector2(0,1.8)*unit,Ink.PAPER,3,true)
		ink.draw_set_transform(flag-Vector2(0,1.85)*unit,0,Vector2.ONE*unit)
		PrintArt.face(ink,[0,0,1.4,0.22,0,0.73],PrintArt.RED)
		PrintArt.face(ink,[0,0,0.54,0.37,0,0.73],PrintArt.RED.darkened(0.33))
		PrintArt.face(ink,[0.54,0.37,1.4,0.22,0,0.73],PrintArt.RED.lightened(0.13))
		ink.draw_set_transform(Vector2.ZERO)
	elif stage==5:
		var center := anchor+Vector2(11*unit,0)
		var t := 1.0 if room.opened("A") else (smoothstep(0,0.55,game.clock-fold_time) if fold_time>=0 else 0.0)
		var angle := (1-t)*1.18
		for side in [-1,1]:
			var a := center+Vector2(3*side*unit,0)
			var b := a+Vector2(-side*cos(angle),sin(angle))*3*unit
			var edge := Vector2(side*sin(angle),cos(angle))*unit*0.16
			ink.draw_colored_polygon(PackedVector2Array([a,b,b+edge,a+edge]),Ink.PAPER if side==1 else Ink.GOLD)
			ink.draw_circle(a,4,Ink.MINT)
		var sign_at := anchor+Vector2(6.5,-1.6)*unit
		ink.draw_rect(Rect2(sign_at-Vector2(45,19),Vector2(90,38)),Ink.NIGHT)
		Ink.center(ink,sign_at,"P-01",21,Ink.PAPER,true,87)
		if folded:
			ink.draw_arc(sign_at+Vector2(0,-44),14,0,TAU,32,Ink.MUTED,4,true)
	elif stage in [8,9]:
		for i in progress:
			for j in 9:
				var path := PackedVector2Array()
				for k in 17:
					var t := k/16.0
					var shift := 0.0 if SettingsManager.reduced_motion else game.clock*1.5
					var x := (4+i*2+t*7)*unit
					var y := (-2-i*0.9)*unit+sin(t*TAU+j+shift)*9*(1-t)+j*1.4
					path.append(anchor+Vector2(x,y))
				ink.draw_polyline(path,Color(ShapeArt.tint(i*2+j%2),0.65),1.4,true)
		if stage==9:
			var opened := room.opened("seat")
			var t := 1.0 if opened else (smoothstep(0,0.55,game.clock-seat_time) if seat_time>=0 else 0.0)
			if progress==3 and not opened:
				var pivot := anchor+Vector2(13.8,-3.49)*unit
				var end := pivot+Vector2.RIGHT.rotated((1-t)*1.26)*unit*3.2
				var edge := Vector2(0,0.22)*unit
				ink.draw_colored_polygon(PackedVector2Array([pivot,end,end+edge]),Ink.GOLD)
				ink.draw_colored_polygon(PackedVector2Array([pivot,pivot+edge,end+edge]),Ink.PAPER)
				ink.draw_colored_polygon(PackedVector2Array([pivot+Vector2(-0.9,-0.38)*unit,pivot+Vector2(-0.55,-0.08)*unit,pivot+Vector2(-0.2,-0.38)*unit]),Ink.GOLD)
			var ring := anchor+Vector2(16.1,-3.2-1.04*t)*unit
			ink.draw_arc(ring,unit*0.63,0,TAU,64,Color("797c83"),unit*0.23,true)
			ink.draw_arc(ring,unit*0.75,0,TAU,64,Ink.PAPER,1.5,true)

func hud(ui) -> void:
	if game.duet.active:
		game.duet.hud(ui)
		return
	var hub: Vector2 = ui.bounds.get_center()
	var msg := room.landmark+"  ·  已收录" if collected else room.landmark
	if stage==7 and not room.opened("A"):
		msg = "复写  %.1f s    /    5 s"%(past.size()/float(Engine.physics_ticks_per_second))
		if frame>0 and frame<playback.size():
			Ink.actor(ui,int(last_echo),game.camera.unproject_position(ghost),46,Color(Ink.MINT,0.7))
	elif stage in [8,9]:
		msg += "   %d / 3"%progress
	Ink.center(ui,Vector2(hub.x,ui.bounds.position.y+42),msg,20,Ink.PAPER,true,340)

func lines(ui, s: String, start: Vector2, count: int, size: int, color := Ink.PAPER) -> void:
	var rows := preload("res://scripts/ui/street_dialogue.gd").wrap_lines(Ui.Lang.text(s),count*size,size)
	for j in rows.size():
		ui.draw_string(Ui.BODY,start+Vector2(0,j*(size+15)),rows[j],HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw(ui) -> void:
	ui.draw_rect(Rect2(-1800,-1000,5000,3000),Ink.NIGHT)
	PrintArt.face(ui,[-1400,740,1750,-150,2650,-150,2650,840,-1400,840],Color("21242c"))
	PrintArt.face(ui,[70,720,1700,86,1700,276,260,720],Color("2c2e34"))
	PrintArt.face(ui,[836,720,1600,190,1600,740],Color("171a21"))
	for i in 4:
		ui.draw_arc(Vector2(1048,240),156+i*21,0,TAU,96,Color(Ink.PAPER,0.1),1.2,true)
	Print.grain(ui,Rect2(0,0,1280,720),0.047)
	ui.draw_rect(Rect2(76,70,48,6),Ink.GOLD)
	var assist: bool = ui.screen=="assist"
	var title: String = "同行工具" if assist else SCRIPT.data[stage].title
	if assist and game.helpers.report: title = "同行记录"
	if not assist and mode=="menu":
		title = "错页册"
	if not assist and mode=="poster":
		title = "存在与连接   /   第一章"
	if not assist and mode=="puzzle":
		title = "错页册   /   "+puzzle.title()
	if not assist and mode=="book":
		title = ("对话记录" if log_view else "错页册")+"   /   %02d · %02d"%[page+1,pages.size()]
	Ink.text(ui,Vector2(76,128),title,34,Ink.PAPER,true,980)
	if assist and game.helpers.report:
		game.helpers.stats.draw(ui)
	elif assist:
		Ink.text(ui,Vector2(76,205),"长按换人键或头像，指向同伴后松开。回到中心取消。",25)
		Ink.text(ui,Vector2(76,274),partner_legend(),24,Ink.MINT,false,1090)
		Ink.text(ui,Vector2(76,340),"自动记录换人、使用能力前的状态。手动记录可重复返回，离开本段后清除。",21,Ink.MUTED)
		Ink.text(ui,Vector2(76,475),"开启双人后，在另一只手柄上按 Start 加入。",21,Ink.MINT,false,1090)
		Ink.text(ui,Vector2(76,407),"打开操作提示后，停留或失足会逐步标出机关与对应同伴。",21,Ink.MUTED)
	elif mode=="menu":
		Print.sheet(ui,Rect2(76,174,1126,346),Print.VERMILION,32)
		Ink.text(ui,Vector2(130,246),"CHAPTER   01",19,Print.VERMILION,true)
		Ink.text(ui,Vector2(130,315),"第一章 · 存在与连接",41,Print.BLACK,true,536)
		Ink.text(ui,Vector2(130,378),"沿旅程收集纸页，在这里回看对话和折页。",21,Print.BLACK,false,521)
		var n := clampi(int(game.settings.cfg.get_value("chapter1","read",0)),0,10)
		for i in 10:
			ui.draw_rect(Rect2(130+i*36,448,31,8),Print.VERMILION if i<n else Color("bcb5a5"))
		Ink.text(ui,Vector2(510,460),"%02d / 10"%n,19,Print.BLACK)
		Print.plate(ui,Rect2(691,197,480,300),Print.STAGES[stage])
		Ink.text(ui,Vector2(76,562),"旅程存档   /   %d     ·     "%(game.expedition.slot+1)+SCRIPT.data[stage].title,19,Ink.MUTED,false,1030)
	elif mode=="poster":
		var history := game.settings.cfg
		for a in 6:
			for b in range(a+1,6):
				var times := int(history.get_value("together","pair%d%d"%[a,b],0))
				if times>0:
					var left := Vector2(152+158*a,281)
					var right := Vector2(152+158*b,281)
					var path := PackedVector2Array()
					for k in 31:
						var f := k/30.0
						path.append(left.lerp(right,f)+Vector2(0,sin(f*PI)*(85+8*(b-a))))
					ui.draw_polyline(path,Color(ShapeArt.tint(a),0.62),minf(5,1+sqrt(times)),true)
		for i in 7:
			ShapeArt.draw(ui,i,Vector2(152+158*i,281),0.68)
		if history.get_value("chapter1","seat",false):
			PrintArt.face(ui,[1012,346,1120,346,1100,363,1032,363],Ink.GOLD)
			PrintArt.face(ui,[1012,346,1091,346,1032,363],Ink.PAPER)
		Ink.center(ui,Vector2(640,449),"我们终于知道了这座城市从哪里来。可我们自己，又从哪里来？",27,Ink.PAPER,true,1140)
		var c := game.settings.cfg
		Ink.center(ui,Vector2(640,521),Ui.Lang.text("换人 %d 次     黄接住同伴 %d 次     橙搭桥 %d 次")%[c.get_value("together","swap",0),c.get_value("together","catch",0),c.get_value("together","bridge",0)],21,Ink.MINT,false,1090)
	elif mode=="puzzle":
		puzzle.draw(ui)
	else:
		var s: String = pages[page]
		var code := s.left(2)
		Print.sheet(ui,Rect2(76,169,1126,365),Print.COBALT,33)
		var motif := Print.motif(0 if not active else stage,s)
		if flip and not log_view:
			motif = Print.TRACE if code.begins_with("U") else Print.LAYERS
		Print.plate(ui,Rect2(104,217,432,270),motif,page)
		for j in 24:
			ui.draw_rect(Rect2(558,184+j*14,2,7),Color(Print.BLACK,0.28))
		if log_view:
			var id := "红黄蓝紫白橙灰".find(s[0])
			if id>=0:
				if id==6:
					ui.draw_arc(Vector2(611,224),12,0,TAU,40,Color("797c83"),6,true)
				else:
					Ink.actor(ui,id,Vector2(611,224),34)
				Ink.text(ui,Vector2(648,231),s[0],23,Print.BLACK,true)
				lines(ui,s.substr(2).trim_prefix("“").trim_suffix("”"),Vector2(596,286),24,23,Print.BLACK)
			else:
				lines(ui,s,Vector2(596,286),24,23,Print.BLACK)
		else:
			var caption := "未印页"
			if code.begins_with("A"): caption = "《不会复写的花》"
			if code.begins_with("B"): caption = "《没有边缘的海》"
			if code.begins_with("C"): caption = "P-01  ·  旧运纸线"
			Ink.text(ui,Vector2(596,248),caption,25,Print.VERMILION,true,510)
			ui.draw_line(Vector2(596,272),Vector2(1146,272),Color(Print.BLACK,0.3),1)
			var back_text := "透光记录   /   "+code+"   ·   "+("来源不明" if code.begins_with("U") else "纸纹沿折痕相接。")
			lines(ui,back_text if flip else s,Vector2(596,333),22,24,Print.BLACK)
	var buttons := options(ui)
	var width := 1130.0/buttons.size()
	for i in buttons.size():
		ui.chip(Rect2(75+i*width,597,width-10,69),buttons[i],"sheet_"+str(i),ui.focus==i)
