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

func node_pos(n: int) -> Vector2:
	var row := floori(n/6.0)
	return Vector2(100+(n%6 if row%2==0 else 5-n%6)*132,522-164*row)

func atlas(ui) -> void:
	var game: Main = ui.game
	var net := game.wells
	var pick := net.selected
	ui.draw_rect(Rect2(-800,-800,3000,2400),D)
	Ink.text(ui,Vector2(50,74),"纸城  /  井道图",34,W,true,306)
	Ink.text(ui,Vector2(368,69),"已到达  %02d / 18     ·     近路  %02d / 17     ·     侧门  %02d / 9     ·     天窗  %02d / 8"%counts(net),18,DIM,false,700)
	ui.chip(Rect2(1096,30,136,52),"返回","back")
	for i in 17:
		var a := node_pos(i)
		var b := node_pos(i+1)
		ui.draw_line(a,b,Color("3c4655"),8)
		if net.connected(net.latch(i)):
			ui.draw_line(a,b,M,3,true)
		else:
			Ink.dash(ui,a,b,DIM,1)
	var link := net.link(pick)
	var other: int = link[1] if link[0]==pick else link[0]
	var role: int = link[2]
	var dye := Geometries.get_def(role).color.lightened(0.35)
	var a := node_pos(pick)
	var b := node_pos(other)
	var rail := minf(a.y,b.y)-68
	var cable := PackedVector2Array([a,Vector2(a.x+26,rail),Vector2(b.x-26,rail),b])
	for i in 3:
		if net.connected(net.wing_key(pick)):
			ui.draw_line(cable[i],cable[i+1],dye,3,true)
		else:
			Ink.dash(ui,cable[i],cable[i+1],dye)
	for i in 18:
		var pt := node_pos(i)
		var color := G if i==net.district() else (M if net.visited(i) else DIM)
		ui.draw_circle(pt,27,D)
		ui.draw_arc(pt,23,0,TAU,32,color,2,true)
		if i==pick:
			ui.draw_arc(pt,30,0,TAU,32,W,2,true)
		if i==other:
			Ink.actor(ui,role,pt,29)
		else:
			Ink.center(ui,pt,"%02d"%(i+1),18,color,true,45)
		Ink.center(ui,pt+Vector2(0,49),Well.NAMES[i],18,color,true,114)
		ui.register(Rect2(pt-Vector2(58,34),Vector2(116,106)),"well_"+str(i))
	ui.draw_rect(Rect2(850,112,382,500),Color("222b38"))
	Ink.text(ui,Vector2(880,158),Well.NAMES[pick],26,W,true)
	for i in 6:
		var f := 5-i
		var id := net.floor_id(pick,f)
		var pt := Vector2(880,204+41*i)
		var seen := game.settings.cfg.has_section_key("seen",str(id))
		var color := G if game.index==id and not net.inside else (M if seen else DIM)
		var skylight := net.find_window(id)
		Ink.text(ui,pt,net.label(pick,f),19,color,true,254 if skylight.is_empty() else 148)
		if not skylight.is_empty():
			var dest: CitySection = game.city.get_child(net.other_end(skylight,id))
			var opened := net.connected(net.window_key(skylight))
			Ink.actor(ui,skylight[3],pt+Vector2(165,-6),21)
			Ink.text(ui,pt+Vector2(181,0),dest.landmark,15,M if opened else DIM,false,102)
			if opened:
				ui.draw_line(pt+Vector2(155,9),pt+Vector2(175,9),M,2)
		if game.settings.cfg.has_section_key("marks",str(id)):
			Ink.stamp(ui,"mark",pt+Vector2(300,-6),22,G)
		elif not net.available(pick,f):
			Ink.stamp(ui,"door",pt+Vector2(300,-6),22,DIM)
	Ink.actor(ui,role,Vector2(897,463),31)
	Ink.text(ui,Vector2(930,470),"侧门  /  "+Well.NAMES[other],20,dye,true)
	Ink.text(ui,Vector2(878,511),"双向通行" if net.connected(net.wing_key(pick)) else net.block_reason(pick,Well.WEST),17,W,false,330)
	Ink.text(ui,Vector2(878,555),"5 层通往前一井，3 层通往后一井",17,DIM,false,330)
	Ink.text(ui,Vector2(878,585),"从 5 层打开近路后可双向通行",17,DIM,false,330)
	Ink.text(ui,Vector2(52,620),"楼层旁标出天窗所需同伴和去向，亮线为已开通",17,DIM)
	Ink.text(ui,Vector2(52,655),"金色  当前位置      亮色  已到达      虚线  未打通      色线  侧门",18,W)
	Ink.text(ui,Vector2(52,687),"点按或用方向键查看各井   ·   从分区入口的井口进入井道",17,DIM)

func counts(net) -> Array:
	var visits := 0
	var links := 0
	var wings := 0
	for i in 18:
		visits += int(net.visited(i))
		links += int(net.connected(net.latch(i)))
	for route in Well.LINKS:
		wings += int(net.connected(net.wing_key(route[0])))
	var windows := 0
	for row in Well.WINDOWS:
		windows += int(net.connected(net.window_key(row)))
	return [visits,links,wings,windows]
