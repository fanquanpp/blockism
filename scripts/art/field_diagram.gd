class_name FieldDiagram
extends RefCounted
## Small animated prints. Only reads the world art kit, never spawns gameplay.
const PAPER := Ink.PAPER
const MINT := Ink.MINT
const BLUE := Ink.BLUE
const GOLD := Ink.GOLD
const RED := PrintArt.RED
const Art = preload("res://scripts/art/passage_ink.gd")

static func draw(g: Node2D, key: String, center: Vector2, tick: float) -> void:
	var t := fposmod(tick/4.3,1)
	var u := smoothstep(0.08,0.91,t)
	if key in ["well","shortcut","wing","skylight"]:
		route(g,key,center,tick,u)
		return
	var stride := lerpf(-115,115,u)
	var arch := sin(PI*u)
	var light := MINT if u > 0.54 else GOLD
	var point := Vector2(stride,50)
	g.draw_set_transform(center)
	var faint := Color(PAPER,0.24)
	var split := key in ["cinder","trace","memory","rope","swing","mover","lift","timed","knot"]
	if split:
		for x in [-160,85]:
			PrintArt.slab(g,Rect2(x,70,75,27),GOLD)
	else:
		PrintArt.slab(g,Rect2(-154,70,308,27),BLUE)
	match key:
		"fold":
			var portals = preload("res://scripts/art/inlays.gd")
			for side in 2:
				portals.arch(g,center+Vector2(side*164-82,66),54,tick,GOLD if side==0 else MINT,true,false,side==1,0)
			g.draw_set_transform(center)
			Ink.actor(g,0,Vector2(lerpf(-135,-82,u*2) if u<0.5 else lerpf(82,135,u*2-1),46),40,Color(PAPER,clampf(absf(0.5-u)*15,0.12,1)))

		"chime","ghost","bellows","scale","stamp","relay":
			var active := smoothstep(0.43,0.56,u)
			var ink := GOLD.lerp(MINT,active)
			g.draw_line(Vector2(-52,66),Vector2(52,66),ink,5)
			Ink.stamp(g,key,Vector2(0,-62),55,ink)
			match key:
				"scale":
					var press := lerpf(-116,24,smoothstep(0.08,0.64,u))
					Ink.actor(g,1,Vector2(-24,45),51)
					Ink.actor(g,0,Vector2(press,47-71*sin(PI*smoothstep(0.08,0.64,u))),43)
					for side in [-1,1]:
						g.draw_rect(Rect2(side*24-11,76,22,5),MINT if side<0 or u>0.61 else GOLD)
				"stamp":
					var base := lerpf(-66,84,smoothstep(0.30,0.88,u))
					var land := smoothstep(0.0,0.30,u)
					Ink.actor(g,1,Vector2(base,45),51)
					Ink.actor(g,0,Vector2(lerpf(-122,base,land),46-47*land-60*sin(PI*land)),44)
				"relay":
					Ink.actor(g,1,Vector2(lerpf(-84,0,smoothstep(0,0.39,u)),45),52)
					Ink.actor(g,0,Vector2(stride,46-110*arch),44)
					for j in 6:
						g.draw_line(Vector2(44+13*j,66),Vector2(52+13*j,66),ink,4)
				"bellows":
					var up := smoothstep(0.40,1.0,u)
					for j in 3:
						var y := 47-j*16-up*40
						g.draw_polyline(PackedVector2Array([Vector2(-23,y),Vector2(0,y-9),Vector2(23,y)]),Color(ink,1-up),3)
					Ink.actor(g,0,Vector2(lerpf(-112,0,minf(1,u*2.5))+up*110,46-149*sin(PI*up)),45)
				"ghost":
					g.draw_polyline(PackedVector2Array([Vector2(0,-20),Vector2(33,22),Vector2(0,65),Vector2(-33,22),Vector2(0,-20)]),ink,2,true)
					Ink.actor(g,3,point,46,Color(PAPER,1-0.72*arch))
				"chime":
					for i in 3:
						var x := i*77-77
						var y := 46-107*sin(PI*(x+115)/230.0)
						if i!=1:
							Ink.stamp(g,key,Vector2(x,y),30,MINT if stride>x else GOLD)
					Ink.actor(g,0,Vector2(stride,46-107*arch),43)
			g.draw_line(Vector2(141,-107),Vector2(141,66-141*smoothstep(0.50,0.76,u)),ink,7)
		"negative":
			var lit := u>0.53
			var pos := Vector2(58,32)
			var box := Rect2(33,-13,50,82)
			g.draw_rect(box,Color(MINT if lit else PAPER,0.18))
			Ink.actor(g,3,pos,74,Color(PAPER,0.86 if lit else 0.45))
			g.draw_rect(box,MINT if lit else Color(PAPER,0.75),false,3)
			if u<0.53:
				PrintArt.face(g,[58,-76,9,69,111,69],Color(RED,0.27))
			else:
				for i in 4:
					var q := pos+Vector2.from_angle(PI*0.5*i)*lerpf(59,91,u)
					g.draw_line(q,q+(q-pos).normalized()*11,Color(MINT,1-u),2,true)
			Ink.actor(g,4,Vector2(minf(stride,-18),44),52)
			if lit:
				Ink.dash(g,Vector2(-18,44),Vector2(33,27),PAPER)
			Ink.stamp(g,"eye",Vector2(59,-86),45,MINT if lit else RED)
		"cinder":
			var sprint := smoothstep(0.06,0.47,u)
			for i in range(4,-1,-1):
				var q := maxf(0,sprint-i*0.055)
				var y := 46-sin(PI*q)*110
				Ink.actor(g,0,Vector2(lerpf(-120,118,q),y),50,Color(Color.WHITE,1 if i==0 else 0.24-i*0.04))
			Ink.dash(g,Vector2(-86,30),Vector2(86,30),GOLD)
			if u>0.18:
				g.draw_line(Vector2(-85,30),Vector2(lerpf(-85,85,sprint),30),MINT if u>0.88 else RED,6)
				g.draw_line(Vector2(-85,34),Vector2(lerpf(85,24,u),34),GOLD,3)
				for j in 11:
					var x := -77+15*j
					var y := 27-fposmod(j*46+81*u,31)
					g.draw_line(Vector2(x,y),Vector2(x+2,y-4),Color(GOLD,0.6),1.6,true)
			var leap := smoothstep(0.48,0.91,u)
			Ink.actor(g,5,Vector2(lerpf(-116,0,leap),46-leap*40-sin(leap*PI)*58),47)
		"floor","thin","pigment","mark":
			var red := Vector2(stride,50-arch*142)
			if key=="floor":
				PrintArt.slab(g,Rect2(-33,10,66,60),RED)
				var stop := clampf(u*1.53,0,1)
				red = Vector2(lerpf(-115,0,stop),49-stop*60-4*stop*(1-stop)*72)
				if stop>=1:
					g.draw_circle(Vector2(0,30),12,Ink.NIGHT)
					g.draw_arc(Vector2(0,30),10,0,TAU,28,MINT,2,true)
					g.draw_circle(Vector2(0,30),4,MINT)
			elif key=="mark":
				if u<=0.52:
					preload("res://scripts/art/scan_ink.gd").seal_print(g,Vector2(0,-90),Vector2(17,23),arch)
				if u>0.42:
					for j in 10:
						var d := Vector2.from_angle(j*TAU/10.0)
						var p := Vector2(0,-90)+d*(20+(u-0.42)*40)
						g.draw_line(p,p+d*6,Color(GOLD,1-u),2,true)
			else:
				var c := RED if key=="pigment" else PAPER
				g.draw_rect(Rect2(-61,-10,122,10),c)
				red.y = minf(red.y,-30) if u>0.5 else red.y
				if key=="pigment":
					Ink.actor(g,0,Vector2(0,23),23)
				red.x = minf(red.x,36)
			Ink.actor(g,0,red,43)
		"gravity","water":
			PrintArt.slab(g,Rect2(-148,-97,296,17),BLUE)
			var level := lerpf(55,-65,smoothstep(0.16,0.64,t))
			Ink.dash(g,Vector2(-40,-80),Vector2(-40,68),faint)
			if key=="gravity":
				Ink.stamp(g,key,Vector2(99,-52),39,light)
				Ink.actor(g,2,Vector2(stride,level),32)
			else:
				Ink.stamp(g,key,Vector2(-40,45),45,BLUE)
				Ink.actor(g,2,Vector2(-43,level),32)
				Ink.actor(g,4,Vector2(47,level*0.91),42)
		"eye","grey","veil","wall","door":
			var v := lerpf(0.32,1.0,smoothstep(58,78,absf(stride)))
			if key=="eye":
				var dx := sin(t*TAU)*39
				preload("res://scripts/art/scan_ink.gd").beam(g,Vector2(0,-85),Vector2(dx,70),50,arch*0.69,24)
			elif key in ["wall","door"]:
				var h := 153.0
				if key=="door":
					h *= 1-smoothstep(0.12,0.45,t)*0.91
					Ink.stamp(g,"pad",Vector2(-84,42),39,MINT)
					v = 1.0
				g.draw_rect(Rect2(-15,-83,30,h),Color(GOLD,0.21))
				for k in range(0,int(h)-9,14):
					g.draw_line(Vector2(-15,-74+k),Vector2(15,-83+k),GOLD,1.5,true)
			elif key=="veil":
				for row in 10:
					var y := -99.0+row*20
					var crest := 58*sin(t*TAU+row*2.4)
					var fade := Color(PAPER,0)
					var ridge := Vector2(crest,y-9)
					var keel := Vector2(crest+19,y+12)
					g.draw_polygon(PackedVector2Array([Vector2(-151,y),ridge,keel]),PackedColorArray([fade,Color(PAPER,0.32),fade]))
					g.draw_polygon(PackedVector2Array([ridge,Vector2(151,y-3),keel]),PackedColorArray([fade,fade,Color(PAPER,0.26)]))
				Ink.dash(g,Vector2(-92,70),Vector2(92,70),PAPER,3)
				point.y -= arch*65
				Ink.stamp(g,key,Vector2(0,-60),44)
				v = 1
			else:
				for x in range(-55,64,12):
					Ink.dash(g,Vector2(x,-91),Vector2(x,68),Color(PAPER,0.31))
				Ink.stamp(g,key,Vector2(0,-53),46)
			Ink.actor(g,3,point-Vector2(0,7),56,Color(Color.WHITE,v))
		"catch":
			for i in 3:
				var start := i/3.0
				var x := -96+96*i
				var h := 67-36*i
				var phase := clampf((t-start)*3,0,1)
				var y := lerpf(-117,h-61,phase*phase)
				if i>0:
					g.draw_rect(Rect2(x-38,h,76,6),Color(PAPER,0.86))
				if phase>=1:
					Ink.stamp(g,"catch",Vector2(x,h-75),31,MINT)
				elif phase>0:
					Ink.dash(g,Vector2(x,y),Vector2(x,h),GOLD)
					g.draw_circle(Vector2(x,y),19,Color(GOLD,0.22))
					g.draw_circle(Vector2(x,y),7,PAPER)
					var k := smoothstep(0.0,0.74,phase)
					var landing := Vector2(x-96*(1-k),h+36*(1-k)-31-4*k*(1-k)*46)
					if i==0:
						landing = Vector2(x-27*(1-k),h-31)
					Ink.actor(g,1,landing,63)
		"pad","keys","speed","ice":
			for j in 3:
				var x := -92 + j * 92
				if key=="pad" and j==1:
					continue
				var c := MINT if stride > x-12 or (key=="pad" and j==0) else BLUE
				g.draw_rect(Rect2(x-30,64,60,6),c)
				Ink.stamp(g,key,Vector2(x,-31),40,c)
				if key=="keys":
					Ink.center(g,Vector2(x,-71),str(j+1),20,c,true,43)
				if key=="keys" and stride > x:
					g.draw_circle(Vector2(x+21,-64),5,c)
					g.draw_line(Vector2(x+26,-64),Vector2(x+26,-87),c,2)
			if key == "pad":
				Ink.actor(g,1,Vector2(-90,35),59)
			var lead := stride
			if key=="speed" or key=="ice":
				lead = lerpf(-126,127,pow(u,1.9) if key=="speed" else 1-(1-u)*(1-u))
				for j in 3:
					var x := maxf(-135,lead-28-j*8)
					g.draw_line(Vector2(x,32+j*9),Vector2(lead,32+j*9),Color(BLUE,0.44),2,true)
			Ink.actor(g,0,Vector2(maxf(-43,lead) if key=="pad" else lead,44),42)
		"swing":
			var end := Vector2(0,-109)
			var r := end+Vector2.from_angle(PI*0.77-u*PI*0.54)*152
			Ink.stamp(g,key,end,34,GOLD)
			g.draw_line(end,r,GOLD,3,true)
			g.draw_arc(end,152,0.23*PI,0.77*PI,48,faint,2,true)
			Ink.actor(g,5,r,43)
		"lift","mover","knot":
			var pos := Vector2(-57*cos(t*TAU),28+14*sin(t*TAU))
			if key=="knot":
				pos = Vector2(69*(1-smoothstep(0.1,0.52,u)),34)
			if key=="lift":
				pos = Vector2(0,63-142*u)
			Ink.dash(g,Vector2(0,-91) if key=="lift" else Vector2(-81,37),Vector2(0,70) if key=="lift" else Vector2(81,37),faint)
			PrintArt.slab(g,Rect2(pos-Vector2(43,0),Vector2(86,24)),BLUE)
			var rider := pos-Vector2(0,20)
			if key=="knot":
				var jump := smoothstep(0.62,0.94,u)
				rider = rider.lerp(Vector2(-72,-16),1-jump)-Vector2(0,54*sin(jump*PI))
			Ink.actor(g,0,rider,42)
			if key=="knot":
				g.draw_line(Vector2(-114,48),pos,GOLD,3,true)
				Ink.actor(g,5,Vector2(-120,48),43)
		"trace","memory","timed","rope":
			Ink.dash(g,Vector2(-85,70),Vector2(85,70),PAPER)
			var a := 1.0
			if key=="memory":
				a = 0.15 + absf(arch)*0.76
			if key in ["trace","timed"] and t<0.17:
				a = 0
			g.draw_line(Vector2(-86,70),Vector2(86,70),Color(light,a),4,true)
			if key=="timed":
				g.draw_rect(Rect2(-85,74,170*(1-u),4),GOLD)
			if key=="rope":
				Ink.actor(g,5,Vector2(-129,49),44)
				Ink.stamp(g,key,Vector2(124,45),38,GOLD)
			Ink.actor(g,4 if key=="trace" else 0,Vector2(stride*0.8,50),43)
	g.draw_set_transform(Vector2.ZERO)

static func route_symbol(g: Node2D, key: String, at: Vector2, dye: Color) -> void:
	match key:
		"well":
			Art.ring(g,at-Vector2.DOWN*5,9,dye,0)
			Art.chevron(g,at+Vector2.DOWN*10,7,1,dye)
		"shortcut":
			g.draw_arc(at,12,0,TAU,28,dye,2,true)
			g.draw_line(at-Vector2(16,0),at+Vector2(16,0),dye,3)
			g.draw_circle(at+Vector2(5,0),4,dye)
		"wing":
			for side in [-1,1]:
				g.draw_colored_polygon(PackedVector2Array([at+Vector2(side*2,9),at+Vector2(side*16,-11),at+Vector2(side*2,-4)]),dye)
		"skylight":
			g.draw_arc(at,9,0,TAU,24,dye,2,true)
			for i in 8:
				var v := Vector2.from_angle(i*PI/4)
				g.draw_line(at+v*11,at+v*16,dye,2,true)

static func route(g: Node2D, key: String, center: Vector2, tick: float, u: float) -> void:
	var top := center+Vector2(-86,-22)
	var low := center+Vector2(86,80)
	var after := u>0.5
	var pulse := clampf(absf(0.5-u)*12,0,1)
	if key=="wing":
		PrintArt.slab(g,Rect2(center+Vector2(-155,72),Vector2(310,22)),GOLD)
		Art.portal(g,center+Vector2(-95,72),65,tick,GOLD,key,after,true,1)
		var rise := smoothstep(0.12,0.43,u)
		var arc := smoothstep(0.43,0.84,u)
		var red := center+Vector2(137-81*rise-151*arc,54-50*rise-35*sin(PI*rise)+50*arc-116*sin(PI*arc))
		Ink.actor(g,1,center+Vector2(56,45),54,Color(PAPER,0.24 if after else 1.0))
		Ink.actor(g,0,red,36)
	else:
		for point in [top,low]:
			PrintArt.slab(g,Rect2(point-Vector2(69,0),Vector2(138,19)),BLUE)
		match key:
			"well":
				Art.well(g,top,52,tick,true)
				Art.portal(g,low,53,tick,MINT,key,true,true)
			"shortcut":
				Art.portal(g,top,51,tick,GOLD,key,true,true)
				Art.portal(g,low,51,tick,MINT if after else Ink.MUTED,key,after,after)
				Ink.center(g,top+Vector2(0,36),"5 层",17,GOLD)
				Ink.center(g,low+Vector2(0,34),"3 层",17,MINT)
			"skylight":
				Art.skylight(g,top,51,tick,1,true,1)
				Art.skylight(g,low,51,tick,1,after,-1)
		var a := top+Vector2(10,28)
		var b := low-Vector2(45,26)
		Ink.dash(g,a,b,Color(MINT,0.48))
		g.draw_circle(a.lerp(b,smoothstep(0.39,0.61,u)),4,MINT)
		var pos := low+Vector2(89*(u-0.5),-16) if after else top+Vector2(89*(u-0.5),-16)
		Ink.actor(g,0,pos,32,Color(PAPER,pulse))
