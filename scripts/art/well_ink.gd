extends RefCounted
const Art = preload("res://scripts/art/passage_ink.gd")
const Plan = preload("res://scripts/art/room_plan.gd")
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
		var key := "点按" if ui.touch() else ("方向键下" if ui.pad else game.settings.binding("use_port")+" / Enter")
		var label := net.label(n,net.port)
		var enabled := net.window_ready() if net.port==Well.WINDOW else (net.port==Well.STREET or net.available(n,net.port))
		if not enabled:
			label = net.block_reason(n,net.port)
		var show := 1.0 if SettingsManager.reduced_motion else smoothstep(0,0.17,ui.prompt_age)
		var text := key+"   /   "+label
		var px := roundi(19*game.settings.option("text_scale"))
		var width := clampf(Ui.HEAD.get_string_size(Ui.Lang.text(text),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+68,290,v.size.x-160)
		var box := Rect2(x-width/2,v.position.y+86-6*(1-show),width,64 if ui.touch() else 50)
		var tint := Color(Color(Art.STOCK[game.paper.current_act]).lerp(W,0.6) if enabled else DIM,show)
		ui.facet(box,Color(D,0.96),enabled)
		var tip := box.position+Vector2(26,box.size.y*0.5)
		for j in 2:
			var a := tip+Vector2(0,j*10-8)
			ui.draw_colored_polygon([a-Vector2(10,0),a+Vector2(10,0),a+Vector2(0,7)],tint)
		Ink.center(ui,box.get_center()+Vector2(12,0),text,px,tint,true,width-60)
		ui.register(box.grow(7),"passage")
		var stop := net.point(net.port)
		var foot: Vector2 = game.paper.screen(game.section.position+Vector3(stop.x,stop.y,0))
		var unit: float = game.paper.scale_px
		var door := Rect2(foot-Vector2(unit,unit*2.1),Vector2(unit*2,unit*2.32))
		ui.register(door.intersection(v),"portal_"+str(net.port))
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
	return Vector2(132-extra+(n%6 if row%2==0 else 5-n%6)*(119+extra/5),506-142*row)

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
	ui.paper_header("房间总览" if ui.room_view else "井道图","ROOM   PLAN" if ui.room_view else "SHAFT   ATLAS")
	if not game.expedition.active:
		ui.chip(Rect2(825,41,208,65),"井道图" if ui.room_view else "房间总览","shafts" if ui.room_view else "room",true)
	if ui.room_view:
		Plan.draw(ui,game)
		return
	var totals := counts(net)
	for j in 4:
		var x: float = 291-ui.rail_extra+j*(131+ui.rail_extra/4)
		Ink.text(ui,Vector2(x,64),["已到达","近路","侧门","天窗"][j],16,DIM,false,119)
		Ink.text(ui,Vector2(x,96),"%02d / %02d"%[totals[j],[18,17,9,8][j]],21,M if totals[j] else W,true,114)
	var sheet := Rect2(63-ui.rail_extra,151,737+ui.rail_extra,431)
	Plan.sheet(ui,sheet)
	# The route is a single folded strip. Cutouts indicate a missing connection.
	for i in 17:
		var a := node_pos(i,ui.rail_extra)-Vector2(0,13)
		var b := node_pos(i+1,ui.rail_extra)-Vector2(0,13)
		if a.x==b.x:
			var side := -1 if a.x<400 else 1
			var elbow := Vector2(side*59,0)
			var link_color := Plan.TEAL if net.connected(net.latch(i)) else Color("a99e8b")
			ui.draw_line(a,a+elbow,link_color,10)
			ui.draw_line(b,b+elbow,link_color,10)
			a += elbow
			b += elbow
		var mid := (a+b)/2
		var dir := (b-a).normalized()
		var off := dir.orthogonal()*7
		var tint := Plan.TEAL if net.connected(net.latch(i)) else Color("a99e8b")
		ui.draw_line(a,b,tint,9 if a.x==b.x else 14)
		if not net.connected(net.latch(i)):
			ui.draw_line(mid-dir*3,mid+dir*3,Plan.BONE,14)
		ui.draw_colored_polygon(PackedVector2Array([mid+dir*9,mid-dir*3+off,mid-dir*3-off]),Plan.BONE)
	var route := net.link(pick)
	var other: int = route[1] if route[0]==pick else route[0]
	var role: int = route[2]
	var paired := net.connected(net.wing_key(pick)) or (net.visited(pick) and known(net,other))
	for i in 18:
		var pt := node_pos(i,ui.rail_extra)
		var r := Rect2(pt-Vector2(50,49),Vector2(100,98))
		var key := "well_"+str(i)
		var here := i==net.district()
		var seen := known(net,i)
		var active := i==pick
		var paint := Plan.RUST if here else (Plan.TEAL if seen else Color("b7ab93"))
		if active or ui.hot==key:
			var rect := r.grow(5)
			ui.draw_rect(rect,D if active else Color(D,0.12))
			ui.draw_colored_polygon(PackedVector2Array([rect.position,rect.position+Vector2(20,0),rect.position+Vector2(0,20)]),G)
		var tone := W if active else D
		var center := pt-Vector2(0,13)
		var top := center-Vector2(0,31)
		var bottom := center+Vector2(0,26)
		var wing := Vector2(38,0)
		ui.draw_colored_polygon(PackedVector2Array([center-wing,top,center+wing,bottom]),paint)
		ui.draw_colored_polygon(PackedVector2Array([center-wing,top,bottom]),paint.darkened(0.23))
		ui.draw_colored_polygon(PackedVector2Array([center-wing,center+wing,bottom]),Color(D,0.15))
		if here:
			ui.draw_arc(center,28,0,TAU,40,G if active else Plan.RUST,3,true)
		Ink.center(ui,center,"%02d"%(i+1),21,W if seen else D,true,45)
		Ink.center(ui,pt+Vector2(0,26),Well.NAMES[i] if seen else "—",17,tone,true,102)
		for f in 6:
			var lit := net.reached(i*6+f)
			var tint := (M if active else Plan.TEAL) if lit else Color(tone,0.19)
			ui.draw_rect(Rect2(pt.x-41+14*f,pt.y+41,12,5),tint)
		if paired and i==other:
			ui.draw_circle(pt+Vector2(36,-37),14,D)
			Ink.actor(ui,role,pt+Vector2(36,-37),20)
		ui.register(r,key)
	details(ui,game,pick,other,role,paired)
	ui.divider()
	ui.draw_circle(Vector2(66-ui.rail_extra,648),9,Plan.RUST)
	Ink.text(ui,Vector2(82-ui.rail_extra,655),"当前位置",18,W,true,150)
	ui.draw_line(Vector2(248-ui.rail_extra,647),Vector2(284-ui.rail_extra,647),M,5)
	Ink.text(ui,Vector2(296-ui.rail_extra,655),"双向通行",18,W,true,148)
	Ink.text(ui,Vector2(458-ui.rail_extra,655),"每格代表一层，亮格表示已到达",18,DIM,false,480)
	ui.chip(Rect2(981,620,226,61),"定位当前井","locate")
	if not ui.touch() and not ui.pad:
		Ink.center(ui,Vector2(928,116),"Tab",14,DIM)
		Ink.center(ui,Vector2(1094,691),"R",14,DIM)

func details(ui, game: Main, pick: int, other: int, role: int, paired: bool) -> void:
	var net := game.wells
	var seen := known(net,pick)
	ui.facet(Rect2(827,151,380,431),Color("232a36"))
	PrintArt.face(ui,[827,151,1084,151,1024,209,827,209],Color("393747"))
	PrintArt.face(ui,[827,151,912,151,879,209,827,209],Plan.RUST)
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
			var window_open := net.connected(net.window_key(window))
			var target: CitySection = game.street(dest)
			var name := target.landmark if window_open or net.reached(Main.Chapters.data[dest].rank) else "天窗"
			if net.met(window[3]):
				Ink.actor(ui,window[3],Vector2(1036,y-6),21)
			Ink.text(ui,Vector2(1054,y),name,15,M if window_open else DIM,false,101)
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
