extends RefCounted
## Event-driven menu. Cache slot labels instead of reading files in draw().
const Race = preload("res://scripts/journey/race_link.gd")
const WHITE := Ink.PAPER
const NAVY := Ink.NIGHT
var xp
var focus := 0
var controls: Array = []
var removable: Array[int] = []
var pending := -1
var labels: Array[String] = []
var address := ""
var code := ""
var route_input := ""
var prompt := 0
var host_text := ""
var team := false
var mode := ""

func setup(expedition) -> void:
	xp = expedition

func location(c: ConfigFile) -> String:
	var at = c.get_value("wells","at",false)
	var wells = xp.game.wells
	if at is Vector2i and at.x>=0 and at.x<wells.NAMES.size() and at.y>=0 and at.y<=wells.PREV:
		return wells.NAMES[at.x]+("  ·  %dF"%(at.y+1) if at.y<6 else "")
	return Main.Chapters.data[int(c.get_value("story","next",0))].title

func page(ui, name: String) -> void:
	xp.phase = name
	mode = name
	ui.held.clear()
	xp.message = ""
	focus = 0
	ui.hot = ""
	ui.widgets.clear()
	ui.age = 0
	if name=="files":
		labels.clear()
		pending = -1
		removable.clear()
		for i in 3:
			var c := ConfigFile.new()
			var save := SettingsManager.Save.new()
			save.restore(c,xp.slot_file(i))
			var title := "新旅程"
			if save.protected:
				title = "存档已保护"
			elif xp.has_journey(xp.game.settings.cfg if xp.slot==i else c,i):
				removable.append(i)
				if xp.slot==i:
					c = xp.game.settings.cfg
				title = location(c)+"   ·   刻印 %d"%SettingsManager.Save.count(c,"marks")
			labels.append("旅程 %d    "%(i+1)+("正在使用    " if i==xp.slot else "")+title)
	if name=="seed":
		route_input = ""
	if name=="connect":
		prompt = 0
		code = ""
		address = ""
	ui.queue_redraw()

func options() -> Array:
	match xp.phase:
		"home":
			if xp.game.running:
				return ["resume","leave"]
			return ["files","random","daily","seed","network"]
		"draft": return ["gift0","gift1","gift2","skip"]
		"files":
			var rows := ["save0","save1","save2"]
			for i in removable:
				rows.append("delete"+str(i))
			return rows
		"delete": return ["keep","destroy"]
		"network": return ["pair_host","pair_join","pair_local","host","join"] if xp.game.duet.supports_local() else ["pair_host","pair_join","host","join"]
		"seed": return ["1","2","3","4","5","6","7","8","9","last","0","erase","run"]
		"connect": return ["1","2","3","4","5","6","7","8","9",".","0","erase","field","submit"]
		"waiting": return ["cancel"]
		"result": return ["return"] if xp.in_race else ["retry","return"]
	return []

func back(ui) -> void:
	match xp.phase:
		"waiting":
			xp.link.close()
			xp.game.duet.link.close()
			page(ui,"network")
		"delete":
			var row := pending
			page(ui,"files")
			focus = maxi(row,0)
		"files","network","seed": page(ui,"home")
		"connect": page(ui,"network")
		"draft":
			trigger(ui,"xp_skip")
		"result":
			trigger(ui,"xp_return")
		_:
			ui.open("pause" if xp.game.running else "title")
			focus = 0

func key(ui,k: int) -> void:
	var list := options()
	if list.is_empty():
		return
	if xp.phase=="seed":
		if k==KEY_BACKSPACE:
			trigger(ui,"xp_erase")
			return
		if k>=KEY_0 and k<=KEY_9:
			trigger(ui,"xp_"+str(k-KEY_0))
			return
		if k==KEY_ENTER or k==KEY_KP_ENTER:
			trigger(ui,"xp_run")
			return
	if xp.phase=="connect":
		if k==KEY_PERIOD or k==KEY_KP_PERIOD:
			trigger(ui,"xp_.")
			return
		if k==KEY_BACKSPACE:
			trigger(ui,"xp_erase")
			return
		if k>=KEY_0 and k<=KEY_9:
			trigger(ui,"xp_"+str(k-KEY_0))
			return
		if k==KEY_TAB:
			trigger(ui,"xp_field")
			return
		if k==KEY_ENTER or k==KEY_KP_ENTER:
			trigger(ui,"xp_submit" if prompt==1 else "xp_field")
			return
	if xp.phase=="files" and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_W,KEY_S,KEY_DELETE]:
		var row := int(str(list[focus]).right(1))
		if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
			row = posmod(row+(-1 if k in [KEY_UP,KEY_W] else 1),3)
		var side := k in [KEY_RIGHT,KEY_D,KEY_DELETE] or (focus>=3 and k not in [KEY_LEFT,KEY_A])
		focus = 3+removable.find(row) if side and row in removable else row
		ui.hot = ""
		Sfx.play("ui_hover",-6)
		return
	var step := 3 if xp.phase in ["connect","seed"] else 1
	match k:
		KEY_UP,KEY_W: focus -= step
		KEY_DOWN,KEY_S: focus += step
		KEY_RIGHT,KEY_D,KEY_TAB: focus+=1
		KEY_LEFT,KEY_A: focus-=1
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			trigger(ui,"xp_"+list[posmod(focus,list.size())])
			return
		KEY_ESCAPE:
			back(ui)
			return
		_: return
	focus = posmod(focus,list.size())
	ui.hot = ""
	Sfx.play("ui_hover",-6)

func trigger(ui,action: String) -> void:
	var v := action.trim_prefix("xp_")
	var game: Main = xp.game
	if v not in options():
		return
	Sfx.play("ui_back" if v in ["keep","cancel"] else "ui_click",-4)
	match v:
		"delete0","delete1","delete2":
			pending = int(v.right(1))
			page(ui,"delete")
		"keep": back(ui)
		"destroy":
			var row := pending
			var ok: bool = xp.clear_slot(row)
			page(ui,"files")
			focus = maxi(row,0)
			xp.message = "已删除旅程 %d，设置已保留"%(row+1) if ok else "无法删除，请检查存档"
			Sfx.play("paper" if ok else "ui_error")
		"resume": ui.open("play")
		"leave": ui.ask_leave(false)
		"return":
			game.to_title()
			page(ui,"home")
		"files":
			page(ui,v)
			focus = xp.slot
		"network","seed": page(ui,v)
		"last":
			route_input = "%08d"%int(game.settings.cfg.get_value("relay95","last",xp.daily()))
		"run":
			if route_input.length()!=8 or route_input.to_int()<=0:
				Sfx.play("ui_error")
				xp.message = "需要八位非零路线码"
				return
			xp.launch(route_input.to_int())
		"save0","save1","save2":
			var row := int(v.right(1))
			if not xp.use_slot(row):
				Sfx.play("ui_error")
				return
			ui.remembered["title"] = 0
			game.to_title()
		"daily": xp.launch(xp.daily())
		"random": xp.launch(xp.random_code())
		"retry":
			var seed_number: int = xp.course if xp.phase=="result" else int(game.settings.cfg.get_value("relay95","last",xp.daily()))
			xp.launch(clampi(seed_number,1,99999999))
		"pair_local":
			game.duet.start(game,true)
		"pair_host":
			team = true
			host_text = Race.addresses()
			game.duet.link.open(true,"",randi_range(1000,9999))
			if game.duet.link.server: page(ui,"waiting")
			else: xp.message = game.duet.link.error
		"pair_join","join":
			team = v=="pair_join"
			page(ui,"connect")
		"cancel": back(ui)
		"host":
			team = false
			host_text = Race.addresses()
			xp.link.open(true,"",randi_range(1000,9999),xp.random_code())
			if xp.link.peer:
				page(ui,"waiting")
			else:
				xp.message = xp.link.error
		"field": prompt=1-prompt
		"submit":
			if code.length()!=4 or not Race.local(address):
				Sfx.play("ui_error")
				xp.message = "请检查地址和四位房间码"
				return
			if team:
				game.duet.link.open(false,address,int(code))
				if game.duet.link.peer: page(ui,"waiting")
				else: xp.message = game.duet.link.error
				return
			xp.link.open(false,address,int(code),0)
			if xp.link.peer:
				page(ui,"waiting")
			else:
				xp.message = xp.link.error
		"gift0","gift1","gift2","skip":
			if xp.active and xp.phase=="draft":
				if v!="skip":
					var slot := v.right(1).to_int()
					if slot>=xp.picks.size() or not xp.effects.grant(xp.picks[slot]): return
					Sfx.play("buff",-7)
				xp.roll()
		_:
			if xp.phase=="seed":
				if v=="erase":
					route_input = route_input.left(maxi(0,route_input.length()-1))
				elif route_input.length()<8 and v.is_valid_int():
					route_input+=v
				xp.message = ""
				return
			if xp.phase!="connect":
				return
			if prompt==0:
				if v=="erase":
					address=address.left(maxi(0,address.length()-1))
				elif address.length()<15:
					address+=v
			elif v=="erase":
				code=code.left(maxi(0,code.length()-1))
			elif v!="." and code.length()<4:
				code+=v

func button(ui, box: Rect2, label: String, i: int) -> void:
	var v: String = "xp_"+controls[i]
	var chosen: bool = i==focus
	ui.chip(box,label,v,chosen)

func draw(ui) -> void:
	var game: Main = xp.game
	var cfg := game.settings.cfg
	controls = options()
	if mode!=xp.phase:
		mode = xp.phase
		focus = 0
	var top := "挑战路线" if game.running else "存档与挑战"
	match xp.phase:
		"seed": top = "同路挑战"
		"files": top = "旅程存档"
		"delete": top = "删除旅程"
		"draft": top = "挑选回响"
		"network": top = "双人同行"
		"connect","waiting": top = "六折合作" if team else "双人竞速"
		"result": top = "穿过纸城"
	var section := "JOURNEYS" if xp.phase=="home" else "RELAY"
	if xp.phase=="network" or (team and xp.phase in ["waiting","connect"]): section = "DUET"
	if xp.phase in ["files","delete"]:
		section = "SAVE   FILES"
	ui.paper_header(top,section)
	var foot := "方向键选择    ·    确定进入    ·    返回退出" if not ui.touch() else "轻触纸签选择"
	var pt := Vector2(91,188)
	var note := ""
	match xp.phase:
		"home":
			var scores := int(cfg.get_value("relay95","count",0))
			var daily := int(cfg.get_value("relay95","daily",0)) if cfg.get_value("relay95","date","")==str(xp.daily()) else 0
			var names := ["旅程存档   /   %d"%(xp.slot+1),"随机共鸣","今日同路","输入路线码","双人同行"]
			if game.running:
				names = ["继续行走","结束本次旅程"]
			for i in controls.size():
				button(ui,Rect2(63-ui.rail_extra,151+86*i+(14 if i>0 and not game.running else 0),374+ui.rail_extra,72),names[i],i)
			if not game.running:
				ui.draw_rect(Rect2(63-ui.rail_extra,236,374+ui.rail_extra,2),Color(Ink.GOLD,0.45))
				ui.draw_line(Vector2(474,151),Vector2(474,580),Color(WHITE,0.16))
			if not game.running and focus==0:
				Ink.text(ui,Vector2(518,205),"旅程存档",35,WHITE,true)
				Ink.text(ui,Vector2(518,279),"旅程 %d"%(xp.slot+1)+"   /   "+location(cfg),26,Ink.GOLD,true,630)
				Ink.text(ui,Vector2(518,345),"刻印 %d"%SettingsManager.Save.count(cfg,"marks"),21,WHITE,true,630)
				Ink.text(ui,Vector2(518,430),"切换不会删除进度。不同旅程分别保留刻印、记录和主线位置。",21,Ink.MUTED,false,640)
				ui.divider()
				Ink.text(ui,Vector2(80,658),foot,20,Ink.MUTED,false,1110)
				return
			if not game.running and focus==4:
				Ink.text(ui,Vector2(518,205),"六折合作与双人竞速",34,WHITE,true,620)
				for i in 6:
					var at := Vector2(557+i*95,306-absf(2.5-i)*14)
					if i>0: ui.draw_line(at,Vector2(at.x-95,306-absf(3.5-i)*14),Ink.GOLD,3,true)
					Ink.actor(ui,i,at,49)
				Ink.text(ui,Vector2(518,402),"同屏或跨设备合作。也可以选择八折竞速。" if game.duet.supports_local() else "跨设备合作，或是来一场八折竞速。",21,WHITE,false,628)
				Ink.text(ui,Vector2(518,451),"连接同一局域网，两台设备使用相同版本。",19,Ink.MUTED,false,628)
				ui.divider()
				Ink.text(ui,Vector2(80,658),foot,20,Ink.MUTED,false,1110)
				return
			var title := "八折共鸣" if not game.running else game.section.landmark
			Ink.text(ui,Vector2(518,205),title,35,WHITE,true)
			for i in 8:
				var loc := Vector2(545+i*81,267+(1-i%2)*20)
				if i>0:
					ui.draw_line(loc-Vector2(81,20 if i%2 else -20),loc,Ink.MUTED,2,true)
				ui.draw_set_transform(loc,PI/4)
				ui.draw_rect(Rect2(-16,-16,32,32),[PrintArt.RED,Ink.GOLD,Ink.BLUE,Ink.MINT][floori(i/2.0)])
				ui.draw_set_transform(Vector2.ZERO)
			if xp.active:
				note = "本次路线  %08d    /    已过 %d 折"%[xp.course,xp.cursor]
				foot = "本局强化    "
				for id in xp.perks:
					foot+=xp.GIFTS[id][0]+"    "
			elif game.running:
				note = "回到标题后，可以切换存档或发起竞速。"
			else:
				note = "从纸城抽出八段路，每两段选一次回响。\n刻印减时三秒，从第三次连续落地起，每跳减时 0.3 秒。\n每次失足加时两秒。同路线最佳身影会在重跑时出现。"
				foot = "今日路线   %08d     /     今日最佳   %s     /     完成   %d 次"%[xp.daily(),xp.time_text(daily) if daily>0 else "—",scores]
			ui.draw_multiline_string(Ui.BODY,Vector2(518,382),Ui.Lang.text(note),HORIZONTAL_ALIGNMENT_LEFT,640,22,6,Ink.MUTED)
		"files":
			for i in 3:
				button(ui,Rect2(63-ui.rail_extra,171+125*i,896+ui.rail_extra,96),labels[i],i)
				if i in removable:
					button(ui,Rect2(981,171+125*i,226,96),"删除",3+removable.find(i))
					ui.draw_rect(Rect2(981,171+125*i,5,96),PrintArt.RED)
			foot = "切换不会删除进度。不同旅程分别保留刻印、记录和主线位置。"
		"delete":
			Ink.center(ui,Vector2(640,219),labels[pending],28,WHITE,true,1090)
			Ink.center(ui,Vector2(640,298),"主线进度、刻印、挑战记录和最佳身影将被删除。",24,Ink.GOLD,true,1060)
			Ink.center(ui,Vector2(640,346),"删除后无法恢复。其他旅程、按键和设置会保留。",21,Ink.MUTED,false,1060)
			# Keep confirm outside all three delete hitboxes, including double taps.
			button(ui,Rect2(328,415,290,82),"取消",0)
			button(ui,Rect2(652,415,290,82),"确认删除旅程 %d"%(pending+1),1)
			ui.draw_rect(Rect2(652,415,6,82),PrintArt.RED)
			foot = "返回取消删除"
		"draft":
			for i in 3:
				var k: int = xp.picks[i]
				var x := 67+i*388
				var color: Color = [Ink.GOLD,Ink.BLUE,Ink.MINT][i]
				ui.draw_rect(Rect2(x,161,356,348),Color(color,0.12 if i==focus else 0.055))
				ui.draw_rect(Rect2(x,161,356,5),color)
				Ink.stamp(ui,["dash","jump","timed","spring","knot","memory","mark","chalk","thin","book","speed","stamp","relay","dash","ghost","rope","gravity","trace","spring"][k],Vector2(x+178,236),77,color)
				button(ui,Rect2(x+19,309,318,70),xp.GIFTS[k][0],i)
				ui.draw_multiline_string(Ui.BODY,Vector2(x+31,431),Ui.Lang.text(xp.GIFTS[k][1]),HORIZONTAL_ALIGNMENT_LEFT,300,20,3,WHITE)
			button(ui,Rect2(900,530,300,60),"保留原有手感",3)
			foot = "已经穿过 %d 折。选择一枚带走，或按返回保持现状。"%(xp.cursor+1)
		"network":
			Ink.text(ui,pt,"六折合作",28,Ink.GOLD,true,334)
			Ink.text(ui,Vector2(450,188),"两人各控制一个同伴，一起到达右岸。",21,Ink.MUTED,false,700)
			var choices := 3 if game.duet.supports_local() else 2
			var stride := 1080.0/choices
			for i in choices:
				button(ui,Rect2(93+stride*i,221,stride-20,87),["创建房间","输入地址加入","本地双人"][i],i)
			var s := game.settings
			var keys := "P1   %s / %s    %s    %s       ·       P2   %s / %s    %s    %s"%[s.binding("left"),s.binding("right"),s.binding("jump"),s.binding("skill"),s.binding("p2_left"),s.binding("p2_right"),s.binding("p2_jump"),s.binding("p2_skill")]
			if choices==2: keys = "连接同一局域网，两台设备使用相同版本。"
			elif ui.touch(): keys = "左右两组按键分别控制 P1 和 P2。"
			elif ui.pad: keys = "开启双人后，在另一只手柄上按 Start 加入。"
			Ink.center(ui,Vector2(624,343),keys,19,Ink.GOLD,true,1050)
			Ink.text(ui,Vector2(91,400),"双人竞速",28,Ink.MINT,true,330)
			Ink.text(ui,Vector2(450,400),"拾取刻印送对方护页。两人同段互赠，接力总分再减两秒。",20,Ink.MUTED,false,700)
			button(ui,Rect2(93,435,515,87),"创建房间",choices)
			button(ui,Rect2(640,435,515,87),"输入地址加入",choices+1)
			foot = "连接同一局域网，两台设备使用相同版本。" if choices==3 else "轻触纸签选择"
		"seed":
			Ink.text(ui,Vector2(91,226),"输入八位数字，走一次朋友走过的路。",24)
			Ink.text(ui,Vector2(91,333),route_input.rpad(8,"_"),57,Ink.GOLD,true)
			Ink.text(ui,Vector2(91,426),"今日路线     %08d"%xp.daily(),22,Ink.MUTED)
			for i in 12:
				var key_text: String = controls[i]
				if i==9:
					key_text = "上次" if cfg.has_section_key("relay95","last") else "今日"
				if i==11:
					key_text = "退格"
				button(ui,Rect2(712+i%3*153,169+82*floori(i/3.0),136,69),key_text,i)
			button(ui,Rect2(712,499,442,71),"出发",12)
			foot = "相同版本的路线码会生成相同的八段地形。"
		"connect":
			Ink.text(ui,Vector2(88,219),"房主地址",22,Ink.MUTED)
			Ink.text(ui,Vector2(88,274),address+("_" if prompt==0 else ""),32,Ink.GOLD if prompt==0 else WHITE,true)
			Ink.text(ui,Vector2(88,359),"房间码",22,Ink.MUTED)
			Ink.text(ui,Vector2(88,414),code+("_" if prompt==1 else ""),32,Ink.GOLD if prompt==1 else WHITE,true)
			for i in 12:
				button(ui,Rect2(712+i%3*153,169+82*floori(i/3.0),136,69),controls[i] if i!=11 else "退格",i)
			button(ui,Rect2(712,499,216,71),"切换输入",12)
			button(ui,Rect2(944,499,211,71),"加入房间",13)
			foot = "Tab 切换输入    ·    数字和小数点填写地址    ·    房间码为四位数字"
		"waiting":
			var session = game.duet.link if team else xp.link
			Ink.center(ui,Vector2(640,220),"等待另一名玩家" if session.host else "正在连接房主",31,WHITE,true,900)
			if session.host:
				Ink.center(ui,Vector2(640,306),host_text,26,WHITE,false,990)
				Ink.center(ui,Vector2(640,389),"房间码   "+str(session.pin),38,Ink.GOLD,true,880)
			button(ui,Rect2(475,493,330,78),"离开房间",0)
		# Results are already committed when the run ends.
		"result":
			Ink.center(ui,Vector2(640,211),"路线   %08d     /     八折共鸣"%xp.course,22,Ink.MUTED,false,920)
			Ink.center(ui,Vector2(640,299),xp.time_text(xp.score),65,Ink.GOLD,true,870)
			Ink.center(ui,Vector2(640,380),"刻印  %d     ·     最长连跳  %d     ·     失足  %d"%[xp.seals.size(),xp.best_chain,xp.falls],23,WHITE,false,900)
			Ink.center(ui,Vector2(640,424),"目标达成   %d / 8"%xp.goals_met,19,Ink.MINT,true,750)
			if xp.in_race:
				foot = "对方还在路上" if not xp.link.end_remote else "对方用时   "+xp.time_text(xp.link.end_remote)
				if xp.team_score()>0:
					foot+="      双人接力   "+xp.time_text(xp.team_score())+"      互赠   %d"%xp.matched()
				button(ui,Rect2(450,472,380,84),"返回标题",0)
			else:
				button(ui,Rect2(210,470,410,84),"再跑一次",0)
				button(ui,Rect2(655,470,410,84),"返回标题",1)
				foot = "最佳用时   "+xp.time_text(xp.record)
	ui.divider()
	Ink.text(ui,Vector2(68,657),xp.message if xp.message else foot,20,Ink.GOLD if xp.message else Ink.MUTED,false,1120)
