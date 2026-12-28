extends RefCounted
## Folded edges are painted below the contact plane, in screen pixels.
const W := Ink.PAPER
const D := Ink.NIGHT

static func deck(g: Node2D, r: Rect2, unit: float, c: Color, opacity: float, solid: bool) -> void:
	var w := r.size.x
	var h := minf(w*0.28,maxf(r.size.y,unit*0.31))
	var lip := h*0.24
	var a := opacity*(1.0 if solid else 0.32)
	g.draw_set_transform(r.position,0)
	PrintArt.face(g,[0,0,w,0,w-h,h,h,h],Color(D.lerp(c,0.44),a))
	var count := clampi(roundi(w/(unit*2.7)),1,8)
	var pitch := w/count
	for i in count:
		var x := pitch*i
		PrintArt.face(g,[x,0,x+pitch,0,x+pitch*0.56,h],Color(c,a*0.86))
		PrintArt.face(g,[x,0,x+pitch*0.56,h,x+pitch*0.31,0],Color(W,a*0.25))
	PrintArt.face(g,[0,0,h*1.55,0,h,h],Color(W.lerp(c,0.43),a))
	PrintArt.face(g,[w,0,w-h,h,w-h*1.55,0],Color(c.darkened(0.33),a))
	if solid:
		g.draw_rect(Rect2(0,0,w,lip),Color(W,opacity))
	else:
		Ink.dash(g,Vector2.ZERO,Vector2(w,0),Color(c,opacity),2.5)
	g.draw_set_transform(Vector2.ZERO,0)

static func jamb(g: Node2D, r: Rect2, c: Color) -> void:
	var w := r.size.x
	var h := r.size.y
	if h<=0:
		return
	var count := clampi(roundi(h/w*0.7),1,10)
	var pitch := h/count
	g.draw_set_transform(r.position,0)
	g.draw_rect(Rect2(0,0,w,h),D.lerp(c,0.26))
	for i in count:
		var y := pitch*i
		var x := w if i%2 else 0.0
		PrintArt.face(g,[x,y,w-x,y+pitch,x,y+pitch],D.lerp(c,0.72))
		PrintArt.face(g,[x,y,w*0.5,y+pitch*0.5,w-x,y],D.lerp(c,0.42))
	g.draw_rect(Rect2(0,0,w*0.12,h),c.lightened(0.25))
	g.draw_rect(Rect2(w*0.82,0,w*0.18,h),Color(D,0.43))
	var foot := minf(w*0.68,h*0.35)
	PrintArt.face(g,[0,h-foot,w,h-foot*0.5,w,h,0,h],c.darkened(0.24))
	PrintArt.face(g,[0,h-foot,w,h,0,h],c)
	g.draw_set_transform(Vector2.ZERO,0)

# A pair of travelling folds. Each has its own perspective and wing beat.
static func wind(g: Node2D, size: Vector2, sun: Vector2, shift: Vector2, t: float, c: Color, quality: int) -> void:
	var scale := size.y/720.0
	g.draw_set_transform(sun,0.13*sin(t*0.18),Vector2.ONE*scale)
	PrintArt.face(g,[0,0,-1120,-542,-1120,-252],Color(c,0.064))
	PrintArt.face(g,[0,0,1050,-227,1050,-395],Color(W,0.038))
	for i in quality:
		var phase := t*(0.84+i*0.22)+i*4.5
		var x := wrapf(size.x*(0.18+0.59*i)+scale*(t*(26+17*i)-shift.x*(10+6*i)),-100,size.x+100)
		var y := size.y*(0.18+0.105*i)+scale*(sin(phase*0.63)*24+shift.y*(4+3*i))
		var wing := 12.0+10*sin(phase*2.7)
		g.draw_set_transform(Vector2(x,y),0.12*cos(phase*0.63),Vector2.ONE*scale*(0.62+i*0.34))
		PrintArt.face(g,[29,0,-22,-wing,-10,3],Color(W,0.43))
		PrintArt.face(g,[29,0,-10,3,-8,12],Color(c,0.68))
		PrintArt.face(g,[29,0,-8,12,-26,wing*0.38],Color(W,0.29))
	g.draw_set_transform(Vector2.ZERO,0)
