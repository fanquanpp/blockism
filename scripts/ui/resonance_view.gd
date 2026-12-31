extends RefCounted
const Fold = preload("res://scripts/ui/fold_print.gd")
const Effects = preload("res://scripts/journey/run_effects.gd")
const DYES := [Color("7ee4c8"),Color("ffca76"),Color("91bbff"),Color("ff9077")]
const LABELS := [["起稿","Sketch","下描き"],["套印","Register","重ね刷り"],["折叠","Fold","折る"],["装订","Bind","製本"]]
const BONDS := [
	["余迹弹台","Spring trail","弾む軌跡","同伴从红的冲刺纸带起跳，起跳速度提高 25%。","Jump 25% faster from Red’s trail.","赤の軌跡から跳ぶと初速が25%上がる。"],
	["留桥十秒","Lasting bridge","長い橋","橙松手后，线桥保留 10 秒。","Released lines last ten seconds.","橙が離した橋が10秒残る。"],
	["借震起飞","Shock launch","反動跳び","黄反弹时，附近站稳的红获得更强的上升力。","Yellow launches nearby grounded Red higher.","黄の反動で近くの赤が高く跳ぶ。"],
	["二次反折","Double reversal","再反転","蓝离地后可额外翻转两次。","Blue gets two midair flips per landing.","青が空中で二度反転できる。"],
	["墨阶延展","Ink steps","長い墨跡","紫隐没时留下的落脚点延长到 5 秒。","Violet’s steps stay solid for five seconds.","紫の足場が5秒残る。"],
	["空中续接","Air reset","空中再加速","红用掉冲刺后，空中再跳可补回一次冲刺。","An air jump restores Red’s spent dash.","空中ジャンプで赤のダッシュを回復。"]
]
static func t(zh: String,en: String,ja: String) -> String:
	return [zh,en,ja][Ui.Lang.language]

static func pair_name(xp,n: int) -> String:
	var pair: Array = Effects.PAIRS[n]
	return Ui.Lang.text(xp.GIFTS[pair[0]][0])+"  +  "+Ui.Lang.text(xp.GIFTS[pair[1]][0])

static func draw(ui,b) -> void:
	var xp = b.xp
	var title := t("共鸣册","Resonance","共鳴帳")
	if xp.phase=="links": title = t("回响联动","Echo pairs","残響の連携")
	if xp.phase=="draft": title = t("挑选回响","Choose an echo","残響を選ぶ")
	if xp.phase=="result": title = t("装订完成","Bound edition","製本完了")
	ui.paper_header(title,"PAPER CITY    /    "+xp.phase.to_upper())
	var foot := ""
	match xp.phase:
		"resonance": foot = preview(ui,b)
		"links": foot = links(ui,b)
		"draft": foot = draft(ui,b)
		"result": foot = result(ui,b)
	ui.divider()
	Ink.center(ui,Vector2(640,654),foot,21,Ink.PAPER,false,1120)

static func preview(ui,b) -> String:
	var xp = b.xp
	var a = xp.album
	var plan: Array = a.sequence(a.seed_code,a.compact)
	var lang := Ui.Lang.language
	Ink.center(ui,Vector2(685,76),("# %08d    /    "%a.seed_code)+("B" if a.seed_code&1 else "A")+"    /    %02d"%plan.size(),20,Ink.MINT,true,224)
	for i in 4:
		var r := Rect2(66+288*i,155,282,249)
		var k := Fold.phase(ui,i)
		var dye: Color = DYES[i]
		var edge := r.position+Vector2(0,11*(1-k))
		var w := r.size.x*(0.82+0.18*k)
		Fold.stock(ui,Rect2(edge,Vector2(w,r.size.y-11*(1-k))),Fold.SLATE if i%2 else Color("202935"),dye,k)
		ui.draw_rect(Rect2(edge,Vector2(w,5)),dye)
		ui.draw_dashed_line(edge+Vector2(w-7,13),edge+Vector2(w-7,225),Color(dye,0.36),1,5)
		Ink.text(ui,edge+Vector2(20,41),"0%d    /    "%(i+1)+LABELS[i][lang],21,dye,true,231)
		var n := 1 if a.compact else 2
		for j in n:
			var idx := i*n+j
			var data: Dictionary = a.BOOK.data[plan[idx]]
			var at := edge+Vector2(20,84+91*j+(30 if a.compact else 0))
			Ink.text(ui,at,data.title[lang],22,Ink.PAPER,true,227)
			for role in data.cast.size(): Ink.actor(ui,data.cast[role],at+Vector2(13+34*role,32),24)
			Ink.text(ui,at+Vector2(192,39),"%02d"%[idx+1],18,Ink.MUTED)
	var labels := [t("开始","Start","開始"),t("切换八折","Use 8 stages","八折に切替") if a.compact else t("切换四折","Use 4 stages","四折に切替"),t("切换分路","Switch path","分岐を変更"),t("重新编排","Shuffle","再編成"),t("六组联动","Echo pairs","連携"),t("回响图谱","Echoes","残響図鑑"),t("影子库","Shadows","影の記録"),"输入路线码"]
	for i in 8: b.button(ui,Rect2(66+288*(i%4),425+83*floori(i/4.0),278,70),labels[i],i)
	b.button(ui,Rect2(814,41,216,65),t("千折纸境","Long run · ZH","千折・中国語"),8)
	if b.focus==8:return t("三幕长局   ·   择路、招募与装订   ·   自动续存","Choose routes, recruit allies and bind a book. Chinese text.","道選び・仲間集め・製本。中国語版。")
	if b.focus==2:
		var other: Array = a.sequence(a.seed_code^1,a.compact)
		var idx := 2 if a.compact else 5
		return t("分路    ","Fork    ","分岐    ")+a.BOOK.data[plan[idx]].title[lang]+"    ↔    "+a.BOOK.data[other[idx]].title[lang]
	if b.focus>=4: return [t("两枚回响同时生效时，解锁额外能力。","Two matching echoes unlock a new ability.","二つの残響で連携が発動。"),t("查看全部 19 种回响。","Inspect all 19 echoes.","19種類の残響を見る。"),t("分段最佳、构筑与个人影子。","Best splits, builds and personal shadows.","区間ベスト、構成と影。"),t("按当前局长预览八位码。旧路线码仍在工坊首页。","Preview a code for this length. Classic codes are in the workshop.","現在の長さで確認。従来のコードは工房へ。")][b.focus-4]
	return t("短局四折    ·    起步和第二折后选牌    ·    可跳过","4 stages   /   Pick before starting and after stage 2, or skip.","四折   /   最初と第2区間後に選択。スキップ可。") if a.compact else t("标准八折    ·    第 2、4、6 折后选牌    ·    可跳过","8 stages   /   Choose after stages 2, 4 and 6, or skip.","八折   /   第2・4・6区間後に選択。スキップ可。")

static func links(ui,b) -> String:
	var xp = b.xp
	var lang := Ui.Lang.language
	for i in 3:
		var n: int = xp.workshop.link_page*3+i
		var r := Rect2(67,154+i*116,1140,103)
		var at := r.position
		Fold.stock(ui,r,Fold.SLATE,DYES[i],Fold.phase(ui,i))
		var k := Fold.phase(ui,i)
		ui.draw_line(at+Vector2(49,52),at+Vector2(49+76*k,52),DYES[i],2)
		for j in 2:
			var pos := at+Vector2(49+76*j,52)
			ui.draw_circle(pos,30,Ink.NIGHT)
			Ink.stamp(ui,xp.workshop.View.Folio.STAMPS[Effects.PAIRS[n][j]],pos,32,DYES[i])
		Ink.text(ui,at+Vector2(184,43),BONDS[n][lang],24,DYES[i],true,265)
		Ink.text(ui,at+Vector2(184,78),pair_name(xp,n),17,Ink.PAPER,false,260)
		Ink.text(ui,at+Vector2(459,60),BONDS[n][lang+3],21,Ink.PAPER,false,655)
	b.button(ui,Rect2(68,518,325,66),t("上一页","Previous","前へ"),0)
	b.button(ui,Rect2(883,518,325,66),t("下一页","Next","次へ"),1)
	Ink.center(ui,Vector2(640,549),"%d  /  2"%(xp.workshop.link_page+1),23,Ink.MINT,true)
	return t("联动仅在共鸣册四折与八折生效。","Echo pairs apply to 4- and 8-stage editions only.","連携は共鳴帳の四折と八折でのみ有効。")

static func draft(ui,b) -> String:
	var xp = b.xp
	var a = xp.album
	var lang := Ui.Lang.language
	var first: int = 0 if a.opening else xp.cursor+1
	for i in 2:
		var data: Dictionary = a.BOOK.data[xp.route[first+i]]
		var at := Vector2(68+579*i,173)
		Ink.text(ui,at,"%02d   "%(first+i+1)+data.title[lang],23,DYES[i],true,319)
		for j in data.cast.size(): Ink.actor(ui,data.cast[j],at+Vector2(359+j*34,-9),23)
		Ink.text(ui,at+Vector2(0,35),data.task[lang],17,Ink.PAPER,false,546)
	var foot := t("可保留原有手感。回响只在本局生效。","Skip to keep the current feel. Echoes last one run.","スキップ可。残響は今回のみ。")
	for i in 3:
		var id: int = xp.picks[i]
		var x := 68+386*i
		var k := Fold.phase(ui,i)
		var box := Rect2(x,230+27*(1-k),368,269-27*(1-k))
		var tint: Color = DYES[i]
		Fold.stock(ui,box,Fold.DARK.lerp(tint,0.17 if i==b.focus else 0.07),tint,k,i==b.focus)
		ui.draw_rect(Rect2(box.position,Vector2(368,4)),tint)
		Ink.stamp(ui,xp.workshop.View.Folio.STAMPS[id],box.position+Vector2(48,46),47,tint)
		var tag := t("独立效果","Solo","単独")
		for n in Effects.PAIRS.size():
			var pair: Array = Effects.PAIRS[n]
			if id not in pair: continue
			var other: int = pair[1-pair.find(id)]
			var active: bool = other in xp.perks
			if not active and not a.useful(n,xp.route,first): continue
			tag = (t("联动  ","Linked  ","連携  ") if active else "+ ")+Ui.Lang.text(xp.GIFTS[other][0])
			if i==b.focus: foot = (t("选中即生效    ","Activates now    ","即時    ") if active else t("可组合    ","Potential    ","候補    "))+pair_name(xp,n)+"    /    "+BONDS[n][lang+3]
			if active: break
		Ink.text(ui,box.position+Vector2(94,54),tag,18,tint,true,249)
		b.button(ui,Rect2(x+17,314,334,65),xp.GIFTS[id][0],i)
		ui.draw_multiline_string(Ui.BODY,Vector2(x+20,415),Ui.Lang.text(xp.GIFTS[id][1]),HORIZONTAL_ALIGNMENT_LEFT,326,19,3,Ink.PAPER)
	Ink.text(ui,Vector2(75,563),xp.workshop.View.Folio.gift_names(xp,xp.perks),21,Ink.MINT,true,685)
	b.button(ui,Rect2(842,519,363,67),"保留原有手感",3)
	return foot

static func result(ui,b) -> String:
	var xp = b.xp
	var k := Fold.phase(ui)
	var x := 75
	Fold.stock(ui,Rect2(x,155,502,309),Fold.SLATE,Ink.GOLD,k)
	ui.draw_rect(Rect2(x,155,502*k,5),Ink.GOLD)
	Ink.text(ui,Vector2(98,205),"%02d    /    #%08d"%[xp.route.size(),xp.course],21,Ink.MUTED,true)
	Ink.text(ui,Vector2(98,276),xp.time_text(xp.score),52,Ink.GOLD,true)
	Ink.text(ui,Vector2(98,327),t("实耗  ","Raw  ","実時間  ")+xp.time_text(roundi(xp.elapsed*1000))+"    /    %+.2fs"%(-xp.bonus*0.001),20,Ink.PAPER)
	Ink.text(ui,Vector2(98,375),xp.workshop.View.Folio.gift_names(xp,xp.perks),21,Ink.MINT,true,453)
	Ink.text(ui,Vector2(98,429),t("目标  ","Goals  ","目標  ")+"%d / %d"%[xp.goals_met,xp.route.size()]+"     "+t("失误  ","Falls  ","落下  ")+str(xp.falls),19,Ink.PAPER)
	for i in xp.route.size():
		var at := Vector2(610,155+i*(38 if xp.route.size()==8 else 72))
		ui.draw_rect(Rect2(at,Vector2(591,34 if xp.route.size()==8 else 62)),Color("242c39"))
		var y := at.y+(24 if xp.route.size()==8 else 39)
		Ink.text(ui,Vector2(627,y),xp.album.BOOK.data[xp.route[i]].title[Ui.Lang.language],18,Ink.PAPER,true,235)
		Ink.text(ui,Vector2(878,y),xp.time_text(xp.library.legs[i]),18,Ink.PAPER)
		Ink.text(ui,Vector2(1063,y),xp.library.delta(i),18,Ink.MINT,true)
	for i in 4: b.button(ui,Rect2(75+i*287,503,269,75),["再跑一次",t("成绩详情","Details","記録の詳細"),t("重新编排","Plan route","再編成"),"返回标题"][i],i)
	return t("最佳  ","Best  ","最高  ")+xp.time_text(xp.record)+"     /     "+t("右栏为各折实耗及与此前最佳的差值。","Raw splits and difference from previous best.","各区間の実時間と前のベストとの差。")
