extends RefCounted
const Book=preload("res://data/paper_evidence.json")
const Print=preload("res://scripts/art/story_print.gd")
const Film=preload("res://scripts/art/paper_cinema.gd")
const ROLES=["小红","小黄","小蓝","小紫","小白","小橙"]
const GROUP="paper_evidence"
const CODA=["跑道上，红终于等到蓝把另一侧的经过讲完。","灯不再只有一个人扶着。姐妹俩轮流坐下来喝水。","两边的记录被保留下来，没有人替另一个人改写。","门外有人先敲了两下，停下来等紫开口。","书脊上贴了一块不同色的纸，两个名字并排写着。","纸船各自靠岸，松下来的绳子还留着昨天的结。"]
var wardrobe:=false
var memories:=false
var cursor:=0
var subject:=0
var note:=""
var reveal:=false

func open(t) -> void:
	wardrobe=false
	memories=false
	cursor=0
	for i in Book.data.items.size():
		if Book.data.items[i].at<=t.solved and not checked(t,i):
			cursor=i
			break
	reset()

func reset() -> void:
	note=""
	reveal=false
	subject=0

func checked(t,i:int) -> bool:
	return t.profile.get_value(GROUP,"item_%d"%i,false)==true

func returned(t,i:int) -> bool:
	return t.profile.get_value(GROUP,Book.data.memories[i].id,false)==true

func total(t,only:=-1) -> int:
	var count:=0
	for i in 24:
		if (only<0 or floori(i/4.0)==only) and returned(t,i):count+=1
	return count

func labels(t) -> Array:
	if wardrobe:return ["返回","上一位","下一位","物证","召唤" if not reveal else "收起"]
	if memories:
		return ["返回","上一页","下一页","物证","交给 "+ROLES[subject] if not returned(t,cursor) else ("收起" if reveal else "回看"),"换人","下一人","服设"]
	return ["返回","上一页","下一页","忆写","查阅" if t.solved<Book.data.items[cursor].at else Book.data.items[cursor].action,"待核对","服设"]

func advance(delta:int) -> void:
	cursor=posmod(cursor+delta,7 if wardrobe else (24 if memories else 23))
	reset()

func use(t) -> bool:
	if memories:
		var owner:=floori(cursor/4.0)
		if t.solved<15+owner:
			note="抵达第 %02d 站后，这页才会出现。"%(15+owner)
		elif returned(t,cursor):
			reveal=not reveal
		elif subject!=owner:
			note="没有回音。看看纸页上留下的物件，再换一位同伴。"
		else:
			t.profile.set_value(GROUP,Book.data.memories[cursor].id,true)
			reveal=true
			note=ROLES[owner]+"收好了这一页。"
			return true
	else:
		var row:Dictionary=Book.data.items[cursor]
		var other:=int(row.needs)
		if row.at>t.solved: note="先解开第 %02d 站的折页。"%row.at
		elif other>=0 and not checked(t,other):
			note="先查验「"+Book.data.items[other].title+"」。"
		elif cursor==20 and total(t)<24:
			note="还差 %d 页忆写。归还原主即可，无需公开。"%(24-total(t))
		else:
			t.profile.set_value(GROUP,"item_%d"%cursor,true)
			note=row.result
			return true
	return false

func choose(t,ui,i:int) -> void:
	if wardrobe:
		if i==3:
			wardrobe=false
			cursor=0
			reset()
			ui.widgets.clear()
		elif i==4:
			reveal=not reveal
			t.clock=0
		else:advance(1 if i==2 else -1)
		return
	if i==7 or (not memories and i==6):
		wardrobe=true
		memories=false
		cursor=0
		reset()
		ui.focus=4
		ui.widgets.clear()
		return
	match i:
		1,2: advance(1 if i==2 else -1)
		3:
			memories=not memories
			cursor=0
			reset()
		4:
			if use(t): ui.game.settings.save_progress()
		5:
			if memories:
				subject=(subject+1)%6
				note=""
			else:
				for j in 23:
					advance(1)
					if not checked(t,cursor) and Book.data.items[cursor].at<=t.solved: return
				note="已核对目前能找到的物件。"
		6: advance(4)

func draw(ui,a,t,foot:Rect2) -> void:
	var r:Rect2=a.body
	if wardrobe:
		costumes(ui,a,t,foot,r)
		return
	var row:Dictionary=Book.data.memories[cursor] if memories else Book.data.items[cursor]
	var owner:=floori(cursor/4.0)
	var need:int=15+owner if memories else int(row.at)
	var available:bool=t.solved>=need
	var done:=returned(t,cursor) if memories else checked(t,cursor)
	var title:="忆写    %02d / 24     已归还 %d"%[cursor+1,total(t)] if memories else "随身物证    %02d / 23"%(cursor+1)
	Ink.text(ui,a.frame.position+Vector2(24,44),title,31,Ink.PAPER,true,r.size.x-235)
	var w:=minf(r.size.x*0.36,r.size.y*1.06)
	var stage:=Rect2(r.position.x,r.get_center().y-w/3.2,w,w/1.6)
	var side:=Rect2(r.position+Vector2(w+25,0),r.size-Vector2(w+25,0))
	Print.sheet(ui,side,Print.COBALT,26)
	if available:
		if memories and not done:
			Print.plate(ui,stage,Print.LETTER,cursor)
		else:
			Film.draw(ui,stage,need-1,t.clock)
	else: Print.plate(ui,stage,Print.FOLD)
	var left:=side.position+Vector2(32,0)
	var span:=side.size.x-68
	var h:=side.size.y
	var heading:String=row.title if available else "第 %02d 站   ·   尚未收录"%need
	var body:="沿主线探索，再解开这一站的折页。"
	var info:=note
	if available:
		body=row.text
		if memories:
			if not reveal:
				body="页边留下了这些线索。\n"+row.clue
			if done:
				heading=ROLES[owner]+"    /    "+heading
				if total(t,owner)==4:info=CODA[owner]
		elif done and info.is_empty(): info=row.result
	Ink.text(ui,left+Vector2(0,h*0.15),heading,28,Print.BLACK,true,span)
	a.paragraph(ui,body.replace("\n","　"),Rect2(left+Vector2(0,h*0.24),Vector2(span,h*0.48)))
	Ink.text(ui,left+Vector2(0,h*0.87),info,20,Print.COBALT,true,span)
	var caption: String=("已归还   ·   本人保管" if memories else "已核对") if done else ("按物件辨认原主" if memories else "查验后留下记录")
	Ink.center(ui,Vector2(stage.get_center().x,stage.end.y+34),caption,21,Ink.GOLD,true,w)
	a.bar(ui,[1,5,4,6,7,3,2] if memories else [1,5,4,6,3,2],foot)


const Cast=preload("res://scripts/art/fold_cast.gd")
const LOOKS=[
	["小红","迎风的斜裁","旗带留在护腕上。跑起来时，披片会先于鞋尖越过终点。","二段跳 · 攀援"],
	["小黄","灯罩与长折","披肩替夜风挡住纸灯。纵折的裙摆在最高处一层一层展开。","弹跃 · 托举"],
	["小蓝","倒悬的双襟","双色领口在镜水里换了位置。腰间的折扣仍指向同一条线。","重力反转"],
	["小紫","帘后的薄纸","叠片透出一层浅色的影子。她决定什么时候把帘子拉开。","隐没 · 显形"],
	["小白","尺边的留白","石墨线收住象牙白的衣襟。校样尺插在侧袋，歪掉的窗框可以先留着。","描边 · 修补"],
	["小橙","放线的铜扣","绳圈收在腰侧。交叉的短缆绕过工具袋，刚好腾出一只手。","双锚 · 牵引"],
	["小灰","一枚闭环","深灰纸片压着较浅的长摆，银色发梢落在肩头。她守着的环只有掌心那么大。","守页 · 闭环"]
]

func costumes(ui,a,t,foot:Rect2,r:Rect2) -> void:
	var outfit:Array=LOOKS[cursor]
	var u:float=2.0 if SettingsManager.reduced_motion else t.clock
	var pose:=smoothstep(0,0.74,u) if reveal else 0.0
	var dye:=Color(Cast.PALETTE[cursor])
	var h:=r.size.y
	var w:=r.size.x
	var p:=r.position
	Ink.text(ui,a.frame.position+Vector2(25,43),"服设手记    /    %02d   ·   07"%(cursor+1),30,Ink.PAPER,true,w-245)
	var frame:=Vector2(w*0.43,h)
	ui.draw_set_transform(p,0,frame/Vector2(480,400))
	var base:=dye.darkened(0.55)
	var edge:=Color(dye,0.45)
	match cursor:
		0:
			PrintArt.face(ui,[0,292,468,48,333,375,0,398],base)
			ui.draw_circle(Vector2(108,112),74,dye)
			for j in 4:ui.draw_line(Vector2(0,314+j*18),Vector2(476,105+j*23),edge,5)
		1:
			for j in 6:
				ui.draw_rect(Rect2(43+j*61,382-j*42,59,15+j*42),base)
				if j%2==0:Film.lantern(ui,72+j*61,120+sin(u+j)*11,20)
		2:
			for j in 8:
				var x:=28+j*54
				var rise:=57+99*absf(cos(j+u*0.2))
				ui.draw_rect(Rect2(x,200-rise,47,rise),base)
				PrintArt.face(ui,[x,203,x+47,203,x+13,203+rise],edge)
			ui.draw_line(Vector2(21,201),Vector2(463,201),Ink.MINT,2)
		3:
			for j in 6:
				var x:=6+j*74
				PrintArt.face(ui,[x,0,x+72,0,x+56+sin(u+j)*12,342-j*28,x+13,369-j*37],base)
				PrintArt.face(ui,[x,0,x+51,0,x+18,341-j*30],edge)
		4:
			for j in 4:
				var inset:=22+j*29
				ui.draw_rect(Rect2(inset,inset,480-2*inset,400-2*inset),edge,false,2)
			for j in 17:ui.draw_line(Vector2(29+j*26,375),Vector2(29+j*26,349 if j%4==0 else 366),dye,3)
		5:
			for j in 2:
				var x:=55+363*j
				ui.draw_rect(Rect2(x,48,12,350),base)
				ui.draw_arc(Vector2(x,46),18,0,TAU,24,dye,6)
			for j in 4:ui.draw_line(Vector2(61,63+j*61),Vector2(424,339-j*46),edge,3)
		6:
			for j in 6:
				var angle:=0.28*j+u*0.14
				ui.draw_arc(Vector2(219,194),75+j*22,angle,angle+4.65,58,edge,7)
	ui.draw_set_transform(Vector2.ZERO,0)
	var at:=p+Vector2(w*0.21,h*0.95)
	Cast.draw(ui,cursor,at,h*0.91,1,u,pose)
	if reveal:
		var spot:=at+Vector2(0.045+0.26*pose,-0.56-0.11*pose)*h
		if cursor==6:ui.draw_arc(spot,h*0.054,0,TAU,36,Ink.PAPER,7)
		else:Ink.actor(ui,cursor,spot,h*0.17)
		for j in 3:ui.draw_arc(spot,h*(0.095+j*0.03),u*0.25+j,u*0.25+j+1.5,20,Ink.PAPER,2)
	var card:=Rect2(p+Vector2(w*0.47,0),Vector2(w*0.53,h))
	Print.sheet(ui,card,dye,34)
	var left:=card.position+Vector2(36,0)
	var span:=card.size.x-72
	Ink.text(ui,left+Vector2(0,h*0.19),outfit[0]+"    /    "+outfit[1],31,Print.BLACK,true,span)
	for j in 4:
		ui.draw_rect(Rect2(left+Vector2(j*48,h*0.27),Vector2(41,19)),[dye,Color(Cast.HAIR[cursor]),dye.darkened(0.3),Cast.SILVER][j])
	a.paragraph(ui,outfit[2],Rect2(left+Vector2(0,h*0.42),Vector2(span,h*0.34)))
	Ink.text(ui,left+Vector2(0,h*0.88),outfit[3],22,Print.COBALT,true,span)
	a.bar(ui,[1,4,3,2],foot)
