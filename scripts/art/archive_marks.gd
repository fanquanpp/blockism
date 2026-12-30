extends RefCounted
## Small printed scenes in a shared 120-unit field.
const P = preload("res://scripts/ui/fold_print.gd")

static func draw(ui,id:int,center:Vector2,dye:Color,time:float,on:bool) -> void:
	ui.draw_set_transform(center)
	var paper := P.MILK
	var dark := P.DARK
	var red := P.RED
	var t := time*1.2
	var shade := dye.darkened(0.46)
	ui.draw_circle(Vector2(0,4),49,P.SHADE,true,-1,true)
	ui.draw_circle(Vector2.ZERO,48,dye.darkened(0.17),true,-1,true)
	ui.draw_arc(Vector2.ZERO,53,-2.9,-0.72,28,shade if on else dye,1.25,true)
	match id:
		0:
			# Fan the leaves out from a single bound spine.
			for side in [-1,1]:
				for j in 3:
					var x: float = side*(55-j*6)
					var top: float = -19-j*9+(3*sin(t) if j==2 and side==1 else 0)
					var foot := Vector2(x,32-j*6)
					var page := paper if j==2 else shade if j==0 else dye
					P.cut(ui,[Vector2(0,-20),Vector2(x,top),foot,Vector2(0,42)],page,true)
					P.tri(ui,Vector2(0,-20),foot,Vector2(0,42),page.darkened(0.16))
					ui.draw_line(Vector2(0,42),foot,dark,1.4,true)
				for j in 3:
					ui.draw_line(Vector2(side*9,-9+j*8),Vector2(side*(32 if j<2 else 23),-18+j*8),shade,1.8,true)
			P.cut(ui,[Vector2(19,-29),Vector2(30,-33),Vector2(30,2),Vector2(24,-4),Vector2(19,5)],red)
			ui.draw_line(Vector2(0,-21),Vector2(0,42),dark,2,true)
		2:
			# A pulley carries a counterweight and a folded platform.
			var y := 16+8*sin(t)
			ui.draw_line(Vector2(-39,-18),Vector2(24,-18),dark,7,true)
			ui.draw_line(Vector2(-39,-18),Vector2(-39,y),paper,2,true)
			ui.draw_line(Vector2(38,-18),Vector2(38,18-y),paper,2,true)
			for x in [-27,24]:
				ui.draw_circle(Vector2(x,-18),15,dark,true,-1,true)
				ui.draw_arc(Vector2(x,-18),11,0,TAU,25,paper,2,true)
				var axis := Vector2.from_angle(t)*10
				ui.draw_line(Vector2(x,-18)-axis,Vector2(x,-18)+axis,dye,3,true)
				ui.draw_circle(Vector2(x,-18),4,red,true,-1,true)
			P.cut(ui,[Vector2(-58,y),Vector2(5,y),Vector2(14,y+8),Vector2(-47,y+8)],paper)
			P.cut(ui,[Vector2(-47,y+8),Vector2(14,y+8),Vector2(14,y+16),Vector2(-47,y+16)],dark)
			P.tri(ui,Vector2(-24,y+16),Vector2(6,y+16),Vector2(6,y+30),shade)
			P.cut(ui,[Vector2(24,18-y),Vector2(49,18-y),Vector2(54,44-y),Vector2(20,44-y)],red)
			P.tri(ui,Vector2(24,18-y),Vector2(54,44-y),Vector2(20,44-y),red.darkened(0.4))
		3:
			# Cut mountain ridges, sun and a narrow reflected river.
			ui.draw_circle(Vector2(15,-16+3*sin(t)),22,paper,true,-1,true)
			P.tri(ui,Vector2(-56,19),Vector2(-17,-28),Vector2(19,19),shade)
			P.tri(ui,Vector2(-17,-28),Vector2(-10,19),Vector2(19,19),paper)
			P.tri(ui,Vector2(-16,24),Vector2(26,-12),Vector2(56,24),dark)
			P.tri(ui,Vector2(26,-12),Vector2(34,24),Vector2(56,24),shade)
			ui.draw_line(Vector2(-53,24),Vector2(56,24),paper,2,true)
			P.cut(ui,[Vector2(-6,25),Vector2(24,25),Vector2(2,33),Vector2(21,41),Vector2(-18,47),Vector2(-3,35),Vector2(-21,32)],paper)
			P.tri(ui,Vector2(-38,1),Vector2(-9,1),Vector2(-38,26),red)
		5:
			# Offset exposure of a running figure crossing a finish line.
			ui.draw_arc(Vector2.ZERO,42,-2.6,1.0,40,dark,3,true)
			ui.draw_line(Vector2(-53,30),Vector2(55,4),dark,5,true)
			for i in [2,1,0]:
				var p := Vector2(20-i*23,-8+i*6-3*sin(t))
				var color := [paper,red,shade][i] as Color
				var a := p+Vector2(-21,-10)
				var b := p+Vector2(9,-21)
				var c := p+Vector2(21,10)
				var d := p+Vector2(-10,21)
				P.cut(ui,[a,b,c,d],color,true)
				P.tri(ui,a,c,d,color.darkened(0.21))
				if i==0: P.tri(ui,p+Vector2(-8,-8),p+Vector2(10,-3),p+Vector2(-3,10),dark)
			for j in 4:
				ui.draw_line(Vector2(11+j*9,25-j*2),Vector2(11+j*9,35-j*2),dark,2,true)
	ui.draw_set_transform(Vector2.ZERO)
