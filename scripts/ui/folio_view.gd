extends RefCounted
const COLORS := [Color("75d8c0"),Color("ffc36e"),Color("ff897d"),Color("88bfff")]
const View=preload("res://scripts/ui/overview.gd")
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
	if book.xp.phase in ["skills","pairs"]: ui.draw_set_transform_matrix(Fold.hinge(r,k,i))
	var face := r
	face.position.y += roundf(9*(1-k))+(2 if pressed else 0)
	face.size.y -= roundf(9*(1-k))
	Fold.stock(ui,face,Fold.GOLD if pressed else Fold.MILK if focus else Fold.SLATE,color,k,focus)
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
	if page in ["studio","cabinet"]:
		View.hub(ui,b)
		return
	if page=="skills":
		skills(ui,b,cfg)
		return
	ui.paper_header(title(page),"PAPER CITY    /    "+page.to_upper())
	var foot := ""
	var lang := Ui.Lang.language
	var prev := t("上一页","Previous","前へ")
	var next := t("下一页","Next","次へ")
	match page:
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

static func skills(ui,b,cfg:ConfigFile) -> void:
	var w=b.xp.workshop
	var lang:=Ui.Lang.language
	var t0:float=0.0 if SettingsManager.reduced_motion else ui.elapsed
	var tier:String=[t("基础","Basics","基礎"),t("进阶","Advanced","応用"),t("综合","Mastery","総合")][w.group]
	View.header(ui,title("skills")+"   /   "+tier,"SKILL  0%d"%(w.group+1),b.focus,t0)
	var toggle:=t("显示计时","Timer on","時計あり") if w.skill_clock else t("隐藏计时","Timer off","時計なし")
	var names:=["上一页",toggle,"下一页"]
	for i in 3: b.button(ui,Rect2(528+i*192,33,186,65),names[i],6+i)
	var hint:=t("隐藏计时仍保留成绩。","Hiding the timer keeps your records.","時計を隠しても記録は残ります。")
	var label:String=names[b.focus-6] if b.focus>=6 else ""
	for i in 6:
		var row:Dictionary=w.CATALOG.data[w.lookup(b.controls[i])]
		var best:int=w.record(cfg,row)
		var text:String=row.title[lang]
		if best>0: text+="   "+w.View.score(b.xp,row,best)
		if i==b.focus:
			hint=row.task[lang]
			label=row.title[lang]
		var p:=View.tag(ui,i,text,"xp_"+b.controls[i],i==b.focus,Color(View.City.COLORS[i]).lightened(0.28),t0)
		ui.draw_set_transform(p-Vector2(0,6),0,Vector2.ONE*1.22)
		Fold.technique(ui,Vector2.ZERO,i,w.group,0.69+0.31*cos(t0*1.7+i),false)
		ui.draw_set_transform(Vector2.ZERO)
		if w.record(cfg,row,"gold"): Ink.stamp(ui,"mark",p+Vector2(108,-45),28,Ink.GOLD)
		if w.record(cfg,row,"clean"): Ink.stamp(ui,"stamp",p+Vector2(108,-12),25,Ink.MINT)
	View.foot(ui,hint,label,"overview_open",Ink.GOLD)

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
