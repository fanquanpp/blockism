extends RefCounted
## The six stamps are play pieces. No fragment is assigned to a former life.
const Print = preload("res://scripts/art/story_print.gd")
const TITLES := ["等风","接住我","天与地","看得见的门","留一格白","松开线"]
const TASKS := [
	"停在红旗旁，等两阵风把纸送过来。",
	"在断口把弹力交给红，再让它接住你。",
	"借上页绕过水面，在另一岸翻回来。",
	"隐没穿过两道折缝。在门前显现。",
	"把两端的缺口补齐。中间那张纸留白。",
	"从岸边系线，摆到另一岸，再松开。"]
const WORDS := ["等风","交给红","翻面","隐没","描边","系线"]
const ENDINGS := ["等一等，风也会把路送来。","这一次，轮到我接住你。","换一面看，海也有岸。","现在，你看得见我。","这张纸，还能再写点什么。","线松开了，岸还在。"]
var id := 0
var pos := 0
var phase := 0
var done := false
var message := ""
var start_point := Vector2.ZERO
var moved_at := 0
var duration := 0.0

func landing() -> Vector2:
	var at := Vector2(205+144*pos,318 if id==2 and phase else 400)
	if id==1 and phase and pos==5: at.y-=46
	if done: at.y-=76
	return at

func marker() -> Vector2:
	var target := landing()
	if SettingsManager.reduced_motion or duration<=0: return target
	var t := clampf((Time.get_ticks_msec()-moved_at)/duration,0,1)
	var point := start_point.lerp(target,smoothstep(0,1,t))
	var long_move := absf(start_point.x-target.x)>290
	if long_move and id==5:
		point.y += 42*sin(PI*t)
	elif id!=2:
		point.y -= (76 if long_move and id==1 else 12)*sin(PI*t)
	return point

func reset(which: int) -> void:
	duration = 0
	id = which
	pos = 0
	phase = 0
	done = false
	message = ""

func title() -> String:
	return "%02d   ·   %s"%[id+1,TITLES[id]]

func options() -> Array:
	var verb: String = WORDS[id]
	if phase>0:
		verb = ["再等一阵","起跳","翻面","显现","描边","松线"][id]
	return ["后退","前进",verb,"重新折叠","回到书页"] if not done else ["回到书页","下一折","上一折","再玩一次"]

func act(key: int) -> bool:
	if key==3 or done:
		reset(posmod(id+(1 if key==1 else -1 if key==2 else 0),6))
		return false
	var old := landing()
	var before := marker()
	var next := clampi(pos+(-1 if key==0 else 1),0,6)
	message = ""
	if key==2:
		match id:
			0:
				if pos==2: phase = mini(phase+1,2)
				else: message = "去旗子旁听风。"
			1:
				if pos==2:
					if phase==0: phase = 1
					else: pos = 5
				else: message = "先到左岸的折角。"
			2,3:
				if id==3 and pos in [2,4]: message = "折缝太窄，往前走一步。"
				elif id==2 and pos in [2,3,4]: message = "下方是一片海。"
				else: phase = 1-phase
			4:
				if pos==1: phase |= 1
				elif pos==3: phase |= 2
				else: message = "在缺口前一格描边。"
			5:
				if pos==2 or pos==5: phase = 1-phase
				else: message = "到船靠岸的地方再动绳结。"
	else:
		var blocked := false
		match id:
			0: blocked = next in [3,4] and phase<2
			1: blocked = next in [3,4]
			2: blocked = (next in [2,3,4] and phase==0) or (next==6 and phase==1)
			3: blocked = (next in [2,4] and phase==0) or (next==6 and phase==1)
			4: blocked = (next==2 and not phase&1) or (next==4 and not phase&2)
			5:
				if phase and pos==2 and next==3: next = 5
				elif phase and pos==5 and next==4: next = 2
				else: blocked = next in [3,4] or phase>0
		if not blocked: pos = next
		else: message = TASKS[id]
	done = pos==6
	if old!=landing():
		start_point = before
		moved_at = Time.get_ticks_msec()
		duration = 320.0 if absf(old.x-landing().x)>290 else 155.0
	return done

func draw(ui, area: Rect2) -> void:
	var color := Geometries.get_def(id).color
	if id==4: color = Color("767c83")
	Print.sheet(ui,area,color,42)
	Ink.text(ui,area.position+Vector2(36,58),ENDINGS[id] if done else (TASKS[id] if not message else message),26,Print.BLACK,true,area.size.x-220)
	Ink.text(ui,Vector2(area.end.x-145,area.position.y+57),"%02d / 06"%pos,20,Print.COBALT,true)
	var zoom := minf((area.size.x-40)/1040,(area.size.y-110)/242)
	ui.draw_set_transform(area.get_center()+Vector2(0,42)-Vector2(637,375)*zoom,0,Vector2.ONE*zoom)
	var y := 432
	var at := marker()
	for i in 7:
		var u := 205+i*144
		var gap := (id in [0,1,5] and i in [3,4] and (id!=0 or phase<2)) or (id==2 and i in [2,3,4]) or (id==4 and ((i==2 and not phase&1) or (i==4 and not phase&2)))
		if gap:
			PrintArt.face(ui,[u-72,y+42,u-10,y+25,u+20,y+36,u+72,y+17,u+72,y+50,u-72,y+50],Print.COBALT)
			PrintArt.face(ui,[u-72,y+42,u-10,y+25,u-28,y+46],Color("77a7ab"))
		else:
			var tone := color if (i==6 or (id==4 and i in [2,4])) else Print.BLACK
			PrintArt.face(ui,[u-71,y,u+71,y,u+42,y+34,u-36,y+34],tone)
			PrintArt.face(ui,[u-71,y,u+71,y,u-36,y+34],tone.lightened(0.22))
		if id==2 and i<6:
			PrintArt.face(ui,[u-71,274,u+71,274,u+64,287,u-50,287],Print.COBALT)
		if id==3 and i in [2,4]:
			PrintArt.face(ui,[u-12,y,u-12,290,u+19,312,u+19,y],Color(color,0.36 if phase else 0.92))
			PrintArt.face(ui,[u-12,290,u+19,312,u-12,352],Print.BLACK)
	if id==0:
		ui.draw_rect(Rect2(435,333,4,99),Print.BLACK)
		PrintArt.face(ui,[439,333,506,348,439,367],Print.VERMILION)
		for j in phase:
			ui.draw_rect(Rect2(568+j*144,422,141,10),color)
	if id==1 and phase: Ink.actor(ui,0,Vector2(926,408),43)
	if id==5:
		PrintArt.face(ui,[643,276,776,276,711,308],Print.OCHRE)
		if phase: ui.draw_line(Vector2(711,306),at,Print.BLACK,4,true)
	PrintArt.face(ui,[1045,336,1090,370,1045,405],Print.BLACK if done else Print.VERMILION)
	Print.grain(ui,Rect2(126,265,1010,225),0.09)
	Ink.actor(ui,id,at,59,Color(Color.WHITE,0.38 if id==3 and phase else 1.0))
	ui.draw_set_transform(Vector2.ZERO)
