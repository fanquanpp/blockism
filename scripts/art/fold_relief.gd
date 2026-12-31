extends RefCounted
const DARK=Color("252939")
const PAPER=Color("fff2d9")
const STOCK=preload("res://assets/ink/stock.png")

static func triangle(g,a:Vector2,b:Vector2,c:Vector2,col:Color) -> void:
	g.draw_colored_polygon([a,b,c],col)

static func fan(g,c:Vector2,r:float,start:float,spread:float,color:Color) -> void:
	for i in 12:
		var a:=c+Vector2.from_angle(start+i*spread/12)*r
		var b:=c+Vector2.from_angle(start+(i+1)*spread/12)*r
		triangle(g,c,a,b,color.lightened(0.18) if i%2 else color.darkened(0.11))
		if i%2:g.draw_line(c,a,Color(PAPER,0.42),1.2)

static func vista(g,m,t:float) -> void:
	var dx:float=0.0 if SettingsManager.reduced_motion else (m.p.x-530)*0.035
	var variant:int=m.room%6
	match m.zone:
		0:
			var sun:=Vector2(843-variant*103-dx,105+variant*12)
			g.draw_circle(sun,91,Color("e79e72"))
			fan(g,sun,83,PI+0.12,2.95,Color("eca77c"))
			for k in 3:
				var origin:=Vector2(58+365*k-dx,320+8*sin(t+k))
				if k==(variant+2)%3:
					beacon(g,origin+Vector2(115,22),t,variant)
					continue
				if k==variant%3:
					var beam:=origin+Vector2(78,-205+variant*12)
					triangle(g,origin,beam,origin+Vector2(110,10),Color("c3a692"))
					g.draw_line(beam-Vector2(94,-42),beam+Vector2(146,-47),Color("ad8979"),9)
					g.draw_line(beam+Vector2(132,-40),origin+Vector2(210,0),Color("ad8979"),2)
					var load_at:=beam+Vector2(131,49+40*sin(t))
					g.draw_line(beam+Vector2(131,-38),load_at,Color("ad8979"),2)
					g.draw_rect(Rect2(load_at-Vector2(27,0),Vector2(54,40)),Color("b78f77"))
					triangle(g,load_at-Vector2(27,0),load_at+Vector2(27,0),load_at+Vector2(27,40),Color("ecc295"))
					continue
				var mast:=origin+Vector2(125,-234+k*42-variant*6)
				var bow:=origin+Vector2(244,0)
				var seam:=origin+Vector2(120,-30)
				triangle(g,origin,mast,seam,Color("c9b599"))
				triangle(g,seam,mast,bow,Color("fff2d7"))
				triangle(g,seam,mast,seam+Vector2(28,-3),Color("e2c8a7"))
				g.draw_line(mast,seam,Color("af8874"),2)
				triangle(g,origin,bow,seam+Vector2(0,68),Color("b98b75"))
				g.draw_line(origin,bow,PAPER,3)
			for i in 4:
				var y:=335+i*6
				g.draw_line(Vector2(0,y),Vector2(1060,y),Color("b4a497"),2)
		1:
			for i in 5:
				var at:=Vector2(105+i*211-dx,88+(i*73+variant*41)%178)
				if i%2==variant%2:
					var arch:=Color("8cb1ba")
					var top:=Vector2(at.x,128+(i*37+variant*17)%90)
					g.draw_arc(top,68,PI,TAU,40,arch,12)
					for side in [-1,1]:
						g.draw_line(top+Vector2(side*68,0),Vector2(top.x+side*68,356),arch,12)
					g.draw_line(top-Vector2(0,68),top+Vector2(0,49+18*sin(t)),Color("698d99"),2)
					fan(g,top+Vector2(0,49+18*sin(t)),37,0,TAU,Color("91b3b6"))
					continue
				var root:=Vector2(at.x,356)
				var tilt:=Vector2(43,-16)
				triangle(g,at-tilt,at+tilt,root,Color("81afb6"))
				triangle(g,at+tilt,root+Vector2(59,0),root,Color("a6c6c7"))
				g.draw_line(at,root,Color(PAPER,0.55),3)
				for j in 4:
					var dir:=Vector2.from_angle(PI*0.5*j+t*(0.26+i*0.07))
					var tip:=at+dir*82
					var crease:=at+dir.rotated(0.53)*56
					triangle(g,at,tip,crease,Color("e7f0de"))
					triangle(g,at,crease,at+dir.rotated(0.77)*42,Color("86adb5"))
				g.draw_circle(at,7,Color("628f9e"))
		2:
			var at:=Vector2(244+(variant*151)%590-dx,170)
			fan(g,at,166,-PI+t*0.09,TAU,Color("b4a2b7"))
			g.draw_circle(at,105,Color("f2d6b5"))
			g.draw_circle(at+Vector2(24,-12),90,Color("c7b6ce"))
			var left_pole:=Vector2(0,61+variant*13)
			var right_pole:=Vector2(1060,173-variant*22)
			g.draw_line(left_pole,right_pole,Color("907f97"),3)
			for k in 2:
				var car:=left_pole.lerp(right_pole,0.12+0.56*k+0.095*sin(t*0.4+variant))
				g.draw_line(car,car+Vector2(0,24),Color("907f97"),3)
				g.draw_rect(Rect2(car+Vector2(-25,24),Vector2(50,28)),Color("927f96"))
				triangle(g,car+Vector2(-25,24),car+Vector2(25,24),car+Vector2(25,52),Color("a899b1"))
			for i in 7:
				var top:=Vector2(30+i*152-dx,164+(i*91+variant*38)%161)
				var right:=top+Vector2(87,28)
				var base:=Vector2(top.x,356)
				triangle(g,top,right,base,Color("988ba6"))
				triangle(g,base,right,base+Vector2(87,0),Color("ae9fb1"))
				g.draw_line(top,right,PAPER,2)
				for j in 3:
					if top.y+43+j*22<350:
						g.draw_line(top+Vector2(15,40+j*22),top+Vector2(34,45+j*22),Color("f6d69f"),4)
	for i in 9:
		var a:=Vector2(22+fposmod(i*161+t*12,998),21+fposmod(53*i+t*8,300))
		var wing:=Vector2.from_angle(t*0.72+i)*7
		triangle(g,a-wing,a+wing,a+wing.orthogonal()*0.6,Color(PAPER,0.67))
	g.draw_texture_rect(STOCK,Rect2(0,0,1060,400),false,Color(1,1,1,0.19))

static func ledge(g,r:Rect2) -> void:
	g.draw_rect(r,DARK)
	var a:=r.position
	var b:=Vector2(r.end.x,a.y)
	g.draw_line(a+Vector2(0,2),b+Vector2(0,2),PAPER,4)
	triangle(g,a+Vector2(0,4),a+Vector2(23,4),a+Vector2(0,16),Color("ecb048"))
	triangle(g,b+Vector2(0,4),b-Vector2(33,-4),b+Vector2(0,14),Color("8b7490"))
	if a.y<350:
		triangle(g,a+Vector2(23,14),b+Vector2(-15,14),a+Vector2(r.size.x*0.61,26),Color(DARK,0.25))

static func letter(g,c:Vector2,t:float,claimed:bool,known:bool) -> void:
	if claimed:return
	c+=Vector2(0,3*sin(t*2.5))
	g.draw_rect(Rect2(c-Vector2(21,15),Vector2(42,30)),DARK)
	g.draw_rect(Rect2(c-Vector2(18,12),Vector2(36,24)),PAPER)
	triangle(g,c+Vector2(-18,-12),c+Vector2(18,-12),c+Vector2(0,5),Color("ceaf80"))
	triangle(g,c+Vector2(-18,-12),c+Vector2(18,-12),c+Vector2(0,1),Color("f1d8ab"))
	g.draw_circle(c,4,Color("528f87") if known else Color("ce3524"))

static func portrait(g,who:int,art:Rect2,accent:Color,t:float) -> void:
	var c:=art.get_center()
	var e:=minf(art.size.x,art.size.y)
	var r:=e*0.34
	g.draw_circle(c+Vector2(7,10),r,Color(DARK,0.25))
	g.draw_circle(c,r,PAPER)
	fan(g,c,r,who*PI/3+0.06*sin(t),PI*1.13,accent)
	var left:=art.position+Vector2(0,art.size.y*0.77)
	var right:=art.end-Vector2(0,art.size.y*0.37)
	g.draw_line(left,right,DARK,6)
	triangle(g,left,right,art.end,Color(DARK,0.45))
	if g.relief and g.relief.role==who:
		g.draw_texture_rect(g.relief.get_texture(),Rect2(c-Vector2.ONE*e*0.485,Vector2.ONE*e*0.97),false)
	else:Ink.actor(g,who,c+Vector2(0,4*sin(t*1.4)),e*0.46)
	for i in 6:
		var pt:=c+Vector2.from_angle(i*PI/3-0.38)*r*1.13
		g.draw_circle(pt,6 if i==who else 3,DARK)
static func beacon(g,base:Vector2,t:float,variant:int) -> void:
	var top:=base-Vector2(0,239-variant*19)
	var axis:=-1 if top.x>530 else 1
	var beam:=top+Vector2(axis*310,26+sin(t*0.78)*46)
	triangle(g,top,beam-Vector2(0,45),beam+Vector2(0,45),Color(PAPER,0.41))
	triangle(g,base-Vector2(76,0),top,base+Vector2(76,0),Color("c47c62"))
	triangle(g,base,top,base+Vector2(76,0),Color("a07768"))
	g.draw_rect(Rect2(top-Vector2(31,17),Vector2(62,34)),Color("aa7963"))
	g.draw_rect(Rect2(top-Vector2(24,9),Vector2(48,18)),PAPER)
	triangle(g,top-Vector2(47,17),top-Vector2(0,53),top+Vector2(47,-17),Color("a97e68"))
	for k in 3:
		var at:=top.lerp(base,0.32+k*0.2)
		g.draw_line(at-Vector2(12+k*6,0),at+Vector2(12+k*6,0),Color("efc899"),7)
