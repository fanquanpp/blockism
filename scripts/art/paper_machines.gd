extends RefCounted
## Screen-printed paper models. Local units are points on a 720-high plate.
## Draw behind the ivory play surface. No prop doubles as a collision edge.
const DARK := Ink.NIGHT
const CREAM := Ink.PAPER
const PIGMENTS := ["f64033","ffd348","4caaff","c792ff","fff4e3","ff8742"]

static func panorama(g: Node2D, act: int, x: float, t: float, size: Vector2, solved: int, rise := 0.0) -> void:
	if size.y<=0: return
	var unit := size.y/720.0
	var c := Color(PrintArt.TINT[act])
	var rim := DARK.lerp(c,0.39)
	var face := DARK.lerp(c,0.13)
	var width := size.x / unit
	var drift := x*40
	if act==4:
		freight(g,unit,drift,width,t,rim,face,c,rise)
		return
	var bleed := 685.0 if act==2 else 420.0
	for k in range(floori((drift-bleed)/800),ceili((drift+width+bleed)/800)):
		var at := Vector2(k*800.0-drift,390.0 + rise + 92*sin(43*k))
		var lit := Color(c,0.45 if solved==0 else 0.82)
		var s := 0.72 if k%2==0 else 1.0
		# Keep a full cached camera step of bleed, including the lighthouse beam.
		var radius := (505.0 if act==2 else 224.0)*s+180
		if at.x < -radius or at.x>width+radius: continue
		g.draw_set_transform(at*unit,0,Vector2.ONE*s*unit)
		match act:
			0: # Twin impression rollers
				for j in 2:
					var p := Vector2(j*123-60,j*58)
					g.draw_line(p,p+Vector2(0,640),DARK,37)
					g.draw_line(p,p+Vector2(0,640),face,22)
				# The belt ends at the tangent points, underneath both wheel rims.
				var axle := Vector2(123,58)
				for side in [-1,1]:
					var start: Vector2 = Vector2(-60,0)+axle.orthogonal().normalized()*67*side
					g.draw_line(start,start+axle,DARK,10,true)
					g.draw_line(start,start+axle,rim,4,true)
				for j in 2:
					var p := Vector2(j*123-60,j*58)
					g.draw_circle(p,72,DARK,true,-1,true)
					g.draw_circle(p,54,face,true,-1,true)
					g.draw_arc(p,66,0,TAU,64,rim,2,true)
					g.draw_arc(p,45,0,TAU,64,rim,1,true)
					for i in 12:
						var d := Vector2.from_angle(i*PI/6+t*(0.22-j*0.44))
						g.draw_colored_polygon([p+d*12,p+d*44,p+d.rotated(0.36)*35],rim)
						g.draw_colored_polygon([p+d*12,p+d.rotated(0.36)*35,p+d.rotated(0.36)*18],face.darkened(0.46))
					g.draw_circle(p,9,lit)
			1: # Bellows and chime hammers
				for j in 7:
					var a := Vector2(j*25-75,-36-132*absf(sin(j*0.38+k)))
					g.draw_line(a,Vector2(a.x,665),DARK,22)
					g.draw_line(a,Vector2(a.x,665),face,15)
					g.draw_line(a-Vector2(6,0),a+Vector2(6,22),rim,2)
					var lift := 36*pow(maxf(0,sin(j*0.72+t*1.6)),5)
					var b := a-Vector2(0,16+lift)
					var hinge := a.lerp(b,0.5)
					var breath := 10.0-lift*0.13
					g.draw_colored_polygon([a,hinge+Vector2(breath,0),b,hinge-Vector2(breath,0)],face)
					g.draw_colored_polygon([a,hinge+Vector2(breath,0),b],rim)
					g.draw_line(a,b,rim,1)
					g.draw_circle(b,5,rim.lerp(lit,smoothstep(6.0,18.0,lift)),true,-1,true)
			2: # Light houses sweeping the mist
				var p := Vector2(0,-101)
				PrintArt.face(g,[-23,-86,23,-86,43,670,-43,670],DARK)
				PrintArt.face(g,[-23,-86,12,-86,-43,670],face)
				PrintArt.face(g,[12,-86,23,-86,43,670],rim)
				PrintArt.face(g,[-23,-86,0,-147,23,-86],face)
				for i in 7:
					g.draw_rect(Rect2(-12,-50+i*51,4,20),rim)
				g.draw_set_transform((at+p*s)*unit,0.34*sin(t*0.6+k)+PI*(k%2),Vector2.ONE*unit*s)
				PrintArt.face(g,[0,0,490,-96,490,68],Color(c,0.074))
				g.draw_circle(Vector2.ZERO,31,DARK,true,-1,true)
				g.draw_arc(Vector2.ZERO,24,0,TAU,40,rim,2,true)
				g.draw_arc(Vector2.ZERO,17,-1,1,16,lit,4,true)
				g.draw_circle(Vector2.ZERO,6,lit)
			3: # Folded birch, with two-colour leaves
				for j in 3:
					g.draw_set_transform(at*unit,0,Vector2.ONE*s*unit)
					var p := Vector2(j*101-100,j*55-147)
					g.draw_line(p,Vector2(p.x,665),DARK,10)
					for i in 6:
						g.draw_set_transform(at*unit,0,Vector2.ONE*s*unit)
						var side := 1 if i%2 else -1
						var q := p+Vector2(0,i*40)
						g.draw_line(q,q+Vector2(side*51,-51),rim,2,true)
						g.draw_set_transform((at+(q+Vector2(side*51,-51))*s)*unit,side*0.65+sin(t+i)*0.09,Vector2.ONE*s*unit)
						PrintArt.face(g,[0,15,-18,-21,0,-55],face)
						PrintArt.face(g,[0,15,16,-18,0,-55],rim)
						PrintArt.face(g,[0,15,16,-18,0,-11],face.lightened(0.055))
			6: # An unbound signature turns into a fan of pages.
				for i in 7:
					var ray := Vector2.UP.rotated((i-3)*(0.34+0.04*sin(t*0.7+k)))
					var edge := ray*float(142+posmod(i*37,62))
					var lip := edge+ray.orthogonal()*48
					g.draw_colored_polygon([Vector2.ZERO,edge,lip],face)
					g.draw_colored_polygon([Vector2.ZERO,edge,edge.lerp(lip,0.42)],rim)
					g.draw_line(edge,lip,Color(c,0.5),1.4,true)
				g.draw_circle(Vector2.ZERO,16,DARK)
				g.draw_circle(Vector2.ZERO,6,lit)
			5:
				for i in 6:
					var spoke := Vector2.from_angle(i*TAU/6-t*0.08)
					g.draw_colored_polygon([spoke*16,spoke*93,spoke.rotated(0.62)*64],face)
					g.draw_colored_polygon([spoke*16,spoke*93,spoke.rotated(0.21)*72],rim)
				for j in 3:
					var r := 102+j*24
					var a := (j+1)*t*0.12+i_sign(k)*j*1.6
					g.draw_arc(Vector2.ZERO,r,0,TAU,96,rim,1,true)
					g.draw_arc(Vector2.ZERO,r,a,a+0.71,30,rim,7,true)
					g.draw_circle(Vector2.from_angle(a)*r,6,lit)
				for j in 36:
					var v := Vector2.from_angle(j*PI/18)
					g.draw_line(v*164,v*(181 if j%3==0 else 170),rim,2,true)
	g.draw_set_transform(Vector2.ZERO)

## Continuous cables remain attached to the pylons and trolley wheels as they scroll.
static func freight(g: Node2D, unit: float, drift: float, width: float, t: float, rim: Color, face: Color, ink: Color, rise: float) -> void:
	g.draw_set_transform(Vector2(0,rise*unit),0,Vector2.ONE*unit)
	var first := floori(drift/700)-1
	for k in range(first,ceili((drift+width)/700)+1):
		var a := Vector2(k*700-drift,199+68*sin(k*2.1))
		var b := Vector2((k+1)*700-drift,199+68*sin((k+1)*2.1))
		for i in [-1,1]:
			var foot := Vector2(a.x+39*i,782)
			g.draw_line(a,foot,DARK,11,true)
			g.draw_line(a,foot,face,6,true)
			g.draw_line(a+Vector2(0,3*i),b+Vector2(0,3*i),rim,1.5,true)
		g.draw_line(a-Vector2(23,0),a+Vector2(23,0),rim,5,true)
		var pos := a.lerp(b,fposmod(t/29.0,1))
		g.draw_line(pos,pos+Vector2(0,29),rim,3,true)
		g.draw_rect(Rect2(pos+Vector2(-32,28),Vector2(64,46)),DARK)
		g.draw_colored_polygon([pos+Vector2(-32,28),pos+Vector2(-19,18),pos+Vector2(42,18),pos+Vector2(32,28)],rim)
		g.draw_colored_polygon([pos+Vector2(32,28),pos+Vector2(42,18),pos+Vector2(42,67),pos+Vector2(32,74)],face)
		g.draw_colored_polygon([pos+Vector2(-32,53),pos+Vector2(32,74),pos+Vector2(-32,74)],rim)
		for j in 4:
			var shade := Color(ink,0.53) if j==2 else rim
			g.draw_rect(Rect2(pos+Vector2(-27+j*14,33),Vector2(11,17)),shade)
	g.draw_set_transform(Vector2.ZERO)

static func i_sign(k: int) -> float:
	return -1.0 if k%2 else 1.0

## Six individual origami folds. Each petal has a return fold and a ridge.
static func flower(g: Node2D, center: Vector2, s: float, t: float, count: int, alpha := 1.0) -> void:
	for i in count:
		var rot := PI/3*i + sin(t*0.63)*0.043
		var col := Color(PIGMENTS[i],alpha)
		var breath := 1.0+sin(t*0.83+i*0.72)*0.018
		g.draw_set_transform(center,rot,Vector2(1.0,breath)*s)
		PrintArt.face(g,[1,-4, -39,-66,-10,-112,18,-125,35,-72],Color(DARK,0.39*alpha))
		PrintArt.face(g,[0,-2,-39,-71,-9,-118],col)
		PrintArt.face(g,[0,-2,-9,-118,19,-130],col.lightened(0.18))
		PrintArt.face(g,[0,-2,19,-130,35,-75],col.darkened(0.26))
		PrintArt.face(g,[0,-2,35,-75,17,-58],col.darkened(0.53))
		PrintArt.face(g,[0,-2,-39,-71,-9,-48],col.darkened(0.21))
		g.draw_line(Vector2(0,-4),Vector2(-9,-118),Color(CREAM,0.40*alpha),1.2,true)
	g.draw_set_transform(Vector2.ZERO)
	var core := PackedVector2Array()
	for j in 6:
		core.append(center+Vector2.from_angle(PI*j/3)*s*14)
	g.draw_colored_polygon(core,Color(DARK,alpha))
	g.draw_colored_polygon(PackedVector2Array([center-Vector2(0,10*s),center+Vector2(8,0)*s,center+Vector2(0,10*s),center-Vector2(8,0)*s]),Color(CREAM,alpha))

static func blossom(g: Node2D, base: Vector2, size: float, t: float, count: int, opened: float) -> void:
	var stem := Color("a49662")
	var center := base + Vector2(-0.48+0.05*sin(t*0.8),-2.0-0.42*opened)*size
	var bend := base + Vector2(-0.12,-1.34)*size
	g.draw_polyline(PackedVector2Array([base,bend,center]),stem,size*0.056,true)
	for j in 2:
		var side := 1 if j==0 else -1
		var start := base.lerp(bend,0.27+0.3*j)
		g.draw_set_transform(start,side*0.87,Vector2.ONE*size)
		PrintArt.face(g,[0,0, -0.19,-0.49,0,-1.1],Color("637568"))
		PrintArt.face(g,[0,0,0,-1.1,0.16,-0.74],Color("b3b07e"))
	g.draw_set_transform(Vector2.ZERO)
	flower(g,center,size*(0.46+0.54*opened)/105.0,t,count,0.91)

## Suspended paper mobiles at each long passage. Draw in world space, behind collision edges.
static func mobile(g: Node2D, pos: Vector2, px: float, t: float, style: int, dye: Color) -> void:
	var unit := px/70.0
	var fold := DARK.lerp(dye,0.34)
	var wing := fold.lerp(CREAM,0.19)
	var shade := DARK.lerp(dye,0.12)
	g.draw_line(Vector2(pos.x,-4),pos,fold,1.5)
	g.draw_set_transform(pos,0.05*sin(t*0.72+style),Vector2.ONE*unit)
	match style%4:
		0: # Press samples, clipped at the corners.
			for i in 3:
				var x := (i-1)*62
				var y := 29+18*sin(i+style)+4*sin(t+i)
				g.draw_line(Vector2(x,0),Vector2(x,y),fold,1)
				PrintArt.face(g,[x-24,y,x+24,y,x+24,y+69,x,y+89,x-24,y+69],shade)
				PrintArt.face(g,[x-24,y,x,y+89,x-24,y+69],fold)
				g.draw_line(Vector2(x-16,y+12),Vector2(x+16,y+12),wing,2)
				Ink.stamp(g,"mark",Vector2(x,y+42),26,fold)
		1: # A folded bird.
			var tip := -48-19*sin(t*1.15)
			PrintArt.face(g,[-108,12,-28,33,39,38,-21,53],fold)
			PrintArt.face(g,[-12,47,64,-4,93,8,61,7,38,39],wing)
			PrintArt.face(g,[-24,47,-67,tip,26,27],shade)
			PrintArt.face(g,[-24,47,-37,tip+5,26,27],wing)
			PrintArt.face(g,[-24,47,-7,14,26,27],fold)
		2: # Suspended angular lantern.
			PrintArt.face(g,[0,0,51,47,0,106,-51,47],shade)
			PrintArt.face(g,[0,0,51,47,8,36],wing)
			PrintArt.face(g,[-51,47,8,36,0,106],fold)
			for i in 5:
				var a := Vector2((i-2)*9,106-absi(i-2)*10)
				g.draw_line(a,a+Vector2(4*sin(t+i*0.2),22+i*4),fold,2)
		3: # Harbour pennants.
			for i in 5:
				var x := i*42-84
				var h := 81+29*cos(i+style)
				var tail := x+9*sin(t+i*0.5)
				PrintArt.face(g,[x-17,0,x+17,0,tail,h],shade)
				PrintArt.face(g,[x-17,0,x,0,tail,h],fold)
				g.draw_line(Vector2(x-11,11),Vector2(x+10,11),wing,2)
	if style%4 in [0,3]:
		g.draw_line(Vector2(-106,0),Vector2(106,0),fold,4)
	g.draw_circle(Vector2.ZERO,4,wing)
	g.draw_set_transform(Vector2.ZERO)
