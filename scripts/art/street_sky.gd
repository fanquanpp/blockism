extends RefCounted
const D=preload("res://scripts/art/districts.gd")
## Visible behind the daylight dial. No collision colors or moving HUD marks.
static func expose(g:Node2D,record:int,ink:Color) -> void:
	var type:int=D.STREETS[record]
	var n:=int(Main.Chapters.data[record].rank)
	var side:=1.0 if n%2==0 else -1.0
	var angle:=float(n%7-3)*0.031
	var x:=244.0+float(n*181%270)
	var wash:=Color(ink,0.13)
	var pale:=Color(Ink.PAPER,0.084)
	var dark:=Color("12162171")
	var seam:=Color(ink,0.21)
	g.draw_set_transform(Vector2(640-side*640,0),0,Vector2(side,1))
	match type:
		D.PRESS:
			for i in 4:
				var a:=x+i*120
				PrintArt.face(g,[a-110,336,a+75,78+i*22,a+62,302],wash)
				PrintArt.face(g,[a+75,78+i*22,a+126,287,a+62,302],dark)
		D.SHAFT:
			for i in 5:
				var w:=780-i*132
				var h:=121+i*49
				g.draw_line(Vector2(640-w,-20),Vector2(640-w,h),pale,6)
				g.draw_line(Vector2(640-w,h),Vector2(640+w,h),wash,12)
				g.draw_line(Vector2(640+w,h),Vector2(640+w,-20),pale,4)
		D.ORGAN:
			for i in 16:
				var at:=Vector2(50+i*83,245+87*sin(0.53*i+n))
				g.draw_line(at,Vector2(at.x,-32),pale,2)
				g.draw_circle(at,7+5*sin(i*3.27),seam)
		D.STATION:
			for i in 3:
				var y:=92+i*46
				g.draw_line(Vector2(-84,y),Vector2(1420,y+150),wash,13)
			for i in 9:
				var a:=x+i*82
				PrintArt.face(g,[a,107+a*0.1,a+64,113+a*0.1,a,195+a*0.1],pale)
		D.CANAL:
			for i in 7:
				var o:=Vector2(917,416)
				g.draw_arc(o,125+44*i,PI+angle,TAU-0.25,55,pale if i%2 else wash,4+i)
			PrintArt.face(g,[-60,190,853,374,-60,264],wash)
		D.BRIDGE:
			for i in 11:
				var p:=Vector2(167+i*93,110+153*sin(i*PI/10))
				g.draw_line(p,Vector2(691,431),pale,1.9)
				g.draw_line(p,p+Vector2(0,241),wash,4)
		D.SPIRE:
			PrintArt.face(g,[x-196,404,x,24,x-31,409],wash)
			PrintArt.face(g,[x,24,x+65,401,x-31,409],dark)
			for i in 4:g.draw_arc(Vector2(x,64),42+i*57,0.2,2.48,32,pale,6)
		D.ARCADE:
			for i in 6:
				var a:=i*251-18
				var y:=211+37*sin(i+angle)
				g.draw_arc(Vector2(a,y),117,PI,TAU,24,wash,15)
				g.draw_rect(Rect2(a-124,y,15,395),wash)
		D.MILL:
			for i in 3:
				var hub:=Vector2(x+i*386,226+(i%2)*100)
				g.draw_arc(hub,125,0,TAU,48,wash,34)
				for k in 9:
					var dir:=Vector2.from_angle(k*TAU/9+angle*4)
					g.draw_line(hub+dir*30,hub+dir*152,pale,9)
		D.GROVE:
			for i in 12:
				var a:float=i*118
				var y:=110+(i*73+n*9)%175
				g.draw_line(Vector2(a,y),Vector2(a+37,527),dark,9)
				PrintArt.face(g,[a-88,y+110,a,y,a+23,y+213],wash)
				PrintArt.face(g,[a,y,a+92,y+101,a+23,y+213],pale)
		D.PORT:
			for i in 4:
				var a:=115+i*362
				var y:=104+((n+11)*i*27)%145
				PrintArt.face(g,[a,y,a+7,342,a+179,303],wash)
				PrintArt.face(g,[a-8,y+44,a-124,342,a-12,339],pale)
		D.DOME:
			for i in 4:g.draw_arc(Vector2(640,464),335+i*18,PI+0.16,TAU-0.16,68,wash,10)
			for i in 15:
				var v:=Vector2.from_angle(PI+0.14+i*0.2+angle)
				g.draw_line(Vector2(640,464)+v*248,Vector2(640,464)+v*393,pale,4)
		D.FOLIO:
			for i in 9:
				var a:=100+i*138
				var y:=114+55*sin(i+n)
				PrintArt.face(g,[a,y,a+122,y-41,a+67,y+161],pale)
				PrintArt.face(g,[a+122,y-41,a+67,y+161,a+146,y+91],wash)
	g.draw_set_transform(Vector2.ZERO,0)

