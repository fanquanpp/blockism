extends RefCounted
## Keep the overlay's hit regions in the same coordinate system as the HUD.
const PAPER := Ink.PAPER
const DARK := Ink.NIGHT

static func draw(ui) -> void:
	var game: Main = ui.game
	var touch: bool = ui.touch()
	if game.players.is_empty():
		return
	var p := game.roster.leader()
	var v: Rect2 = ui.bounds
	var at := v.position + Vector2(36,34)
	var color := p.def.color.lightened(0.32)
	var split := touch and game.helpers.local_pair()
	if split:
		ui.pair_deck.draw(ui)
		if game.duet.active:
			ui.story_strip.hide()
			ui.hint_strip.hide()
			return
	elif touch:
		ui.deck.draw(ui,false)
	else:
		for i in game.roster.slots.size():
			var id := game.roster.slots[i]
			var mate := game.roster.member(id)
			var geo := Geometries.get_def(id)
			var pos := at + Vector2((i%3)*74,floori(i/3.0)*60)
			ui.deck.Keys.tab(ui,pos+Vector2(28,25),30,geo.color,p==mate,0.96 if not mate.dying else 0.57)
			Ink.actor(ui,geo.index,pos+Vector2(28,25),36,Color(Color.WHITE,0.5 if mate.dying else 1.0))
			if game.helpers.partner==mate or (game.duet.active and p==mate):
				Ink.text(ui,pos+Vector2(49,18),"P1" if (p==mate)!=game.duet.guest else "P2",15,PAPER,true,26)
			elif not ui.pad:
				Ink.text(ui,pos+Vector2(49,18),game.settings.binding("slot"+str(id)),15,PAPER,false,26)
			if p == mate:
				ui.draw_rect(Rect2(pos+Vector2(2,51),Vector2(46,3)),color)
			if not mate.dying and not game.duet.active:
				ui.register(Rect2(pos,Vector2(70,56)),"slot"+str(id))
		var tools := ["pause","help"] if game.duet.active else ["pause","book","atlas","help"]
		for i in tools.size():
			var pos := v.position+Vector2(v.size.x-54-i*70-(14 if i>0 else 0),56)
			ui.deck.Keys.utility(ui,pos,30,tools[i],0.96,ui.hot==tools[i])
			ui.register(Rect2(pos-Vector2(32,32),Vector2(64,64)),tools[i])
			if ui.pad:
				ui.controller.badge(ui,pos+Vector2(0,34),"Start" if i==0 else ui.controller.binding(ui,tools[i]))
		if game.settings.option("notes") and (not ui.pad or game.settings.option("pad_hints")) and (not game.settings.option("auto_hide") or ui.pad_idle<5.2):
			var s := game.settings
			var move := "左摇杆" if ui.pad else s.binding("left")+" "+s.binding("right")
			var jump: String = ui.controller.binding(ui,"jump") if ui.pad else s.binding("jump")
			var skill: String = ui.controller.binding(ui,"skill") if ui.pad else s.binding("skill")
			var label := "%s   移动     %s   %s     %s   %s"%[move,jump,"翻转" if p.index==2 else "跳跃",skill,"静水" if p.index==2 else ui.LABELS[p.index]]
			label += "     "+("RT" if ui.pad else s.binding("sprint"))+"   "+("按住慢走" if s.option("pad_run" if ui.pad else "key_run") else "按住疾跑")
			if game.roster.slots.size()>1 and not game.duet.active:
				label += "     "+ui.controller.binding(ui,"prev")+" / "+ui.controller.binding(ui,"next")+"   长按轮盘" if ui.pad else "     "+s.binding("prev")+" / "+s.binding("next")+" / "+s.binding("alt_next")+"   长按轮盘"
			if game.helpers.local_pair():
				var half := v.size.x*0.5
				Ink.text(ui,Vector2(v.position.x+28,v.end.y-26),"P1   "+label,17,Ink.MINT,true,half-54)
				var other := game.chapter.partner_legend()
				if game.duet.active:
					other = "P2   %s / %s   移动    %s   跳跃    %s   能力    %s   疾跑"%[s.binding("p2_left"),s.binding("p2_right"),s.binding("p2_jump"),s.binding("p2_skill"),s.binding("p2_sprint")]
				if game.helpers.pad2>=0: other = "P2   "+ui.controller.legend(ui,"左摇杆   移动    "+ui.controller.binding(ui,"jump")+"   跳跃    "+ui.controller.binding(ui,"skill")+"   能力")
				Ink.text(ui,Vector2(v.position.x+half+16,v.end.y-26),other,17,Ink.GOLD,true,half-44)
			else:
				Ink.text(ui,Vector2(v.position.x+38,v.end.y-26),ui.controller.legend(ui,label) if ui.pad else label,17,Ink.MUTED,false,v.size.x-80)
	var text_size: float = game.settings.option("text_scale")
	var x := v.get_center().x
	var subtitle: Rect2 = ui.deck.subtitle_area(game.players.size()) if touch else Rect2(x-400,v.end.y-154,800,100)
	if split:
		subtitle = Rect2(x-390,v.end.y-ui.pair_deck.boxes[0].size.y-166,780,100)
	if ui.quick.available(game) and not split: ui.quick.hud(ui)
	if game.session.can_use_port(game):
		game.well_art.hud(ui)
	if game.chapter.dialogue.visible(game):
		ui.story_strip.hide()
		ui.hint_strip.hide()
		game.chapter.dialogue.draw(ui,subtitle)
		return
	var y := subtitle.end.y-2
	var learning: bool = game.settings.option("notes") and ui.encounter.focus!=null and ui.encounter.page>=0
	if game.session.street and game.clock < 4 and game.index in [2,3,9,16,23]:
		var newcomer := game.players[0].def
		var title: String = newcomer.full_name + "   ·   " + ui.LABELS[newcomer.index]
		var opacity := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.32,game.clock)*smoothstep(0,0.4,4-game.clock)
		var label_at := Vector2(x,v.position.y+42-8*(1-opacity))
		var half := minf(185,114*text_size)
		if ui.widgets.has("quick"):
			half = minf(half,maxf(74,ui.widgets.quick.position.x-x-12))
		var h := 20*text_size
		ui.draw_colored_polygon([label_at+Vector2(-half,-h),label_at+Vector2(half+10,-h),label_at+Vector2(half,h),label_at+Vector2(-half-10,h)],Color(DARK,0.94*opacity))
		ui.draw_colored_polygon([label_at+Vector2(-half,-h),label_at+Vector2(-half+9,-h),label_at+Vector2(-half-10,h)],Color(newcomer.color,opacity))
		Ink.center(ui,label_at,title,roundi(20*text_size),Color(newcomer.color.lightened(0.55),opacity),true,2*half-12)
	if game.wells.port<0 and p.speed_buffed and game.city_time-p.wind_start<1.35 and game.settings.option("notes"):
		var age_wind := game.city_time-p.wind_start
		var show := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.16,age_wind)*smoothstep(0,0.24,1.35-age_wind)
		var rail_at := Vector2(x,v.position.y+82+(1-show)*8)
		ui.draw_rect(Rect2(rail_at-Vector2(91,15),Vector2(182,30)),Color(DARK,0.89*show))
		Ink.stamp(ui,"speed",rail_at-Vector2(63,0),20,Color(Ink.BLUE,show))
		Ink.center(ui,rail_at+Vector2(13,0),p.def.name+"  ·  风轨加速",16,Color(Ink.MINT,show),true,132)
	x = subtitle.get_center().x
	var cue := game.captions
	if cue.text.is_empty():
		ui.story_strip.hide()
	else:
		var tint: Color = game.paper.accent if cue.kind==Main.Track.Kind.STORY else (Ink.MINT if cue.kind==Main.Track.Kind.PLACE else Ink.GOLD)
		var box: Rect2 = ui.story_strip.present(cue.text,Vector2(x,y),subtitle.size.x,text_size,tint,cue.alpha(SettingsManager.reduced_motion))
		ui.hint_offset = box.size.y+6
	y -= ui.hint_offset
	if game.duet.active and not game.expedition.workshop.live:
		ui.hint_strip.hide()
		return
	if game.expedition.album.active:
		if game.settings.option("notes"):
			ui.hint_strip.present(game.section.hint,Vector2(x,y),subtitle.size.x,text_size,Ink.MINT,1.0)
		else: ui.hint_strip.hide()
		return
	if game.expedition.workshop.live:
		if game.settings.option("notes") and not game.duet.active:
			ui.hint_strip.present(game.expedition.workshop.solo_instruction(game),Vector2(x,y),subtitle.size.x,text_size,Ink.MINT,1.0)
		else: ui.hint_strip.hide()
		return
	if not game.settings.option("notes") or (game.wells.port>=0 and game.wells.port!=game.wells.STREET):
		ui.hint_strip.hide()
	else:
		var lesson := spring_hint(game)
		var cable: String = ui.cable_hint()
		if cable.is_empty() and lesson.is_empty():
			ui.encounter.draw(ui,v,subtitle,y)
		else:
			learning = false
		var line := game.section.next_instruction(p.position.x) if cable.is_empty() else cable
		if lesson:
			line = lesson
		elif p.index==5 and game.abilities.anchor and game.abilities.anchor.kind=="swing":
			if game.abilities.target(p,true) and not p.is_on_floor():
				line = "跳跃换环   ·   能力松手"
			else:
				line = "向前摆荡，上升时按能力松手。"
		elif p.armed:
			line = "黄已待命，换人跳到它头顶"
		elif p.silence > 0:
			line = "黄正在恢复  ·  %.1f" % p.silence
		if game.index==32 and not game.wells.inside and not game.devices.caught:
			line = "用头顶接住光   ·   %d / 3" % game.devices.lights
		if p.index==2 and game.abilities.nearest(p,["water"],2.4):
			line = "水滴键带同伴一起翻转" if touch else ("按 %s 带同伴一起翻转"%[ui.controller.binding(ui,"skill") if ui.pad else game.settings.binding("skill")])
		var learn := game.chapter.active or game.session.street and game.index in [0,1,2,3,6,9,16,18,23,25,27,32]
		var needed := game.still>2.1 or (game.section.mistakes>0 and game.still>0.4)
		if game.index==32 and not game.wells.inside and game.devices.caught:
			line = ""
		if game.chapter.active and game.chapter.stage==9 and game.chapter.progress==3:
			line = "" if game.section.opened("seat") else "出口已开。沿折好的纸阶向上走，还能多留一个位置。"
		if not learning and line and (needed or (learn and game.clock<7.0) or p.armed or p.silence>0 or (game.index==32 and not game.devices.caught) or line!=game.section.hint):
			ui.hint_strip.present(line,Vector2(x,y),subtitle.size.x,text_size,Ink.MINT,1.0)
		elif not learning:
			ui.hint_strip.hide()

# The first two gates have separate conditions. Follow the actors, including
# a premature switch or a missed landing, without forcing a particular solution.
static func spring_hint(game: Main) -> String:
	if game.index!=2 or game.wells.inside or game.chapter.active or game.expedition.active or game.duet.active:
		return ""
	var red := game.roster.member(0)
	var yellow := game.roster.member(1)
	if not red or not yellow or red.dying or yellow.dying: return ""
	var room := game.section
	if room.opened("boost") and room.opened("A"): return ""
	if red.rider_of==yellow:
		return "红已站稳，再跳一次借力登上高台" if red.is_active else "换红，从黄头顶起跳"
	if yellow.armed:
		if game.helpers.local_pair(): return "红跳到黄头顶，借力弹上高台"
		return "黄已待命，换人跳到它头顶" if yellow.is_active else "红跳到黄头顶，借力弹上高台"
	if yellow.silence>0 and yellow.is_active: return ""
	var pad := room.get_node_or_null("pad_3") as CityPiece
	if not pad: return ""
	if room.opened("boost") and (red.spring_jump or red.position.y>=pad.global_position.y):
		return "让红踩亮高台上的红色踏板"
	if absf(yellow.position.x-pad.midpoint().x)>3.0:
		return "先让黄站到红色踏板下方"
	if game.helpers.local_pair(): return "红跳到黄头顶，借力弹上高台"
	return "黄留在这里，换红跳到黄头顶" if yellow.is_active else "红跳到黄头顶，借力弹上高台"
