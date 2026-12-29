extends RefCounted
## The page is drawn behind solids. Edges always match the gameplay volume.
const STOCK = preload("res://assets/ink/stock.png")
const IVORY := Color("faefd6")
const SLATE := Color("99adce")
const FOG := Color("c2dbd6")

static func cut(g: Node2D, a: Vector2,b: Vector2,c: Vector2,color: Color) -> void:
	g.draw_colored_polygon(PackedVector2Array([a,b,c]),color)

static func draw(g, item: CityPiece, p: Player, origin: Vector2) -> void:
	var u: float = g.scale_px
	var w := item.width*u
	var h := item.height*u
	var top := origin-Vector2(0,h)
	if top.x>g.extent.x or origin.x+w<0 or top.y>g.extent.y or origin.y<0: return
	var fog := item.kind=="veil"
	var near := item.inside(p,0.96)
	var inside := item.inside(p) and not p.dying
	var engaged: bool = inside and (g.game.devices.veiled if fog else p.forced_phase and p.hidden_body())
	var t: float = 0 if g.quiet else g.game.city_time
	var level: int = g.quality
	var dye := FOG if fog else SLATE
	var edge := Ink.MINT if engaged else (Ink.GOLD if near else dye)
	var alpha := 0.46 if g.high else 1.0
	var area := Rect2(top,Vector2(w,h))
	g.draw_rect(area,Color(dye,0.085*alpha))
	if level>0:
		g.draw_texture_rect(STOCK,area,false,Color(IVORY,0.09*alpha))
	if fog:
		# Horizontal paper ribbons. Opposite folds meet on a moving diagonal.
		var rows := 5+level*2
		var pitch := h/rows
		for i in rows:
			var side := 1 if i%2==0 else -1
			var y := top.y+pitch*(i+0.53)
			var crest := 0.48+0.29*sin(t*0.38*side+i*1.94)
			var tip := Vector2(top.x+w*crest,y-pitch*0.35)
			var a := Vector2(top.x,y+pitch*0.16)
			var b := Vector2(top.x+w,y-pitch*0.17)
			var keel := Vector2(top.x+w*(crest+0.13*side),y+pitch*0.4)
			cut(g,a,tip,keel,Color(dye,(0.07 if side==1 else 0.15)*alpha))
			cut(g,keel,tip,b,Color(IVORY,(0.16 if side==1 else 0.06)*alpha))
			g.draw_line(a if side==1 else b,tip,Color(dye,0.32*alpha),1.25,true)
			var phase := fposmod(i*0.371+t*0.075*side,1.0)
			var ray := a.lerp(b,phase)
			var size := minf(w*0.085,u*0.8)*sin(PI*phase)
			g.draw_line(ray-Vector2(size,0),ray+Vector2(size,0),Color(IVORY,0.47*alpha),1.5,true)
	else:
		# Vertical pleats split into diamonds where the body loses solidity.
		var n := clampi(ceili(item.width*1.5),3,14)
		var span := w/n
		for i in n:
			var root := top+Vector2(i*span,0)
			var peak := root+Vector2(span,0)
			var seam := root+Vector2(span*0.5,h*(0.5+0.27*sin(i*1.2+t*0.91)))
			var down := Vector2(0,h)
			cut(g,root,peak,seam,Color(dye,(0.18 if i%2 else 0.08)*alpha))
			cut(g,root+down,peak+down,seam,Color(IVORY,(0.08 if i%2 else 0.2)*alpha))
			g.draw_line(root,seam,Color(IVORY,0.39*alpha),1.1,true)
			g.draw_line(seam,peak+down,Color(IVORY,0.31*alpha),1.1,true)
			if level>0:
				var r := minf(0.1*u,span*0.16)
				cut(g,seam+Vector2.UP*r,seam+Vector2.RIGHT*r,seam+Vector2.DOWN*r,edge)
				cut(g,seam+Vector2.UP*r,seam+Vector2.LEFT*r,seam+Vector2.DOWN*r,edge.darkened(0.4))
	for side in 2:
		var x := top.x+side*w
		var dx := minf(u*0.24,w*0.18)*(1-side*2)
		g.draw_line(Vector2(x,top.y),Vector2(x,origin.y),Color(edge,0.94 if near else 0.5),2.5 if near else 1.3,true)
		for j in 2:
			var a := Vector2(x,top.y+j*h)
			cut(g,a,a+Vector2(dx*1.7,0),a+Vector2(0,dx*(1-side*2)*(1-j*2)*2.1),edge)
		if near:
			var y := clampf(g.screen(p.position).y,top.y+h*0.12,top.y+h*0.88)
			var arrow := Vector2(x,y)
			cut(g,arrow+Vector2(dx,0),arrow+Vector2(0,-8),arrow+Vector2(0,8),edge)
	var badge := top+Vector2(minf(w*0.5,0.74*u),minf(0.5*h,0.74*u))
	badge.y = clampf(badge.y,top.y+minf(h*0.5,maxf(32,108-top.y)),origin.y-minf(32,h*0.5))
	if badge.x<32 and origin.x+w>64: badge.x = minf(origin.x+w-32,64)
	g.signage(badge,item.kind,edge)
	if near:
		g.draw_arc(badge,26,-PI/2,TAU*(1 if engaged else 0.5)-PI/2,36,edge,2.4,true)

static func surface(g, item: CityPiece, at: Vector2, p: Player) -> void:
	var u: float = g.scale_px
	var w := item.width*u
	var t: float = 0 if g.quiet else g.game.city_time
	var on := item.touches(p) and not p.dying
	var dye := Ink.MINT if on else Color("a2d5ed")
	var x := clampf(g.screen(p.position).x-at.x,0,w)
	if item.kind=="water":
		var r := minf(u*0.23,w*0.18)
		for j in 2:
			var a := at+Vector2(w*(0.23+j*0.54),-u*0.12)
			var rad := r*(0.8+0.2*sin(t*2+j))
			g.draw_arc(a,rad,0.15,PI-0.15,14,Color(dye,0.64),1.6,true)
			var peak := a-Vector2(0,rad*(1.0+0.25*cos(t*2+j)))
			cut(g,peak,a-Vector2(rad*0.36,0),a+Vector2(rad*0.36,0),Color(dye,0.76))
	elif item.kind=="speed":
		for j in 3:
			var f := fposmod(t*0.64+j*0.36,1)
			var a := at+Vector2(w*f,-u*(0.1+0.09*j))
			var span := minf(w*0.24,0.5*u)*sin(f*PI)
			g.draw_line(a-Vector2(span,0),a,Color(dye,0.72*sin(f*PI)),2,true)
	elif item.kind=="ice":
		for j in clampi(ceili(item.width),2,10):
			var a := at+Vector2(w*(j+0.5)/clampi(ceili(item.width),2,10),0)
			var r := minf(w*0.14,u*(0.09+0.04*sin(t*1.7+j*2)))
			cut(g,a-Vector2(r,0),a-Vector2(0,r*1.34),a+Vector2(r,0),Color(dye,0.72))
	if on:
		for side in [-1,1]:
			var a := at+Vector2(x,0)
			var end := at+Vector2(clampf(x+side*u*0.74,0,w),0)
			g.draw_line(a,end,IVORY,3.2,true)
