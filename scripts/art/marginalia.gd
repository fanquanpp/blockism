extends RefCounted
## Stage directions for each recovered work. Symbols are shared, compositions are not.
const P=preload("res://scripts/art/story_print.gd")
const W=P.PAPER
const K=P.BLACK
const Y=Ink.GOLD
const B=P.COBALT
const R=P.VERMILION
const M=Ink.MINT
const C=[R,Y,B,Color("ba8dcf"),W,Color("ee8244")]
var g:CanvasItem

func box(x,y,w,h,col):
	g.draw_rect(Rect2(x,y,w,h),col)
func disc(x,y,r,col):
	g.draw_circle(Vector2(x,y),r,col)
func edge(x,y,x2,y2,col,w=3):
	g.draw_line(Vector2(x,y),Vector2(x2,y2),col,w)
func tri(x,y,x2,y2,x3,y3,col):
	PrintArt.face(g,[x,y,x2,y2,x3,y3],col)
func cat(x,y,k,col):
	tri(x-40*k,y,x-34*k,y-48*k,x+6*k,y-4*k,col)
	tri(x+40*k,y,x+34*k,y-48*k,x-6*k,y-4*k,col)
	disc(x,y,38*k,col)
	for dx in [-15,15]:edge(x+(dx-6)*k,y,x+(dx+5)*k,y+1,K,3*k)
	tri(x-4*k,y+7*k,x+4*k,y+7*k,x,y+12*k,K)
func petal(x,y,k,col):
	for i in 6:
		var v:Vector2=Vector2.from_angle(i*PI/3)*k
		disc(x+v.x,y+v.y,k*0.63,col)
	disc(x,y,k*0.52,K)
func house(x,y,k,col):
	box(x-35*k,y-43*k,70*k,53*k,col)
	tri(x-48*k,y-43*k,x,y-86*k,x+48*k,y-43*k,col.darkened(0.31))
	box(x-20*k,y-27*k,15*k,19*k,Y)
	box(x+6*k,y-36*k,18*k,46*k,K)
func letter(x,y,k):
	box(x,y,96*k,62*k,W)
	tri(x,y,x+96*k,y,x+48*k,y+39*k,Color("c8ae88"))
	disc(x+48*k,y+37*k,8*k,R)
func cloud(x,y,k,col):
	for j in 3:disc(x+j*32*k,y,24*k if j!=1 else 36*k,col)
func star(x,y,k):
	for i in 4:
		var v:=Vector2.from_angle(i*PI/2)
		var a:=Vector2(x,y)
		g.draw_colored_polygon(PackedVector2Array([a-v.orthogonal()*k*0.27,a+v*k,a+v.orthogonal()*k*0.27]),Y)
func boat(x,y,k):
	tri(x-62*k,y,x+58*k,y,x,y+39*k,W)
	tri(x-36*k,y,x+5*k,y-54*k,x+5*k,y,R)
	tri(x+5*k,y-54*k,x+32*k,y,x+5*k,y,K)
func bird(x,y,k):
	disc(x,y,16*k,W)
	tri(x,y,x-36*k,y-16*k,x-18*k,y+13*k,B)
	tri(x+14*k,y-5*k,x+28*k,y,x+14*k,y+6*k,Y)
	disc(x+7*k,y-5*k,2*k,K)
func moon(x,y,k):
	disc(x,y,75*k,W)
	disc(x+20*k,y-19*k,69*k,K)
func rain(u):
	for j in 46:
		var x:=14+j*109%451
		var y:=fmod(j*77.0+u*72,278.0)
		edge(x,y,x-6,y+17,M,2)
func chair(x,y,k):
	box(x,y,16*k,149*k,R)
	box(x,y+73*k,101*k,14*k,R)
	box(x+85*k,y+73*k,14*k,76*k,R)
func pencil(x,y,size):
	edge(x,y,x+size,y-size,Y,15)
	tri(x,y-10,x+10,y,x-8,y+8,K)

func draw(ui,r:Rect2,n:int,time:float):
	g=ui
	g.draw_set_transform(r.position,0,r.size/Vector2(480,300))
	var u:=2.4 if SettingsManager.reduced_motion else time
	var v:=sin(u)
	var a:float=0.5-0.5*cos(u*0.81)
	var d:float=sin(2*u)
	box(0,0,480,300,K)
	match n:
		16:
			tri(0,300,119,151,287,300,B)
			tri(160,300,374,124,480,300,P.COBALT.darkened(0.29))
			edge(397-256*a,26+144*a,448-256*a,7+144*a,W)
			star(397-256*a,26+144*a,18)
		17:
			moon(219,142,1.55)
			cat(210,161,1.22,SILVER)
			edge(171,184,149,261,SILVER,12)
			star(394,62,10+4*v)
		18:
			box(0,218,480,82,B)
			edge(243,233,243,202-112*a,M,8)
			tri(243,207,142,165,190,205,M)
			petal(243,202-112*a,12+29*a,R)
		19:
			for i in 7:tri(0,165+i*18,265+67*sin(i+u),136+i*21,480,183+i*17,W if i==3 else B)
			boat(330-171*a,151+7*v,1.2)
		20:
			for j in 3:
				var x:=24+141*j+17*v
				box(x,111,136,64,B)
				for k in 6:box(x+6+21*k,127,14,23,Y)
			edge(0,181,480,181,W)
			star(434+17*v,169,7)
		21:
			box(0,0,480,300,Color("bb693b"))
			box(0,183,480,117,W)
			cat(147,132+8*v,1.5,Y)
			for j in 3:disc(253+71*j,207,26+4*sin(j+u),P.OCHRE)
		22:
			tri(81+89*a,0,478,288,170,288,Y)
			for i in 6:edge(30,202+i*14,434,202+i*14,B,6)
			cat(181+134*a,174,1.0,W)
		23:
			box(0,194,480,106,B)
			cat(232,122+9*v,1.2,W)
			box(118,150+9*v,224,85,P.OCHRE)
			tri(118,150+9*v,62,119+9*v,211,150+9*v,Y)
		24:
			cat(82,218,1.24,W)
			for j in 4:g.draw_arc(Vector2(139,178),32+j*25+8*v,-0.7,0.25,24,Y,5)
			bird(367,94+10*d,2.0)
		25:
			edge(0,46,480,89,W)
			for j in 3:
				var x:=81+j*130
				var y:=56+12*j+int(j==2)*77*a
				box(x,y,43,97,C[j])
				box(x-29,y+70,68,31,C[j])
		26:
			disc(245,155,131,W)
			for j in 6:
				var z:=Vector2.from_angle(j*PI/3+0.1*v)*90
				disc(245+z.x,155+z.y,28,C[j].darkened(0.16))
				for k in [-6,6]:disc(245+z.x+k,155+z.y,3,K)
		27:
			moon(352,87,0.77)
			cat(142,157,1.2,Y)
			for j in 6:tri(0,190+j*22,480,116+j*26,480,154+j*26+5*v,B if j%2 else R)
		28:
			for j in 9:tri(maxi(0,54*j-33),280,54*j+14,32+24*sin(u+j),54*j+49,280,Color("32594e"))
			house(234,249,1.95,W)
			cat(219,191,0.54,Y)
		29:
			rain(u)
			for j in 8:petal(33+j*59,224+19*sin(j),14+5*sin(j+u),C[j%6])
		30:
			tri(134,184,241,18,344,184,B)
			disc(239,177,104,B)
			for j in 3:house(182+j*57,210+v*6,0.67,W)
		31:
			for j in 6:g.draw_arc(Vector2(217,263),201-j*16,PI,TAU,40,C[j],12)
			edge(203+78*v,131,286+78*v,278,W,5)
		32:
			for j in 6:edge(6,57+35*j,142+a*99,41+35*j,B,2)
			var x:=154+183*a
			tri(x-72,147,x+57,69+v*36,x,182,M)
			tri(x-72,147,x,182,x+63,178,B)
		33:
			disc(99,78,58,Y)
			tri(0,267,450,167,480,300,M)
			letter(188,120+28*a,1.34)
			disc(363,155+23*a,21,B)
		34:
			tri(0,0,480,0,0,151,R)
			for j in 5:edge(40+86*j,130-j*26,40+86*j,183+7*v,Y,5)
			bird(240,209,2.1)
		35:
			for j in 7:house(40+j*65,213-42*sin(j),0.82,B)
			for j in 3:cloud(71+118*j+67*v,172+16*j,1.47,Color(W,0.7))
		36:
			letter(53,49,1.41)
			boat(206+122*a,210+14*v,1.42)
			edge(13,258,463,258,M)
		37:
			disc(161,142,104,Y)
			var hand:=Vector2.from_angle(u)*82
			edge(161,142,161+hand.x,142+hand.y,K,8)
			edge(161,142,139,86,K,8)
			cat(334,198,1.51,W)
		38:
			box(85+47*a,73,229,124,Y)
			for j in 7:box(116+47*a+24*j,89,13,44,K)
			tri(20,122,460,162,224,289,B)
		39:
			box(49,22,382,254,W)
			for j in 7:edge(81,54+j*26,416,54+j*26,SILVER)
			for j in 5:disc(277+j*28,206+v*6,10,C[j])
		40:
			box(0,0,480,300,W)
			edge(37,241,145+135*a,241,B,5)
			pencil(146+135*a,232,157)
		41:
			tri(44,300,185,0,468,300,R)
			cloud(128,189+v*9,0.98,W)
			cloud(232,116-v*8,0.65,M)
		42:
			box(34,214,414,14,W)
			cat(241,166,1.21,SILVER)
			for j in 3:tri(178+j*41,112,199+j*41,61+11*sin(u+j),221+j*41,112,Y)
		43:
			for j in 9:box(j*34,84+26*sin(j),28,156-26*sin(j),C[j%6])
			house(388,223+6*v,1.34,W)
		44:
			rain(u)
			tri(79,139,253,42+15*v,411,139,R)
			edge(255,135,255,247,Y,6)
			g.draw_arc(Vector2(233,247),22,0,PI,20,Y,6)
		45:
			box(125,133,175,118,W)
			box(144,156,138,78,B)
			g.draw_arc(Vector2(300,192),39,-PI/2,PI/2,20,W,13)
			star(219,41+146*a,29)
		46:
			disc(236,144,108,Y)
			for j in 4:disc(358-85*a,67+j*50,40,K)
		47:
			g.draw_arc(Vector2(240,170),146,PI,TAU,36,M,11)
			for j in [71,352]:box(j,142,56,99,W)
			for j in 3:house(161+j*76,202+12*sin(u+j),0.83,R)
		48:
			for j in 8:box(j*60,240-j*29,60,60+j*29,B)
			for j in 4:g.draw_arc(Vector2(390,267),44+j*30+7*v,PI,PI*1.5,20,W,4)
		49:
			for j in 9:
				box(31+j*47,68,43,167+12*sin(j+u),W)
				if j%3!=2:box(64+j*47,68,21,101,K)
		50:
			tri(133,279,199,97,251,279,W)
			box(163,62,73,46,R)
			tri(236,69,465,8+38*a,465,136+25*a,Y)
			cat(323,231,0.9,SILVER)
		51:
			for j in 6:
				var x:=45+j*72
				var y:=126+66*sin(u*0.75+j*1.72)
				tri(x-32,y,x+27,y-36,x+11,y+42,C[j])
				tri(x-32,y,x+11,y+42,x-25,y+21,C[j].darkened(0.34))
		52:
			edge(115,32,115,273,W,6)
			tri(119,33,384,73+31*d,119,166,R)
			for j in 4:edge(180+j*31,187+j*20,452,175+j*20,Y)
		53:
			for i in 9:edge(190 if i%2 else 302,264-i*(13+11*a),302 if i%2 else 190,264-(i+1)*(13+11*a),Y,7)
			disc(248,113-83*a,24,W)
		54:
			house(157,179,1.82,W)
			tri(274,127,424,127,352,238+26*v,B)
			box(294,57,109,70,R)
		55:
			disc(232,104,72,Y)
			for j in 5:box(maxf(0,j*38-41*a),0,35,237+31*sin(j),C[3])
			box(274+134*a,0,72,300,B)
		56:
			house(174,217,1.85,W)
			pencil(226+33*v,208,147)
		57:
			for x in [73,399]:box(x,47,19,244,P.OCHRE)
			edge(82,65,231,126+31*v,W,6)
			edge(231,126+31*v,409,65,W,6)
			boat(205,230,0.73)
		58:
			box(42,38,184,218,W)
			box(254,38,184,218,SILVER)
			for i in [-1,1]:disc(240+i*(110-46*a),146,48,R if i==1 else B)
		59:
			edge(0,228,480,183,M,12)
			bird(154,190,1.68)
			bird(288,158+11*d,1.36)
		60:
			letter(73,69,2.36)
			pencil(259,224+21*v,132)
		61:
			for j in 4:
				var y:=104+56*sin(j*2+u*(1+j%2))
				box(57+j*104,y,37,67,C[j])
				disc(76+j*104,y+62,25,C[j])
		62:
			disc(178,150,131,W)
			for j in 4:
				var x:=117+j%2*116
				var y:=89+floori(j/2.0)*116
				disc(x,y,46,P.OCHRE)
				disc(x-11,y-9,6,K)
			disc(386,214-118*a,41,Y)
		63:
			chair(211,110,1.07)
			tri(18,0,268,0,387,300,Color(Y,0.23+0.1*v))
		64:
			box(88,46,204,133,R)
			box(144,76,112,21,K)
			box(175,179,32,119,R)
			letter(212+96*a,99+53*a,1.45)
		65:
			for i in 5:edge(9,51+i*39,471,151+i*33,C[i],17)
			cloud(97+124*a,137,1.99,SILVER)
		66:
			box(71,22,344,255,W)
			for i in 6:box(94,44+i*29,203+31*sin(i),5,B)
			pencil(107+149*a,240,95)
		67:
			moon(173,113,1.16)
			cat(176,128,0.8,SILVER)
			for j in 3:house(82+j*142,285,0.74+v*0.02,B)
		68:
			g.draw_rect(Rect2(106,21,268,248),W,false,11)
			box(232,26,10,240,W)
			star(343-188*a,45+132*a,18)
			box(132,197,57,62,B)
		69:
			for i in 6:
				var z:=Vector2(240,147)+Vector2.from_angle(i*PI/3+v*0.08)*109
				tri(z.x-42,z.y-15,z.x+42,z.y-23,z.x,z.y+34,C[i])
		70:
			for i in 4:
				var x:=41+i*108
				edge(x,61+i*16,x,273,W)
				tri(x,63+i*16,x+93,76+i*16+15*sin(u+i),x,131+i*16,R)
		71:
			tri(0,300,472,211,480,300,B)
			Ink.actor(g,1,Vector2(106+238*a,227-162*sin(a*PI)),57)
			star(241,41,18)
		72:
			box(0,146,480,154,B)
			house(244,136,1.13,W)
			box(205+9*v,158,78,44,SILVER)
			tri(188,202,304,202,244+9*v,263,SILVER)
		73:
			cat(256,194,1.43,W)
			tri(0,0,317+65*v,0,192,300,C[3])
			box(0,0,151,300,C[3])
			box(301+22*v,0,179-22*v,300,B)
		74:
			box(46,19,379,259,W)
			g.draw_arc(Vector2(194,158),77,0,PI*1.45+0.3*v,30,R,9)
			pencil(244,156,114)
		75:
			for j in [0,330]:
				box(j,176,151,23,P.OCHRE)
				for k in 3:box(j+25+41*k,135,7,146,SILVER)
			boat(239,222+9*v,1.07)
		76:
			rain(u)
			petal(239,148,56+5*d,Y)
		77:
			box(57,219,359,25,W)
			box(174,152,108,67,R)
			edge(227,71,227,163,M,7)
			petal(227,83,34+3*v,W)
		78:
			box(0,0,480,300,W)
			for j in 10:disc(42+37*j,124+52*sin(j+v),4,B)
			cat(362,197,1.1,Y)
			boat(96,111,0.69)
		79:
			box(0,0,480,300,B)
			disc(86+280*a,99,39,K)
			tri(86+280*a,97,24+280*a,260,144+280*a,260,K)
			for j in 5:box(33+j*104,0,12,300,W)
		80:
			for i in 11:box(26+i*40,145-73*sin(i+u),26,155+73*sin(i+u),C[i%6])
			house(246,201,1.48,W)
		81:
			disc(317,114,88,Y)
			box(0,137,480,163,B)
			for i in 12:edge(112+11*i,152+i*12,340+29*sin(i+u),152+i*12,W,2)
			boat(91+83*a,212,0.84)
		82:
			g.draw_arc(Vector2(220,140),111,0,PI,22,P.OCHRE,22)
			bird(155,125+12*v,1.8)
			bird(259,162,1.13)
		83:
			box(33,30,209,116,B)
			box(0,168,480,132,P.OCHRE)
			g.draw_arc(Vector2(324,153),84,PI,TAU,32,W,15)
			for x in [226,384]:box(x,144+6*v,43,73,K)
		84:
			tri(53,29,245,63,236,275,SILVER)
			box(246,57,173,206,W)
			tri(246,57,420,57,408,30+11*v,W)
		85:
			for i in 3:
				var x:=18+142*i+9*v
				box(x,99,138,61,B)
				for j in 6:box(x+6+21*j,114,15,19,Y)
			tri(440+9*v,99,459+9*v,159,440+9*v,159,B)
			disc(459+9*v,154,4,Y)
			letter(324,212,1.04)
		86:
			for j in 3:chair(34+153*j,94,1.03)
			disc(89+312*a,75,36,Y)
		87:
			for j in 6:cat(81+j%3*151,83+floori(j/3.0)*135,1.04+0.05*sin(u+j),C[j])
		88:
			letter(138,101,1.84)
			for i in 3:disc(205+32*i,61+8*sin(i+u),8,W)
		89:
			moon(211,138,1.4)
			cat(205,153,1.0,SILVER)
			for j in 6:box(113+j*34,172+4*sin(j+u),34,58,R if j%2 else B)
		90:
			house(155,127,1.12,W)
			for i in 6:g.draw_arc(Vector2(235,211),26+i*10+5*v,0,TAU,29,B,4)
		91:
			box(47,26,390,244,W)
			for i in 3:box(66,45+i*24,325-i*49,9,K)
			cat(283,190,1.2+0.07*v,Y)
		92:
			edge(234,0,243+41*v,140,W,4)
			tri(243+41*v,89,193+41*v,182,298+41*v,182,Y)
			disc(242+49*v,193,12,R)
		93:
			boat(62+193*a,208,0.93)
			star(394,58,32+5*v)
			edge(332,115,451,115,B,4)
		94:
			box(0,129,480,171,B)
			disc(226,159,21,Y)
			for j in [-1,1]:edge(226,167,226+j*63*a,226+31*a,W,5)
		95:
			house(241,245,2.13,W)
			tri(141,152,241,61,341,152,R)
			tri(141+11*v,156,241,54,341,156,Color(B,0.66))
		96:
			box(0,0,480,300,W)
			g.draw_rect(Rect2(163,84,139,139),Color(K,0.42+0.12*v),false,4)
			edge(0,160,152,160,R,8)
		97:
			moon(362,91,0.79)
			pencil(69,233,121)
			cat(333,233,0.81,SILVER)
			g.draw_arc(Vector2(192,197),66,PI,TAU+v*0.08,27,Y,8)
		98:
			for j in 12:
				var e:=Vector2.from_angle(j*PI/6+0.1*v)
				var center:=Vector2(240,151)
				g.draw_colored_polygon(PackedVector2Array([center,center+e*126,center+e*49+e.orthogonal()*24]),R if j%2 else Y)
			disc(240,151,20,W)
	P.grain(g,Rect2(0,0,480,300),0.18)
	g.draw_set_transform(Vector2.ZERO,0)
	g=null

const SILVER=Color("aca5a0")

