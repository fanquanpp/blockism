extends RefCounted
## All previews and the playable stage share the same stock, seal and exit glyphs.
const Scan=preload("res://scripts/art/scan_ink.gd")
const DARK=Color("242b37")
const SHADOW=Color("111927")
const PAPER=Color("f7edd8")
const SPINE=Color("ba925a")

static func mark(g,p:Vector2,t:float,extent:=1.0) -> void:
	var half:=Vector2(15,21)*extent
	var at:=p+Vector2(0,3*sin(t*3))*extent
	g.draw_colored_polygon([at-Vector2(0,half.y+3),at+Vector2(half.x+3,0),at+Vector2(0,half.y+4),at-Vector2(half.x+3,0)],DARK)
	Scan.seal_print(g,at,half,sin(t*3))

static func exit_fold(g,at:Vector2,opening:float,t:float,need_mark:bool,guards:int) -> void:
	var gap:=smoothstep(0,1,opening)
	var top:=at-Vector2(0,83)
	var accent:=Ink.MINT if gap>0 else Ink.GOLD
	g.draw_colored_polygon([at-Vector2(46,0),top-Vector2(46,0),top-Vector2(14,27),top+Vector2(42,0),at+Vector2(42,0)],SHADOW)
	g.draw_colored_polygon([top-Vector2(46,0),top-Vector2(14,27),top+Vector2(42,0),top],SPINE)
	g.draw_colored_polygon([top-Vector2(46,0),top-Vector2(14,27),top+Vector2(6,0)],PAPER)
	g.draw_rect(Rect2(top-Vector2(31,0),Vector2(62,83)),DARK.lerp(Color("235457"),gap))
	for side in [-1,1]:
		var hinge:=top+Vector2(side*31,0)
		var lip:=hinge+Vector2(side*8,0)
		var rise:=Vector2.DOWN*83
		g.draw_colored_polygon([hinge,lip,lip+rise,hinge+rise],PAPER if side<0 else SPINE)
		var seam:=top+Vector2(side*(0.9+29*gap),0)
		var ridge:Vector2=hinge.lerp(seam,0.54)+Vector2(0,8*gap)
		g.draw_colored_polygon([hinge,ridge,ridge+rise-Vector2(0,9*gap),hinge+rise],Color("64564e") if side==1 else Color("aa866b"))
		g.draw_colored_polygon([ridge,seam,seam+rise,ridge+rise-Vector2(0,9*gap)],Color("8a6550") if side==1 else Color("e3b983"))
		g.draw_line(hinge,seam+rise,Color(PAPER,0.44),1.4)
		g.draw_line(hinge,hinge+rise,accent,2)
	var center:=at-Vector2(0,45)
	if gap<0.5:
		g.draw_rect(Rect2(center-Vector2(31,14),Vector2(62,28)),DARK)
		Ink.stamp(g,"mark" if need_mark else "door",center,24,Ink.GOLD)
		for n in guards:
			var tick:=center+Vector2((n-(guards-1)*0.5)*9,23)
			g.draw_line(tick,tick+Vector2(0,6),SHADOW,5)
	else:
		Ink.stamp(g,"exit",center+Vector2(2*sin(t*3),0),33,Ink.MINT)
		for j in 2:
			var p:=at+Vector2(-56-j*17,-12)
			g.draw_polyline([p-Vector2(5,6),p,p-Vector2(5,-6)],Ink.MINT,3,true)
	g.draw_line(at-Vector2(49,1),at+Vector2(46,-1),accent,4)
