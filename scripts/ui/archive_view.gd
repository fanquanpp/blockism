extends RefCounted
const Film = preload("res://scripts/art/paper_cinema.gd")
## All control rectangles are in overlay-local safe-area coordinates.
const Print = preload("res://scripts/art/story_print.gd")
const Shape = preload("res://scripts/art/chapter_geometry.gd")
const Wrap = preload("res://scripts/ui/street_dialogue.gd")
const NOTES = preload("res://data/ui/archive_notes.json")
var frame: Rect2
var body: Rect2
var labels: Array
var cached_key := []
var rows: Array[String]
var type_size := 0

func move_focus(ui, key: int) -> bool:
	var src := "sheet_"+str(ui.focus)
	if not ui.widgets.has(src): return false
	var dir := Vector2.RIGHT
	if key in [KEY_LEFT,KEY_A]: dir = Vector2.LEFT
	if key in [KEY_UP,KEY_W]: dir = Vector2.UP
	if key in [KEY_DOWN,KEY_S]: dir = Vector2.DOWN
	var score := INF
	var target := -1
	for name: String in ui.widgets:
		if not name.begins_with("sheet_"): continue
		var d: Vector2 = ui.widgets[name].get_center()-ui.widgets[src].get_center()
		var along := d.dot(dir)
		if along<8: continue
		var cost := along+absf(d.cross(dir))*2
		if cost<score:
			score = cost
			target = int(name.trim_prefix("sheet_"))
	if target>=0: ui.aim(target)
	return true

func button(ui, id: int, rect: Rect2, title := "") -> void:
	ui.chip(rect,labels[id] if title.is_empty() else title,"sheet_"+str(id),id==ui.focus)

func bar(ui, ids: Array, rect: Rect2) -> void:
	var w := (rect.size.x+14)/ids.size()
	for i in ids.size():
		button(ui,ids[i],Rect2(rect.position+Vector2(i*w,0),Vector2(w-14,rect.size.y)))

func tile(ui, i: int, r: Rect2, ink: Color) -> Color:
	var action := "sheet_"+str(i)
	var on: bool = ui.focus==i or ui.held.values().has(action)
	var bg := Ink.GOLD if ui.held.values().has(action) else (Print.PAPER if on else Color("303641"))
	ui.facet(r,bg,on)
	ui.register(r,action)
	ui.draw_rect(Rect2(r.position,Vector2(6,r.size.y)),ink)
	return Print.BLACK if on else Ink.PAPER

func draw(ui, ch) -> void:
	var size: Vector2 = (ui.bounds.size/ui.scale).min(Vector2(1620,960))-Vector2(96,88)
	frame = Rect2(Vector2(640,360)-size/2,size)
	body = Rect2(frame.position+Vector2(0,92),size-Vector2(0,190))
	labels = ch.options(ui)
	var title := "错页册"
	var close := 2
	match ch.mode:
		"trail":
			button(ui,0,Rect2(frame.end.x-162,frame.position.y,162,64))
			ch.trail.view.draw(ui,self,ch.trail,Rect2(frame.position.x,frame.end.y-72,frame.size.x,72))
			return
		"quests": title = ["任务簿","Objectives","目標帳"][Ui.Lang.language]
		"book":
			if ch.log_view: title = "对话记录"
			close = 0 if ch.empty_book() else 3
		"shelf","index":
			title = "折页集" if ch.mode=="shelf" else "分段目录"
			close = labels.size()-1
		"puzzle":
			title = ch.puzzle.title()
			close = 0 if ch.puzzle.done else 4
		"poster":
			title = "第一章 · 存在与连接"
			close = 0
	ui.draw_rect(Rect2(frame.position+Vector2(0,6),Vector2(8,50)),Ink.GOLD)
	var head := frame.position+Vector2(25,44)
	Ink.text(ui,head,title,34,Ink.PAPER,true,frame.size.x-(790 if ch.mode=="book" else 410))
	var right := frame.end.x
	button(ui,close,Rect2(right-162,frame.position.y,162,64))
	var foot := Rect2(frame.position.x,frame.end.y-72,frame.size.x,72)
	match ch.mode:
		"menu":
			button(ui,labels.size()-2,Rect2(right-632,frame.position.y,217,64))
			button(ui,labels.size()-1,Rect2(right-397,frame.position.y,217,64))
			cover(ui,ch)
		"quests":
			journal(ui,ch)
			bar(ui,[0,3,1],foot)
		"book":
			if ch.empty_book():
				bar(ui,[1,2],Rect2(right-580,frame.position.y,404,64))
				reader(ui,ch)
				Ink.center(ui,foot.get_center(),"首段旅程结束后开放折页集。",22,Ink.MUTED,false,frame.size.x)
				return
			bar(ui,[labels.size()-1,4,5],Rect2(right-756,frame.position.y,580,64))
			reader(ui,ch)
			var w := minf(238,foot.size.x*0.19)
			button(ui,0,Rect2(foot.position,Vector2(w,72)))
			button(ui,2,Rect2(right-w,foot.position.y,w,72))
			bar(ui,[1,6] if labels.size()==8 else [1],Rect2(foot.position.x+w+30,foot.position.y,foot.size.x-2*w-60,72))
		"shelf","index": contents(ui,ch)
		"poster":
			poster(ui,ch)
			bar(ui,[2,1],foot)
		"puzzle":
			ch.puzzle.draw(ui,body)
			if ch.puzzle.done:
				bar(ui,[2,3,1],foot)
			else:
				button(ui,3,Rect2(right-378,frame.position.y,202,64))
				bar(ui,[0,2,1],foot)

func journal(ui,ch) -> void:
	var i: int = ch.quest_page
	var total: int = ch.side_tasks.size() if ch.side_view else ch.ROOMS.data.size()
	var room: Dictionary = {} if ch.side_view else ch.ROOMS.data[i]
	var task: Dictionary = ch.side_tasks[i] if ch.side_view else ch.EVENTS.data[room.id].quest
	var lang := Ui.Lang.language
	var done: bool = ch.task_done(i)
	var known: bool = ch.side_view or done or i<=ch.read_count() or i==ch.stage
	var color := Print.VERMILION if done else Print.COBALT
	Print.sheet(ui,body,color,34)
	var w := minf(body.size.x*0.36,(body.size.y-88)*1.6)
	var mid := body.get_center()
	var x := body.position.x+w+64
	var span := body.end.x-x-38
	var art := Rect2(body.position.x+24,mid.y-w/3.2,w,w/1.6)
	var motif: int = Wrap.PLATES.find(task.plate) if ch.side_view else Print.STAGES[i]
	Print.plate(ui,art,motif if known else Print.FOLD,i)
	var state: String = ["已完成","Complete","達成済み"][lang] if done else ["未完成","Open","未達成"][lang]
	Ink.text(ui,Vector2(x,mid.y-81),"%02d / %02d    %s"%[i+1,total,state],20,color,true,span)
	Ink.text(ui,Vector2(x,mid.y-30),task.title[lang] if known else "···",31,Print.BLACK,true,span)
	if known:
		var hint: String = ch.Quests.objective(task.source) if ch.side_view else Ui.Lang.text(room.hint)
		paragraph(ui,hint,Rect2(x,mid.y-12,span,91))
		if ch.side_view:
			var current := mini(ch.side_counts[task.source],int(task.goal))
			Ink.text(ui,Vector2(x,mid.y+100),"%d / %d"%[current,task.goal],21,color,true,span)
		if task.has("optional"):
			var stamp := "◆  " if ch.earned(i,"/seat") else "◇  "
			Ink.text(ui,Vector2(x,mid.y+100),stamp+str(task.optional.seat[lang]),19,color,true,span)
	for j in total:
		var step := (body.size.x-64)/total
		ui.draw_rect(Rect2(body.position.x+32+j*step,body.end.y-25,step-6,9 if j==i else 4),Print.VERMILION if ch.task_done(j) else Print.COBALT if j==i else Color("bcb5a5"))

func cover(ui,ch) -> void:
	var n: int = ch.read_count()
	var area := Rect2(body.position,Vector2(body.size.x*0.57,frame.end.y-body.position.y))
	Print.sheet(ui,area,Print.VERMILION,36)
	var at := area.position+Vector2(36,0)
	var w := area.size.x-72
	var pw := minf(w,(area.size.y-210)*1.6)
	Print.plate(ui,Rect2(area.get_center().x-pw/2,at.y+(area.size.y-154-pw/1.6)*0.5,pw,pw/1.6),Print.STAGES[maxi(0,n-1)])
	Ink.text(ui,Vector2(at.x,area.end.y-130),"第一章 · 存在与连接",34,Print.BLACK,true,w)
	Ink.text(ui,Vector2(at.x,area.end.y-85),"沿旅程收集纸页，在这里回看对话和折页。",21,Print.BLACK,false,w)
	for i in 10:
		var step := (w-120)/10
		ui.draw_rect(Rect2(at.x+i*step,area.end.y-49,step-5,9),Print.VERMILION if i<n else Color("bcb5a5"))
	Ink.text(ui,Vector2(area.end.x-142,area.end.y-36),"%02d / 10"%n,21,Print.BLACK,true)
	var ids := [0,4,3,1] if ch.finished() else [0,1,3]
	if n==0: ids = [0,1]
	var x := area.end.x+32
	var h := (area.size.y-36)/4
	if not ch.finished():
		for k in range(ids.size(),4):
			var y := body.position.y+36+k*h
			ui.draw_dashed_line(Vector2(x,y),Vector2(frame.end.x,y),Color(Ink.MUTED,0.42),1,7)
			Ink.text(ui,Vector2(x+12,y+h/2+6),"首段旅程结束后开放折页集。" if k==2 else "完成第一章后可查看纪念页。",20,Ink.MUTED,false,frame.end.x-x-24)
	var done := 0
	for j in 6:
		if ch.game.settings.cfg.get_value("chapter1","fold%d"%j,false): done+=1
	var counts := ["%02d / 16"%ch.section_start(n),"%02d / %02d"%[count_lines(ch,n),count_lines(ch,10)],"%02d / 06"%done,"01 / 01"]
	for k in ids.size():
		var id: int = ids[k]
		var r := Rect2(x,body.position.y+36+k*h,frame.end.x-x,h-14)
		var color := tile(ui,id,r,[Print.VERMILION,Ink.MINT,Ink.GOLD,Ink.BLUE][k])
		Ink.stamp(ui,["paper","book","knot","stamp"][k],r.position+Vector2(48,r.size.y/2),40,color)
		Ink.text(ui,Vector2(x+86,r.get_center().y+9),labels[id],25,color,true,r.size.x-212)
		Ink.center(ui,Vector2(r.end.x-70,r.get_center().y),counts[k],19,color,true,104)
	Ink.text(ui,Vector2(x,body.position.y+16),Ui.Lang.text("旅程存档   /   %d")%(ch.game.expedition.slot+1),19,Ink.MUTED,true,390)

func count_lines(ch,n: int) -> int:
	var count := 0
	for i in n: count+=ch.SCRIPT.data[i].lines.size()
	return count

func contents(ui,ch) -> void:
	var shelf: bool = ch.mode=="shelf"
	var cols := 3 if shelf else 2
	var area := Rect2(body.position,Vector2(body.size.x,frame.end.y-body.position.y))
	var cell := (area.size+Vector2(18,14))/Vector2(cols,2 if shelf else 5)
	for i in (6 if shelf else 10):
		var r := Rect2(area.position+Vector2(i%cols,floori(float(i)/cols))*cell,cell-Vector2(18,14))
		if i>=labels.size()-1:
			ui.facet(r,Color("252831"))
			Ink.center(ui,r.get_center(),"%02d   /   —"%(i+1),19,Ink.MUTED)
			continue
		var tint := Geometries.get_def(i).color if shelf else Ink.GOLD
		var color := tile(ui,i,r,tint)
		var mid := r.get_center()
		if shelf:
			var lift := 0.0 if SettingsManager.reduced_motion else sin(ui.elapsed*1.85+i)*4.0
			Ink.actor(ui,i,mid-Vector2(0,35+lift),78)
			Ink.center(ui,mid+Vector2(0,40),labels[i],25,color,true,r.size.x-32)
			var done: bool = ch.game.settings.cfg.get_value("chapter1","fold%d"%i,false)
			Ink.center(ui,mid+Vector2(0,81),"重玩折页" if done else "玩折页",18,color,false,r.size.x-30)
			Ink.text(ui,r.position+Vector2(22,33),"%02d"%(i+1),18,color,true)
		else:
			if i<ch.ROOMS.data.size() and ch.earned(i):
				var tip := Vector2(r.position.x+61,mid.y)
				ui.draw_colored_polygon(PackedVector2Array([tip+Vector2.UP*7,tip+Vector2.RIGHT*5,tip+Vector2.DOWN*7,tip+Vector2.LEFT*5]),color)
			var start: int = ch.section_start(i)
			var last := mini(ch.section_start(i+1),ch.pages.size())
			Ink.text(ui,Vector2(r.position.x+24,mid.y+8),"%02d"%(i+1),21,color,true)
			Ink.text(ui,Vector2(r.position.x+80,mid.y+8),labels[i],23,color,true,r.size.x-210)
			Ink.center(ui,Vector2(r.end.x-70,mid.y),"%02d"%last if start+1==last else "%02d – %02d"%[start+1,last],18,color,true,110)
			if start<=ch.page and ch.page<last:
				ui.draw_rect(Rect2(r.position.x+22,r.end.y-12,34,5),Print.VERMILION)

func paragraph(ui,text: String,r: Rect2) -> void:
	var key := [text,r.size,Ui.Lang.language]
	if key!=cached_key:
		cached_key = key
		type_size = 28
		while true:
			rows = Wrap.wrap_lines(text,int(r.size.x),type_size)
			if rows.size()*type_size*1.42<=r.size.y or type_size<=16: break
			type_size -= 1
	for j in rows.size():
		Ink.text(ui,r.position+Vector2(0,type_size*(1+j*1.42)),rows[j],type_size,Print.BLACK,false,r.size.x)

func reader(ui,ch) -> void:
	var s: String = "屋顶   先碰碰旗子上的铃，看看风送来了什么。" if ch.empty_book() else ch.pages[ch.page]
	var section: int = ch.section_at(ch.page)
	var code := s.get_slice("   ",0)
	var reverse: bool = ch.flip and not ch.log_view and NOTES.data.has(code)
	var ink := Print.COBALT if ch.log_view else Print.VERMILION
	Print.sheet(ui,body,ink,36)
	var split := body.position.x+body.size.x*0.42
	var art := Vector2(minf(split-body.position.x-58,(body.size.y-60)*1.6),0)
	art.y = art.x/1.6
	var motif := Print.motif(section,s)
	if reverse: motif = int(NOTES.data[code][0])
	var stage := Rect2(Vector2((body.position.x+split-art.x)/2,body.get_center().y-art.y/2),art)
	if ch.log_view and not ch.empty_book(): Film.Players.classic(ui,stage,section,ui.elapsed,"红黄蓝紫白橙灰".find(s.left(1)))
	else: Print.plate(ui,stage,motif,ch.page)
	ui.draw_dashed_line(Vector2(split,body.position.y+20),Vector2(split,body.end.y-20),Color(Print.BLACK,0.28),2,8)
	var x := split+34
	var width := body.end.x-x-36
	var y := body.position.y+54+maxf(0,body.size.y-470)*0.25
	Ink.text(ui,Vector2(x,y),"%02d   /   "%(section+1)+ch.SCRIPT.data[section].title,21,ink,true,width-132)
	Ink.center(ui,Vector2(body.end.x-94,y-7),"00 / 00" if ch.empty_book() else "%02d / %02d"%[ch.page+1,ch.pages.size()],19,Print.BLACK,true,112)
	ui.draw_line(Vector2(x,y+21),Vector2(x+width,y+21),Color(Print.BLACK,0.28),1)
	var text := Ui.Lang.text(s)
	if ch.empty_book():
		Ink.text(ui,Vector2(x,y+75),"尚未收录",25,Print.BLACK,true,width)
		if ch.log_view: text = Ui.Lang.text("这一段的对话会在这里留下记录。")
	elif ch.log_view and s.length()>1 and s[1]=="：":
		var id := "红黄蓝紫白橙灰".find(s[0])
		if id>=0:
			if id==6: ui.draw_arc(Vector2(x+19,y+66),13,0,TAU,40,Color("696f79"),6,true)
			else: Ink.actor(ui,id,Vector2(x+19,y+66),38)
			Ink.text(ui,Vector2(x+54,y+75),s[0],25,Print.BLACK,true,width-55)
			text = Ui.Lang.text(s.substr(2).trim_prefix("“").trim_suffix("”"))
	elif NOTES.data.has(code):
		var name: String = {"A":"《不会复写的花》","B":"《没有边缘的海》","C":"P-01  ·  旧运纸线","U":"未印页"}.get(code.left(1),code)
		Ink.text(ui,Vector2(x,y+75),"透光记录" if reverse else name,25,Print.BLACK,true,width-100)
		if code.length()==2 and code.is_valid_identifier():
			Ink.center(ui,Vector2(body.end.x-76,y+64),code,21,ink,true,72)
		if reverse: text = NOTES.data[code][Ui.Lang.language+1]
		elif text.contains("   "): text = text.substr(text.find("   ")+3)
	paragraph(ui,text,Rect2(x,y+98,width,body.end.y-y-136))
	if ch.empty_book(): return
	preload("res://scripts/ui/fold_meter.gd").draw(ui,Vector2(body.position.x+8,body.end.y-6),body.size.x-16,float(ch.page+1)/ch.pages.size(),ink,Ink.NIGHT,0.72)

func poster(ui,ch) -> void:
	var cfg: ConfigFile = ch.game.settings.cfg
	var left := Vector2(body.position.x+90,body.position.y+body.size.y*0.30)
	var step := Vector2((body.size.x-180)/6,0)
	for a in 6:
		for b in range(a+1,6):
			var times := int(cfg.get_value("together","pair%d%d"%[a,b],0))
			if times<=0: continue
			var path := PackedVector2Array()
			for k in 31:
				var f := k/30.0
				path.append(left+step*lerpf(a,b,f)+Vector2(0,sin(f*PI)*(85+8*(b-a))))
			ui.draw_polyline(path,Color(Shape.tint(a),0.72),minf(5,1+sqrt(times)),true)
			if not SettingsManager.reduced_motion:
				var k := fposmod(ui.elapsed*6+a*4+b*7,30)
				ui.draw_circle(path[int(k)].lerp(path[int(k)+1],k-int(k)),3.4,Ink.PAPER)
	for i in 7: Shape.draw(ui,i,left+step*i,0.72)
	if cfg.get_value("chapter1","seat",false):
		var p := left+step*6+Vector2(0,62)
		ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-56,0),p+Vector2(56,0),p+Vector2(34,16),p+Vector2(-40,16)]),Ink.GOLD)
	Ink.center(ui,Vector2(640,body.end.y-102),"我们终于知道了这座城市从哪里来。可我们自己，又从哪里来？",28,Ink.PAPER,true,body.size.x-30)
	Ink.center(ui,Vector2(640,body.end.y-34),Ui.Lang.text("换人 %d 次     黄接住同伴 %d 次     橙搭桥 %d 次")%[cfg.get_value("together","swap",0),cfg.get_value("together","catch",0),cfg.get_value("together","bridge",0)],23,Ink.MINT,false,body.size.x-30)
