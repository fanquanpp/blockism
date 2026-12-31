extends RefCounted
const DuetRules = preload("res://scripts/journey/duet.gd")
const ResonanceView = preload("res://scripts/ui/resonance_view.gd")
## Event-driven menu. Cache slot labels instead of reading files in draw().
const DuetView = preload("res://scripts/ui/duet_view.gd")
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
var lobby_action := ""
var mode := ""
var progress := ["","","","","",""]

func refresh_progress() -> void:
	var w=xp.workshop
	var cfg:ConfigFile=w.config(xp.game)
	for i in [0,2,3]:
		var rows:Array=xp.game.duet.Protocol.ROOMS.data if i==2 else w.CATALOG.data.filter(func(row): return row.kind==("solo" if i==0 else "board"))
		if i==3: rows.append_array(w.CREASES.data)
		var done:=0
		for row in rows:
			if w.record(cfg,row,"done")>0: done+=1
		progress[i]="%02d/%02d"%[done,rows.size()]


func setup(expedition) -> void:
	xp = expedition

func location(c: ConfigFile) -> String:
	var at = c.get_value("wells","at",false)
	var wells = xp.game.wells
	if at is Vector2i and at.x>=0 and at.x<wells.NAMES.size() and at.y>=0 and at.y<=wells.PREV:
		return wells.NAMES[at.x]+("  ·  %dF"%(at.y+1) if at.y<6 else "")
	return Main.Chapters.data[int(c.get_value("story","next",0))].title

func page(ui, name: String) -> void:
	var previous:String = xp.phase
	xp.phase = name
	mode = name
	if name=="studio": refresh_progress()
	ui.held.clear()
	xp.message = ""
	focus = 0
	ui.hot = ""
	ui.widgets.clear()
	ui.age = 0
	if name=="network" and lobby_action:
		focus = maxi(0,options().find(lobby_action))
		lobby_action = ""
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
		if previous=="waiting":
			focus = options().find("submit")
		else:
			prompt = 0
			code = ""
			address = ""
	ui.queue_redraw()

func options() -> Array:
	if xp.phase in xp.workshop.PAGES: return xp.workshop.options(xp.phase)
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
		"network": return ["pair_host","pair_join","pair_local","host","join","relay_host","relay_join","volume"]
		"seed": return ["1","2","3","4","5","6","7","8","9","last","0","erase","run"]
		"connect": return ["1","2","3","4","5","6","7","8","9",".","0","erase","field","submit"]
		"waiting": return ["cancel"]
		"result": return ["retry","details","shelf","return"] if xp.album.active else ["return"] if xp.in_race else ["retry","return"]
	return []

func back(ui) -> void:
	if xp.phase=="files" and xp.workshop.direct_files:
		xp.workshop.direct_files = false
		page(ui,"home")
		ui.open("title")
		return
	if xp.phase in ["network","seed"] and xp.workshop.route_parent:
		var parent:String = xp.workshop.route_parent
		xp.workshop.route_parent = ""
		xp.workshop.return_to(xp.game,parent,"albumcode" if parent=="resonance" else xp.phase)
		return
	if xp.phase in xp.workshop.PAGES:
		xp.workshop.back(xp.game)
		return
	match xp.phase:
		"waiting":
			xp.link.close()
			xp.game.duet.link.close()
			page(ui,"connect" if lobby_action.ends_with("join") else "network")
		"delete":
			var row := pending
			page(ui,"files")
			focus = maxi(row,0)
		"files","network","seed":
			var child:String = xp.phase
			page(ui,"home")
			focus = maxi(0,options().find(child))
		"connect": page(ui,"network")
		"draft":
			trigger(ui,"xp_skip")
		"result":
			trigger(ui,"xp_return")
		_:
			ui.open("pause" if xp.game.running else "title")
			focus = 0

func key(ui,k: int) -> void:
	if xp.phase in ["skills","library","gifts","links","pairs","puzzles"] and k in [KEY_Q,KEY_E]:
		trigger(ui,"xp_prev" if k==KEY_Q else "xp_next")
		return
	if xp.phase=="board" and ui.pad:
		var axes := {KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT}
		if axes.has(k):
			focus = xp.workshop.View.adjacent(options(),focus,axes[k])
			ui.hot = ""
			Sfx.play("ui_hover",-6)
			return
	if xp.phase=="board" and not ui.pad:
		var keys := {KEY_UP:"up",KEY_W:"up",KEY_DOWN:"down",KEY_S:"down",KEY_LEFT:"left",KEY_A:"left",KEY_RIGHT:"right",KEY_D:"right",KEY_SPACE:"fold",KEY_F:"fold",KEY_Z:"undo",KEY_R:"again",KEY_H:"hint",KEY_TAB:"swap",KEY_C:"seam",KEY_G:"goal"}
		if keys.has(k):
			trigger(ui,"xp_"+keys[k])
			return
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
	if xp.phase in ["studio","cabinet","skills","network","pairs","puzzles"] and k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
		var grid := [[0,1,2,7],[3,4],[5,6]] if xp.phase=="network" else [[0,1,2],[3,4,5],[6,7,8,9]]
		if xp.phase in ["cabinet","skills"]: grid=[[0,1,2],[3,4,5],[6,7,8]]
		if xp.phase=="puzzles":
			grid=[]
			var cards:int = list.size()-5
			for start in range(0,cards,3): grid.append(range(start,mini(cards,start+3)))
			grid.append(range(cards,cards+5))
		for i in grid.size():
			var col:int = grid[i].find(focus)
			if col<0: continue
			if k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
				focus = grid[i][posmod(col+(-1 if k in [KEY_LEFT,KEY_A] else 1),grid[i].size())]
			else:
				var row:Array = grid[posmod(i+(-1 if k in [KEY_UP,KEY_W] else 1),grid.size())]
				focus = row[floori((col+0.5)*row.size()/grid[i].size())]
			ui.hot = ""
			Sfx.play("ui_hover",-6)
			return
	var step := 4 if xp.phase=="resonance" else 2 if (xp.phase=="proof" and list.size()==4) else 3 if xp.phase in ["connect","seed"] else 1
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
	if xp.phase=="network" and v in ["pair_join","pair_host","host","join","relay_host","relay_join"]: lobby_action = v
	if xp.phase in xp.workshop.PAGES:
		xp.workshop.choose(game,v)
		return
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
		"details":
			var id: String = xp.library.key
			game.to_title()
			xp.workshop.origin = "resonance"
			xp.workshop.entry = id
			xp.workshop.ids = xp.library.entries(xp.workshop.config(game))
			xp.workshop.shelf = floori(maxi(0,xp.workshop.ids.find(id))/5.0)
			xp.workshop.show(game,"details" if id in xp.workshop.ids else "library")
		"shelf":
			game.to_title()
			xp.workshop.show(game,"resonance")
		"return":
			game.to_title()
			page(ui,"home")
		"files":
			page(ui,v)
			focus = xp.slot
		"network","seed": page(ui,v)
		"last":
			route_input = "%08d"%xp.album.seed_code if xp.workshop.route_parent=="resonance" else "%08d"%int(game.settings.cfg.get_value("relay95","last",xp.daily()))
		"run":
			if route_input.length()!=8 or route_input.to_int()<=0:
				Sfx.play("ui_error")
				xp.message = "需要八位非零路线码"
				return
			if xp.workshop.route_parent=="resonance":
				xp.workshop.route_parent = ""
				xp.album.seed_code = route_input.to_int()
				xp.workshop.return_to(game,"resonance","albumcode")
			else: xp.launch(route_input.to_int())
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
			xp.launch(clampi(seed_number,1,99999999),false,-1 if xp.album.active else xp.daily(),xp.record_mode if xp.album.active else "")
		"pair_local":
			game.duet.start(game,true,xp.workshop.volume*6)
		"volume":
			xp.workshop.volume = (xp.workshop.volume+1)%3
			ui.age = 0
		"pair_host":
			team = true
			host_text = Race.addresses()
			game.duet.link.open(true,"",randi_range(1000,9999))
			if game.duet.link.server: page(ui,"waiting")
			else: xp.message = game.duet.link.error
		"pair_join","join","relay_join":
			xp.link.standard = v=="join"
			team = v=="pair_join"
			page(ui,"connect")
		"cancel": back(ui)
		"host","relay_host":
			xp.link.standard = v=="host"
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
				if xp.album.active: xp.album.last_gift = -1
				if v!="skip":
					var slot := v.right(1).to_int()
					if slot>=xp.picks.size() or not xp.effects.grant(xp.picks[slot]): return
					if xp.album.active:
						xp.album.last_gift = xp.picks[slot]
						xp.album.fresh_pick = true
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
	if xp.phase in ["pairs","duet_end","network"] or (xp.phase=="result" and xp.in_race):
		DuetView.draw(ui,self,cfg)
		return
	if xp.album.active and xp.phase in ["draft","result"]:
		ResonanceView.draw(ui,self)
		return
	if xp.phase in xp.workshop.PAGES:
		xp.workshop.View.draw(ui,self,cfg)
		return
	var top := "挑战路线" if game.running else "存档与挑战"
	match xp.phase:
		"seed": top = "同路挑战"
		"files": top = "旅程存档"
		"delete": top = "删除旅程"
		"draft": top = "挑选回响"
		"network": top = "双人同行"
		"connect","waiting": top = "六折合作" if team else ("标准竞速" if xp.link.standard else "娱乐接力")
		"result": top = "穿过纸城"
	var section := "JOURNEYS" if xp.phase=="home" else "RELAY"
	if xp.phase=="network" or (team and xp.phase in ["waiting","connect"]): section = "DUET"
	if xp.phase in ["files","delete"]:
		section = "SAVE   FILES"
	ui.paper_header(top,section)
	var foot := "方向键选择    ·    确定进入    ·    返回退出" if not ui.touch() else "轻触纸签选择"
	var note := ""
	match xp.phase:
		"home":
			var scores := int(cfg.get_value("relay95","count",0))
			var daily: int = xp.ghost.read_record(cfg,xp.daily(),"daily")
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
				Ink.text(ui,Vector2(518,402),"同屏或跨设备合作。也可以选择八折竞速。" if DuetRules.supports_local() else "跨设备合作，或是来一场八折竞速。",21,WHITE,false,628)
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
				ui.FoldPrint.stock(ui,Rect2(x,161,356,348),ui.FoldPrint.SLATE.lerp(color,0.17 if i==focus else 0.04),color,1.0,i==focus)
				Ink.stamp(ui,["dash","jump","timed","spring","knot","memory","mark","chalk","thin","book","speed","stamp","relay","dash","ghost","rope","gravity","trace","spring"][k],Vector2(x+178,236),77,color)
				button(ui,Rect2(x+19,309,318,70),xp.GIFTS[k][0],i)
				ui.draw_multiline_string(Ui.BODY,Vector2(x+31,431),Ui.Lang.text(xp.GIFTS[k][1]),HORIZONTAL_ALIGNMENT_LEFT,300,20,3,WHITE)
			button(ui,Rect2(900,530,300,60),"保留原有手感",3)
			foot = "已经穿过 %d 折。选择一枚带走，或按返回保持现状。"%(xp.cursor+1)
		"seed":
			Ink.text(ui,Vector2(91,226),"输入八位数字，走一次朋友走过的路。",24)
			Ink.text(ui,Vector2(91,333),route_input.rpad(8,"_"),57,Ink.GOLD,true)
			var album_input: bool = xp.workshop.route_parent=="resonance"
			var label: String = (xp.workshop.View.local("共鸣册","Resonance","共鳴帳")+"   /   %02d    #%08d"%[4 if xp.album.compact else 8,xp.album.seed_code]) if album_input else "今日路线     %08d"%xp.daily()
			Ink.text(ui,Vector2(91,426),label,22,Ink.MUTED)
			for i in 12:
				var key_text: String = controls[i]
				if i==9:
					key_text = xp.workshop.View.local("当前","Current","現在") if album_input else "上次" if cfg.has_section_key("relay95","last") else "今日"
				if i==11:
					key_text = "退格"
				button(ui,Rect2(712+i%3*153,169+82*floori(i/3.0),136,69),key_text,i)
			button(ui,Rect2(712,499,442,71),xp.workshop.View.local("预览","Preview","確認") if xp.workshop.route_parent=="resonance" else "出发",12)
			foot = xp.workshop.View.local("选择相同局长，输入相同路线码，即可复现编排。","Match length and code to replay this edition.","同じ長さとコードで再現。") if album_input else "相同版本的路线码会生成相同的八段地形。"
		"connect":
			ui.FoldPrint.stock(ui,Rect2(64,165,571,308),ui.FoldPrint.SLATE,Ink.MINT,ui.FoldPrint.phase(ui))
			ui.draw_dashed_line(Vector2(68,312),Vector2(628,312),Color(WHITE,0.35),1,6)
			Ink.text(ui,Vector2(88,219),"房主地址",22,Ink.MUTED)
			Ink.text(ui,Vector2(88,274),address+("_" if prompt==0 else ""),32,Ink.GOLD if prompt==0 else WHITE,true)
			Ink.text(ui,Vector2(88,359),"房间码",22,Ink.MUTED)
			Ink.text(ui,Vector2(88,414),code+("_" if prompt==1 else ""),32,Ink.GOLD if prompt==1 else WHITE,true)
			for i in 12:
				button(ui,Rect2(712+i%3*153,169+82*floori(i/3.0),136,69),controls[i] if i!=11 else "退格",i)
			button(ui,Rect2(712,499,216,71),"切换输入",12)
			button(ui,Rect2(944,499,211,71),"加入房间",13)
			foot = "输入房主地址，再点「切换输入」填写四位房间码。" if ui.touch() else "Tab 切换输入    ·    数字和小数点填写地址    ·    房间码为四位数字"
		"waiting":
			var session = game.duet.link if team else xp.link
			Ink.center(ui,Vector2(640,220),"等待另一名玩家" if session.host else "正在连接房主",31,WHITE,true,900)
			if session.host:
				Ink.center(ui,Vector2(640,306),host_text,26,WHITE,false,990)
				Ink.center(ui,Vector2(640,389),"房间码   "+str(session.pin),38,Ink.GOLD,true,880)
			button(ui,Rect2(475,493,330,78),"离开房间",0)
		# Results are already committed when the run ends.
		"result":
			if not xp.in_race:
				var folio = xp.workshop.View.Folio
				Ink.text(ui,Vector2(82,193),"# %08d"%xp.course,28,WHITE,true)
				Ink.text(ui,Vector2(82,267),xp.time_text(xp.score),52,Ink.GOLD,true)
				Ink.text(ui,Vector2(82,319),folio.t("实耗  ","Raw  ","実時間  ")+xp.time_text(roundi(xp.elapsed*1000))+"   /   "+("%+.2fs"%(-xp.bonus*0.001)),21,Ink.MUTED)
				Ink.text(ui,Vector2(82,370),folio.gift_names(xp,xp.perks),22,Ink.MINT,true,486)
				Ink.text(ui,Vector2(82,421),"目标达成   %d / %d"%[xp.goals_met,xp.route.size()],20,WHITE)
				folio.split_table(ui,xp,xp.library.legs,xp.library.prior,Vector2(637,152))
				button(ui,Rect2(82,497,496,74),"再跑一次",0)
				button(ui,Rect2(637,497,550,74),"返回标题",1)
				ui.divider()
				Ink.center(ui,Vector2(640,652),folio.t("最佳  ","Best  ","最高  ")+xp.time_text(xp.record)+"       /       "+folio.t("右栏   本次分段  ·  此前最佳","Splits   /   Previous best","区間   /   前のベスト"),21,Ink.PAPER,false,1050)
				return

	ui.divider()
	Ink.text(ui,Vector2(68,657),xp.message if xp.message else foot,20,Ink.GOLD if xp.message else Ink.MUTED,false,1120)
