extends RefCounted
const Print=preload("res://scripts/art/story_print.gd")
const Puzzle=preload("res://scripts/ui/puzzle_view.gd")
const Film=preload("res://scripts/art/paper_cinema.gd")
const Realm=preload("res://scripts/journey/thousand_folds.gd")

static func labels(t) -> Array:
	var f=t.realm
	if f.confirm:return ["返回","结束本局","继续"]
	match f.phase:
		"home":return ["返回","标准 · 24 房","短程 · 12 房","临摹 · 不磨损"]
		"room":
			var ability:String=t.SKILLS[f.board.role]
			if f.board.role==3 and f.board.state.z&4:ability="显形"
			return ["存档返回","向上","向右","向下","向左",ability,"撤销","提示","重置 −1","折缝","弃局"]
		"won","lost":return ["返回","重试同种子","新纸册"]
		"event":return ["存档返回","修复三格","换七张余纸","轮换同行"]
		"fork":return ["存档返回","沿街","深印"]
	return ["存档返回","选一","选二","选三","修复 −3" if f.phase=="shop" else "修复三格","重抽 −2","跳过"]

static func draw(ui,a,t,foot:Rect2) -> void:
	var f=t.realm
	var b=f.board
	var r:Rect2=a.body
	var h:=r.size.y
	var w:=r.size.x
	var p:=r.position
	a.button(ui,a.labels.size()-1,Rect2(a.frame.end.x-370,a.frame.position.y,192,64))
	var heading:="千折纸境"
	if f.phase!="home":heading+="   /   "+f.status()
	Ink.text(ui,a.frame.position+Vector2(21,43),heading,28,Ink.PAPER,true,w-382)
	if f.phase in ["home","won","lost","event"] or f.confirm:
		var title:="三次装订，一册远行"
		var lines:=["择路、招募同伴，在步数预算内依次点亮印台。","超出预算会磨损纸厚。纸厚归零，本局结束。","临摹可自由试错。离开时自动保存本局。","最佳成绩    %d"%f.record]
		var ids:=[1,2,3]
		var stage:=13
		if f.confirm:
			title="放下这一册？"
			lines=["结束后将清空本局路线、回响与余纸。","已完成的长旅、忆写和历史成绩仍会保留。"]
			ids=[1,2]
		elif f.phase=="event":
			title=f.TOPICS[f.act]
			lines=[["店主愿意收下两层厚纸，替你裁出七张余纸。","雨水浸透了封面，檐下还有够补三层的干纸。","有人在窗缝里塞了张换班的字条。"][f.act],"修复三格，或消耗两格纸厚换取七张余纸。","也可让领队排到队尾，带走两张余纸。",f.message]
			stage=[7,19,1][f.act]
		elif f.phase!="home":
			title="千折成册" if f.phase=="won" else "纸边已尽"
			ids=[1,2]
			stage=21 if f.phase=="won" else 10
			lines=[Ui.Lang.text("种子 %d    /    收录 %d 房")%[f.state.seed,f.depth],"金印 %d    /    总分 %d"%[f.state.stars,f.state.score],"临摹成绩不计入最佳。" if f.state.calm else "历史最佳    %d"%f.record]
		var width:=minf(w*0.44,h*1.52)
		Film.draw(ui,Rect2(p.x,r.get_center().y-width/3.2,width,width/1.6),stage,t.clock)
		var side:=Rect2(p+Vector2(width+26,0),Vector2(w-width-26,h))
		Print.sheet(ui,side,Print.VERMILION,30)
		Ink.text(ui,side.position+Vector2(30,h*0.2),title,34,Print.BLACK,true,side.size.x-64)
		for i in lines.size():Ink.text(ui,side.position+Vector2(30,h*(0.39+i*0.145)),lines[i],22,Print.BLACK,false,side.size.x-64)
		a.bar(ui,ids,foot)
		return
	if f.phase=="room":
		var size:=minf(h,w*0.4)
		t.view.grid(ui,Rect2(p,Vector2.ONE*size),b)
		var area:=Rect2(p+Vector2(size+24,0),Vector2(w-size-24,h))
		var span:=area.size.x-56
		Print.sheet(ui,area,Print.OCHRE,30)
		var at:=area.position+Vector2(26,0)
		var title:String=f.TRIAL[f.act] if f.trial else f.active_room.title
		Ink.text(ui,at+Vector2(0,h*0.13),Ui.Lang.text("%s    /    第 %d 层 · 共 %d 层")%[title,b.layer+1,b.layers.size()],26,Print.BLACK,true,span)
		Ink.text(ui,at+Vector2(0,h*0.26),Ui.Lang.text("步数 %d / %d    ·    免费提示 %d    ·    %s")%[f.state.spent,f.allowed,maxi(0,f.power()-f.state.tips),"末层必须取金印" if b.gold_target else "金印可选"],21,Print.COBALT,true,span)
		Ink.text(ui,at+Vector2(0,h*0.4),b.RULES[b.role][Ui.Lang.language],23,Print.BLACK,true,span)
		var tip:="空心方框为印台。两道折缝可互通。"
		if f.trial:tip=["第二次撤销起，本房额外磨损一格。","走完三层，在最后一层带回金印。","带回末层金印，每次付费提示多磨损一格。"][f.act]
		Ink.text(ui,at+Vector2(0,h*0.53),tip,20,Print.BLACK,false,span)
		Ink.text(ui,at+Vector2(0,h*0.68),f.message if f.message else "重置消耗一格纸厚，提示用完后每次需一张余纸。",20,Print.VERMILION,true,span)
		a.bar(ui,[6,7,8,10],Rect2(at.x,area.end.y-h*0.23,span,h*0.18))
		a.bar(ui,[4,1,3,2,5,9] if b.marks[b.layer].has("@") else [4,1,3,2,5],foot)
		return
	var fork:bool=f.phase=="fork"
	var count:=2 if fork else 3
	var title:String={"fork":("装订试炼  ·  "+f.TRIAL[f.act] if f.trial else "选择下一个落点"),"draft":"回响   /   同名升级，最高三级","shop":"招募   /   四张余纸，满员时替换领队","seal":"装订印   /   遗物本局生效"}[f.phase]
	Ink.text(ui,p+Vector2(0,29),title,24,Ink.PAPER,true,w*0.56)
	Ink.text(ui,p+Vector2(w*0.58,29),f.message if f.message else "路线种子   %d"%f.state.seed,19,Ink.GOLD,false,w*0.41)
	var pitch:float=(w+15)/count
	for j in count:
		var tile:=Rect2(p+Vector2(j*pitch,h*0.14),Vector2(pitch-15,h*0.63))
		var col:Color=a.tile(ui,j+1,tile,[Ink.GOLD,Ink.MINT,Ink.BLUE][j])
		var top:=tile.position+Vector2(22,0)
		var tw:=tile.size.x-44
		var th:=tile.size.y
		var info:=""
		var desc:=""
		var name:=""
		if fork:
			var row:Dictionary=f.preview[j]
			name=("沿街    " if j==0 else "深印    ")+row.title
			info="同行每人多给两步" if j==0 else "额外三张余纸，预算更紧"
			desc="依次接力    "
			for who in row.cast:desc+=f.NAMES[who]+"   "
			Puzzle.miniature(ui,row,tile.end-Vector2(144,th*0.68),0.86,ui.focus==j+1)
			tw-=127
		else:
			var n:int=f.offers[j]
			info="候选   %02d"%(j+1)
			if n<0:
				name="余纸 × 3"
			elif f.phase=="shop":
				name=("小" if Ui.Lang.language==0 else "")+f.NAMES[n]
				desc=["红黄同队，预算内过关多得两张余纸","红黄同队，预算内过关多得两张余纸","蓝紫同队，每房多一次免费提示","蓝紫同队，每房多一次免费提示","白橙同队，金印修复一格","白橙同队，金印修复一格"][n]
				Ink.actor(ui,n,tile.end-Vector2(55,th*0.49),45)
			elif f.phase=="seal":
				name=f.RELICS[n]
				desc=f.POWERS[n]
			else:
				name=f.ECHO[n]+"   +%d"%(f.level(n)+1)
				desc=f.DETAILS[n]
		Ink.text(ui,top+Vector2(0,th*0.24),info,19,col,false,tw)
		Ink.text(ui,top+Vector2(0,th*0.54),name,28,col,true,tw)
		Ink.text(ui,top+Vector2(0,th*0.83),desc,19,col,false,tw)
	var build:="已装订   "
	for i in 6:
		if f.level(i)>0:build+=f.ECHO[i]+str(f.level(i))+"  "
	for n in f.state.relics:build+=f.RELICS[n]+"  "
	Ink.text(ui,p+Vector2(0,h*0.94),build,20,Ink.PAPER,true,w)
	if fork:
		Ink.center(ui,foot.get_center(),"选择一张纸进入。超出预算的每一步都会磨损纸厚。",21,Ink.MUTED,false,w)
	else:a.bar(ui,[4,5,6],foot)

