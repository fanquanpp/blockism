extends RefCounted
const Cast=preload("res://scripts/art/fold_cast.gd")
const P=preload("res://scripts/art/story_print.gd")
const W=P.PAPER
const Y=Ink.GOLD
const R=P.VERMILION
const K=P.BLACK

static func plate(g,r:Rect2,local:Rect2,motif:int):
	var k:=r.size.y/300
	P.plate(g,Rect2(r.position+local.position*k,local.size*k),motif)
	g.draw_set_transform(r.position,0,Vector2.ONE*k)

static func stage(g,r:Rect2,id:int,u:float,beat:float) -> void:
	var k:=r.size.y/300
	var p:=r.position
	var v:=sin(u*1.5)
	var wave:=sin(u*2.7)
	var stride:=sin(u*8.5)
	var a:=beat
	var b:=1.0-a
	var arc:=sin(a*PI)
	var players: Array=[]
	g.draw_set_transform(p,0,Vector2.ONE*k)
	match id:
		0:
			var x:=90+256*a
			var y:=202-77*a-absf(sin(PI*2*a))*43
			players=[[0,x,y,88,1,a,stride,-0.09+0.13*a]]
			g.draw_line(Vector2(x-58,y-50),Vector2(x-24,y-48),W,2)
			Ink.actor(g,0,Vector2(x+42,y-20),25)
		1:
			players=[[1,87+65*a,275,184,1,a,0,0],[0,369,269,147,-1,b,0,-0.04]]
			plate(g,r,Rect2(184,169+v*5,88,55),P.LETTER)
		2:
			players=[[1,321,90,69,-1,1,0,0],[0,183+83*a,273-142*arc,110,1,arc,0,-0.13]]
			Ink.actor(g,1,Vector2(202+79*a,267-136*arc),27)
		3:
			players=[[0,126,228,117,1,1,0,0.1],[1,350-82*a,245,135,-1,arc,stride,0]]
			g.draw_line(Vector2(144,166),Vector2(326,180+v*17),W,4)
		4:
			players=[[1,73+224*a,251-123*a-43*absf(sin(PI*a*2)),84,1,1,stride,0.05]]
			for i in 5:g.draw_circle(Vector2(63+i*88,264-i*48),4+3*sin(u+i),Y)
		5:
			players=[[2,139+112*a,139,122,1,arc,0,0],[0,397,259,105,-1,b,0,0]]
			Ink.actor(g,2,Vector2(108+119*a,169+76*arc),31)
		6:
			players=[[3,273+32*v,270,215,-1,a,0,0]]
			plate(g,r,Rect2(60,197,116,72),P.SEA)
		7:
			players=[[4,111,285,208,1,a,0,0.05]]
			g.draw_line(Vector2(198,220),Vector2(205+173*a,165),R,6)
		8:
			players=[[5,77,248,144,1,1,0,-0.12],[4,390,248,121,-1,arc,0,0]]
			g.draw_line(Vector2(102,156),Vector2(370,171+v*8),W,3)
			Ink.actor(g,5,Vector2(114+238*a,155+16*a),31)
		9:
			players=[[2,64,267,109,1,a,0,0],[4,402,270,135,-1,b,0,0]]
			g.draw_rect(Rect2(126+65*a,135,48,66),K)
			g.draw_rect(Rect2(304-65*a,135,48,66),W)
		10:
			players=[[3,92+63*a,226,103,1,1,stride,0],[4,246,197,126,1,arc,0,0.11],[5,378,261,132,-1,a,0,0]]
		11:
			players=[[6,290,215,155,-1,0.35+0.3*v,0,0],[1,69+80*a,276,120,1,b,stride,0]]
			for j in 6:g.draw_rect(Rect2(148+j*29,132,14,12),W)
		12:
			players=[[6,238,286,244,1,arc,0,-0.04]]
			for j in 6:Ink.actor(g,j,Vector2(49+j*73,254+11*sin(j+u)),26)
		13:
			players=[[6,240,220,151,-1,1-a,0,0]]
		14:
			players=[[0,107+169*a,277,156,1,b,stride*b,0.1*b]]
		15:
			players=[[1,340-77*a,261,161,-1,b,0,-0.07*a]]
			g.draw_line(Vector2(107,196),Vector2(107,281),K,8)
			g.draw_circle(Vector2(107,170+22*a),26,W)
		16:
			players=[[2,176+72*arc,256,177,1,a,0,-0.05]]
			plate(g,r,Rect2(305,197-29*a,93,58),P.LETTER)
		17:
			players=[[3,89+57*a,272,177,1,a,0,0]]
			g.draw_rect(Rect2(378+34*a,39,30,220),Color(W,0.48))
		18:
			players=[[4,334,273,189,-1,arc,0,-0.16*arc]]
			g.draw_line(Vector2(137,109),Vector2(162+127*a,138),K,5)
		19:
			players=[[5,72,273,186,1,b,0,0]]
			for i in 12:g.draw_circle(Vector2(98+i*13,158+sin(i*0.27)*(16+58*a)),2,W)
		20:
			players=[[1,114,228,114,1,b,0,0],[2,239,267,119,-1,a,0,0],[5,390,254,145,-1,1,0,0]]
		21:
			for i in 6:players.append([i,46+i*75,267-i*7,118 if i%2 else 135,1 if i<3 else -1,0.4+0.38*sin(i+u),0,0])
	g.draw_set_transform(Vector2.ZERO,0)
	for actor in players:
		Cast.draw(g,actor[0],p+Vector2(actor[1],actor[2])*k,actor[3]*k,actor[4],u,actor[5],actor[6],actor[7])
	if id==6:
		g.draw_set_transform(p,0,Vector2.ONE*k)
		g.draw_rect(Rect2(316-96*a,0,97,300),Color("cebade80"))
		g.draw_set_transform(Vector2.ZERO,0)
	P.grain(g,r,0.095)

static func classic(g,r:Rect2,id:int,time:float,who:int) -> void:
	var u:=2.0 if SettingsManager.reduced_motion else time
	var a:=0.5-0.5*cos(u*0.95)
	var h:=r.size.y/300
	var x:=240.0
	var y:=262.0
	var size:=180.0
	var dir:=1
	g.draw_set_transform(r.position,0,Vector2.ONE*h)
	g.draw_rect(Rect2(0,0,480,300),K)
	match id:
		0:
			g.draw_circle(Vector2(323,110),91,R)
			P.line(g,Vector2(0,277),Vector2(480,141),W,13)
			P.line(g,Vector2(397,163),Vector2(397,20),W,5)
			PrintArt.face(g,[397,20,466,41,397,64],Y)
			x=82+226*a
			y=269-74*a-66*sin(a*PI)
			size=118
		1:
			for i in 6:g.draw_rect(Rect2(80*i,240-i*24,71,60+i*24),Y)
			g.draw_circle(Vector2(292,95),52,W)
			x=75+132*a
			y=232-67*sin(a*PI)
			size=132
		2:
			plate(g,r,Rect2(68,23,330,206),P.BLOOM)
			g.draw_rect(Rect2(0,156+a*48,480,84),Color("2e94be96"))
			x=382
			dir=-1
		3:
			for j in 6:PrintArt.face(g,[j*80,0,j*80+71,0,j*80+54,199+18*sin(u+j)],Color("8869aa"))
			plate(g,r,Rect2(208,71,233,146),P.SEA)
			x=103
		4:
			plate(g,r,Rect2(23,35,284,177),P.MILL)
			g.draw_arc(Vector2(124+86*a,126),66,0,TAU,32,R,8)
			x=369
			dir=-1
		5:
			for i in 5:
				var d:=i*22+12*a
				g.draw_rect(Rect2(d,d,480-2*d,300-2*d),P.COBALT if i%2 else W,false,7)
			x=160+133*a
			size=146
		6:
			P.line(g,Vector2(0,185),Vector2(480,62),Y,4)
			plate(g,r,Rect2(180+100*a,140-34*a,174,109),P.TICKET)
			x=102
		7:
			g.draw_rect(Rect2(0,0,480,300),W)
			for i in 7:g.draw_rect(Rect2(51+55*i,55+84*sin(a*PI+i*0.32),27,34),Color(K,i*0.11))
			x=344-158*a
			dir=-1
		8:
			for i in 7:PrintArt.face(g,[15,280-i*17,178,203-i*19,465,242-i*19,285,291-i*17],Color(Cast.PALETTE[i]))
			x=127+21*a
			y=186
			size=154
		9:
			for i in 6:g.draw_arc(Vector2(142,153),24+i*19,0,TAU*(0.6+0.4*a),36,Color(Cast.PALETTE[i]),6)
			x=341
			dir=-1
			size=228
	g.draw_set_transform(Vector2.ZERO,0)
	Cast.draw(g,clampi(who,0,6),r.position+Vector2(x,y)*h,size*h,dir,u,a,sin(u*6) if id==0 else 0.0)
	P.grain(g,r,0.19)

