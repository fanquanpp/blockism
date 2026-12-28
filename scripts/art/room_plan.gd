extends RefCounted
## Project the live section, including moved platforms and latched gates.
const Well = preload("res://scripts/world/wells.gd")
const DARK := Ink.NIGHT
const BONE := Color("eadfc7")
const RUST := Color("b3392b")
const TEAL := Color("186859")
const HAZARDS := ["eye","catch","negative","cinder","veil"]

static func sheet(ui, box: Rect2) -> void:
	var a := box.position
	var b := box.end
	ui.draw_rect(box,BONE)
	ui.draw_colored_polygon(PackedVector2Array([a,Vector2(b.x,a.y),Vector2(a.x,b.y)]),Color("f5ebd5"))
	ui.draw_colored_polygon(PackedVector2Array([Vector2(b.x,a.y),b,Vector2(a.x+box.size.x*0.62,b.y)]),Color("d8cbb3"))
	for i in 28:
		var x := lerpf(a.x,b.x,i/28.0)
		ui.draw_line(Vector2(x,a.y),Vector2(x,b.y),Color(DARK,0.045))
	for i in 15:
		var y := lerpf(a.y,b.y,i/15.0)
		ui.draw_line(Vector2(a.x,y),Vector2(b.x,y),Color(DARK,0.045))
	ui.draw_circle(Vector2(b.x-89,a.y+81),61,Color(RUST,0.15))
	ui.draw_colored_polygon(PackedVector2Array([b,b-Vector2(35,0),b-Vector2(0,35)]),DARK)
	ui.draw_colored_polygon(PackedVector2Array([b-Vector2(35,35),b-Vector2(35,0),b-Vector2(0,35)]),Color("b9a98a"))

static func draw(ui,game: Main) -> void:
	var net := game.wells
	var section := game.section
	var box := Rect2(63-ui.rail_extra,151,1144+ui.rail_extra,431)
	sheet(ui,box)
	var title: String = Well.NAMES[net.district()] if net.inside else section.landmark
	Ink.text(ui,Vector2(box.position.x+24,193),title,25,DARK,true,460)
	var scale := minf((box.size.x-92)/section.length,312.0/section.upper_limit)
	var origin := box.get_center()+Vector2(-section.length*scale/2,section.upper_limit*scale/2+16)
	var leader := game.roster.leader()
	var offset := leader.global_position-section.global_position
	Ink.text(ui,Vector2(box.position.x+24,221),"X  %05.1f    /    Y  %05.1f"%[offset.x,offset.y],16,RUST,true,274)
	var hazards := 0
	var devices := 0
	for k in section.pieces:
		var at := origin+Vector2(k.position.x,-k.position.y)*scale
		var w := maxf(4,k.width*scale)
		var h := maxf(5,k.height*scale)
		var dye := k.dye(DARK)
		if k.kind in CityPiece.SOLID:
			h = minf(h,box.end.y-at.y-5)
			if h<=0:
				continue
			var rect := Rect2(at,Vector2(w,h))
			ui.draw_rect(rect,Color(DARK,0.78 if k.enabled else 0.12))
			ui.draw_rect(Rect2(at,Vector2(w,4)),dye if k.enabled else TEAL)
			if k.kind=="door":
				ui.draw_rect(rect, RUST if k.enabled else TEAL,false,2)
			if k.travel!=Vector2.ZERO:
				var start := origin+Vector2(k.base.x,-k.base.y)*scale+Vector2(w/2,0)
				var span := Vector2(k.travel.x,-k.travel.y)*scale
				Ink.dash(ui,start-span,start+span,TEAL,2)
		if k.kind in HAZARDS and k.enabled:
			hazards+=1
			var center := at+Vector2(w/2+k.sweep_offset()*scale if k.kind=="eye" else w/2,-6)
			ui.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-9),center+Vector2(-9,7),center+Vector2(9,7)]),RUST)
		elif k.kind in CityPiece.INLAYS or k.kind in ["rope","swing","knot","chime"]:
			devices+=1
			ui.draw_rect(Rect2(at+Vector2(0,-7),Vector2(w,7)),DARK)
			ui.draw_rect(Rect2(at+Vector2(1,-6),Vector2(w-2,5)),Ink.MINT if k.lit else k.dye(Ink.GOLD))
		elif k.kind=="mark" and k.enabled:
			Ink.stamp(ui,"mark",at+Vector2(w/2,-10),21,DARK)
	if not net.inside:
		var right := Vector2(origin.x+section.length*scale,origin.y)
		ui.draw_line(right-Vector2(0,28),right,DARK,2)
		ui.draw_colored_polygon(PackedVector2Array([right-Vector2(0,28),right+Vector2(19,-22),right-Vector2(0,16)]),RUST)
	if not game.expedition.active:
		for stop in (range(9) if net.inside else [Well.STREET]):
			var n := net.district()
			if (stop==Well.NEXT and n==17) or (stop==Well.PREV and n==0):
				continue
			var pos := net.landing(n,stop)
			var dot := origin+Vector2(pos.x,-pos.y)*scale-Vector2(0,13)
			ui.draw_circle(dot,12,TEAL if stop==Well.STREET or net.available(n,stop) else DARK)
			if stop<6:
				Ink.center(ui,dot,str(stop+1),14,BONE,true,22)
			else:
				Ink.stamp(ui,"door",dot,17,BONE)
		if not net.window.is_empty():
			var pos := origin+Vector2(net.window_at.x,-net.window_at.y)*scale
			Ink.stamp(ui,"door",pos-Vector2(0,14),25,TEAL)
	for id in game.roster.slots:
		var p := game.roster.member(id)
		if p==null or p.dying:
			continue
		var loc := p.global_position-section.global_position
		var dot := origin+Vector2(loc.x,-loc.y)*scale
		dot = dot.clamp(box.position+Vector2(20,41),box.end-Vector2(20,20))
		if p==game.roster.leader():
			ui.draw_arc(dot,19,0,TAU,32,RUST,3,true)
			ui.draw_colored_polygon(PackedVector2Array([dot+Vector2(-7,-34),dot+Vector2(7,-34),dot+Vector2(0,-23)]),RUST)
		ui.draw_circle(dot,14,DARK)
		Ink.actor(ui,id,dot,21)
	ui.divider()
	Ink.text(ui,Vector2(box.position.x,656),"红圈为当前角色，三角为危险，圆点为通道",19,Ink.PAPER,true,660)
	Ink.text(ui,Vector2(770,656),"机关  %02d    /    危险  %02d"%[devices,hazards],19,Ink.GOLD,true,420,HORIZONTAL_ALIGNMENT_RIGHT)
