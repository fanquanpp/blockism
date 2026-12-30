extends RefCounted
const Puzzles = preload("res://scripts/ui/puzzle_view.gd")
const Folio = preload("res://scripts/ui/folio_view.gd")

const GRID := {"swap":Vector2(-1,-1),"seam":Vector2(1,-1),"goal":Vector2(1,1),"up":Vector2(0,-1),"right":Vector2(1,0),"down":Vector2(0,1),"left":Vector2(-1,0),"fold":Vector2.ZERO,"undo":Vector2(-1,2),"hint":Vector2(0,2),"again":Vector2(1,2)}

static func adjacent(keys: Array,focus: int,direction: Vector2) -> int:
	var best := INF
	var choice := focus
	for i in keys.size():
		var delta: Vector2 = GRID[keys[i]]-GRID[keys[focus]]
		var along := delta.dot(direction)
		if along<=0: continue
		var distance := absf(delta.cross(direction))*2+along
		if distance<best:
			best = distance
			choice = i
	return choice

static func local(zh: String,en: String,ja: String) -> String:
	return [zh,en,ja][Ui.Lang.language]

static func name_text() -> String:
	return local("纸艺工坊","Paper Workshop","紙の工房")

static func score(xp,item: Dictionary,n: int) -> String:
	if not n: return "—"
	return str(n)+local(" 步"," moves"," 手") if item.kind=="board" else xp.time_text(n)

static func draw(ui,book,cfg: ConfigFile) -> void:
	var xp = book.xp
	var w = xp.workshop
	var lang := Ui.Lang.language
	if xp.phase not in ["board","proof"]:
		Folio.draw(ui,book,cfg)
		return
	if w.row.kind=="board":
		Puzzles.draw(ui,book,cfg)
		return
	ui.paper_header(w.row.title[lang],"PAPER   /   "+xp.phase.to_upper())
	var foot: String = w.row.task[lang]
	Folio.Fold.stock(ui,Rect2(123,149,1034,326),Folio.Fold.SLATE,Ink.GOLD,Folio.reveal(ui,0))
	for edge in [0,1]:
		var pivot := Vector2(128+int(edge)*1024,467)
		var dir := 1-2*int(edge)
		Folio.Fold.tri(ui,pivot,pivot+Vector2(0,-130),pivot+Vector2(80*dir,0),Color("455264"))
		Folio.Fold.tri(ui,pivot,pivot+Vector2(0,-66),pivot+Vector2(130*dir,0),Color("62768b"))
	var detail: String = local("失误  ","Falls  ","落下  ")+str(w.faults)
	var label := local("本次完成","Complete","クリア")
	if not w.previous or w.value<w.previous: label = local("个人最佳","Personal best","自己ベスト")
	Ink.center(ui,Vector2(640,206),label,26,Ink.MINT,true)
	Ink.center(ui,Vector2(640,300),score(xp,w.row,w.value),65,Ink.PAPER,true)
	Ink.center(ui,Vector2(640,365),local("此前最佳  ","Previous best  ","前の最高  ")+score(xp,w.row,w.previous)+"      /      "+detail,22,Ink.MUTED,false,950)
	Ink.center(ui,Vector2(640,435),local("取得金印","Gold seal","金の印") if w.gold else (local("零失误可得金印","No falls for gold","落下なしで金の印") if w.row.kind=="pair" or w.row.get("medal")=="clean" else local("再试一次，带回金印","Try again for the gold seal","金の印を探してみよう")),23,Ink.GOLD,true,860)
	if w.instance:
		for i in xp.library.legs.size():
			var x: int = 343+296*i
			Ink.center(ui,Vector2(x,396),"%02d    %s    %s"%[i+1,xp.time_text(xp.library.legs[i]),xp.library.delta(i)],17,Ink.MINT,true,282)
	if ui.game.settings.failed:
		Ink.center(ui,Vector2(640,472),local("写入失败，成绩暂存于本次会话。","Save failed. Session only.","保存失敗。今回のみ有効。"),19,Ink.GOLD,true,910)
	var actions := [local("再试一次","Retry","もう一度"),name_text()]
	if w.instance: actions.insert(1,local("旅程图鉴","Field guide","図鑑"))
	for i in actions.size():
		book.button(ui,Rect2(640-170*actions.size()+340*i+17,493,306,72),actions[i],i)
	foot = w.row.success[lang]
	ui.divider()
	Ink.center(ui,Vector2(640,654),foot,22,Ink.PAPER,false,1110)

static func pause_notes(ui,edge: float,w) -> void:
	var x := (edge+1220)/2.0
	var width := 1185-edge
	Ink.center(ui,Vector2(x,244),w.row.title[Ui.Lang.language],31,Ink.PAPER,true,width)
	Ink.center(ui,Vector2(x,319),w.instruction(),23,Ink.MINT,true,width)
	Ink.center(ui,Vector2(x,390),w.row.recovery[Ui.Lang.language],19,Ink.MUTED,false,width)
	Ink.center(ui,Vector2(x,442),w.row.result[Ui.Lang.language],19,Ink.GOLD,false,width)

static func hud(ui,pair: bool) -> void:
	var xp = ui.game.expedition
	var w = xp.workshop
	var at := Vector2(ui.bounds.get_center().x,ui.bounds.position.y+39)
	if not pair and not w.skill_clock: return
	var heading: String = ("P1 + P2    " if pair else "")+w.row.title[Ui.Lang.language]+"    "+xp.time_text(roundi(w.elapsed*1000))
	Ink.center(ui,at,heading,19,Ink.PAPER,true,370)
	if not pair:
		var lib = xp.library
		var base := at+Vector2(-102,15)
		for i in 3:
			ui.draw_rect(Rect2(base+Vector2(69*i,0),Vector2(65,4)),Ink.MINT if i<lib.legs.size() else Color(Ink.PAPER,0.3))
		if lib.flash>0 and lib.legs:
			var i: int = lib.legs.size()-1
			Ink.center(ui,at+Vector2(0,40),"%02d   %s   %s"%[i+1,xp.time_text(lib.legs[i]),lib.delta(i)],18,Ink.MINT,true,370)
	if pair:
		for i in 2:
			var ready: bool = ui.game.section.opened("A") or (w.supported(ui.game) if i==0 else ui.game.section.opened("seal"))
			ui.draw_rect(Rect2(at+Vector2(-74+76*i,7),Vector2(72,3)),Ink.GOLD if ready else Color(Ink.PAPER,0.3))
	if pair and ui.game.settings.option("notes"):
		var line: String = w.instruction() if not ui.game.section.opened("A") else "一起到达右岸"
		Ink.center(ui,at+Vector2(0,32),line,18,Ink.MINT,true,620)
