extends RefCounted
const Art = preload("res://scripts/art/passage_ink.gd")
const Well = preload("res://scripts/world/wells.gd")
const D := Ink.NIGHT
const W := Ink.PAPER
const G := Ink.GOLD
const M := Ink.MINT
const DIM := Ink.MUTED

func shaft(g) -> void:
	var game: Main = g.game
	var s: float = g.scale_px
	var zero: Vector2 = g.screen(game.section.position)
	var n := game.wells.hub
	var ink := Color(PrintArt.TINT[n%6])
	# Hanging rails and paper ribs sit behind the playable stair.
	for x in [14.3,19.65,20.35,25.7]:
		var bottom: Vector2 = zero+Vector2.RIGHT*x*s
		g.draw_line(bottom,bottom+Vector2.UP*s*27,Color(D,0.65),s*0.19)
		g.draw_line(bottom,bottom+Vector2.UP*s*27,Color(ink,0.4),1.8)
	# Counterweights run in opposite phases behind the outside rails.
	var phase := 0.0 if g.quiet or g.high or g.quality==0 else sin(game.city_time*0.46+n)
	for side in [-1,1]:
		var pos := zero+Vector2(20+5.7*side,-9.5+7.4*phase*side)*s
		g.draw_set_transform(pos,0,Vector2.ONE*s)
		PrintArt.face(g,[-0.23,-0.76,0,-1,0.23,-0.76,0.23,0.6,0,1,-0.23,0.6],D)
		PrintArt.face(g,[-0.23,-0.76,0,-1,0,1,-0.23,0.6],D.lerp(ink,0.42))
		PrintArt.face(g,[0,-1,0.23,-0.76,0,1],D.lerp(W,0.23))
		g.draw_set_transform(Vector2.ZERO,0)
	for i in 6:
		var mid := zero+Vector2(20,-i*Well.PITCH)*s
		if mid.y < -s or mid.y>g.extent.y+4*s:
			continue
		for dir in [-1,1]:
			var rib := mid+Vector2(5.7*dir,0)*s
			g.draw_set_transform(mid,0,Vector2(dir,1)*s)
			PrintArt.face(g,[0,1.55,5.7,-0.13,5.7,0.62,0,1.86],Color(D,0.82))
			PrintArt.face(g,[0,1.55,5.7,-0.13,4.6,0.65],Color(ink,0.30))
			PrintArt.face(g,[5.7,-0.13,5.7,0.62,4.6,0.65],Color(W,0.20))
			g.draw_set_transform(Vector2.ZERO,0)
			g.draw_circle(rib,s*0.15,D)
			g.draw_circle(rib,s*0.08,ink)
		if i<5:
			var pin := mid-Vector2(0,s*0.86)
			g.draw_polyline(PackedVector2Array([pin+Vector2(-8,3),pin-Vector2(0,5),pin+Vector2(8,3)]),Color(W,0.57),2,true)

func doors(g) -> void:
	var game: Main = g.game
	var net := game.wells
	var n := net.district()
	var s: float = g.scale_px
	var zero: Vector2 = g.screen(game.section.position)
	var t := 0.0 if g.quiet else game.city_time
	if not net.window.is_empty():
		var at := zero+Vector2(net.window_at.x,-net.window_at.y)*s
		if at.x>-80 and at.x<g.extent.x+80 and at.y>-30 and at.y<g.extent.y+2.4*s:
			Art.skylight(g,at,s,t,net.window[3],net.window_ready(),1 if game.index==net.window[0] else -1)
	for stop in (range(9) if net.inside else [Well.STREET]):
		if (stop==Well.NEXT and n==17) or (stop==Well.PREV and n==0):
			continue
		var pos := net.landing(n,stop)
		var base := zero+Vector2(pos.x,-pos.y)*s
		if base.x< -120 or base.x>g.extent.x+120 or base.y<0 or base.y>g.extent.y+3*s:
			continue
		var street: bool = stop==Well.STREET
		var active: bool = net.port==stop
		var open: bool = street or net.available(n,stop)
		var ink := Color(Art.STOCK[g.current_act]).lerp(W,0.55) if open else DIM
		if stop==Well.WEST:
			ink = Geometries.get_def(net.link(n)[2]).color.lightened(0.35)
		elif stop<6 and open and not game.settings.cfg.has_section_key("seen",str(net.floor_id(n,stop))):
			ink = G
		elif stop==Well.PREV and not net.connected(net.latch(n-1)):
			ink = G
		if street:
			Art.well(g,base,s,t,active,g.current_act,g.high)
			continue
		var key := "wing" if stop==Well.WEST else ("shortcut" if stop in [Well.NEXT,Well.PREV] else "well")
		Art.portal(g,base,s,t,ink,key,open,active,net.link(n)[2])
		var label := base-Vector2(0,s*1.98+12)
		g.draw_rect(Rect2(label-Vector2(66,12),Vector2(132,24)),D)
		Ink.center(g,label,net.label(n,stop),15,ink,true,124)
	if net.inside:
		var role: int = net.link(n)[2]
		var badge := zero+Vector2(5.3,-2.6)*s
		g.draw_circle(badge,22,D)
		Ink.actor(g,role,badge,32)

func hud(ui) -> void:
	var game: Main = ui.game
	var net := game.wells
	var n := net.district()
	var v: Rect2 = ui.bounds
	var x := v.get_center().x
	if net.port>=0:
		var key := "点按" if ui.touch() else ("方向键下" if ui.pad else "Enter")
		var label := net.label(n,net.port)
		var enabled := net.window_ready() if net.port==Well.WINDOW else (net.port==Well.STREET or net.available(n,net.port))
		if not enabled:
			label = net.block_reason(n,net.port)
		var show := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.17,ui.prompt_age)
		var text := key+"   /   "+label
		var px := roundi(19*game.settings.option("text_scale"))
		var width := clampf(Ui.HEAD.get_string_size(Ui.Lang.text(text),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+68,290,v.size.x-160)
		var box := Rect2(x-width/2,v.position.y+80-9*(1-show),width,48)
		var tint := Color(Color(Art.STOCK[game.paper.current_act]).lerp(W,0.6) if enabled else DIM,show)
		ui.draw_rect(box,Color(D,0.96*show))
		ui.draw_rect(box,tint,false,1.5)
		PrintArt.face(ui,[box.position.x,box.position.y,box.position.x+19,box.position.y,box.position.x,box.position.y+19],tint)
		Ink.center(ui,box.get_center(),text,px,tint,true,width-32)
		ui.register(box,"passage")
	if net.inside:
		var dx := game.roster.leader().position.x-game.section.position.x
		var text := "%s   /   %02d"%[Well.NAMES[n],n+1]
		if dx>25.5 and net.port<0:
			text = ["风箱  ·  可上升两层","移动梁  ·  等它下来再跳","计时桥  ·  连跳上行"][n%3]
		elif dx<14 and not net.connected(net.wing_key(n)):
			text = net.block_reason(n,Well.WEST)
		Ink.center(ui,Vector2(x,v.position.y+42),text,20,G,true,440)

func node_pos(n: int, extra: float) -> Vector2:
	var row := floori(n/6.0)
	return Vector2(115-extra+(n%6 if row%2==0 else 5-n%6)*(126+extra/5),506-142*row)

func known(net, n: int) -> bool:
	if n==net.district() or net.visited(n):
		return true
	for f in 6:
		if net.reached(n*6+f):
			return true
	return false

func atlas(ui) -> void:
	var game: Main = ui.game
	var net := game.wells
	var pick := net.selected
	ui.paper_header("井道图","SHAFT   ATLAS")
	var totals := counts(net)
	for j in 4:
		var x: float = 326-ui.rail_extra+j*(173+ui.rail_extra/4)
		Ink.text(ui,Vector2(x,81),["已到达","近路","侧门","天窗"][j],17,DIM,false,88)
		Ink.text(ui,Vector2(x+91,81),"%02d / %02d"%[totals[j],[18,17,9,8][j]],17,W,true,74)
	for i in 17:
		var a := node_pos(i,ui.rail_extra)
		var b := node_pos(i+1,ui.rail_extra)
		var mid := (a+b)/2
		var gap := (b-a).normalized()*4
		if net.connected(net.latch(i)):
			ui.draw_line(a,b,M,5)
		else:
			ui.draw_line(a,mid-gap,Color("52596a"),4)
			ui.draw_line(mid+gap,b,Color("52596a"),4)
	var route := net.link(pick)
	var other: int = route[1] if route[0]==pick else route[0]
	var role: int = route[2]
	var paired := net.connected(net.wing_key(pick)) or (net.visited(pick) and known(net,other))
	for i in 18:
		var pt := node_pos(i,ui.rail_extra)
		var r := Rect2(pt-Vector2(52,49),Vector2(104,98))
		var key := "well_"+str(i)
		var here := i==net.district()
		var seen := known(net,i)
		var tone := D if i==pick else (W if seen else Color("818896"))
		var paper := Color("333d4b") if seen else Color("1c212c")
		ui.facet(r,W if i==pick else (Color("454f60") if ui.hot==key else paper),i==pick)
		if here:
			ui.draw_rect(Rect2(r.position,Vector2(6,98)),G)
			ui.draw_colored_polygon(PackedVector2Array([pt+Vector2(-9,-65),pt+Vector2(9,-65),pt+Vector2(0,-54)]),G)
		Ink.center(ui,pt-Vector2(0,21),"%02d"%(i+1),26,tone,true,80)
		Ink.center(ui,pt+Vector2(0,9),Well.NAMES[i] if seen else "—",17,tone,true,90)
		for f in 6:
			var lit := net.reached(i*6+f)
			var tint := (Color("24746c") if i==pick else M) if lit else Color(tone,0.21)
			ui.draw_rect(Rect2(pt.x-41+14*f,pt.y+30,12,5),tint)
		if paired and i==other:
			ui.draw_circle(pt+Vector2(36,-37),14,D)
			Ink.actor(ui,role,pt+Vector2(36,-37),20)
		ui.register(r,key)
	details(ui,game,pick,other,role,paired)
	ui.divider()
	ui.draw_rect(Rect2(63-ui.rail_extra,636,6,24),G)
	Ink.text(ui,Vector2(82-ui.rail_extra,655),"当前位置",18,W,true,150)
	ui.draw_line(Vector2(248-ui.rail_extra,647),Vector2(284-ui.rail_extra,647),M,5)
	Ink.text(ui,Vector2(296-ui.rail_extra,655),"双向通行",18,W,true,148)
	Ink.text(ui,Vector2(458-ui.rail_extra,655),"每格代表一层，亮格表示已到达",18,DIM,false,480)
	ui.chip(Rect2(981,620,226,61),"定位当前井","locate")

func details(ui, game: Main, pick: int, other: int, role: int, paired: bool) -> void:
	var net := game.wells
	var seen := known(net,pick)
	ui.facet(Rect2(827,151,380,431),Color("232a36"))
	var title: String = Well.NAMES[pick] if seen else "未抵达"
	Ink.text(ui,Vector2(849,194),"%02d"%(pick+1),24,G,true)
	Ink.text(ui,Vector2(902,194),title,24,W,true,280)
	for i in 6:
		var f := 5-i
		var id := net.floor_id(pick,f)
		var y := 237+i*41
		var current := game.index==id and not net.inside
		var reached := current or net.reached(pick*6+f)
		var tone := G if current else (W if reached else DIM)
		ui.draw_rect(Rect2(840,y-24,353,38),Color(G,0.12) if current else Color(D,0.4))
		Ink.text(ui,Vector2(853,y),str(f+1)+"F",16,tone,true,34)
		var window := net.find_window(id) if reached else []
		Ink.text(ui,Vector2(899,y),net.floor_name(pick,f) if reached else "—",18,tone,current,246 if window.is_empty() else 119)
		if not window.is_empty():
			var dest := net.other_end(window,id)
			var opened := net.connected(net.window_key(window))
			var target: CitySection = game.city.get_child(dest)
			var name := target.landmark if opened or net.reached(Main.Chapters.data[dest].rank) else "天窗"
			if net.met(window[3]):
				Ink.actor(ui,window[3],Vector2(1036,y-6),21)
			Ink.text(ui,Vector2(1054,y),name,15,M if opened else DIM,false,101)
		if game.settings.cfg.has_section_key("marks",str(id)):
			Ink.stamp(ui,"mark",Vector2(1172,y-6),21,G)
		elif not net.available(pick,f):
			Ink.stamp(ui,"door",Vector2(1172,y-6),21,DIM)
	ui.draw_line(Vector2(847,469),Vector2(1187,469),Color(W,0.15))
	if not seen:
		Ink.center(ui,Vector2(1017,523),"未抵达",18,DIM)
		return
	if net.visited(pick) and net.met(role):
		Ink.actor(ui,role,Vector2(865,500),31)
	else:
		Ink.stamp(ui,"door",Vector2(865,500),26,DIM)
	var opened := net.connected(net.wing_key(pick))
	Ink.text(ui,Vector2(894,508),"侧门  /  "+(Well.NAMES[other] if paired else "—"),19,M if opened else W,true,286)
	var note := "5 层通往前一井，3 层通往后一井"
	if opened:
		note = "双向通行"
	elif net.visited(pick) and net.met(role):
		note = net.block_reason(pick,Well.WEST)
	Ink.text(ui,Vector2(850,551),note,17,DIM,false,334)

func counts(net) -> Array:
	var visits := 0
	var links := 0
	var wings := 0
	for i in 18:
		visits += int(known(net,i))
		if i<17:
			links += int(net.connected(net.latch(i)))
	for route in Well.LINKS:
		wings += int(net.connected(net.wing_key(route[0])))
	var windows := 0
	for row in Well.WINDOWS:
		windows += int(net.connected(net.window_key(row)))
	return [visits,links,wings,windows]
