extends RefCounted
const Relief=preload("res://scripts/art/fold_relief.gd")
const Print=preload("res://scripts/art/story_print.gd")
const PALETTE=[Color("e1553e"),Color("efb734"),Color("438bbd"),Color("9363ad"),Color("a8a299"),Color("d57b28")]
const Gate=preload("res://scripts/art/fold_gate.gd")
var controls:=preload("res://scripts/ui/expedition/controls.gd").new()
var buttons:Array[Rect2]:
	get:return controls.buttons

func input(ui,b,e:InputEvent) -> bool:
	return controls.input(ui,b,e)

func draw(ui,a,b,foot:Rect2) -> void:
	var r:Rect2=a.body
	var w:=r.size.x
	var h:=r.size.y
	var p:=r.position
	var s:Dictionary=b.run
	var head:Vector2=a.frame.position+Vector2(10,43)
	var label:="平台远征"
	if s:
		label=Ui.Lang.text("%s    %02d / 18     难度 %d     生命 %d / %d     纸币 %d")%[b.ZONES[int(s.room/6.0)],s.room+1,s.rank,b.arena.hp if b.page in ["fight","pause"] else s.hp,b.cap(),s.coins]
	if b.page=="fight":
		var m=b.arena
		label+="     "+("去右下出口" if m.collected and m.enemies.is_empty() else ("取金印   " if not m.collected else "")+"余敌 %d"%m.enemies.size())
		if m.found:label+="   已取信"
		if m.shields:label+="   护封"
		if m.boss:label+="    "+b.BOSS[m.zone]
		elif m.zone==1:label+="    风向 "+("左" if m.wind<0 else "右")
		elif m.zone==2:label+="    "+("红刺" if m.unsafe else ("将起" if m.sealed else "安全"))
	Ink.text(ui,head,label,26,Ink.PAPER,true,w-196)
	if b.page=="fight":
		stage(ui,r,b.arena,b)
		controls.draw(ui,b,foot)
		return
	if b.page=="tree":
		var color:Color=PALETTE[b.branch]
		Ink.text(ui,p+Vector2(6,h*0.09),Ui.Lang.text("小%s    /    双线技能树       可用 %d 点      已学 %d / 48")%[b.COLORS[b.branch],b.meta.points,b.meta.skills.size()],28,Ink.PAPER,true,w)
		for j in 8:
			var idx:int=b.branch*8+j
			var tile:=Rect2(p+Vector2(j%4*w/4,h*(0.18+0.29*floori(j/4.0))),Vector2(w/4-25,h*0.225))
			if j%4:ui.draw_line(tile.position+Vector2(-25,tile.size.y/2),tile.position+Vector2(0,tile.size.y/2),color,5)
			var ink:Color=a.tile(ui,5+j,tile,color)
			if idx==b.node:ui.draw_rect(tile,Ink.GOLD,false,3)
			Ink.center(ui,tile.get_center()-Vector2(0,h*0.045),b.SKILLS[idx][0],25,ink,true,tile.size.x-18)
			Ink.center(ui,tile.get_center()+Vector2(0,h*0.05),"已学会" if b.has(idx) else Ui.Lang.text("%d 点")%(j%4+1),18,ink,false,tile.size.x-15)
		Ink.text(ui,p+Vector2(5,h*0.855),b.SKILLS[b.node][0]+"    /    "+b.SKILLS[b.node][1],25,Ink.PAPER,true,w)
		Ink.text(ui,p+Vector2(5,h*0.97),b.note if b.note else "两行均由左向右学习，所有角色共享。重配退回全部点数。",20,Ink.GOLD,false,w)
		a.bar(ui,[1,2,3,4],foot)
		return
	var title:=Ui.Lang.text("小%s    /    熟练 %d")%[b.COLORS[b.hero],b.mastery(b.hero)]
	var lines:Array=[b.SIGN[b.hero],Ui.Lang.text("远征 18 房    /    当前难度 %d    /    最高 %d")%[b.difficulty,b.meta.ceiling],Ui.Lang.text("可用技能点 %d    /    最高分 %d")%[b.meta.points,b.meta.best],"踩头退敌、取金印，从右下方离开。"]
	var ids:=range(1,a.labels.size())
	match b.page:
		"album":
			var id:int=b.album
			var owner:=floori(id/3.0)
			title="印章册    %02d / 18    ·    "%[b.meta.stamps.size()]+b.BADGES[id]
			lines=[Ui.Lang.text("小%s    /    %s    /    %s")%[b.COLORS[owner],b.BOSS[id%3],"已收藏" if id in b.meta.stamps else "未获得"],"开局回响    "+b.GIFTS[b.GIFT_IDS[id]]+"    "+b.EFFECT[b.GIFT_IDS[id]],["首幕印章","额外四张纸币","额外四张纸币与回响    "+b.GIFTS[b.GIFT_IDS[id-id%3]]][id%3],"当前佩戴    "+(b.BADGES[b.meta.equipped] if b.meta.equipped>=0 else "无")]
		"fork":
			title=Ui.Lang.text("第 %02d 房    /    选择路线")%(s.room+1)
			lines=["沿岸    常规守卫，通关获得三张纸币。","险路    增援与镜像地形，额外四张纸币。","险路熟练度翻倍。每三房可到补给站。","二段跳踩头，按住跳键回弹更高，避开红弹。"]
			if s.room%6==5:
				title="装订试炼    /    "+b.BOSS[int(s.room/6.0)]
				lines=[["越过锯轮，避开三向散射。","追击钟摆，在环形弹幕之间穿行。","留意落墨标记，预判换位与弹幕。"][int(s.room/6.0)],"半血后攻势加快，击败后从右下离开。","首领房无需收集金印。"]
		"reward":
			title=Ui.Lang.text("本局回响   /   技能点 %d   /   已换 %d 次")%[b.meta.points,s.rerolls]
			lines=[]
			for j in 3:lines.append("%d    %s    /    %s"%[j+1,b.GIFTS[b.gift(j)],b.EFFECT[b.gift(j)]])
			lines.append(Ui.Lang.text("休整    /    回复 %d 点生命")%(4+2*int(b.has(33))))
		"shop":
			title=Ui.Lang.text("装订铺    /    %d 张纸币")%s.coins
			lines=[Ui.Lang.text("修补    %d 张    /    回复 %d 点生命")%[5-2*int(b.has(37)),4+2*int(b.has(33))],Ui.Lang.text("限购一份    %d 张    /    %s")%[9-2*int(b.has(37)),b.GIFTS[b.gift(3)]],b.EFFECT[b.gift(3)],"买下回响后直接前往下一房。"]
		"help":
			title="操作与目标"
			lines=[controls.hint(ui),"从上方踩中金边，按住跳键高弹。","手柄沿用跳跃和能力键，开始键暂停。","躲开红弹和尖刺，踩头后可再次空中跳跃。","鼠标左键跳，右键下穿。Esc 暂停。" if not ui.keys_only() else "Esc 暂停。返回营地后从本房起点继续。"]
		"pause":
			title="暂停    /    "+b.SIGN[b.hero]
			lines=["继续保留当前战况，回营后从本房重来。"]
			for k in 3:
				var row:=""
				for j in 4:
					var n:=k*4+j
					if s.gifts[n]:row+=b.GIFTS[n]+" ×%d   "%s.gifts[n]
				if row:lines.append(row)
		"letters":
			title=Ui.Lang.text("纸边来信    %02d / 18    ·    第 %02d 房")%[b.meta.letters.size(),b.leaf+1]
			lines=[ui.teller.lines.letters[b.leaf] if b.leaf in b.meta.letters else "这一封还在路上。","拾取信封并完成该房，首次额外获得一个技能点。","来信不影响出口开启。"]
		"career":
			title=Ui.Lang.text("历练    /    通关 %d 次")%b.meta.wins
			lines=[Ui.Lang.text("累计 %d 房    击破 %d    最高分 %d")%[b.meta.rooms,b.meta.kills,b.meta.best],"每日首房 +2 点，每三房与首领各 +1 点。","每 12 熟练度升一级，最高十级。","三级与八级增生命，五级加宽踩踏，十级强化连踩。",Ui.Lang.text("当前角色    %d / 120    通关解锁更高难度。")%mini(120,b.meta.xp[b.hero])]
		"abandon","refund":
			title="确认放弃本次远征？" if b.page=="abandon" else "退回所有技能点？"
			lines=["清空本局回响与路线，保留历练和技能。" if b.page=="abandon" else "清空技能树并退回全部点数，可重新分配。"]
		"win","loss":
			title="千折成册" if b.page=="win" else "纸页散落"
			lines=["通关额外获得三点技能。" if b.page=="win" else "在营地调整技能或角色，再次出发。"]
	if b.page in ["win","loss"] and ui.game.settings.option("narrator"):
		lines.append(ui.teller.lines.react[5 if b.page=="win" else 4])
	var who:int=floori(b.album/3.0) if b.page=="album" else b.hero
	var width:=minf(w*0.4,h*1.23)
	var art:=Rect2(p,Vector2(width,h))
	ui.draw_rect(art,PALETTE[who])
	var c:=art.get_center()
	ui.draw_colored_polygon([p,Vector2(art.end.x,p.y),Vector2(p.x,art.end.y)],Color(1,1,1,0.18))
	var extent:=minf(width,h)
	match b.page:
		"pause":
			stage(ui,art.grow(-12),b.arena,b)
		"fork":
			var last:=Vector2.ZERO
			for j in 18:
				var x:=j%6 if int(j/6.0)%2==0 else 5-j%6
				var at:=p+Vector2(width*(0.11+0.154*x),h*(0.24+0.24*floori(j/6.0)))
				if j>0:ui.draw_line(last,at,Print.BLACK,3)
				last=at
				ui.draw_circle(at,extent*(0.055 if j%6==5 else 0.034),Print.BLACK)
				ui.draw_circle(at,extent*0.023,Ink.MINT if j<s.room else (Ink.GOLD if j==s.room else Print.PAPER))
				if j==s.room:Ink.actor(ui,who,at-Vector2(0,extent*0.085),extent*0.13)
			Ink.center(ui,p+Vector2(width/2,h*0.91),"种子   %08d"%s.seed,20,Print.BLACK,true,width-24)
		"album":
			for i in 18:
				var at:=p+Vector2(width*(0.18+0.32*(i%3)),h*(0.107+0.157*floori(i/3.0)))
				var box:=Rect2(at-Vector2(width*0.135,h*0.059),Vector2(width*0.27,h*0.118))
				ui.draw_rect(box,Print.PAPER if i in b.meta.stamps else Print.BLACK)
				if i==b.album:ui.draw_rect(box.grow(3),Ink.GOLD,false,4)
				Ink.center(ui,at,b.BADGES[i],19,Print.BLACK if i in b.meta.stamps else Ink.MUTED,true,box.size.x-5)
		"letters":
			for k in 18:
				var loc:=p+Vector2(width*(0.13+0.148*(k%6)),h*(0.25+floori(k/6.0)*0.25))
				if k==b.leaf:ui.draw_circle(loc,26,Ink.GOLD)
				if k in b.meta.letters:Relief.letter(ui,loc,0,false,true)
				else:ui.draw_circle(loc,6,Print.BLACK)
		"career":
			for j in 6:
				var at:=p+Vector2(width*0.12,h*(0.12+j*0.15))
				Ink.actor(ui,j,at,extent*0.11)
				ui.draw_rect(Rect2(at+Vector2(width*0.09,-6),Vector2(width*0.58,12)),Print.BLACK)
				ui.draw_rect(Rect2(at+Vector2(width*0.09,-6),Vector2(width*0.58*minf(1.0,b.meta.xp[j]/120.0),12)),Ink.MINT)
				Ink.center(ui,at+Vector2(width*0.76,0),str(b.mastery(j)),23,Print.BLACK,true,45)
		"reward","shop":
			for j in 3:
				var offset:=Vector2((j-1)*width*0.223,abs(j-1)*h*0.12)
				var card:=Rect2(c+offset-Vector2(width*0.105,h*0.25),Vector2(width*0.21,h*0.50))
				ui.draw_rect(card,Print.PAPER)
				ui.draw_circle(card.get_center()-Vector2(0,h*0.1),extent*0.064,Print.BLACK)
				Ink.center(ui,card.get_center()-Vector2(0,h*0.1),str(j+1),20,Ink.GOLD,true,40)
				var name:String=b.GIFTS[b.gift(j)] if b.page=="reward" else ["修补",b.GIFTS[b.gift(3)],"离开"][j]
				Ink.center(ui,card.get_center()+Vector2(0,h*0.12),name,23,Print.BLACK,true,card.size.x-5)
		_:
			Relief.portrait(ui,who,art,PALETTE[who],0.0 if SettingsManager.reduced_motion else ui.age)
	ui.draw_texture_rect(Print.STOCK,art,false,Color(1,1,1,0.15))
	if b.page=="camp":
		var tag:=Rect2(art.position.x+8,art.end.y-40,art.size.x-16,32)
		ui.draw_rect(tag,Print.BLACK)
		var hint:="Q / E   ·   旋转" if ui.keys_only() else "Q / E   ·   滚轮或滑动旋转"
		if ui.touch(): hint="左右轻扫旋转"
		Ink.center(ui,tag.get_center(),hint,20,Ink.PAPER,false,tag.size.x-12)
	var panel:=Rect2(p+Vector2(width+16,0),Vector2(w-width-16,h))
	Print.sheet(ui,panel,PALETTE[who],28)
	var top:=panel.position+Vector2(30,0)
	Ink.text(ui,top+Vector2(0,h*0.18),title,33,Print.BLACK,true,panel.size.x-50)
	for i in lines.size():Ink.text(ui,top+Vector2(0,h*(0.34+i*0.126)),lines[i],22,Print.BLACK,false,panel.size.x-52)
	Ink.text(ui,top+Vector2(0,h*0.95),b.note,19,Print.VERMILION,true,panel.size.x-52)
	a.bar(ui,ids,foot)

func stage(ui,r:Rect2,m,b) -> void:
	var scale:=minf(r.size.x/1060,r.size.y/400)
	ui.draw_set_transform(r.get_center()-Vector2(530,200)*scale,0,Vector2.ONE*scale)
	var rect:=Rect2(0,0,1060,400)
	var t:float=0 if SettingsManager.reduced_motion else m.time
	var dark:=Color("222938")
	var red:=Color("bc3326")
	var gold:=Color("ffcb56")
	var sky:Color=[Color("efdaba"),Color("bddad9"),Color("d3c8db")][m.zone]
	ui.draw_rect(rect,sky)
	Relief.vista(ui,m,t)
	Relief.letter(ui,m.letter,t,m.found,m.room in b.meta.letters)
	if m.zone==1 and not m.boss:
		for i in 4:
			var origin:=Vector2(161+i*236,29+i%2*32)
			var end:=origin+Vector2(m.wind*0.89,0)
			ui.draw_line(origin,end,Color(dark,0.44),2)
			ui.draw_line(end,end+Vector2(-signf(m.wind)*7,-5),Color(dark,0.44),2)
	for ledge in m.platforms:Relief.ledge(ui,ledge)
	if ui.game.settings.option("narrator") and m.time<m.until and b.page=="fight":
		var line:String=ui.teller.lines[m.voice][m.phrase]
		Ink.center(ui,Vector2(530,378),line,21,Ink.PAPER,true,1000)
	if m.moving:
		var platform:Rect2=m.platforms[m.moving]
		var middle:=platform.get_center()
		ui.draw_line(middle-Vector2(28,0),middle+Vector2(28,0),Ink.MINT,3)
		for side in [-1,1]:ui.draw_line(middle+Vector2(side*28,0),middle+Vector2(side*21,-4),Ink.MINT,3)
	if m.hazard>0:
		for j in 5:
			var at:=Vector2(m.hazard-40+16*j,356)
			ui.draw_colored_polygon([at,at+Vector2(8,-18 if m.unsafe else -6),at+Vector2(16,0)],red if m.unsafe else (gold if m.sealed else Ink.MINT))
	Gate.exit_fold(ui,Vector2(1011,356),1.0 if SettingsManager.reduced_motion and m.door>0 else m.door,t,not m.collected,m.enemies.size())
	if not m.collected:Gate.mark(ui,m.stamp,t)
	for e in m.enemies:
		var c:Vector2=e.pos
		var size:=35 if e.kind>=4 else 19
		if e.cd<=0.52 and e.kind!=0 and e.kind!=2:
			if e.kind==6:
				ui.draw_arc(Vector2(1060-c.x,c.y),36,0,TAU,24,Color(dark,0.75),3)
				for j in range(-2,3):
					var x:=clampf(e.target.x+85*j,20,1040)
					Ink.dash(ui,Vector2(x,0),Vector2(x,356),red)
			elif e.kind==5:ui.draw_arc(c,48,0,TAU,32,red,3)
			else:Ink.dash(ui,c,e.target,red)
		var col:=Color("226e9c") if m.frost>0 else (Print.PAPER if e.blink>0 else red)
		var rim:=35 if e.kind>=4 else 19
		var sole:=c-Vector2(0,rim)
		if e.kind>=4 and ui.relief and ui.relief.role==e.kind+2:
			var side:=135 if e.kind==6 else 124
			if e.kind==5:ui.draw_line(Vector2(530,0),c,Color(dark,0.5),4)
			ui.draw_texture_rect(ui.relief.get_texture(),Rect2(c-Vector2.ONE*side*0.5,Vector2.ONE*side),false,Color.WHITE if m.frost<=0 else Ink.BLUE)
			if e.blink>0:ui.draw_circle(c,19,Color(1,1,1,0.63))
			ui.draw_line(sole-Vector2(34,0),sole+Vector2(34,0),dark,8)
			ui.draw_line(sole-Vector2(32,0),sole+Vector2(32,0),gold,4)
			ui.draw_rect(Rect2(c.x-43,c.y-52,86,6),dark)
			ui.draw_rect(Rect2(c.x-43,c.y-52,86.0*e.hp/e.maxhp,6),col)
			continue
		var sides:int=[4,3,6,5,16,8,9][e.kind]
		var points:=PackedVector2Array()
		for j in sides:
			points.append(c+Vector2.from_angle(j*TAU/sides+PI/4+(t if e.kind>=4 else 0))*(size+7*(j%2)))
		ui.draw_colored_polygon(points,dark)
		match e.kind:
			1:
				var aim:Vector2=c.direction_to(e.target)
				ui.draw_line(c,c+aim*32,dark,11)
			2:
				for side in [-1,1]:ui.draw_colored_polygon([c,c+Vector2(side*29,-16+sin(t*9)*4),c+Vector2(side*20,9)],col)
			3:ui.draw_line(c,c+c.direction_to(e.target)*30,col,6)
			4:
				for n in 12:
					var ray:=Vector2.from_angle(n*PI/6+t*2)
					ui.draw_colored_polygon([c+ray*29,c+ray.rotated(0.31)*50,c+ray.rotated(0.45)*30],dark)
			5:
				ui.draw_line(Vector2(530,0),c,Color(dark,0.5),4)
				ui.draw_arc(c,41,0,TAU,48,dark,4)
			6:
				for side in [-1,1]:
					ui.draw_colored_polygon([c+Vector2(side*18,-20),c+Vector2(side*69,-42),c+Vector2(side*40,25),c],dark)
					ui.draw_line(c,c+Vector2(side*58,-32),gold,3)
		ui.draw_circle(c,size*0.74,col)
		if e.kind==5:
			ui.draw_line(c,c+Vector2.from_angle(t*3)*23,gold,4)
			ui.draw_line(c,c+Vector2.from_angle(t-PI/2)*15,dark,4)
		ui.draw_line(c-Vector2(size*0.47,0),c+Vector2(size*0.47,0),dark,6)
		ui.draw_line(sole-Vector2(rim,0),sole+Vector2(rim,0),dark,7)
		ui.draw_line(sole-Vector2(rim-1,0),sole+Vector2(rim-1,0),gold,4)
		ui.draw_rect(Rect2(c.x-size,c.y-size-11,2*size,5),dark)
		ui.draw_rect(Rect2(c.x-size,c.y-size-11,2.0*size*e.hp/e.maxhp,5),col)
	var player:Vector2=m.p-Vector2(0,22)
	if m.inv>0 or m.shields:ui.draw_arc(player,28,0,TAU,36,Ink.MINT if m.shields else Print.PAPER,4)
	if m.spring>0 and not SettingsManager.reduced_motion:
		ui.draw_colored_polygon([player-Vector2(14,0),player+Vector2(0,minf(63,353-player.y)),player+Vector2(14,0)],Color(dark,0.48))
	if ui.miniature and ui.miniature.role==m.hero:
		ui.draw_circle(player,21,dark)
		ui.draw_texture_rect(ui.miniature.get_texture(),Rect2(player-Vector2(35,35),Vector2(70,70)),false)
	else:
		ui.draw_circle(player,23,dark)
		Ink.actor(ui,m.hero,player,42)
	ui.draw_line(player+Vector2(m.face*16,0),player+Vector2(m.face*30,-7),dark,5)
	if m.has(44) and not m.ground:
		var stop:=356.0
		for ledge in m.platforms:
			if ledge.position.y>m.p.y and m.p.x>=ledge.position.x and m.p.x<=ledge.end.x:stop=minf(stop,ledge.position.y)
		if stop>m.p.y+9:Ink.dash(ui,m.p,Vector2(m.p.x,stop),Color(dark,0.58))
	for s in m.shots:
		ui.draw_circle(s.pos,9,dark)
		ui.draw_circle(s.pos,7,Color("ff4934"))
	for f in m.fx:
		var radius:float=f.size*(1.0-f.t/0.26)
		if not SettingsManager.reduced_motion and rect.encloses(Rect2(f.at-Vector2.ONE*radius,Vector2.ONE*radius*2)):
			ui.draw_arc(f.at,radius,0,TAU,32,Color(dark,3*f.t),3)
	if m.recently_hit>0:ui.draw_rect(rect,red,false,5)
	ui.draw_set_transform(Vector2.ZERO)

