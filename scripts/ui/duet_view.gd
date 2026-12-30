extends RefCounted
const Folio = preload("res://scripts/ui/folio_view.gd")
const VOLUMES := ["初遇","互助","合奏"]
const Fold = preload("res://scripts/ui/fold_print.gd")
const TINT := [Fold.SEA,Fold.GOLD,Fold.CLAY]
const TASK := ["双印同步","翻转对位","隐身开墙","高低接应","穿墙倒挂","描边铺路",
	"借力弹跳","系线渡桥","上下呼应","穿墙描边","牵引冲刺","单环摆荡",
	"暗记架桥","倒挂摆荡","穿墙借力","镜面对齐","定形线桥","双环换锚"]

const Cutouts = preload("res://scripts/ui/duet_cutouts.gd")

static func score_sheet(ui,box:Rect2,dye:Color,k:float,mode:int) -> void:
	Fold.stock(ui,box,Fold.MILK,dye,k,true)
	var top := box.position
	var right := box.end.x
	var base := Vector2(right,top.y+127)
	Fold.cut(ui,[top,Vector2(right-27,top.y),base-Vector2(0,59),base,top+Vector2(0,127)],dye,true)
	var sun := base-Vector2(108,65)
	if mode==2:
		# Interlocked paper links trace the two alternating runners.
		for i in 2:
			var o := sun+Vector2(-56+65*i,10-17*i)
			var w := 36+14*k
			var points := [o+Vector2(-w,0),o+Vector2(0,-38),o+Vector2(w,0),o+Vector2(0,38)]
			for j in 4:
				var p:Vector2 = points[j]
				var q:Vector2 = points[(j+1)%4]
				var c := Fold.MILK if i==0 else Fold.DARK
				Fold.cut(ui,[p,q,q.lerp(o,0.32),p.lerp(o,0.32)],c if j%2 else c.darkened(0.23))
	else:
		ui.draw_circle(sun,48,Fold.RED,true,-1,true)
		var peak := base-Vector2(42,29+64*k)
		Fold.tri(ui,base-Vector2(244,0),peak,base,Fold.DARK)
		Fold.tri(ui,base-Vector2(244,0),peak,base-Vector2(94,0),Color("485668"))
	if mode==1:
		for i in 3:
			var p := sun+Vector2(-83+10*i,-24+17*i)
			var end := p+Vector2(79+21*k,-18)
			Fold.tri(ui,p,end,end+Vector2(-18,13),Fold.MILK)
	Ink.text(ui,top+Vector2(25,46),["DUET","RACE","RELAY"][mode],27,Fold.DARK,true)
	Ink.text(ui,top+Vector2(27,87),["合作完成","标准竞速","娱乐接力"][mode],23,Fold.DARK,true)
	ui.draw_dashed_line(top+Vector2(0,127),base,Color(Fold.DARK,0.57),2,7)


static func caption(d,n:int) -> String:
	return d.TITLES[n] if n<6 else d.Protocol.ROOMS.data[n].title

static func draw(ui,b,cfg:ConfigFile) -> void:
	var xp = b.xp
	var d = xp.game.duet
	var v:int = xp.workshop.volume
	var accent:Color = TINT[v]
	var foot := ""
	var a := Fold.phase(ui)
	match xp.phase:
		"pairs":
			ui.paper_header("双纸同行    /    "+VOLUMES[v],"DUET    /    0%d    OF    03"%(v+1))
			for i in 6:
				var n := v*6+i
				var room:Dictionary = d.Protocol.ROOMS.data[n]
				var r := Rect2(66+386*(i%3),149+169*(floori(i/3.0)),369,153)
				var c := Folio.card(ui,b,i,r,accent)
				var p := r.position+Vector2(23,0)
				var best = xp.workshop.record(cfg,room)
				var clean = xp.workshop.record(cfg,room,"clean")
				var ink := Fold.RED.darkened(0.25) if c==Ink.NIGHT else accent
				Ink.text(ui,p+Vector2(0,38),"%02d   /   "%(n+1)+TASK[n],17,ink,true,170)
				Ink.text(ui,p+Vector2(0,82),caption(d,n),28,c,true,169)
				var record := "同屏练习   ›"
				if best is int and best>0:
					record = "最佳  "+xp.time_text(best)
					if clean: Ink.stamp(ui,"mark",p+Vector2(155,30),23,ink)
				Ink.text(ui,p+Vector2(0,126),record,18,c,true,155)
				Cutouts.render(ui,r,room,n,Folio.reveal(ui,i),c==Ink.NIGHT)
			for i in 4: b.button(ui,Rect2(66+i*290,505,273,75),["上一册","同屏连玩六折","联机与竞速","下一册"][i],6+i)
			foot = "选一折同屏练习，或从本册第一折连续挑战。"
			if b.focus<6:
				var n:int = v*6+b.focus
				foot = d.TASKS[n] if n<6 else d.Protocol.ROOMS.data[n].hint
		"network":
			ui.paper_header("双人大厅","LOCAL    /    LAN")
			for i in 3:
				var y := 146+150*i
				var k := Fold.phase(ui,i)
				Fold.stock(ui,Rect2(65,y,1147,136),Fold.SLATE,TINT[i],k)
				Fold.cut(ui,[Vector2(65,y),Vector2(179,y),Vector2(135,y+136),Vector2(65,y+136)],TINT[i],true)
				Fold.tri(ui,Vector2(135,y+136),Vector2(179,y),Vector2(179,y+136),TINT[i].darkened(0.48))
				Ink.text(ui,Vector2(79,y+58),"0%d"%(i+1),36,Fold.DARK,true)
				Ink.stamp(ui,["knot","speed","relay"][i],Vector2(106,y+98+6*(1-k)),36,Fold.DARK)
				Ink.text(ui,Vector2(200,y+52),["六折合作   /   "+VOLUMES[v],"标准竞速","娱乐接力"][i],26,TINT[i],true)
				Ink.text(ui,Vector2(200,y+96),["房主选册，一同抵达右岸。","同路无回响，比个人实耗。","交替计时，同折互赠减两秒。"][i],19,Ink.PAPER,false,272)
				var count := 4 if i==0 else 2
				for j in count:
					var stride := 700.0/count
					b.button(ui,Rect2(488+stride*j,y+31+9*(1-a),stride-13,75),["创建房间","加入房间","同屏双人","切换册"][j],([0,1,2,7][j] if i==0 else 1+2*i+j))
			foot = "连接同一局域网，双方选择相同的玩法。房间码由房主提供。"
			if b.focus==2:
				var s = xp.game.settings
				foot = "左右两组按键分别控制 P1 和 P2。" if ui.touch() else "P1   %s / %s   %s   %s       P2   %s / %s   %s   %s"%[s.binding("left"),s.binding("right"),s.binding("jump"),s.binding("skill"),s.binding("p2_left"),s.binding("p2_right"),s.binding("p2_jump"),s.binding("p2_skill")]
		"duet_end":
			ui.paper_header("同行结算    /    "+VOLUMES[d.first/6],"DUET    /    COMPLETE")
			var total := 0
			var falls := 0
			score_sheet(ui,Rect2(67,146,477,321),TINT[d.first/6],a,0)
			for i in 2:
				Ink.actor(ui,d.Protocol.ROOMS.data[d.index].cast[i],Vector2(375+(i*2-1)*(75-39*a),209),54)
			var single:bool = d.receipts.size()==1
			Fold.stock(ui,Rect2(566,146,642,321),Fold.SLATE,TINT[d.first/6],a)
			for i in d.receipts.size():
				var row:Array = d.receipts[i]
				total += row[1]
				falls += row[2]
				var y:int = 146+i*53
				var slide := 14*(1-Fold.phase(ui,i))
				if i%2==0: ui.draw_rect(Rect2(566,y,608,53),Color(Fold.MILK,0.045))
				Ink.text(ui,Vector2(589+slide,y+34),"%02d   %s"%[row[0]+1,caption(d,row[0])],20,Ink.PAPER,true,230)
				Ink.text(ui,Vector2(850,y+34),xp.time_text(row[1]),20,Ink.PAPER,true,137)
				Ink.text(ui,Vector2(1020,y+34),"失足 %d"%row[2] if row[2] else "无失足",18,Ink.GOLD if row[2] else Ink.MINT,true,145)
				if single:
					var room:Dictionary = d.Protocol.ROOMS.data[row[0]]
					var best = xp.workshop.record(cfg,room)
					Ink.text(ui,Vector2(593,265),"单折最佳",22,Ink.MINT,true)
					Ink.text(ui,Vector2(590,339),xp.time_text(best if best is int and best>0 else row[1]),48,Fold.MILK,true)
					Ink.text(ui,Vector2(592,415),d.hint,19,Ink.PAPER,false,573)
			Ink.text(ui,Vector2(94,361),xp.time_text(total),60,Fold.DARK,true,418)
			Ink.text(ui,Vector2(98,426),"合作 %d 折     /     失足 %d 次"%[d.receipts.size(),falls],23,Fold.DARK,true,415)
			for i in 2: b.button(ui,Rect2(82+i*568,500,546,76),["同屏再玩","返回选房"][i],i)
			foot = "每折单独记录最佳用时与无失足印记。"
		"result":
			ui.paper_header("标准竞速" if xp.standard else "娱乐接力","EIGHT    /    FINISH")
			var team:int = xp.team_score() if xp.link.end_remote else 0
			var dye := Fold.GOLD if xp.standard else Fold.CLAY
			score_sheet(ui,Rect2(66,147,465,325),dye,a,1 if xp.standard else 2)
			Ink.text(ui,Vector2(91,316),"个人实耗" if xp.standard else "队伍用时" if team else "个人调整用时",21,Fold.DARK,true)
			Ink.text(ui,Vector2(330,316),"# %08d"%xp.course,18,Fold.DARK,true)
			Ink.text(ui,Vector2(89,388),xp.time_text(xp.score if xp.standard or not team else team),58,Fold.DARK,true,414)
			Ink.text(ui,Vector2(92,441),"个人最佳   "+xp.time_text(xp.record) if xp.standard else "同折互赠   %d    /    −%d 秒"%[xp.matched(),2*xp.matched()],21,Fold.DARK,true,411)
			Fold.stock(ui,Rect2(555,147,653,428),Fold.SLATE,dye,a)
			for j in 4:
				Ink.text(ui,Vector2([579,678,849,1036][j],183),["折次","我的用时","对方用时","领先方" if xp.standard else "计入队伍"][j],18,dye,true,134)
			for i in 8:
				var y := 223+i*46
				if i%2==0: ui.draw_rect(Rect2(555,y-29,653,44),Color(Fold.MILK,0.052))
				var mine:bool = (i%2==0)==xp.link.host
				var other:int = xp.link.splits[i] if i<xp.link.splits.size() else 0
				var own:int = xp.handoffs[i] if i<xp.handoffs.size() else 0
				if xp.standard: mine = own<other
				var known:bool = other>0 and own>0
				var label := "—" if not known else "平局" if xp.standard and own==other else "我方" if mine else "对方"
				var c := Ink.MINT if mine else Ink.GOLD
				Ink.text(ui,Vector2(580+12*(1-Fold.phase(ui,i)),y),"%02d"%(i+1),18,Ink.MUTED,true)
				Ink.text(ui,Vector2(678,y),xp.time_text(own) if own else "—",20,Ink.PAPER,true,138)
				Ink.text(ui,Vector2(849,y),xp.time_text(other) if other else "—",20,Ink.PAPER,true,138)
				Ink.text(ui,Vector2(1037,y),label,18,c if known else Ink.MUTED,true)
				if known:
					var p := Vector2(1140,y-8)
					Fold.tri(ui,p,p+Vector2(16,-9),p+Vector2(16,9),c)
			b.button(ui,Rect2(66,497,465,78),"返回标题",0)
			foot = "等待对方抵达" if xp.link.connected else xp.workshop.View.local("对方已离线，仅记录个人成绩。","Opponent offline. Personal result only.","相手はオフライン。個人記録のみ。")
			if xp.link.end_remote and xp.standard:
				var diff:int = xp.link.end_remote-xp.score
				foot = "对方用时   "+xp.time_text(xp.link.end_remote)+"      /      "+("平局" if diff==0 else ("领先 " if diff>0 else "落后 ")+xp.time_text(absi(diff)))
			elif xp.team_best:
				foot = "队伍最佳   "+xp.time_text(xp.team_best)+"     /     按末列交替计时，互赠优惠只计一次。"
	ui.divider()
	Ink.center(ui,Vector2(640,652),xp.message if xp.message and xp.phase!="result" else foot,21,Ink.PAPER,false,1130)
