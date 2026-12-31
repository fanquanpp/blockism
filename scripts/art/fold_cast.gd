extends RefCounted
## Coordinates are relative to the shoes. Each arm hinges at the shoulder.
const PAPER=Color("fff2d6")
const SKIN=Color("f6cbac")
const DARK=Color("252334")
const SILVER=Color("a8afbb")
const PALETTE=["d52a35","f4bf22","1561ad","b989e1","fff6dc","f68136","737987"]
const HAIR=["551f31","93502a","192949","483356","554e50","783322","35313e"]

static func poly(g,p:Array,c:Color) -> void:
	PrintArt.face(g,p,c)

static func limb(g,a:Vector2,b:Vector2,w:float,c:Color) -> void:
	var v:=(b-a).normalized().orthogonal()*w
	g.draw_colored_polygon(PackedVector2Array([a-v,a+v,b+v*0.67,b-v*0.67]),c)

static func draw(g,who:int,feet:Vector2,height:float,look:int,u:float,gesture:float,walk:=0.0,tilt:=0.0) -> void:
	var dye:=Color(PALETTE[who])
	var hair:=Color(HAIR[who])
	var shadow:=dye.darkened(0.36)
	var lining:=PAPER.lerp(dye,0.22)
	var wind:=sin(u*2.0+who)*4
	var scale:=height/176.0
	g.draw_set_transform(feet,tilt,Vector2(scale*look,scale))
	var rise:=absf(walk)*4.0
	for side in [-1,1]:
		var step:float=walk*side
		var heel:=Vector2(side*10+step*20,-5-minf(0,-step)*(-7))
		var knee:=Vector2(side*10+step*11+4,-31-rise)
		limb(g,Vector2(side*10,-65),knee,8,DARK)
		limb(g,knee,heel,6,shadow if side==1 else DARK)
		g.draw_line(heel,heel+Vector2(12,0),DARK,9)
		g.draw_line(heel+Vector2(-4,4),heel+Vector2(17,4),lining,2)
	if who==0:
		poly(g,[-16,-150,-38,-161,-63,-135+wind,-43,-140,-53,-119+wind,-24,-131],hair)
		poly(g,[-22,-150,-28,-154,-35,-138,-26,-137],dye)
	elif who in [1,3,6]:
		var end:float=[0,-74,0,-44,0,0,-27][who]
		poly(g,[-25,-149,17,-146,24,end-7,-6,end-20,-40+wind,end],hair)
		poly(g,[-25,-136,-26+wind,end-25,-40+wind,end],SILVER if who==6 else hair.lightened(0.24))
	elif who==4:
		g.draw_circle(Vector2(-20,-156),16,hair)
		g.draw_line(Vector2(-34,-167),Vector2(-9,-148),PAPER,3)
	elif who==5:
		for j in 4:g.draw_circle(Vector2(-21-j*5+wind,-131+j*12),10-j,hair)
	# Far arm, folded waist and near arm are independent silhouettes.
	limb(g,Vector2(15,-108),Vector2(29-walk*12,-73),10,shadow)
	poly(g,[-19,-120,17,-119,21,-83,-19,-81],dye)
	poly(g,[-19,-118,2,-101,-9,-82,-23,-81],shadow)
	poly(g,[-10,-123,14,-124,5,-101],lining)
	match who:
		0:
			poly(g,[-20,-89,21,-87,39,-55,3,-61,-38,-48],dye)
			poly(g,[-20,-86,33,-57,17,-53,-26,-75],PAPER)
			poly(g,[-19,-119,-60+wind,-101,-46,-99,-76,-88+wind,-12,-105],dye)
			poly(g,[-19,-119,-61,-101,-12,-110],lining)
		1:
			for j in 3:
				var y:= -37-j*10
				var w:=45-j*6
				poly(g,[-16,-91,17,-91,w,y-3,3,y+4,-w,y-4+wind],lining if j==1 else dye)
			poly(g,[-32,-104,-12,-125,15,-124,33,-99,2,-107,-21,-87],Color("ded0b5"))
			poly(g,[-12,-123,2,-107,-21,-87],PAPER)
		2:
			poly(g,[-23,-85,23,-85,27,-49,0,-55,-31,-48],DARK)
			poly(g,[-25,-119,1,-96,-16,-69,-33,-77],lining)
			poly(g,[1,-96,19,-121,29,-72,12,-76],Color("5eaed1"))
			poly(g,[-8,-84,2,-94,13,-84,1,-75],PAPER)
		3:
			poly(g,[-22,-104,21,-105,29,-33,-12,-52,-19,-27],Color("554066"))
			for j in 3:
				poly(g,[-22+j*9,-119,9+j*5,-104,7-j*22+wind,-38-j*9,-43+wind,-68],Color(dye,0.55))
			g.draw_line(Vector2(-20,-110),Vector2(-37+wind,-48),lining,3)
		4:
			poly(g,[-16,-95,18,-95,32,-41,-27,-41],PAPER)
			poly(g,[-17,-118,19,-84,-16,-53,3,-84],SILVER)
			g.draw_line(Vector2(-21,-91),Vector2(25,-73),DARK,5)
			g.draw_rect(Rect2(8,-80,19,19),shadow)
			g.draw_line(Vector2(22,-94),Vector2(18,-70),DARK,3)
		5:
			poly(g,[-25,-91,19,-93,42,-59,4,-64,-38,-54],dye)
			poly(g,[-23,-112,33,-74,15,-70],PAPER)
			g.draw_line(Vector2(-24,-78),Vector2(17,-113),DARK,5)
			for j in 3:g.draw_arc(Vector2(-15,-67),9+j*3,0,TAU,16,lining,2)
		6:
			for j in 3:poly(g,[-22,-104,17,-116,37-j*8,-17-j*19,-9,-30-j*16,-34,-14-j*26],dye.darkened(0.16*j))
			g.draw_line(Vector2(4,-108),Vector2(5,-40),SILVER,2)
			g.draw_arc(Vector2(6,-108),7,0,TAU,18,PAPER,3)
	var elbow:=Vector2(-22+15*gesture,-78-14*gesture)
	var wrist:=Vector2(-13+60*gesture+walk*11,-63-52*gesture)
	limb(g,Vector2(-18,-110),elbow,12,shadow)
	limb(g,elbow,wrist,12 if who in [1,3] else 9,dye)
	limb(g,wrist.lerp(elbow,0.3),wrist,8,lining)
	g.draw_circle(wrist,5,SKIN)
	if who==0:poly(g,[wrist.x-7,wrist.y,wrist.x+8,wrist.y-3,wrist.x-9,wrist.y+20+wind],dye)
	# Cut-paper profile and hairline.
	g.draw_circle(Vector2(-2,-146),27,hair)
	poly(g,[-17,-152,18,-161,24,-140,29,-134,23,-132,19,-122,7,-117,-13,-124],SKIN)
	poly(g,[-28,-148,-12,-170,17,-167,26,-153,8,-155,-2,-137,-6,-148,-18,-117],hair)
	poly(g,[-25,-151,-14,-165,10,-160,-12,-157],hair.lightened(0.26))
	if who==2:poly(g,[-27,-154,-5,-143,-11,-117,-30,-120],hair)
	if who==1:poly(g,[-17,-156,-8,-161,-1,-146,-21,-145],dye)
	if who==3:g.draw_line(Vector2(-14,-159),Vector2(-5,-148),PAPER,3)
	if who==6:poly(g,[-24,-157,-10,-168,16,-164,-6,-159,-17,-136],SILVER)
	if who==5:g.draw_arc(Vector2(-10,-133),5,0,TAU,12,dye,3)
	match who:
		0:
			poly(g,[-25,-153,-5,-179,14,-169,31,-149,8,-158,-3,-142,-5,-157],hair)
			poly(g,[-24,-157,-6,-165,-9,-161,-31,-149],dye)
		1:
			g.draw_circle(Vector2(-24,-130),10,hair)
			poly(g,[-13,-161,3,-171,20,-160,17,-148,9,-155,5,-144],hair)
			poly(g,[-15,-156,-10,-165,-2,-149,-19,-148],dye)
		2:
			poly(g,[-26,-167,14,-167,29,-151,-8,-151,-8,-126,-27,-119],hair)
			g.draw_line(Vector2(-24,-153),Vector2(-9,-157),dye,4)
		3:
			poly(g,[-21,-171,3,-175,19,-164,9,-146,6,-156,-5,-132,-13,-146],hair)
			poly(g,[-22,-154,-17,-159,-12,-154,-17,-149],PAPER)
		4:
			poly(g,[-16,-160,5,-174,21,-160,5,-157,-4,-138],hair)
			g.draw_line(Vector2(-28,-160),Vector2(-7,-167),PAPER,4)
		5:
			poly(g,[-26,-121,-28,-151,-8,-165,-22,-130,-15,-119],hair.lightened(0.28))
			g.draw_arc(Vector2(-8,-130),7,0,TAU,14,dye,3)
	var brow:int=[3,-2,1,-4,0,2,-3][who]
	g.draw_line(Vector2(10,-145),Vector2(19,-145+brow),hair,2)
	g.draw_circle(Vector2(16,-139),3,DARK)
	g.draw_circle(Vector2(17,-140),1,PAPER)
	g.draw_line(Vector2(15,-129),Vector2(21,-129+(-2 if who in [0,1,5] else 1)),hair,1.5)
	g.draw_set_transform(Vector2.ZERO,0)

