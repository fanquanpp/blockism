extends RefCounted
const COLORS := [Color("75d8c0"),Color("ffc36e"),Color("ff897d"),Color("88bfff")]
const Records = preload("res://scripts/art/record_press.gd")
const STAMPS := ["dash","jump","timed","spring","knot","memory","mark","chalk","thin","book","speed","stamp","relay","dash","ghost","rope","gravity","trace","spring"]

static func t(zh: String,en: String,ja: String) -> String:
	return [zh,en,ja][Ui.Lang.language]

static func title(page: String) -> String:
	return {
		"studio":t("纸艺工坊","Paper Workshop","紙の工房"),"skills":t("技艺册","Skill Folio","技の手帳"),
		"pairs":t("双纸同行","Duets","二人で歩く"),"puzzles":t("构成折页","Paper Puzzles","紙パズル"),
		"library":t("影子库","Shadow Library","影の記録"),"details":t("个人最佳","Personal Best","自己ベスト"),
		"gifts":t("回响图谱","Echoes","残響図鑑"),"resonance":t("共鸣册","Resonance","共鳴帳"),
		"cabinet":t("纸城档案","City Archive","紙の街の記録")
	}[page]

const Fold = preload("res://scripts/ui/fold_print.gd")

static func reveal(ui,i: int) -> float:
	return Fold.phase(ui,i)

static func card(ui,book,i: int,r: Rect2,color: Color) -> Color:
	var action: String = "xp_"+book.controls[i]
	var pressed:bool = ui.held.values().has(action)
	var focus:bool = i==book.focus or ui.hot==action or pressed
	var k := reveal(ui,i)
	if book.xp.phase in ["studio","skills","pairs"]: ui.draw_set_transform_matrix(Fold.hinge(r,k,i))
	var face := r
	face.position.y += roundf(9*(1-k))+(2 if pressed else 0)
	face.size.y -= roundf(9*(1-k))
	Fold.stock(ui,face,Fold.GOLD if pressed else Fold.MILK if focus else Fold.SLATE,color,k,focus)
	if book.xp.phase=="studio":
		Fold.poster(ui,face,color,k,i,focus)
	if focus:
		Fold.tri(ui,face.position,face.position+Vector2(19,0),face.position+Vector2(0,46),Fold.RED)
	ui.register(r,action)
	return Ink.NIGHT if focus else Ink.PAPER

static func draw(ui,b,cfg: ConfigFile) -> void:
	var xp = b.xp
	var w = xp.workshop
	var page: String = xp.phase
	var pins: Array = xp.library.index_list(cfg,"pins") if page=="library" else []
	if page=="puzzles":
		w.View.Puzzles.catalog(ui,b,cfg)
		return
	if page in ["resonance","links"]:
		b.ResonanceView.draw(ui,b)
		return
	ui.paper_header(title(page),"PAPER CITY    /    "+page.to_upper())
	var foot := ""
	var lang := Ui.Lang.language
	var prev := t("上一页","Previous","前へ")
	var next := t("下一页","Next","次へ")
	match page:
		"studio":
			var summary := [t("练动作  ·  三阶训练","Practice a move","動きを練習  ·  3段階"),t("五分钟  ·  选四折短篇","5 minutes  ·  4 stages","5分なら  ·  四折"),t("和朋友  ·  同屏或联机","With a friend  ·  Local or LAN","友達と  ·  同時・通信"),t("解谜  ·  不限时","Solve puzzles  ·  Untimed","時間を気にせず謎解き")]
			for i in 4:
				var r := Rect2(66+i%2*580,149+floori(i/2.0)*175,562,159)
				var c: Color = Fold.TONERS[i]
				var ink := card(ui,b,i,r,c)
				var at := r.position+Vector2(27,0)
				var count := 0
				var total := 0
				for item in w.CATALOG.data:
					if item.kind==["solo","","pair","board"][i]:
						total += 1
						if w.record(cfg,item,"done")>0: count += 1
				if i==3:
					total+=w.CREASES.data.size()
					for sheet in w.CREASES.data:
						if w.record(cfg,sheet,"done")>0: count+=1
				if i==2:
					total = xp.game.duet.Protocol.ROOMS.data.size()
					count = 0
					for room in xp.game.duet.Protocol.ROOMS.data:
						if w.record(cfg,room,"done")>0: count+=1
				var progress := "%02d  /  %02d"%[count,total] if total else t("四折  /  八折","04  /  08","四折  /  八折")
				Ink.text(ui,at+Vector2(0,36),["I","II","III","IV"][i]+"    —    "+progress,17,ink,true)
				Ink.text(ui,at+Vector2(0,91),title(b.controls[i]),36,ink,true,262)
				Ink.text(ui,at+Vector2(0,132),summary[i],19,ink,false,255)
				Fold.emblem(ui,r.position+Vector2(441,79),i,reveal(ui,i),Fold.MILK)
				ui.draw_set_transform(Vector2.ZERO)
			for i in 3: b.button(ui,Rect2(66+386*i,510,370,70),["今日同路","输入路线码",title("library")][i],4+i)
			foot = [t("选一位角色，练一项技巧。三段分别记时。","Six roles, three tiers. Improve each split.","六人の技を三区間で磨く。"),t("选四折短篇或八折长篇，在途中组合回响。","Choose four or eight stages and combine echoes along the way.","四折か八折を選び、道中で残響を組み合わせる。"),t("三册十八折，支持同屏与局域网合作。","Play on one screen or over LAN.","同じ画面か通信で遊ぶ。"),t("越过裁口、翻到背面、连接两岸。","Jump gaps, flip the sheet and stitch paths.","穴を越え、紙を返し、道をつなぐ。"),"今日同路","输入路线码",title("library")][b.focus]
		"cabinet":
			var names:=["错页册","同行者","机关与地形","背景图鉴","音乐图鉴",title("library"),"悬浮纸城","角色立绘","故事版画"]
			var dyes:=[Fold.CLAY,Fold.GOLD,Fold.SEA,Fold.SKY,Color("d7a3cd"),Fold.GOLD,Fold.SEA,Fold.CLAY,Fold.SKY]
			for i in names.size():
				var box:=Rect2(65+i%3*386,140+floori(i/3.0)*150,371,138)
				var on:bool=b.focus==i or ui.hot=="xp_"+b.controls[i]
				var c:Color=dyes[i]
				var ink:=card(ui,b,i,box,c)
				var pos:=box.position+Vector2(24,0)
				var u:float=0.0 if SettingsManager.reduced_motion else ui.elapsed
				var hub:=pos+Vector2(276,65+3*sin(u*1.4+i))
				var accent: Color = Fold.RED if on else c
				var code: String = ["STORY","CAST","DEVICES","SKY","SOUND","REPLAY","CITY","PORTRAIT","PRINT"][i]
				var tag := pos+Vector2(0,20)
				Fold.cut(ui,[tag,tag+Vector2(42,0),tag+Vector2(34,23),tag+Vector2(0,23)],accent)
				Ink.text(ui,tag+Vector2(7,17),"%02d"%(i+1),14,Fold.MILK if on else Fold.DARK,true,27)
				Ink.text(ui,pos+Vector2(53,37),code,15,Color(ink,0.83),true,150)
				var label := Ui.Lang.text(names[i])
				if i==0 and lang==0: label="错页册 · 纸城长旅"
				var px := 28
				while px>15 and Ui.TITLE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>204: px-=1
				ui.draw_string(Ui.TITLE,pos+Vector2(1,92),label,HORIZONTAL_ALIGNMENT_LEFT,205,px,Color(accent,0.34))
				ui.draw_string(Ui.TITLE,pos+Vector2(0,90),label,HORIZONTAL_ALIGNMENT_LEFT,205,px,ink)
				ui.draw_line(pos+Vector2(0,110),pos+Vector2(184,110),Color(ink,0.23),1)
				Fold.tri(ui,pos+Vector2(0,107),pos+Vector2(51,110),pos+Vector2(0,113),accent)
				if i in [0,2,3,5]:
					preload("res://scripts/art/archive_marks.gd").draw(ui,i,hub,c,u,on)
				elif i==6:
					if not ui.guide.exhibition.cities.has(0): ui.guide.exhibition.cities[0]=preload("res://scripts/art/paper_city.gd").new(0,false)
					ui.guide.exhibition.cities[0].draw(ui,hub+Vector2.DOWN*6,0.37,u,on,1.0)
				elif i==8:
					preload("res://scripts/art/story_print.gd").plate(ui,Rect2(hub-Vector2(59,37),Vector2(118,74)),4)
				elif i==4:
					Records.disc(ui,hub,53,4,u*0.32,c)
				else:
					ui.draw_circle(hub,46,c.darkened(0.24),true,-1,true)
					for j in 4:
						var a:=Vector2.from_angle(j*PI/2+i+u*0.12)
						Fold.tri(ui,hub,hub+a*59,hub+a.orthogonal()*29,Color(ink,0.24))
					for j in 3: Ink.actor(ui,j+3 if i==7 else j,hub+Vector2((j-1)*28,12 if j!=1 else -12),57)
				if b.focus==i: foot=names[i]
		"skills","puzzles":
			var six: bool = page=="skills"
			var count := 6 if six else 3
			if page=="skills":
				var tier: String = [t("基础","Basics","基礎"),t("进阶","Advanced","応用"),t("综合","Mastery","総合")][w.group]
				Ink.center(ui,Vector2(650,82),"0%d   /   03      "%(w.group+1)+tier,24,Ink.GOLD,true,420)
			for i in count:
				var r := Rect2(65+i%3*386,(148 if six else 185)+floori(i/3.0)*165,371,152 if six else 326)
				var key: String = b.controls[i]
				var idx: int = w.lookup(key)
				var tint:Color = [Fold.CLAY,Fold.GOLD,Fold.SKY,Color("be99dc"),Fold.SEA,Color("f29c50")][i] if page=="skills" else COLORS[i%4]
				var ink := card(ui,b,i,r,tint)
				var at := r.position+Vector2(23,0)
				if idx<0:
					var name: String = ["错页册","同行者","机关与地形","背景图鉴","音乐图鉴",title("library")][i] if six else "双人同行"
					Ink.stamp(ui,["paper","jump","atlas","memory","knot","speed"][i],r.get_center()+Vector2(0,-24),51,ink)
					Ink.center(ui,r.get_center()+Vector2(0,40),name,24,ink,true,330)
					if not six: Ink.center(ui,r.get_center()+Vector2(0,97),"LAN   /   2P",18,ink)
					if b.focus==i: foot = name
					continue
				var row: Dictionary = w.CATALOG.data[idx]
				var best: int = w.record(cfg,row)
				var medal: bool = w.record(cfg,row,"gold")>0
				Ink.text(ui,at+Vector2(0,35),"%02d    /    "%(i+1+(6*w.group if six else 0))+(t("技艺","SKILL","技") if six else t("折页","PUZZLE","折り紙")),17,ink,true)
				Ink.text(ui,at+Vector2(0,80),row.title[lang],25,ink,true,178)
				Ink.text(ui,at+Vector2(0,125),t("最佳   ","BEST   ","最高   ")+w.View.score(xp,row,best),18,ink,false,116)
				if medal: Ink.stamp(ui,"mark",at+Vector2(142,29),23,ink if ink==Ink.NIGHT else Ink.GOLD)
				if w.record(cfg,row,"clean"): Ink.text(ui,at+Vector2(121,125),t("零失足","Clean","無落下"),16,ink,false,68)
				if six:
					Fold.technique(ui,r.position+Vector2(279,75),i,w.group,reveal(ui,i),ink==Ink.NIGHT)
					ui.draw_set_transform(Vector2.ZERO)
				else:
					for j in row.cast.size(): Ink.actor(ui,row.cast[j],r.get_center()+Vector2((j-(row.cast.size()-1)*0.5)*92,62),64)
				if b.focus==i: foot = row.task[lang]
			if page=="skills":
				var toggle := t("显示计时","Timer on","時計あり") if w.skill_clock else t("隐藏计时","Timer off","時計なし")
				for i in 3: b.button(ui,Rect2(65+i*386,493,371,79),[prev,toggle,next][i],6+i)
				if b.focus>=6: foot = t("不设时限。隐藏时钟后仍保留个人成绩。","No deadline. Hiding the clock keeps personal records.","制限時間なし。時計を隠しても記録は残ります。")
		"resonance","links":
			return
		"gifts","library":
			var gifts: bool = page=="gifts"
			var start: int = (w.gift_page if gifts else w.shelf)*5
			var size: int = xp.GIFTS.size() if gifts else w.ids.size()
			for i in mini(5,size-start):
				var n: int = start+i
				var r := Rect2(66,145+i*73,1140,65)
				var at := r.position
				if gifts:
					Fold.stock(ui,r,Fold.SLATE,COLORS[i%4],Fold.phase(ui,i))
					Ink.stamp(ui,STAMPS[n],at+Vector2(39,33),36,COLORS[i%4])
					Ink.text(ui,at+Vector2(84,42),xp.GIFTS[n][0],23,Ink.GOLD,true,190)
					Ink.text(ui,at+Vector2(296,40),xp.GIFTS[n][1],20,Ink.PAPER,false,809)
				else:
					var data: Dictionary = xp.library.read(cfg,w.ids[n])
					if not data: continue
					var ink := card(ui,b,i,r,COLORS[i%4])
					var name := record_name(w,data)
					if w.ids[n] in pins: Ink.stamp(ui,"mark",at+Vector2(39,32),25,ink)
					Ink.text(ui,at+Vector2(72,42),name,24,ink,true,385)
					Ink.text(ui,at+Vector2(485,42),data.mode.to_upper()+"   /   "+data.device,18,ink,true,243)
					Ink.text(ui,at+Vector2(770,42),xp.time_text(data.score),23,ink,true)
					Ink.text(ui,at+Vector2(978,42),"10 Hz" if data.get("shadow") or data.get("samples") else "—",18,ink)
			if not size: Ink.center(ui,Vector2(630,310),t("完成一关技艺或八折共鸣，留下第一个影子。","Finish a skill or relay to save a shadow.","技か八折をクリアして影を残そう。"),26,Ink.MUTED,false,990)
			var k: int = b.controls.size()-2
			b.button(ui,Rect2(67,519,298,65),prev,k)
			b.button(ui,Rect2(906,519,298,65),next,k+1)
			Ink.center(ui,Vector2(640,552),"%d   /   %d"%[floori(start/5.0)+1,maxi(1,ceili(size/5.0))],23,Ink.PAPER,true)
			foot = t("回响仅在本局生效。","Echoes last one run.","残響は今回のみ有効。") if gifts else t("最近 20 条路线与最多 50 项收藏。影子仅供对照。","20 recent routes and up to 50 pins. Shadows are visual only.","最近20件とお気に入り50件。影は表示のみ。")
		"details":
			var d: Dictionary = xp.library.read(cfg,w.entry)
			if not d: return
			Ink.text(ui,Vector2(75,187),record_name(w,d),29,Ink.PAPER,true,540)
			Ink.text(ui,Vector2(78,248),xp.time_text(d.score),43,Ink.GOLD,true)
			Ink.text(ui,Vector2(78,300),t("实耗  ","Raw  ","実時間  ")+(xp.time_text(d.raw) if d.raw else "—")+"    /    "+d.device,20,Ink.MUTED)
			Ink.text(ui,Vector2(78,353),gift_names(xp,d.gifts),20,Ink.MINT,true,511)
			var edition := "%08X"%d.edition
			if d.edition!=xp.ghost.edition(d.mode): edition += t("   旧版","   Legacy","   旧版")
			if d.get("guided",false): edition += t("   已用提示","   Hints used","   ヒント使用")
			Ink.text(ui,Vector2(78,389),edition,17,Ink.MUTED,false,494)
			var reasons := {"seal":t("刻印","Seals","印"),"goal":t("目标","Goals","目標"),"chain":t("连跳","Chain","連続"),"circuit":t("合页","Gates","仕掛け"),"fall":t("失足","Falls","落下"),"guard":t("护页","Guard","保護")}
			var lines := PackedStringArray()
			for reason in d.get("adjustments",{}):
				lines.append("%s %+.1fs"%[reasons[reason],-d.adjustments[reason]*0.001])
			for link in d.get("triggers",{}):
				lines.append("%s ×%d"%[b.ResonanceView.BONDS[link][lang],d.triggers[link]])
			for line in ceili(lines.size()/3.0):
				Ink.text(ui,Vector2(78,416+line*24),"    ".join(lines.slice(line*3,line*3+3)),16,Ink.PAPER,false,523)
			split_table(ui,xp,d.legs,d.best,Vector2(634,159))
			b.button(ui,Rect2(72,503,515,74),t("挑战此影子","Replay route","この影に挑戦"),0)
			var pin: bool = w.entry in xp.library.index_list(cfg,"pins")
			b.button(ui,Rect2(618,503,579,74),t("取消收藏","Unpin","解除") if pin else t("收藏路线","Pin route","お気に入り"),1)
			foot = xp.message if xp.message else t("分段依次显示本次成绩与历史最快。","Each row shows the recorded split and its best.","各区間の記録とベスト。")
	ui.divider()
	Ink.center(ui,Vector2(640,653),foot,21,Ink.PAPER,false,1110)

static func record_name(w,data: Dictionary) -> String:
	var n: int = w.lookup(data.item)
	if data.mode in ["mini","album"]: return ("04   /   " if data.mode=="mini" else "08   /   ")+"# %08d"%data.code
	return w.item_at(n).title[Ui.Lang.language] if n>=0 else "# %08d"%data.code

static func gift_names(xp,items: Array) -> String:
	var names := PackedStringArray()
	for id in items: names.append(Ui.Lang.text(xp.GIFTS[id][0]))
	return "   +   ".join(names) if names else "—"

static func split_table(ui,xp,legs: Array,best: Array,at: Vector2) -> void:
	for i in legs.size():
		var p := at+Vector2(0,i*38)
		Fold.leaf(ui,Rect2(p,Vector2(551,34)),Color("252d3a"),Fold.SEA,false)
		Ink.text(ui,p+Vector2(18,25),"%02d"%[i+1],17,Ink.MUTED)
		Ink.text(ui,p+Vector2(106,25),xp.time_text(legs[i]),19,Ink.PAPER,true)
		Ink.text(ui,p+Vector2(345,25),xp.time_text(best[i]) if i<best.size() else "—",19,Ink.MINT,true)
