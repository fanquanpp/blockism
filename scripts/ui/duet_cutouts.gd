extends RefCounted
## A separate paper diorama for every duet. Coordinates are local to the print.
const F = preload("res://scripts/ui/fold_print.gd")
# Left edge, supporting elevation and span. Upper edges locate the actors.
const SEATS := [
	[24,86,43,110,86,43], [26,106,46,107,23,45], [17,83,45,117,103,40],
	[31,62,42,104,107,55], [65,18,47,65,111,47], [12,85,42,124,85,40],
	[18,109,39,111,57,47], [10,93,45,128,93,41], [18,78,43,109,24,47],
	[14,104,41,110,75,51], [25,99,40,111,72,51], [102,96,54,9,108,49],
	[28,99,38,122,75,44], [113,103,50,20,29,47], [23,110,43,119,59,43],
	[26,25,44,116,97,48], [13,85,41,111,99,51], [111,106,48,9,91,44]]
const SUN := [[87,57,41],[70,61,54],[109,59,46],[58,68,49],[89,64,57],[131,50,34],
	[76,57,48],[97,72,50],[77,51,42],[118,72,52],[81,69,49],[80,49,40],
	[105,59,48],[70,69,56],[123,49,39],[90,62,54],[58,55,45],[89,59,55]]
const BLOCKS := [
	[12,23,38,26,14],[42,19,12,27,50],[16,33,72,48,24],[28,54,32,16,9],[50,24,14,21,54],[27,18,35,20,43],
	[10,24,42,65,22],[37,31,12,26,39],[11,28,41,53,62],[14,21,32,48,18],[22,17,34,49,31],[44,16,8,17,33],
	[28,36,81,26,15],[67,35,14,29,36],[21,14,28,50,72],[52,34,12,29,54],[47,32,22,12,29],[27,53,19,38,17]]

static func shelf(ui,x:float,y:float,w:float,c:Color,up:bool,k:float) -> void:
	var p := Vector2(x,y)
	var q := p+Vector2(w,0)
	var toe := p+Vector2(w*0.34,(-1 if up else 1)*minf(17.0,w*0.48)*(0.45+0.55*k))
	F.tri(ui,p,q,toe,c.darkened(0.56))
	F.tri(ui,p,p+Vector2(w*0.38,0),toe,c.darkened(0.21))
	ui.draw_line(p,q,F.MILK,3,true)
	ui.draw_line(p+Vector2(2,1),q+Vector2(-2,1),F.DARK,1,true)

static func ring(ui,p:Vector2,q:Vector2,c:Color) -> void:
	ui.draw_line(p,q,F.DARK,3,true)
	ui.draw_circle(p,8,F.DARK,true,-1,true)
	ui.draw_circle(p,5,c,true,-1,true)
	ui.draw_circle(p,2,F.MILK)

static func render(ui,rct:Rect2,room:Dictionary,n:int,k:float,light:bool,print_frame := Transform2D.IDENTITY) -> void:
	var c:Color = F.TONERS[floori(n/6.0)]
	var contrast := F.DARK if light else F.MILK
	var data:Array = SEATS[n]
	var sun:Array = SUN[n]
	var shift := 6*(1-k)
	var origin := rct.position+Vector2(181+shift,3)
	ui.draw_set_transform_matrix(F.hinge(rct,k,n)*Transform2D(0,origin) if rct.has_area() else print_frame)
	var disc := Vector2(sun[0],sun[1])
	var radius:float = sun[2]
	ui.draw_circle(disc,radius,c,true,-1,true)
	ui.draw_arc(disc,radius+5,PI*(0.53+0.18*(n%3)),PI*(1.56+0.13*(n%4)),36,Color(contrast,0.44),1,true)
	for i in 5:
		var h:float = BLOCKS[n][i]*(0.55+0.45*k)
		var p := Vector2(9+i*32,131)
		if n in [7,11,13,16,17] and i==2: continue
		if n in [4,8,15] and i%2==0:
			p.y=10
			h=minf(44,h*0.73)
			F.tri(ui,p,p+Vector2(22,0),p+Vector2(12,h),c.darkened(0.4))
			F.tri(ui,p+Vector2(22,0),p+Vector2(28,6),p+Vector2(12,h),c.darkened(0.67))
			continue
		if n in [1,3,6,10,14]:
			p.y-=absf(i-2)*9 if n%2 else i*6.0
			F.tri(ui,p,p+Vector2(32,0),p+Vector2(8,13),c.darkened(0.5))
		if n in [2,9,12] and i in [1,3]:
			var spire := p-Vector2(0,h)
			F.tri(ui,spire,spire+Vector2(32,-6),spire+Vector2(21,-32),c.darkened(0.62))
		var top := p-Vector2(0,h)
		var side := Vector2(22,0)
		var depth := Vector2(10,-6)
		F.cut(ui,[p,top,top+side,p+side],c.darkened(0.45 if i%2 else 0.29))
		F.cut(ui,[top+side,top+side+depth,p+side+Vector2(10,0),p+side],c.darkened(0.6))
		F.cut(ui,[top,top+depth,top+side+depth,top+side],c.lightened(0.14))
		if h>25:
			for j in 3:
				ui.draw_line(top+Vector2(4+j*6,5),top+Vector2(4+j*6,14),Color(F.MILK,0.6),2)
	var base := Vector2(9,131)
	if n in [7,11,13,16,17]:
		for j in 2:
			var step := base+Vector2(96*j,0)
			F.tri(ui,step,step+Vector2(64,0),step+Vector2(18+29*j,14),c.darkened(0.47))
		if n==17: ui.draw_dashed_line(base+Vector2(56,-8),base+Vector2(105,-8),contrast,2,5)
	elif n not in [1,3,6,10,14]:
		F.tri(ui,base,base+Vector2(160,0),Vector2(49+38*(n%3),142),c.darkened(0.55))
		F.tri(ui,base,base+Vector2(68,0),Vector2(49+38*(n%3),142),c.darkened(0.35))
	var l := Vector2(data[0]+data[2]*0.5,data[1])
	var r := Vector2(data[3]+data[5]*0.5,data[4])
	var mid := Vector2(86,65)
	var stroke := Color(F.DARK,0.87)
	match n:
		0:
			ui.draw_arc(mid+Vector2(0,16),55,PI,TAU,36,stroke,3,true)
			F.tri(ui,l,r,Vector2(84,112),c.darkened(0.4))
		1,8,15:
			ui.draw_dashed_line(l,r,stroke,2,5)
			if n==8:
				for j in 3: shelf(ui,55+17*j,91-14*j,19,c,false,k)
			if n==15:
				F.tri(ui,Vector2(75,55),Vector2(123,28),Vector2(95,71),F.MILK)
				F.tri(ui,Vector2(75,55),Vector2(123,28),Vector2(104,51),F.DARK)
		2,9,12,14:
			var wall := Vector2(74 if n!=12 else 84,21)
			F.tri(ui,wall,wall+Vector2(-12,89),wall+Vector2(10,89),F.DARK)
			F.tri(ui,wall,wall+Vector2(10,89),wall+Vector2(19,13),c.darkened(0.43))
			ui.draw_dashed_line(wall+Vector2(4,20),wall+Vector2(4,78),F.MILK,2,5)
			if n==9: ui.draw_dashed_line(Vector2(59,75),r,contrast,2,5)
			if n==12: ring(ui,Vector2(121,76),l,c)
			if n==14: ui.draw_arc(Vector2(89,88),47,PI*1.14,PI*1.78,24,F.MILK,2,true)
		3:
			for j in 3: shelf(ui,69+16*j,75+13*j,19,c,false,k)
		4:
			ui.draw_arc(mid,43,0.15,PI*1.93,36,stroke,3,true)
			F.tri(ui,Vector2(26,68),Vector2(47,58),Vector2(41,72),F.DARK)
		5,7,16:
			if n==5: ui.draw_dashed_line(l,r,stroke,3,6)
			elif n==7:
				ui.draw_arc(Vector2(89,35),74,PI*0.29,PI*0.71,24,stroke,2,true)
				ring(ui,Vector2(121,93),l,c)
			else:
				for i in 4:
					var p := l.lerp(r,0.16+i*0.18)
					F.tri(ui,p,p+Vector2(20,3),p+Vector2(11,17),F.MILK if i%2 else F.DARK)
				ui.draw_line(l,r,F.DARK,2,true)
		6:
			ui.draw_arc(Vector2(91,81),48,PI*0.93,PI*1.89,27,stroke,3,true)
			F.tri(ui,Vector2(102,23),Vector2(123,33),Vector2(111,40),F.DARK)
		10:
			ring(ui,Vector2(97,24),l,c)
			F.tri(ui,Vector2(97,24),Vector2(117,73),Vector2(89,73),c.darkened(0.55))
		11,13,17:
			var top := Vector2(84,17)
			ui.draw_arc(top,78,0.79,2.44,27,stroke,2,true)
			if n==17:
				ring(ui,Vector2(61,32),Vector2(85,83),c)
				top = Vector2(112,16)
			if n==13: F.tri(ui,Vector2(57,84),Vector2(82,73),Vector2(71,52),F.MILK)
			ring(ui,top,l-Vector2(0,15),c)
	for i in 2:
		var up:bool = room.cast[i]==2
		var at := r if i else l
		shelf(ui,data[i*3],data[i*3+1],data[i*3+2],c,up,k)
		var pos := at+Vector2(0,(17+shift)*(1 if up else -1))
		Ink.actor(ui,room.cast[i],pos,34)
	ui.draw_set_transform(Vector2.ZERO)
