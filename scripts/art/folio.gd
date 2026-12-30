extends RefCounted
## Editable illustrations for the field guide. Uses the same actor plates and city
## measurements as the world, with a fixed time cursor for replay or still frames.
const NIGHT := Ink.NIGHT
const PAPER := Ink.PAPER
const GOLD := Ink.GOLD
const RED := PrintArt.RED

static func pigment(key: String) -> Color:
	match key:
		"well": return Ink.MINT
		"wing": return Color("c3a2ff")
		"skylight": return Ink.BLUE
		"eye","mark","cinder","speed": return Color("fc8059")
		"gravity","water","memory","mover","ice","timed": return Ink.BLUE
		"negative","veil","wall","grey": return Color("bda6f6")
		"trace","lift","rope","swing","knot": return Ink.MINT
	return GOLD

static func location(game: Main, key: String) -> CitySection:
	for id in Main.itinerary():
		var section := game.street(id)
		if key in section.definition.kinds: return section
	return null

static func cut(g: Node2D, rect: Rect2, ink: Color, notch: float) -> void:
	var a := rect.position
	var b := rect.end
	PrintArt.face(g,[a.x,a.y, b.x,a.y, b.x,b.y-notch, b.x-notch,b.y, a.x,b.y],ink)

static func binding(g: Node2D, frame: Rect2, dye: Color, tab: int, page: int) -> void:
	var a := frame.position
	var width := frame.size.x
	var height := frame.size.y
	var side := 399.0
	for j in 5:
		var delta := 3*(5-j)
		cut(g,Rect2(a+Vector2(delta*0.71,delta),frame.size),Color(Color.BLACK,0.145),22)
	cut(g,Rect2(a+Vector2(1,6),frame.size),Color("70594c"),22)
	cut(g,Rect2(a+Vector2(1,3),frame.size),Color("bdab91"),22)
	cut(g,frame,PAPER,22)
	preload("res://scripts/art/story_print.gd").grain(g,frame.grow(-12),0.11)
	g.draw_rect(Rect2(a,Vector2(side,height)),NIGHT.lerp(dye,0.085))
	g.draw_line(a,a+Vector2(side,0),dye,2)
	g.draw_line(a,a+Vector2(0,height),Color(dye,0.4),1.5)
	g.draw_set_transform(a)
	for j in 12:
		var v := pow(1-j/12.0,2)
		g.draw_rect(Rect2(side+j*2,0,2,height),Color(Color("53371f"),v*0.22))
		g.draw_rect(Rect2(side-2-j*2,0,2,height),Color(Color.BLACK,v*0.28))
	for i in 8:
		var anchor := Vector2(side,33+i*51)
		g.draw_line(anchor-Vector2(0,9),anchor+Vector2(0,9),Color("907d65"),3,true)
		g.draw_line(anchor-Vector2(1,8),anchor+Vector2(-1,8),PAPER,1,true)
	PrintArt.face(g,[width-22,height-22,width,height-22,width-22,height],Color("c6b399"))
	for i in 3:
		g.draw_rect(Rect2(width-68+11*i,0,9,28),dye if tab==i else Color("262524"))
	for j in 9:
		var x := width-84+j*6
		g.draw_line(Vector2(x,399),Vector2(x,411-j%3*2),Color("796a5c"),1 if (j+page)%3 else 3)
	g.draw_set_transform(Vector2.ZERO)

static func print_sky(g: Node2D, center: Vector2, dye: Color, time: float, seed_id: int) -> void:
	var t := time*TAU/4.3
	var tone := NIGHT.lerp(dye,0.1)
	g.draw_set_transform(center)
	var sky := Rect2(-179,-137,358,258)
	# Offset stock and two folded corners frame the action without obscuring its path.
	var a := sky.position
	var b := sky.end
	g.draw_colored_polygon([a+Vector2(4,6),Vector2(b.x+4,a.y+6),b+Vector2(4,6),Vector2(a.x+4,b.y+6)],Color(Color.BLACK,0.22))
	g.draw_rect(sky,tone)
	PrintArt.face(g,[-179,-137,120,-137,-179,78],Color(dye,0.058))
	PrintArt.face(g,[-179,78,120,-137,179,-137],Color(PAPER,0.043))
	g.draw_line(Vector2(-179,78),Vector2(120,-137),Color(PAPER,0.11),1,true)
	var ink := NIGHT.lerp(dye,0.37)
	var sun := Vector2(68+sin(seed_id*17.0)*36,-55+sin(t)*4)
	g.draw_circle(sun,61,NIGHT.lerp(dye,0.41),true,-1,true)
	for i in 6:
		var dist := 60-i*3.3
		g.draw_line(sun+Vector2(-dist,7+7*i),sun+Vector2(dist,7+7*i),tone,1+i*0.63,true)
	for j in 7:
		var x := fposmod(154.78*j+seed_id*59.0,245)-164+cos(t+j)*8
		var y := fposmod(18.01*j+seed_id*37.0,134)-103
		g.draw_line(Vector2(x,y),Vector2(x+36+6*j,y-11-j*2),Color(PAPER,0.27),1+j%3,true)
	for i in 10:
		var x := -165+i*35
		g.draw_line(Vector2(x,-132),Vector2(x,116),Color(PAPER,0.06),1)
		g.draw_line(Vector2(x,-133),Vector2(x,-130),Color(PAPER,0.5),1)
	for i in 24:
		var x := -178+i*14.7
		var y := 75.0-fposmod((i*83.76+seed_id*36.3)*(i+1),130)
		var col := tone.darkened(0.27+(i%3)*0.10)
		PrintArt.face(g,[x,y,x+9,y-5,x+13,y,x+13,121,x,121],col)
		PrintArt.face(g,[x+9,y-5,x+13,y,x+13,121],col.lerp(dye,0.18))
		if i%4==1:
			g.draw_line(Vector2(x+8,y),Vector2(x+8,y-21),col,2)
			g.draw_rect(Rect2(x+6,y-23,4,4),dye)
		for k in 3:
			g.draw_rect(Rect2(x+(k%2)*4+3,y+7+k*7,3,3),Color(ink,0.78))
	for i in 8:
		var x := -178+i*44.5
		var y := 79+21*sin(i*51.3+seed_id)
		PrintArt.face(g,[x,121,x+18,y,x+44.5,121],NIGHT.lerp(dye,0.22))
		PrintArt.face(g,[x,121,x+18,y,x+4,121],NIGHT.lerp(dye,0.1))
	for i in 14:
		var p := Vector2(-160+fposmod(i*77.1,320)+cos(t+i)*7,-103+fposmod(i*59.7,181)+sin(t+i)*11)
		g.draw_line(p,p+Vector2(3,-2),Color(PAPER,0.57),1.5,true)
	preload("res://scripts/art/story_print.gd").grain(g,sky,0.108)
	PrintArt.face(g,[157,-137,179,-137,179,-115],dye)
	PrintArt.face(g,[157,-137,179,-115,154,-112],Color(NIGHT,0.69))
	PrintArt.face(g,[157,-137,179,-115,159,-118],PAPER)
	for p in [sky.position,sky.end]:
		var direction := -signf(p.x)
		g.draw_line(p,p+Vector2(15*direction,0),dye,2)
		g.draw_line(p,p+Vector2(0,15*direction),dye,2)
	g.draw_set_transform(Vector2.ZERO)

static func companion(g: Node2D, center: Vector2, page: int, time: float) -> void:
	var t := time/4.3
	var u := smoothstep(0.08,0.88,t)
	g.draw_set_transform(center)
	match page:
		0:
			PrintArt.slab(g,Rect2(-170,74,118,28),RED)
			PrintArt.slab(g,Rect2(72,-7,96,109),RED)
			var pts := PackedVector2Array()
			for j in 33:
				pts.append(run_arc(j/32.0))
			for j in 16:
				g.draw_line(pts[j*2],pts[j*2+1],Color(PAPER,0.44),1.5,true)
			for i in range(4,0,-1):
				var trace := run_arc(clampf(u-i*0.032,0,1))
				Ink.actor(g,0,trace,62,Color(Color.WHITE,0.21-i*0.04))
			var at := run_arc(u)
			Ink.actor(g,0,at,62)
			if u>0.39 and u<0.6:
				Ink.stamp(g,"jump",run_arc(0.39)+Vector2(0,59),39,PAPER)
		1:
			PrintArt.slab(g,Rect2(-170,86,340,22),GOLD)
			var peak := clampf((u-0.44)/0.56,0,1)
			var first := clampf(u/0.44,0,1)
			var sq := sin(PI*clampf((u-0.41)/0.11,0,1))
			var h := 92-sq*18
			Ink.actor(g,1,Vector2(-16,86-h/2),h)
			var at := Vector2(-122+106*first+130*peak,59-92*first-60*4*first*(1-first)-94*4*peak*(1-peak)+92*peak+sq*18)
			Ink.actor(g,0,at,55)
			if u<0.41:
				g.draw_line(Vector2(-59,-25),Vector2(-59+86*first,-25),GOLD,4)
			if peak>0 and peak<0.34:
				Ink.stamp(g,"jump",Vector2(44,-21),37,GOLD)
		2:
			PrintArt.slab(g,Rect2(-169,84,338,19),Ink.BLUE)
			PrintArt.slab(g,Rect2(-169,-112,338,19),Ink.BLUE)
			var y := 59-128*smoothstep(0.14,0.45,u)+128*smoothstep(0.69,0.91,u)
			var hit := u>0.47
			Ink.stamp(g,"gravity",Vector2(18,-62),42,Ink.MINT if hit else GOLD)
			Ink.dash(g,Vector2(-71,80),Vector2(-71,-85),Color(PAPER,0.45))
			Ink.actor(g,4,Vector2(-71,y),56)
			Ink.actor(g,2,Vector2(-19+139*u,y),48)
			Ink.stamp(g,"water",Vector2(-17,60),44,Ink.BLUE)
		3:
			PrintArt.slab(g,Rect2(-170,85,340,19),Color("bca2ec"))
			for i in 2:
				var x := -34+i*54
				g.draw_rect(Rect2(x,-123,16,208),Color(Color("cdadfb"),0.28))
				for j in 15:
					g.draw_line(Vector2(x,-108+j*13),Vector2(x+16,-121+j*13),Color("b396da"),1.5,true)
			var at := Vector2(-122+246*u,34)
			var a := 1.0-smoothstep(0.1,0.2,u)*0.75+smoothstep(0.8,0.9,u)*0.75
			Ink.actor(g,3,at,100,Color(Color.WHITE,a))
			g.draw_rect(Rect2(at-Vector2(25,50),Vector2(50,100)),Color(PAPER,1-a),false,2,true)
			Ink.stamp(g,"phase",at-Vector2(0,80),34)
		4:
			PrintArt.slab(g,Rect2(-170,78,93,25),PAPER)
			PrintArt.slab(g,Rect2(77,78,93,25),PAPER)
			var x := -115+230*smoothstep(0.31,0.97,u)
			Ink.dash(g,Vector2(-77,78),Vector2(77,78),PAPER)
			var p := smoothstep(0.04,0.31,u)
			g.draw_line(Vector2(-77,78),Vector2(-77+154*p,78),PAPER,5)
			if p<1:
				Ink.stamp(g,"chalk",Vector2(-77+154*p,56),32)
			else:
				g.draw_rect(Rect2(-77,81,154,7),Color(Ink.MINT,0.67))
			Ink.actor(g,4,Vector2(x,46),65)
		5:
			PrintArt.slab(g,Rect2(-170,-9,69,23),Color("fc8d4f"))
			PrintArt.slab(g,Rect2(101,-9,69,23),Color("fc8d4f"))
			var pivot := Vector2(0,-105)
			var at := pivot+Vector2.from_angle(lerpf(2.66,0.48,u))*151
			g.draw_arc(pivot,151,0.48,2.66,42,Color(PAPER,0.34),1.3,true)
			g.draw_line(pivot,at,GOLD,4,true)
			Ink.stamp(g,"swing",pivot,43,GOLD)
			Ink.actor(g,5,at,58)
	g.draw_set_transform(Vector2.ZERO)

static func run_arc(u: float) -> Vector2:
	var x := -125+242*u
	var first := minf(u/0.39,1)
	var second := maxf(0,(u-0.39)/0.61)
	return Vector2(x,44-59*first-22*second-24*4*first*(1-first)-58*4*second*(1-second))

static func memory(g: Node2D, center: Vector2, strip: CitySection, time: float, dye: Color, seen: bool, marked: bool) -> void:
	g.draw_set_transform(center)
	if not seen:
		for i in 3:
			var v := 0.5+0.5*sin(time*TAU/4.3+i)
			Ink.stamp(g,"mark",Vector2((i-1)*59,-17+v*9),47,Color(PAPER,0.21+v*0.39))
	else:
		var scale_x := 321.0/strip.length
		var crest := Vector2.ZERO
		for item in strip.pieces:
			var x := -161+maxf(0,item.base.x)*scale_x
			var w := minf(item.width+minf(item.base.x,0),strip.length-maxf(0,item.base.x))*scale_x
			var y := 46-item.base.y*14
			if w<0:
				continue
			match item.kind:
				"floor","thin","trace","lift","memory","pigment","timed","mover":
					g.draw_rect(Rect2(x,y,w,8 if item.kind=="floor" else 3),dye)
					g.draw_line(Vector2(x,y),Vector2(x+w,y),PAPER,2)
					if item.kind=="floor":
						g.draw_line(Vector2(x+3,y+8),Vector2(x+3,65),Color(dye,0.42),3)
				"keys","gravity","pad","water","rope","swing","knot","ghost","stamp","scale","relay","bellows","chime":
					Ink.stamp(g,item.kind,Vector2(x+w/2,y-14),19,PAPER)
				"mark":
					crest = Vector2(x+w/2,y-19)
		var v := sin(time*TAU/4.3)
		Ink.stamp(g,"mark",crest+Vector2(0,v*5),35,Ink.GOLD if marked else Color(PAPER,0.6))
		for j in strip.cast.size():
			Ink.actor(g,strip.cast[j],Vector2((j-(strip.cast.size()-1)*0.5)*52,91),36)
	g.draw_set_transform(Vector2.ZERO)
