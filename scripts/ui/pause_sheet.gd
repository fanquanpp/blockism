extends RefCounted
const Fold = preload("res://scripts/ui/fold_print.gd")
const Tools = preload("res://scripts/ui/quick_tools.gd")
const ICONS := {"travel":"travel","assist":"assist","resume":"play","recall":"recall","frontier":"frontier","settings":"settings","title":"exit","expedition":"knot","workshop":"knot","lesson":"help","quick":"quick"}

static func rows(count:int) -> int:
	return ceili((count-3)/2.0)+2

static func row(i:int,count:int) -> int:
	if i==0: return 0
	return rows(count)-1 if i>=count-2 else 1+floori((i-1)/2.0)

static func start(r:int,count:int) -> int:
	if r==0: return 0
	return count-2 if r==rows(count)-1 else 2*r-1

static func columns(r:int,count:int) -> int:
	if r==0: return 1
	return 2 if r==rows(count)-1 else mini(2,count-2-start(r,count))

static func neighbor(i:int,count:int,key:int) -> int:
	var r := row(i,count)
	var col := i-start(r,count)
	if key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
		return start(r,count)+posmod(col+1,columns(r,count))
	r=posmod(r+(-1 if key in [KEY_UP,KEY_W] else 1),rows(count))
	return start(r,count)+mini(col,columns(r,count)-1)

static func draw(ui) -> void:
	var game: Main=ui.game
	var xp=game.expedition
	var left: float=ui.title_left()
	var edge := left+638
	ui.draw_rect(Rect2(-1600,-900,4800,2700),Color("0b0f1a99"))
	ui.draw_colored_polygon([Vector2(-1600,-900),Vector2(edge+77,-900),Vector2(edge-50,1800),Vector2(-1600,1800)],Color("101522fa"))
	Fold.tri(ui,Vector2(edge+35,0),Vector2(edge-12,720),Vector2(edge-32,720),Color(Fold.RED,0.81))
	ui.draw_rect(Rect2(left,54,58,6),Fold.RED)
	Ink.text(ui,Vector2(left,117),"稍作停留",43,Ink.PAPER,true,300)
	if not game.settings.failed and not xp.active and not game.duet.active:
		Ink.text(ui,Vector2(left+344,110),"进度已保存",18,Ink.MINT,false,225,HORIZONTAL_ALIGNMENT_RIGHT)
	var location := ("井道" if game.wells.inside else game.title_text())+"   /   "+game.section.landmark
	var labels := {"quick":"快捷工具","travel":"快速到达","assist":"同行工具","resume":"继续行走","recall":"召回全队","expedition":"挑战路线","settings":"游戏设置","title":"返回标题","frontier":"回到最远处"}
	labels.workshop=xp.workshop.View.name_text()
	if xp.workshop.live:
		var w=xp.workshop
		location=w.row.title[Ui.Lang.language]
		labels.lesson=w.View.local("分步提示","Hints","ヒント")+"  %d / 3"%w.guidance
		w.View.pause_notes(ui,edge,w)
	elif game.chapter.active or xp.album.active: location=game.section.landmark
	if game.duet.active or xp.workshop.live: labels.recall="重开本折"
	Ink.text(ui,Vector2(left,156),location,21,Ink.MUTED,false,575)
	var list: Array=ui.actions()
	var count := list.size()
	var step := minf(104.0,293.0/(rows(count)-2)) if count>3 else 104.0
	for i in count:
		var key:String=list[i]
		var r:=row(i,count)
		var cols:=columns(r,count)
		var col:=i-start(r,count)
		var y:=184.0 if r==0 else 582.0 if r==rows(count)-1 else 282+(r-1)*step
		var rect:=Rect2(left+col*294,y,576 if cols==1 else 282,84 if r==0 else 76 if r==rows(count)-1 else minf(step-12,92))
		var on:bool=i==ui.focus or ui.hot==key
		var accent:=Fold.RED if key=="title" else Fold.SEA if key in ["quick","assist","travel"] else Fold.GOLD
		var fill:=Fold.GOLD if ui.held.values().has(key) else Fold.MILK if on else Color("1c2531")
		var ink:=Fold.DARK if on else Ink.PAPER
		Fold.leaf(ui,rect,fill,accent,on)
		var mid:=rect.get_center().y
		Tools.icon(ui,ICONS[key],Vector2(rect.position.x+39,mid),ink,Fold.RED if on else accent)
		Ink.text(ui,Vector2(rect.position.x+76,mid+(-4 if key=="frontier" else 8)),labels[key],26 if i==0 else 21,ink,true,rect.size.x-100)
		if key=="frontier":
			Ink.text(ui,Vector2(rect.position.x+76,mid+22),game.Chapters.data[game.frontier()].title,15,ink,false,rect.size.x-100)
		if i==0:
			for j in 3:
				var p:=Vector2(rect.end.x-87+j*16,mid)
				Fold.tri(ui,p+Vector2(0,-10),p+Vector2(12,0),p+Vector2(0,10),Color(Fold.RED,0.38+0.29*j))
		ui.register(rect,key)
