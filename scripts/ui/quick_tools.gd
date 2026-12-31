extends RefCounted
const Fold = preload("res://scripts/ui/fold_print.gd")
const Paper = preload("res://scripts/art/paper_city.gd")
const LABELS := {"atlas":"纸城地图","book":"旅程图鉴","music":"音乐图鉴","assist":"同行工具","help":"操作指南"}
var source := "play"

func available(g: Main) -> bool:
	return g.running and not g.duet.active and not g.expedition.active and not g.chapter.active

func entries(g: Main) -> Array:
	var result := ["atlas","book","music","help"]
	# The atlas already offers travel at each reached stop.
	if g.helpers.available(): result.insert(result.size()-1,"assist")
	return result

func open(ui) -> void:
	if ui.screen not in ["play","pause"] or not available(ui.game): return
	source = ui.screen
	ui.open("quick")

func choose(ui,action: String) -> void:
	if action not in entries(ui.game): return
	ui.focus = entries(ui.game).find(action)
	match action:
		"music":
			ui.open("book")
			ui.guide.choose(4)
		"atlas": ui.travel.begin(ui,true)
		"assist": ui.open("assist")
		_: ui.open(action)

func key(ui,code: int) -> void:
	var list := entries(ui.game)
	match code:
		KEY_LEFT,KEY_A: ui.aim(posmod(ui.focus-1,list.size()))
		KEY_RIGHT,KEY_D,KEY_TAB: ui.aim(posmod(ui.focus+1,list.size()))
		KEY_UP,KEY_DOWN,KEY_W,KEY_S:
			var cols := 3
			ui.aim(ui.focus-cols if ui.focus>=cols else mini(ui.focus+cols,list.size()-1))
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: choose(ui,list[ui.focus])

func hud(ui) -> void:
	var v: Rect2 = ui.bounds
	for i in 4:
		var at := Vector2(v.end.x-391-i*74,v.position.y+56)
		if ui.touch() and not ui.deck.clear_space("quick",at): continue
		var box := Rect2(at-Vector2(32,32),Vector2(64,64))
		var down: bool = ui.hot=="quick" or ui.held.values().has("quick")
		Fold.leaf(ui,box,Fold.MILK if down else Fold.SLATE,Ink.MINT,down)
		icon(ui,"quick",at,Ink.NIGHT if down else Ink.PAPER,Fold.RED if down else Ink.MINT)
		ui.register(box,"quick")
		return

func draw(ui) -> void:
	const View=preload("res://scripts/ui/overview.gd")
	var t:float=0 if SettingsManager.reduced_motion else ui.elapsed
	View.header(ui,"快捷工具","INDEX",ui.focus,t)
	var list:=entries(ui.game)
	for i in list.size():
		var action:String=list[i]
		var c:=Color(Paper.COLORS[i]).lightened(0.25)
		var p:=View.tag(ui,i,LABELS[action],action,ui.focus==i,c,t)
		if action=="atlas":
			ui.travel.model(floori(int(Main.Chapters.data[ui.game.index].rank)/18.0),false).draw(ui,p,0.74,t,i==ui.focus,1.0)
		else:
			View.leaves(ui,p,c,t,i)
			ui.draw_set_transform(p-Vector2(0,33),0,Vector2.ONE*2.2)
			icon(ui,action,Vector2.ZERO,Ink.PAPER,c)
	View.foot(ui,"在地图中选择已到达的分区即可传送" if ui.travel.allowed(ui.game) else "选择工具",LABELS[list[ui.focus]],"overview_open",Ink.MINT)

static func icon(ui,key:String,at:Vector2,paper:Color,dye:Color) -> void:
	if at!=Vector2.ZERO: ui.draw_set_transform(at)
	var dark := dye.darkened(0.42)
	match key:
		"quick":
			for j in 3:
				var p := Vector2(-3+j*3,9-j*9)
				var c := paper if j==2 else dye if j==1 else dark
				Fold.tri(ui,p+Vector2(-20,-5),p+Vector2(0,-11),p+Vector2(1,9),c)
				Fold.tri(ui,p+Vector2(1,9),p+Vector2(0,-11),p+Vector2(20,-5),c.darkened(0.21))
		"atlas","book":
			var map := key=="atlas"
			for i in (3 if map else 2):
				var w := 14 if map else 21
				var x := -21+i*w
				var y := -14 if i%2==0 else -20
				var c := dye if i==1 else paper
				var a := Vector2(x,y)
				var b := Vector2(x+w,-20 if y==-14 else -14)
				Fold.tri(ui,a,b,a+Vector2(0,33),c)
				Fold.tri(ui,a+Vector2(0,33),b,b+Vector2(0,33),c.darkened(0.18))
				if not map:
					for j in 3: ui.draw_line(a+Vector2(4,11+j*5),b+Vector2(-4,11+j*5),Fold.DARK,1.6,true)
			if map:
				ui.draw_circle(Vector2(5,-4),6,Fold.DARK)
				ui.draw_circle(Vector2(5,-4),3,paper)
			else:
				Fold.tri(ui,Vector2(10,-16),Vector2(17,-15),Vector2(11,-2),Fold.RED)
		"travel","frontier":
			ui.draw_arc(Vector2.ZERO,20,0.25,4.55,32,dye,2,true)
			Fold.tri(ui,Vector2(-22,-6),Vector2(25,-19),Vector2(-4,4),paper)
			Fold.tri(ui,Vector2(-4,4),Vector2(25,-19),Vector2(9,20),dye)
			Fold.tri(ui,Vector2(-4,4),Vector2(-3,16),Vector2(3,10),dark)
		"music":
			for i in 3: ui.draw_arc(Vector2.ZERO,21-4*i,0,TAU,44,paper if i==0 else Color(paper,0.4),2,true)
			for i in 6:
				Fold.tri(ui,Vector2.ZERO,Vector2.from_angle(i*PI/3)*11,Vector2.from_angle((i+1)*PI/3)*11,dye if i%2==0 else dark)
			ui.draw_circle(Vector2.ZERO,3,Fold.DARK)
			ui.draw_line(Vector2(22,-17),Vector2(8,-4),dye,4,true)
		"assist":
			for side in [-1,1]:
				var p := Vector2(side*11,-side*6)
				var c := paper if side<0 else dye
				ui.draw_rect(Rect2(p-Vector2(10,10),Vector2(20,20)),c)
				Fold.tri(ui,p+Vector2(-10,10),p+Vector2(10,-10),p+Vector2(10,10),c.darkened(0.23))
				ui.draw_line(p-Vector2(0,5),p+Vector2(0,5),Fold.DARK,3)
				if side>0: ui.draw_line(p-Vector2(5,0),p+Vector2(5,0),Fold.DARK,3)
		"help":
			ui.draw_arc(Vector2.ZERO,21,-1.2,4.35,42,dye,2.5,true)
			ui.draw_arc(Vector2(0,-6),8,-PI,1.42,24,paper,4,true)
			ui.draw_line(Vector2(1,1),Vector2(0,6),paper,4,true)
			Fold.tri(ui,Vector2(-4,10),Vector2(4,10),Vector2(0,16),dye)
		_:
			Ink.stamp(ui,key,Vector2.ZERO,35,paper)
	ui.draw_set_transform(Vector2.ZERO)
