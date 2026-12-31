extends RefCounted
## One 1572 px period. All rail heads stay at y=412 under the train.
const D = preload("res://scripts/art/districts.gd")

static func draw(g,site:int,rank:int,ink:Color,sky:Color) -> void:
	var steel := sky.lerp(ink,0.105)
	var rim := sky.lerp(ink,0.31)
	var dark := sky.darkened(0.36)
	var bays := 3+rank%4
	var pitch := 1572.0/bays
	var offset := -rank*41%173
	for i in bays:
		var x := offset+pitch*i
		var m := x+pitch/2
		var end := x+pitch
		var h := 72+(rank*31+i*19)%112
		match site:
			D.PRESS,D.MILL:
				# Exposed feed rollers and the continuous unwinding sheet.
				var radius := pitch*0.21
				g.draw_circle(Vector2(m,422+radius),radius,dark)
				g.draw_circle(Vector2(m,422+radius),radius*0.78,steel)
				g.draw_circle(Vector2(m,422+radius),radius*0.31,rim)
				g.draw_line(Vector2(x,424),Vector2(m,422+radius*2),steel,9)
				g.draw_line(Vector2(end,424),Vector2(m,422+radius*2),steel,9)
			D.SHAFT,D.SPIRE:
				g.draw_rect(Rect2(x,76+h,17,730),dark)
				for j in 5:
					g.draw_line(Vector2(x,420+j*64),Vector2(x+61,477+j*64),steel,9)
					g.draw_rect(Rect2(x,477+j*64,65,6),rim)
				g.draw_line(Vector2(end-15,418),Vector2(m,735),steel,4)
			D.CANAL,D.PORT:
				g.draw_rect(Rect2(x,416,8,236),dark)
				PrintArt.face(g,[x,435,x+pitch*0.22,435,x,491],steel)
				if i%2==0:
					g.draw_line(Vector2(m,411),Vector2(m,411-h),steel,6)
					PrintArt.face(g,[m-5,411-h,m-5,394,x+30,394],steel)
					PrintArt.face(g,[m+5,432+h*0.68,m+5,432,x+30,432],dark)
			D.ORGAN:
				for j in 7:
					var w := pitch/7
					var y := 416+24*((j+i+rank)%5)
					g.draw_rect(Rect2(x+w*j,416,w-6,y-319),steel)
					g.draw_rect(Rect2(x+w*j,y+74,w-6,6),rim)
			D.GROVE,D.FOLIO:
				PrintArt.face(g,[x,416,m,416,end,650+h],dark)
				PrintArt.face(g,[m,416,end,416,end,650+h],steel)
				PrintArt.face(g,[x,413,x,394-h,x+pitch*0.18,413],steel)
				PrintArt.face(g,[x,394-h,x+pitch*0.18,413,x+pitch*0.24,383],rim)
			D.DOME,D.ARCADE:
				var last := Vector2(x,582)
				for j in range(1,13):
					var a := PI*j/12.0
					var at := Vector2(m-pitch*0.5*cos(a),582-151*sin(a))
					g.draw_line(last,at,steel,18)
					g.draw_line(last+Vector2.DOWN*7,at+Vector2.DOWN*7,rim,2)
					last=at
				g.draw_rect(Rect2(x-10,580,20,238),steel)
			_:
				g.draw_rect(Rect2(x,417,17,412),steel)
				g.draw_line(Vector2(x,421),Vector2(m,514),dark,12)
				g.draw_line(Vector2(m,514),Vector2(end,421),dark,12)
				g.draw_line(Vector2(x,514),Vector2(end,514),steel,6)
	g.draw_rect(Rect2(offset,412,1572,12),dark)
	g.draw_rect(Rect2(offset,412,1572,3),rim)

