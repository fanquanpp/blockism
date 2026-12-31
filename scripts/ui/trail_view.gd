extends RefCounted
const Film = preload("res://scripts/art/paper_cinema.gd")
const Print = preload("res://scripts/art/story_print.gd")
const Puzzle = preload("res://scripts/ui/puzzle_view.gd")
const COLORS := ["d44530","ecaa31","277eaf","9667be","b5aaa0","e17c32","737989","ac5042","bc903f","3b6587","84689a","afa493","be6732"]
var stories := preload("res://scripts/art/marginalia.gd").new()
var layout_key := []
var lines: Array[String] = []
var per_page := 1
var width := 840
var height := 350
var starts: Array[int]=[]
var duration := 6.0

func offset(t) -> int:
	if starts.is_empty(): return 0
	return starts[clampi(t.page*per_page,0,starts.size()-1)]

func reflow(t) -> void:
	var key := [t.volume,t.large,width,height,t.cinema]
	if layout_key==key: return
	if t.anchor<0 and layout_key and layout_key[0]==t.volume: t.anchor=offset(t)
	layout_key=key
	lines.clear()
	starts.clear()
	var cursor := 0
	var size := 32 if t.large else 25
	per_page=2 if t.cinema else maxi(1,floori(float(height)/(size*1.44)))
	for para: String in t.BOOK.data[t.volume].lines:
		var rest := "　"+para
		while rest.length()>0:
			var end := mini(rest.length(),floori(float(width)/size))
			while end>1 and (Ui.BODY.get_string_size(rest.left(end),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width or (end<rest.length() and rest[end] in "，。？！、：；…」”）》】") or rest[end-1] in "“「（【《"):
				end-=1
			starts.append(cursor)
			cursor+=end
			lines.append(rest.left(end))
			rest=rest.substr(end)
	t.count=ceili(float(lines.size())/per_page)
	if t.anchor>=0:
		t.page=floori(float(maxi(0,starts.bsearch(t.anchor,false)-1))/per_page)
		t.anchor=-1
	t.page=clampi(t.page,0,t.count-1)

# Read cues from the actual visible passage so a font change cannot move a
# close-up to the wrong event. Hold the last shot when the clue continues.
# Inserts show objects rather than importing a different location's cast.
const INSERTS:=[
	["幽灵列车",85],["夜班列车",20],["小狐狸",73],["两只小鸟",59],
	["船样",36],["小纸船",19],["雨伞",44],["耳机",47],["旧船",93],
	["倒过来的房子",72],["月亮上的猫",17],["空座位",86],["跑鞋",61],
	["还没画完",74],["写到一半",60],["书架",43],
	["铃铛",92],["小花",77],["星星落",16]
]
const DETAILS := [
	["票根",Print.TICKET],["纸票",Print.TICKET],["旧运单",Print.TICKET],
	["水印",Print.MILL],["印痕",Print.TRACE],["纸纤维",Print.FIBRES],
	["信封",Print.LETTER],["回信",Print.LETTER],["种子",Print.SEED],
	["花瓣",Print.BLOOM],["发芽",Print.SHOOT],["海面",Print.SEA],
	["折痕",Print.FOLD],["纸层",Print.LAYERS],["浮空岛",Print.CITY],
	["纸页",Print.LETTER],["纸张",Print.FIBRES]
]

func passage(ui,t,stage: Rect2,scene: int) -> void:
	var start: int=t.page*per_page
	var text := "".join(lines.slice(start,start+per_page))
	duration=clampf(text.length()/6.5,4.5,65.0)
	if t.volume>=16:
		stories.draw(ui,stage,t.volume,t.clock)
		return
	var detail := -1
	if t.volume<16:
		for cue in INSERTS:
			if cue[0] in text:
				stories.draw(ui,stage,cue[1],t.clock)
				return
		for cue in DETAILS:
			if cue[0] in text:
				detail=cue[1]
				break
	var time: float=t.clock
	if detail>=0 and t.page%3!=0 and not t.cinema:
		var ease := 1.0 if SettingsManager.reduced_motion else smoothstep(0,1.2,time)
		ui.draw_rect(stage,Print.BLACK)
		var inset := stage.size.x*(0.038+0.052*(1-ease))
		var card := stage.grow(-inset)
		Print.plate(ui,card,detail,t.page)
		ui.draw_line(card.position,Vector2(card.end.x,card.position.y),Ink.GOLD,3)
	else:
		Film.draw(ui,stage,scene,time,t.volume,t.volume<16 and scene<22)

func draw(ui,a,t,foot: Rect2) -> void:
	if t.panel=="battle":
		t.battle.view.draw(ui,a,t.battle,foot)
		return
	if t.panel=="realm":
		t.RealmUI.draw(ui,a,t,foot)
		return
	if t.panel=="evidence":
		t.evidence.draw(ui,a,t,foot)
		return
	var r: Rect2=a.body
	var bar: Rect2=Rect2(a.frame.position+Vector2(24,0),Vector2(a.frame.size.x-218,64))
	if t.panel=="read":
		var item: Dictionary=t.BOOK.data[t.volume]
		var label := "金印册" if t.volume>=67 else "拾来的故事" if t.volume>=16 else ("月亮之外" if t.volume<9 else "折起的往日")
		Print.sheet(ui,r,Print.VERMILION,32)
		var frame_width := minf(r.size.x*0.40,(r.size.y-62)*1.6)
		var stage := Rect2(r.position.x+21,r.get_center().y-frame_width/3.2,frame_width,frame_width/1.6)
		var scene: int=Film.NOVEL[t.volume] if t.volume<16 else -1
		width=int(r.size.x-frame_width)-82
		if t.cinema:
			width=int(r.size.x)-100
			var film_height := r.size.y-104
			stage=Rect2(r.get_center().x-film_height*0.8,r.position.y,film_height*1.6,film_height)
			ui.draw_rect(Rect2(r.position,Vector2(r.size.x,film_height)),Print.BLACK)
			for k in 2:
				var x := r.position.x+28 if k==0 else r.end.x-38
				for j in 9:
					ui.draw_rect(Rect2(x,r.position.y+(j+0.5)*film_height/9,10,9),Color(Print.PAPER,0.44))
		height=int(r.size.y)-46
		reflow(t)
		var beat:float=float(offset(t))/maxi(1,starts.back()+lines.back().length())
		match t.volume:
			0:
				if beat<0.084:scene=22
				elif beat>0.921:scene=1
				elif beat>0.842:scene=0
				elif beat>0.57 and beat<0.691:
					Film.Players.classic(ui,stage,0,t.clock,0)
					scene=-2
			1:scene=2 if beat>=0.601 else 1
			2:scene=3 if beat<0.172 else 4
			5:scene=9 if beat>=0.516 else 7
			7:scene=11 if beat>=0.613 else 10
			8:scene=13 if beat>=0.842 else 12
			15:scene=20 if beat<0.245 else 21
		if scene==-2:duration=clampf("".join(lines.slice(t.page*per_page,(t.page+1)*per_page)).length()/6.5,4.5,65.0)
		else:passage(ui,t,stage,scene)
		if not t.cinema: ui.draw_dashed_line(Vector2(stage.end.x+14,r.position.y+24),Vector2(stage.end.x+14,r.end.y-24),Color(Print.BLACK,0.3),1,7)
		Ink.text(ui,bar.position+Vector2(0,43),label+"    /    "+item.title,29,Ink.PAPER,true,bar.size.x-165)
		Ink.center(ui,bar.end-Vector2(80,32),"%d / %d"%[t.page+1,t.count],22,Ink.GOLD,true,150)
		var px := 32 if t.large else 25
		for i in per_page:
			var pos: int=t.page*per_page+i
			if pos>=lines.size(): break
			var origin := r.position+Vector2(frame_width+48,19+px*(1.12+1.44*i))
			if t.cinema: origin=Vector2(r.position.x+50,r.end.y-62+41*i)
			ui.draw_string(Ui.BODY,origin,lines[pos],HORIZONTAL_ALIGNMENT_CENTER if t.cinema else HORIZONTAL_ALIGNMENT_LEFT,width,px,Print.BLACK)
		ui.draw_rect(Rect2(r.position,Vector2(r.size.x*(t.page+1.0)/t.count,4)),Print.VERMILION)
		a.bar(ui,[3,1,6,7,5,2,4],foot)
		return
	var city := int(t.row.city)
	var ink := Color(COLORS[city])
	var title := Ui.Lang.text("纸城长旅    /    %02d   %s纸城    ·    %s")%[t.stop+1,t.CITIES[city],t.row.title]
	var header_width:=bar.size.x
	if t.panel=="route":
		var chips:=minf(410,bar.size.x*0.42)
		a.bar(ui,[7,8],Rect2(bar.end.x-chips,bar.position.y,chips,64))
		header_width-=chips+15
	Ink.text(ui,bar.position+Vector2(0,44),title,31,Ink.PAPER,true,header_width)
	var side := minf(r.size.y,r.size.x*0.41)
	var left := Rect2(r.position,Vector2(side,side))
	var right := Rect2(r.position+Vector2(side+28,0),r.size-Vector2(side+28,0))
	Print.sheet(ui,right,ink,32)
	var w := right.size.x-68
	var p := right.position+Vector2(32,0)
	var h := right.size.y
	var b=t.board
	if t.panel=="play":
		grid(ui,left,b)
		Ink.text(ui,p+Vector2(0,h*0.14),Ui.Lang.text("第 %d / %d 层     ·     %d 步")%[b.layer+1,b.layers.size(),b.steps],24,Print.BLACK,true,w)
		Ink.text(ui,p+Vector2(0,h*0.29),t.row.goal,23,Print.BLACK,false,w)
		Ink.text(ui,p+Vector2(0,h*0.45),b.RULES[b.role][Ui.Lang.language],23,Print.COBALT,true,w)
		Ink.text(ui,p+Vector2(0,h*0.59),"抵达方框印台。末层先取菱形金印可额外留印。",21,Print.BLACK,false,w)
		Ink.text(ui,p+Vector2(0,h*0.74),t.message,21,Print.VERMILION,true,w)
		a.bar(ui,[6,7,8],Rect2(p.x,right.end.y-h*0.21,w,h*0.17))
		a.bar(ui,[4,1,3,2,5],foot)
	else:
		var stage := Rect2(left.position.x,left.get_center().y-side/3.2,side,side/1.6)
		Film.draw(ui,stage,t.stop,t.clock)
		Ink.center(ui,Vector2(left.get_center().x,stage.position.y-32),("月亮之外" if t.stop<14 else "折起的往日"),23,Ink.PAPER,true,side)
		Ink.center(ui,Vector2(left.get_center().x,stage.end.y+34),"  /  ".join(PackedStringArray([t.CITIES[city]+"纸城","%02d"%int(t.stop+1)])),19,Ink.GOLD,true,side)
		Ink.text(ui,p+Vector2(0,h*0.14),Ui.Lang.text("旅程   %02d / 22       街道   %03d / 108")%[t.solved,t.seen],24,Print.BLACK,true,w)
		for i in 22:
			ui.draw_rect(Rect2(p.x+i*w/22,p.y+h*0.21,w/22-4,8),Print.BLACK if i<t.solved else Color("c9bfaf"))
			if i==t.stop: ui.draw_rect(Rect2(p.x+i*w/22,p.y+h*0.21+10,w/22-4,5),Print.VERMILION)
		Ink.text(ui,p+Vector2(0,h*0.38),t.row.goal,24,Print.BLACK,true,w)
		var desc: String=t.row.result if t.stop<t.solved else ("按顺序抵达每一层的印台。" if t.unlocked() else Ui.Lang.text("在主线到访 %d 条不同街道后开放。")%t.row.need)
		if t.unlocked() and t.stop>=t.solved and ui.game.settings.option("narrator"):
			desc=ui.teller.lines.trail[t.stop]
		Ink.text(ui,p+Vector2(0,h*0.52),desc,23,Print.BLACK,false,w)
		var info: String=t.message
		if info.is_empty() and t.stop<t.solved:
			var cfg: ConfigFile=t.profile
			info=Ui.Lang.text("最佳   %d 步")%cfg.get_value(t.GROUP,t.row.id)+("    ◆ 金印" if cfg.get_value(t.GROUP,t.row.id+"_gold",false)==true else "")
		Ink.text(ui,p+Vector2(0,h*0.67),info,22,Print.VERMILION,true,w)
		for j in t.row.cast.size(): Ink.actor(ui,t.row.cast[j],p+Vector2(24+56*j,h*0.84),38)
		Ink.text(ui,p+Vector2(190,h*0.86),Ui.Lang.text("金印   %02d / 22    ·    简体中文")%t.gold_count,18,Print.COBALT,true,w-190)
		a.bar(ui,[1,3,2,4,5,6],foot)

func grid(ui,r: Rect2,b) -> void:
	var pitch := (r.size.x-18)/float(b.width)
	var shade: Color=Puzzle.DYE[b.role]
	ui.draw_rect(r,Color("283c50") if b.state.z&1 else Color("141b26"))
	for y in b.width:
		for x in b.width:
			var v := Vector2i(x,y)
			var at := r.position+Vector2.ONE*9+(Vector2(v)+Vector2.ONE*0.5)*pitch
			var rect := Rect2(at-Vector2.ONE*(pitch/2-3),Vector2.ONE*(pitch-6))
			var k: String=b.cell(v,b.state.z)
			if k!="#" and (k!="+" or b.state.z&4):
				ui.draw_rect(rect,shade.darkened(0.55))
				ui.draw_colored_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end]),Color(shade,0.18))
			else: ui.draw_circle(at,2,Ink.MUTED)
			if (b.role==2 and b.cell(v,b.state.z^1)!="#") or k=="+":
				for edge in 4:
					var d := Vector2.RIGHT.rotated(edge*PI/2)*(pitch/2-5)
					ui.draw_dashed_line(at+d-d.orthogonal(),at+d+d.orthogonal(),Ink.MINT,2,6)
			match k:
				"@":
					for j in [-1,1]: ui.draw_line(at+Vector2(-11,-8+j*4),at+Vector2(11,8+j*4),Ink.MINT,3)
				"L": ui.draw_rect(rect.grow(-9),Ink.MINT,false,2)
				"E": ui.draw_rect(rect.grow(-6),Ink.PAPER,false,4)
				"J": ui.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-16),at+Vector2(18,14),at+Vector2(-18,14)]),Ink.GOLD)
				"O": ui.draw_arc(at,18,0,TAU,24,Ink.PAPER,4)
				"|":
					for j in range(-1,2): ui.draw_line(at+Vector2(j*10,-20),at+Vector2(j*10,20),Ink.PAPER,3)
				"*":
					if not b.state.z&2: ui.draw_colored_polygon(PackedVector2Array([at+Vector2.UP*14,at+Vector2.RIGHT*14,at+Vector2.DOWN*14,at+Vector2.LEFT*14]),Ink.GOLD)
			if x==b.state.x and y==b.state.y:
				ui.draw_circle(at,pitch*0.34,Print.BLACK)
				Ink.actor(ui,b.role,at,pitch*0.46,Color(Ink.PAPER,0.55) if b.role==3 and b.state.z&4 else Ink.PAPER)
