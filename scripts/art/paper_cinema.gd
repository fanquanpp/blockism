extends RefCounted
## 480 × 300 cut-paper stage. Keep the poster readable at subtitle size.
const P = preload("res://scripts/art/story_print.gd")
const K=P.BLACK
const W=P.PAPER
const R=P.VERMILION
const Y=Ink.GOLD
const B=P.COBALT
const Players=preload("res://scripts/art/paper_players.gd")
const NOVEL := [0,1,4,5,6,7,8,10,12,14,15,16,17,18,19,21]
const DYES := ["bf3929","714360","325797","8a5347","ea9934","197296","855896","827564","cf6530","93332c","70678a","697787","54536a","8e495a","a74030","d68c36","214e72","8463a0","817969","bc5b36","297878","756481","3a4f80","50745c","3c455c"]

static func cut(g,points:Array,c:Color) -> void:
	PrintArt.face(g,points,c)

static func rect(g,x:float,y:float,w:float,h:float,c:Color) -> void:
	g.draw_rect(Rect2(x,y,w,h),c)

static func lantern(g,x:float,y:float,k:float) -> void:
	g.draw_line(Vector2(x,0),Vector2(x,y),K,3)
	g.draw_circle(Vector2(x,y),k*1.6,Color(Y,0.13))
	cut(g,[x-k,y,x,y-k*1.36,x+k,y,x,y+k*1.36],Y)
	cut(g,[x,y-k*1.36,x+k,y,x,y+k*1.36],W)

static func draw(g,r: Rect2,id:int,time:float,shot:=0,cast:=true) -> void:
	var u := 2.3 if SettingsManager.reduced_motion else time
	var drift := sin(u*0.93)
	var phase := 0.5-0.5*cos(u*PI/5.0)
	var step := smoothstep(0.06,0.88,phase)
	var dye := Color(DYES[id])
	var sky := K.lerp(dye,0.38)
	var light := W.lerp(dye,0.26)
	var flip := not cast and shot%4>=2 and not SettingsManager.reduced_motion
	g.draw_set_transform(r.position+Vector2(r.size.x if flip else 0,0),0,r.size/Vector2(-480 if flip else 480,300))
	rect(g,0,0,480,300,sky)
	match id:
		14:
			# A return loop, seen from above; the gap on the left is the exit.
			g.draw_arc(Vector2(238,153),112,-2.84,2.84,48,dye,46)
			g.draw_arc(Vector2(238,153),112,-2.84,2.84,48,W,3)
			for i in 12:
				var v := Vector2.from_angle(i*TAU/12.0)
				g.draw_line(Vector2(238,153)+v*91,Vector2(238,153)+v*132,K,4)
			cut(g,[14,153,79,114,79,137,169,137,169,166,79,166,79,193],W)
			g.draw_line(Vector2(238,62),Vector2(238+sin(u*3)*34,161),Y,6)
			g.draw_circle(Vector2(238+sin(u*3)*34,161),16,Y)
			cut(g,[183,151,208,88,265,88,294,151],Y)
			cut(g,[183,151,208,88,236,88,221,151],W)
		0:
			g.draw_circle(Vector2(119,101),81,dye)
			cut(g,[0,222,480,53,480,300,0,300],dye.darkened(0.45))
			for i in 4:
				var x := i*120
				var y := 211-i*31
				cut(g,[x,y,x+120,y-18,x+120,300,x,300],K)
				cut(g,[x,y,x+120,y-18,x+120,y-9,x,y+7],light)
				for j in 3: rect(g,x+12+j*25,y+20,15,28,dye)
				rect(g,x+24,y-94,4,90,W)
				cut(g,[x+27,y-94,x+92,y-79+8*sin(u*3+i),x+27,y-55],R)
		1,17:
			rect(g,40,27,400,246,light)
			rect(g,55,41,370,213,dye.darkened(0.44))
			g.draw_circle(Vector2(329,105),47,W)
			rect(g,228,33,13,223,W)
			rect(g,50,126,380,8,W)
			var edge := 123+drift*36
			cut(g,[0,0,edge+61,0,edge,201,edge+30,300,0,300],dye)
			cut(g,[0,0,edge,201,24,300],dye.lightened(0.32))
			if id==17:
				cut(g,[270,153,283,193,344,193,371,146,363,219,315,248,270,213],R)
				cut(g,[270,213,311,219,363,219,315,248],W)
				for x in [294,336]:g.draw_circle(Vector2(x,207),4,K)
			else: lantern(g,98,126,26)
		2,22:
			g.draw_circle(Vector2(137,110),86,W)
			g.draw_circle(Vector2(160,88),78,sky)
			if id==22:
				g.draw_circle(Vector2(138,142),36,Color("a6a1a2"))
				cut(g,[148,132,152,88,176,109,201,91,205,141],light)
				g.draw_arc(Vector2(171,125),8,0,PI,8,K,2)
				g.draw_line(Vector2(107,148),Vector2(83,213),light,9)
			else:
				cut(g,[264,300,310,89,335,89,384,300],K)
				rect(g,290,80,66,16,W)
				for i in 4: rect(g,316,119+i*38,15,11,Y)
			for j in 14:
				g.draw_circle(Vector2(235+j*37%223,14+j*47%122),1.8+sin(u+j),W)
			var star := Vector2(418-166*step,34+138*step)
			g.draw_line(star,star+Vector2(41,-31),Color(W,0.5),2)
			g.draw_circle(star,5,Y)
		10:
			# A receding stack of sheets seen edge on.
			for i in range(7,0,-1):
				var x := 240+(i-4)*19+drift*7
				var y := 46+i*23
				var span := 31+i*25
				cut(g,[x-span,y,x,y-27,x+span,y,x,y+43],light if i%2 else dye)
				cut(g,[x-span,y,x,y+43,x+span,y,x,y+54],K)
			cut(g,[0,0,480,0,480,30,0,163],Color(W,0.18))
		3,13:
			for i in 5:
				var x := 35+i*90
				var d := (i-2)*drift*8
				var y := 153+sin(i*1.5+u)*23
				cut(g,[x+d,y,x+35+d,41,x+78+d,y+11,x+32+d,273],light if i%2 else dye)
				cut(g,[x+d,y,x+78+d,y+11,x+32+d,273],dye.darkened(0.3))
			if id==13:
				for i in 6: Ink.actor(g,i,Vector2(240,150)+Vector2.from_angle(i*PI/3)*(44+step*88),36)
		4,15:
			cut(g,[0,0,149,0,391,300,0,300],dye.darkened(0.41))
			for i in 5:
				var y := 50+(i*51 if id==15 else (4-i)*51)
				rect(g,i*96,y,96,300-y,K)
				rect(g,i*96,y,96,8,light)
				if i%2==0: lantern(g,48+i*96,y-25+drift*4,15)
			lantern(g,175 if id==4 else 312,94+drift*8,46)
		16:
			cut(g,[0,0,240,150,0,300],B)
			cut(g,[480,0,240,150,480,300],dye)
			for i in 6:
				var k := (i+1)*29.0
				g.draw_arc(Vector2(240,150),k+drift*6,0,TAU,64,light if i%2 else Y,3)
			for j in 2:
				var x := 51+321*j
				rect(g,x,83,59,132,K)
				for i in 4:rect(g,x+8,102+i*25,44-i*5,6,W)
		5:
			var mid := 143+drift*11
			rect(g,0,mid,480,300-mid,dye)
			for i in 9:
				var x := i*53
				var h := 29+i*37%99
				rect(g,x,mid-h,34,h,K)
				cut(g,[x,mid,x+34,mid,x+34+drift*8,mid+h,x+drift*8,mid+h],light)
			rect(g,0,mid-3,480,6,W)
		6:
			for i in 7:
				var x := i*68+8*sin(u+i)
				if i==3:continue
				cut(g,[maxf(0,x),0,x+62,0,x+41,214+i*11,maxf(0,x),192],dye)
				cut(g,[x+62,0,x+41,214+i*11,x+18,199+i*10],light)
			cut(g,[220,0,258,0,350+36*drift,300,166,300],Color(W,0.29))
		9:
			for i in 7:
				var a := (i-3)*0.33+drift*0.04
				var tip := Vector2(240,286)+Vector2.from_angle(a-PI/2)*241
				var cross := Vector2.from_angle(a)*36
				g.draw_colored_polygon(PackedVector2Array([Vector2(240,286),tip-cross,tip+cross]),W if i==6 else dye.lightened(i*0.065))
				if i!=6: g.draw_circle(tip+Vector2(240-tip.x,286-tip.y)*0.12,10,K)
			g.draw_arc(Vector2(240,238),26,0,TAU,32,Y,9)
		7,18:
			rect(g,0,0,480,300,dye)
			for i in 5:
				var x := i*82+25
				var y := 28+i*11
				cut(g,[x,y,x+79,y-9,x+43,256,x-20,257],W if i!=3 else light)
				for j in 5:rect(g,x+6-j*4,y+18+j*15,46,3,K)
			if id==18:
				cut(g,[175,0,256,101,210,174,295,300,220,300,166,179,215,100,140,0],K)
				g.draw_line(Vector2(99,216),Vector2(99+step*290,190),Y,10)
			else:
				rect(g,325,83+drift*34,74,84,R)
				g.draw_arc(Vector2(362,125+drift*34),25,0,TAU,16,W,5)
		8,19,20:
			g.draw_circle(Vector2(350,94),62,light)
			for i in 4:
				var y := 164+i*31
				cut(g,[0,y,188+drift*27,y-17,480,y+4,480,300,0,300],dye.darkened(i*0.2))
			if id!=19:
				for x in [66,398]:rect(g,x,46,12,213,K)
				for j in 2:g.draw_line(Vector2(72,49+j*15),Vector2(405,152-j*31),W,3)
				var x := 97+246*step
				rect(g,x,59+76*step,6,68,W)
				rect(g,x-34,124+76*step,74,15,K)
				if id==20:lantern(g,216,67,29)
			else:
				var x := 102+step*236
				cut(g,[x-68,200,x+71,200,x+28,233,x-27,233],W)
				cut(g,[x-39,200,x+10,131,x+10,200],Y)
				cut(g,[x+10,131,x+43,200,x+10,200],K)
		24:
			for j in 2:
				var x := 480*j
				cut(g,[x,230,x+137*(1-2*j),300,x,300],B if j else R)
			g.draw_dashed_line(Vector2(38,197),Vector2(438,197),light,2,11)
			for j in 3:
				var x := 27+138*j+19*drift
				rect(g,x,137,134,55,K)
				for k in 6:rect(g,x+6+k*21,147,14,20,Y)
				if j==2:
					cut(g,[x+134,137,x+154,192,x+134,192],K)
					g.draw_circle(Vector2(x+150,185),3,Y)
		11,12,21:
			for i in 6:
				var x := 13+i*78
				rect(g,x,0,14,251,dye)
				rect(g,x+14,34,54,133,light if id==21 else dye.darkened(0.4))
			cut(g,[0,247,480,193,480,300,0,300],K)
			if id==12: g.draw_arc(Vector2(239,148),87,0,TAU,54,W,24)
			elif id==21:
				g.draw_line(Vector2(0,280),Vector2(480,235),W,6)
				lantern(g,233,101,45)
			else:
				rect(g,138,145,192,14,W)
				for x in [149,307]:rect(g,x,159,10,79,W)
		23:
			for i in 7:
				var x := 38+66*i
				var y := 129+sin(i+u)*34
				g.draw_line(Vector2(x,300),Vector2(x,y),light,4)
				for j in 5:g.draw_circle(Vector2(x,y)+Vector2.from_angle(j*TAU/5)*17,13,W if i%2 else Y)
				g.draw_circle(Vector2(x,y),11,R)
	g.draw_set_transform(Vector2.ZERO,0)
	if cast and id<22: Players.stage(g,r,id,u,step)
	else: P.grain(g,r,0.18)
