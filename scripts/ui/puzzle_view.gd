extends RefCounted
const F=preload("res://scripts/ui/fold_print.gd")
const Folio=preload("res://scripts/ui/folio_view.gd")
const DYE:=[F.CLAY,F.GOLD,F.SKY,Color("c49adb"),Color("e6dfcf"),Color("ff9a56")]
const NAMES:=[["跨格","Leap","跳越"],["弹射","Launch","跳ぶ"],["翻面","Flip","反転"],["隐身","Phase","隠す"],["描边","Ink","描く"],["牵引","Pull","引く"]]
const VOLUMES:=[["序页","Prelude","序章"],["单色","Solo","単色"],["双色","Duet","二色"],["三色","Trio","三色"]]
static func t(zh:String,en:String,ja:String)->String:
	return [zh,en,ja][Ui.Lang.language]

static func miniature(ui,row:Dictionary,o:Vector2,k:float,light:bool)->void:
	var parts:Array=row.layers if row.has("layers") else [row]
	var ink:=F.DARK if light else F.MILK
	for i in range(parts.size()-1,-1,-1):
		var face:Array=parts[i].faces[0]
		var side:=face.size()
		var pitch:=96.0/side
		var p:=o+Vector2(i*13*k,-i*10*k)
		var c:Color=DYE[row.cast[i]]
		F.cut(ui,[p,p+Vector2(96,0),p+Vector2(96,96),p+Vector2(0,96)],F.DARK)
		ui.draw_rect(Rect2(p,Vector2(96,96)),Color(ink,0.6),false,1)
		for y in side:
			for x in side:
				var key:String=face[y][x]
				if key=="#": continue
				var a:=p+Vector2(x,y)*pitch
				var q:=a+Vector2.ONE*(pitch-2)
				var shade:=c.darkened(0.25 if (x+y+i)%2 else 0.08)
				ui.draw_rect(Rect2(a,q-a),shade)
				F.tri(ui,a,Vector2(q.x,a.y),q,c)
				if key=="E": ui.draw_rect(Rect2(a,q-a).grow(-3),F.DARK)
				if key=="*": ui.draw_circle((a+q)/2,4,F.RED)
				if key=="S": ui.draw_circle((a+q)/2,4,F.MILK)

static func catalog(ui,b,cfg:ConfigFile)->void:
	var w=b.xp.workshop
	var cal=w.calendar
	var lang:=Ui.Lang.language
	var volume:int=(cal.page+1)/2
	var title:String=[VOLUMES[volume][lang],t("每日","Daily","毎日"),t("每周","Weekly","毎週"),t("收藏","Pins","お気に入り")][cal.mode]
	var page:int=cal.offset if cal.mode else cal.page
	ui.paper_header(Folio.title("puzzles")+"   /   "+title,"PAPER PUZZLES    /    %02d    —    %02d"%[page+1,cal.pages])
	var count:int=cal.entries.size()
	var foot:=t("按顺序点亮各层印台，最后一层带回金印。","Hold plates in order. Gold is optional on the last layer.","順番に印を押す。最後の金印は任意。")
	if cal.mode in [1,2]: foot=t("按 UTC 更新，往期可补玩。周题以周一标注。","UTC calendar. Replay past editions. Weeks start Monday.","UTC更新。過去の問題も遊べます。月曜始まり。")
	if not count: Ink.center(ui,Vector2(640,320),t("在结算页收藏喜欢的折页。","Pin a puzzle after solving it.","クリア後にお気に入りへ。"),26,Ink.PAPER,true,900)
	for i in count:
		var key:String=b.controls[i]
		var row:Dictionary=w.item_at(w.lookup(cal.entries[key]))
		var rect:=Rect2(66+386*(i%3),148+168*(floori(i/3.0)),369,151)
		var ink:=Folio.card(ui,b,i,rect,DYE[row.cast[0]])
		var at:=rect.position+Vector2(20,0)
		var best:int=w.record(cfg,row)
		var gold:bool=w.record(cfg,row,"gold")>0
		var label:String=("%02d"%[i+1] if not row.has("layers") else row.id.right(2))+"   /   "+str(row.cast.size())+t(" 层"," layers"," 層")
		if cal.labels.has(key):
			label=cal.labels[key]
			best=w.Records.value(cfg,cal.score_key(row,key))
			gold=cfg.get_value("workshop",cal.score_key(row,key)+"_gold",0)==1
		Ink.text(ui,at+Vector2(0,36),label,17,ink,true,104)
		for j in row.cast.size(): Ink.actor(ui,row.cast[j],at+Vector2(117+j*29,29),23)
		Ink.text(ui,at+Vector2(0,82),row.title[lang],25,ink,true,198)
		Ink.text(ui,at+Vector2(0,124),t("最佳  ","Best  ","最高  ")+(str(best) if best else "—"),18,ink,true,104)
		if gold: Ink.stamp(ui,"mark",at+Vector2(117,117),22,F.RED if ink==Ink.NIGHT else Ink.GOLD)
		if w.record(cfg,row,"clean"): Ink.stamp(ui,"eye",at+Vector2(182,117),20,ink)
		if w.record(cfg,row,"pin"): Ink.stamp(ui,"book",at+Vector2(152,117),23,ink)
		miniature(ui,row,at+Vector2(211,35),F.phase(ui,i),ink==Ink.NIGHT)
		if i==b.focus and cal.mode==0:
			foot=w.Board.RULES[row.cast[0]][lang] if row.cast.size()==1 else foot
	if not cal.mode and not cal.page:
		for i in 3:
			var p:=Vector2(66+386*i,323)
			var ink:=Folio.card(ui,b,3+i,Rect2(p,Vector2(369,136)),F.TONERS[i])
			Ink.text(ui,p+Vector2(22,48),VOLUMES[i+1][lang]+"    /    12",24,ink,true)
			for j in i+1:
				var corner:=p+Vector2(241+22*j,21+4*j)
				F.tri(ui,corner,corner+Vector2(34,0),corner+Vector2(0,38),F.TONERS[i])
				F.tri(ui,corner+Vector2(34,0),corner+Vector2(28,28),corner+Vector2(0,38),F.TONERS[i].darkened(0.46))
			var desc:=[t("六种能力，大小两种棋盘","Six abilities, two sizes","六つの能力と二つの盤"),t("压住印台，接通下一层","Hold plates to unlock","印で次の層を開く"),t("沿双折痕连接远处的格子","Join distant creases","折り目で遠くへ")]
			Ink.text(ui,p+Vector2(22,98),desc[i],19,ink,false,304)
			if b.focus==i+3: foot=desc[i]
		count=6
	var labels:=[t("上一页","Prev","前へ"),t("切换册","Volume","冊変更"),t("每周","Weekly","毎週") if cal.mode==1 else t("每日","Daily","毎日"),t("题册","Books","問題集") if cal.mode==3 else t("收藏","Pins","お気に入り"),t("下一页","Next","次へ")]
	for i in 5: b.button(ui,Rect2(66+232*i,506,215,73),labels[i],count+i)
	ui.divider()
	Ink.center(ui,Vector2(640,652),foot,21,Ink.PAPER,false,1120)

static func draw(ui,b,cfg:ConfigFile)->void:
	var w=b.xp.workshop
	var board=w.board
	var lang:=Ui.Lang.language
	var solved:bool=b.xp.phase=="proof"
	var title:String=w.row.title[lang]
	ui.paper_header(title,"PAPER PUZZLES   /   %d × %d    —    %02d / %02d"%[board.width,board.width,board.layer+1,board.layers.size()])
	var shade:Color=DYE[board.role]
	var s:Vector3i=board.state
	var a:=1.0 if SettingsManager.reduced_motion else smoothstep(0,0.24,board.age)
	var paper:=Rect2(92,146,434,434)
	var enter:=F.phase(ui)
	var flipping:bool=board.last!="" and (board.previous_layer!=board.layer or (board.previous.z&1)!=(s.z&1) or board.last=="seam")
	var lift:=0.0 if not flipping or board.failure else sin(PI*a)
	for j in range(board.layers.size()-1,0,-1):
		ui.draw_rect(Rect2(paper.position+Vector2(8*j,5*j),paper.size),DYE[board.cast[(board.layer+j)%board.cast.size()]].darkened(0.35))
	var matrix:=F.hinge(paper,enter,board.layer)
	if lift>0: matrix=F.hinge(paper,1-lift,1)*matrix
	ui.draw_set_transform_matrix(matrix)
	F.stock(ui,paper,Color("273d50") if s.z&1 else Color("202938"),shade,enter)
	var pitch:float=402.0/board.width
	var origin:=paper.position+Vector2.ONE*(16+pitch/2)
	var destinations:={}
	if board.layer==2:
		var crease:Array=board.marks[board.layer]["@"]
		ui.draw_dashed_line(origin+Vector2(crease[0])*pitch,origin+Vector2(crease[1])*pitch,Color(Ink.MINT,0.42),2,7)
	for key in board.ACTIONS:
		var dest:Vector3i=board.after(s,key)
		if dest!=s: destinations[Vector2i(dest.x,dest.y)]=key
	for y in board.width:
		for x in board.width:
			var pos:=Vector2i(x,y)
			var at:=origin+Vector2(pos)*pitch
			var box:=Rect2(at-Vector2.ONE*(pitch/2-3),Vector2.ONE*(pitch-6))
			var key:String=board.cell(pos,s.z)
			var far:bool=board.role==2 and board.cell(pos,s.z^1)!="#"
			var hollow:bool=key=="#" or (key=="+" and not s.z&4)
			if hollow: ui.draw_circle(at,2,Ink.MUTED)
			else:
				var col:=Color("425264") if (x+y)%2 else Color("4b5967")
				if s.z&1: col=col.lerp(F.SKY,0.24)
				if key=="E": col=Color("21655b")
				ui.draw_rect(Rect2(box.position+Vector2(0,3),box.size),F.SHADE)
				ui.draw_rect(box,col)
				cell_fold(ui,box,board.role,shade,pos)
				ui.draw_line(box.position,Vector2(box.end.x,box.position.y),Color(F.MILK,0.3),1)
			if far or key=="+":
				for edge in 4:
					var p:Vector2=box.position+[Vector2.ZERO,Vector2(box.size.x,0),box.size,Vector2(0,box.size.y)][edge]
					ui.draw_dashed_line(p,p+Vector2.RIGHT.rotated(edge*PI/2)*box.size.x,Ink.MINT if far else F.MILK,2,6)
			match key:
				"O": ui.draw_circle(at,22,F.GOLD,false,4,true)
				"J":
					for j in 2:
						var p:=at+Vector2(0,10-j*15)
						F.tri(ui,p+Vector2(-21,5),p+Vector2(21,5),p-Vector2(0,10),F.GOLD)
				"|":
					for j in 4:
						var p:=at+Vector2(-19+10*j,21)
						ui.draw_line(p,p+Vector2(9,-42),DYE[3],5,true)
				"@":
					for j in 3:
						var p:=at+Vector2(-20+j*12,16)
						F.tri(ui,p,p+Vector2(12,-32),p+Vector2(12,0),Ink.MINT)
				"+": Ink.center(ui,at,"+",28,Ink.PAPER,true)
				"*":
					if not s.z&2: Ink.stamp(ui,"mark",at,38,Ink.GOLD)
				"L":
					var free:bool=board.unlocked(board.layer)
					Ink.center(ui,at,t("通","OK","開") if free else t("锁","Lock","閉"),18,Ink.MINT if free else F.GOLD,true,55)
				"E":
					ui.draw_rect(box.grow(-4),Ink.MINT,false,2)
					Ink.center(ui,at,t("出口","Exit","出口") if board.layer==board.layers.size()-1 else t("印台","Seal","印台"),18,Ink.PAPER,true,55)
			if destinations.has(pos) and not solved:
				var act:String=destinations[pos]
				var hint: bool = board.tip==act
				var high: bool = ui.game.settings.option("contrast")
				if high or hint: ui.draw_rect(box.grow(-2),Ink.GOLD if hint else Ink.PAPER,false,3)
				ui.draw_circle(at+Vector2(0,pitch*0.32),6 if high else 4,Ink.GOLD if hint else Ink.MINT)
				if a>=1 or not flipping: ui.register(box,"tile_"+act)
	var target:=origin+Vector2(s.x,s.y)*pitch
	var prev:Vector3i=board.previous
	if not flipping and board.last!="" and not board.failure and board.previous_role==board.role:
		var start:=origin+Vector2(prev.x,prev.y)*pitch
		target=start.lerp(target,a)
		if start.distance_to(origin+Vector2(s.x,s.y)*pitch)>pitch*1.3:
			if board.role==5 and a<1:
				ui.draw_line(start,origin+Vector2(s.x,s.y)*pitch,F.GOLD,3,true)
				ui.draw_circle(target,22,F.GOLD,false,2,true)
			else: target.y-=sin(PI*a)*(35 if board.role==1 else 21)
		if board.last=="fold" and board.role==4 and a<1:
			var to:=origin+Vector2(board.marks[board.layer]["+"][0])*pitch
			ui.draw_line(start,start.lerp(to,a),F.MILK,4,true)
	Ink.actor(ui,board.role,target,clampf(pitch*0.57,32,49),Color(1,1,1,0.58 if board.role==3 and s.z&4 else 1.0))
	if lift>0.01:
		var mid:=paper.get_center()
		var dx:=lift*107.0
		var upper:=Vector2(mid.x+dx*0.32,paper.position.y+4)
		var lower:=Vector2(mid.x-dx*0.32,paper.end.y-4)
		var offset:=Vector2(dx,0)
		F.cut(ui,[upper-offset,upper,lower,lower-offset],shade.darkened(0.25),true)
		F.cut(ui,[upper,upper+offset,lower+offset,lower],shade.lightened(0.17),true)
		ui.draw_line(upper,lower,F.MILK,2,true)
	ui.draw_set_transform(Vector2.ZERO)
	var foot:String=board.RULES[board.role][lang]
	if solved:
		proof(ui,b,w,cfg)
		foot=t("金印与无提示分别记录。换层不计步。","Gold and hint-free clears are separate. Layer changes are free.","金印とヒントなしは別記録。層移動は無料。")
	elif board.hints in [1,2] or board.tip:
		foot=board.WATCH[board.role][lang] if board.hints==1 else foot
		if not w.row.has("layers"): foot=w.row.hints[board.hints-1][lang]
		if board.hints==2 and board.layer==2: foot=t("站在三道折痕上，按折合抵达另一处折痕。","Fold between striped creases.","折り目の上で折って移動。")
		if board.tip: foot=t("沿金框走下一步。可再次提示。","Follow gold. Ask again for another step.","金枠が次の手。再度ヒントも可能。")
	if not solved: controls(ui,b,w)
	ui.divider()
	Ink.center(ui,Vector2(640,652),foot,21,Ink.PAPER,false,1110)

static func controls(ui,b,w)->void:
	var board=w.board
	var s:Vector3i=board.state
	var lang:=Ui.Lang.language
	var names:={"up":"↑","right":"→","down":"↓","left":"←","undo":t("撤销","Undo","戻す"),"hint":t("提示","Hint","ヒント"),"again":t("重试","Retry","再挑戦"),"swap":t("换层","Swap","交代"),"seam":t("折合","Fold","折る"),"goal":t("目标 · 金印","Aim · Gold","目標 · 金印") if board.gold_target else t("目标 · 出口","Aim · Exit","目標 · 出口"),"fold":t("显形","Reveal","戻る") if board.role==3 and s.z&4 else NAMES[board.role][lang]}
	var par:int=w.row.gold_par if board.gold_target else w.par
	Ink.text(ui,Vector2(617,177),str(board.steps)+t(" 步"," moves"," 手")+"     /     "+t("最短  ","Par  ","最短  ")+str(par),27,F.MILK,true,319)
	for j in board.cast.size():
		var p:=Vector2(990+j*78,166)
		Ink.actor(ui,board.cast[j],p,32)
		if board.held(j): Ink.stamp(ui,"mark",p+Vector2(25,-10),16,Ink.GOLD)
		if j==board.layer:
			ui.draw_line(p+Vector2(-21,22),p+Vector2(21,22),DYE[board.role],4)
			if ui.game.settings.option("contrast"): ui.draw_rect(Rect2(p-Vector2(23,23),Vector2(46,46)),Ink.PAPER,false,2)
	var task:=t("金印可选，抵达出口。","Gold is optional. Reach the exit.","金印は任意。出口へ。")
	if board.layers.size()>1:
		task=t("压住印台后换层，解开下一层的锁。","Hold the seal and swap to unlock the next layer.","印台に乗り、交代して次の鍵を開く。")
		if not board.unlocked(board.layer): task=t("锁未开，先换回前层压住印台。","Locked. Hold the earlier plates first.","前の層で印を押そう。")
		elif board.held(board.layer): task=t("印台已压住，换层继续。","Seal held. Swap to continue.","印を押した。次の層へ。")
		elif board.layer==2: task=t("在三道折痕上折合，连通远处两格。","Fold between two striped creases.","折り目で離れたマスを結ぶ。")
		elif board.layer==board.layers.size()-1: task=t("路已接通，金印可选。","Open. Take optional gold and exit.","開通。金印は任意。")
	if board.gold_target and board.layer==board.layers.size()-1 and board.unlocked(board.layer):
		task=t("金印已收集，抵达出口。","Seal collected. Reach the exit.","金印取得。出口へ。") if s.z&2 else t("先取得金印，出口才会开启。","Collect the gold seal to open the exit.","金印を取ると出口が開く。")
	if board.role==2: task=(t("背面","Back","裏") if s.z&1 else t("正面","Front","表"))+"   /   "+task
	Ink.center(ui,Vector2(889,219),task,20,Ink.MINT,true,600)
	for i in b.controls.size():
		var key:String=b.controls[i]
		var r:=Rect2(Vector2(799,320)+w.View.GRID[key]*Vector2(186,77),Vector2(176,65))
		b.button(ui,r,names[key],i)
		if key==board.tip: ui.draw_rect(r.grow(3),Ink.GOLD,false,3)
	var note:=t("轻触亮点移动，撤销不限次数。","Tap a dot to move. Unlimited undo.","点をタップ移動。何度でも戻せます。")
	if not ui.touch() and not ui.pad: note="WASD   /   "+("F "+names.fold if board.role!=0 else "")+"    Z "+names.undo+"    H "+names.hint+("    Tab "+names.swap if board.layers.size()>1 else "")+("    C "+names.seam if board.layer==2 else "")
	if board.gold_target: note=t("切换至出口目标可取消金印要求","Switch to Exit to skip gold","出口目標で金印は任意")
	if board.hints in [1,2]: note=t("再按提示继续","Hint again","次のヒント")+"    %d / 3"%board.hints
	if board.tip: note=t("下一步   ","Next   ","次の手   ")+names[board.tip]
	if board.failure: note=t("这一步不可用，步数不变。","Unavailable. No move spent.","この手は使えません。")
	elif s.z&2 and not board.tip: note=t("已取得金印","Gold collected","金印取得")
	Ink.center(ui,Vector2(888,576),note,18,Ink.GOLD,true,595)

static func proof(ui,b,w,cfg:ConfigFile)->void:
	var k:=F.phase(ui)
	var r:=Rect2(586,154,610,243)
	F.stock(ui,r,F.MILK,DYE[w.board.role],k,true)
	Ink.text(ui,Vector2(618,209),t("取得金印","Gold seal","金印取得") if w.gold else t("折页完成","Solved","完成"),26,F.DARK,true)
	Ink.text(ui,Vector2(616,293),str(w.value)+t(" 步"," moves"," 手"),55,F.DARK,true)
	var par:int=w.row.gold_par if w.gold and w.row.has("gold_par") else w.par
	var record:String="gold_best" if w.gold else "best"
	Ink.text(ui,Vector2(618,356),t("最短","Par","最短")+" %d    /    "%par+t("最佳","Best","最高")+" %d    /    "%w.record(cfg,w.row,record)+t("提示","Hints","ヒント")+" %d"%w.board.hints,20,F.DARK,true,540)
	var o:=Vector2(1086,253)
	var sides:int=[4,6,8,5,7,9][w.board.role]
	var angle:=TAU/sides
	for i in sides:
		var v:=Vector2.from_angle(i*angle+0.4*k)*(36+27*k)
		var dye:Color=DYE[w.row.cast[i%w.row.cast.size()]]
		var ridge:Vector2=o+v.rotated(angle*0.56)*(0.71+0.06*(w.board.role%3))
		F.tri(ui,o,o+v,ridge,dye.darkened(0.18))
		F.tri(ui,o,ridge,o+v.rotated(angle),dye.darkened(0.42))
	Ink.stamp(ui,"mark",o,61,F.MILK)
	var labels:=[t("再试一次","Retry","再挑戦"),t("返回题册","Puzzles","問題集"),t("取消收藏","Unpin","解除") if w.record(cfg,w.row,"pin") else t("收藏折页","Pin","お気に入り"),w.View.name_text()]
	for i in 4: b.button(ui,Rect2(587+i%2*313,421+floori(i/2.0)*84,295,71),labels[i],i)

static func cell_fold(ui,box:Rect2,role:int,c:Color,pos:Vector2i)->void:
	var p:=box.position
	var q:=box.end
	var r:=Vector2(q.x,p.y)
	var l:=Vector2(p.x,q.y)
	var mid:=box.get_center()
	var tint:=Color(c,0.18)
	match role:
		0:
			F.tri(ui,p,r,q,tint)
			for i in 2:
				var u:=p+Vector2(5,8+i*5)
				ui.draw_line(u,u+Vector2(13-i*5,0),Color(c,0.75),2)
		1:
			F.tri(ui,p,l,mid,tint)
			F.tri(ui,mid,r,q,Color(c,0.11))
			F.tri(ui,l,q,mid+Vector2(0,box.size.y*0.31),Color(c,0.3))
		2:
			F.tri(ui,p,r,l if pos.x%2 else q,tint)
			F.tri(ui,l,q,r if pos.x%2 else p,Color(c,0.07))
			ui.draw_line(l+Vector2(4,-6),q-Vector2(4,6),Color(c,0.46),2)
		3:
			var d:=Vector2(box.size.x*0.31,0)
			F.cut(ui,[p+d,r,l+d,l],tint)
			F.tri(ui,p,p+d,l,Color(c,0.09))
		4:
			F.tri(ui,p,r,l,Color(c,0.11))
			F.tri(ui,q,q-Vector2(13,0),q-Vector2(0,13),Color(c,0.63))
		5:
			F.tri(ui,p,l,q,tint)
			ui.draw_arc(r-Vector2(3,-3),13,PI*0.5,PI,12,Color(c,0.54),2,true)
