extends RefCounted
## Full-bleed plates. All coordinates are measured from the binding centre.
const Fold = preload("res://scripts/ui/fold_print.gd")
const PAPER := Fold.MILK
const INK := Color("101521")
const BASE := ["321d27","302a24","10253c","271e38","173236","39232a","202630"]
const ACCENT := ["f45339","f6bb3f","63bdf1","ba88ef","8ed8c8","ff9149","dddbcc"]
const ANGLES := [-0.25,0.12,0.15,-0.13,0.0,-0.24,0.0]

static func plate(g,id:int,t:float,edition:int,area:Rect2) -> void:
	var ground := Color(BASE[id])
	var tone := Color(ACCENT[id])
	if edition==1:
		ground=ground.lerp(INK,0.72)
		tone=tone.lerp(Color("96b5f0"),0.45)
	var mid := ground.lerp(tone,0.34)
	var dim := ground.lerp(tone,0.15)
	var drift := sin(t*0.48)*14
	var span := maxf(1100,area.size.x/2+120)
	var height := maxf(440,area.size.y/2+36)
	g.draw_rect(area,ground)
	g.draw_set_transform(Vector2(640,360))
	match id:
		0: # Sprint, an oblique printing press
			g.draw_circle(Vector2(258,-56),198,mid,true,-1,true)
			for j in 12:
				var y := -330+j*62
				var x := -398+posmod(j*319,740)+drift*(1+j%3)
				var head := Vector2(x,y-x*0.27)
				Fold.tri(g,Vector2(-span,y+span*0.27),head,head+Vector2(-98,61),tone if j%4==0 else dim)
				Fold.tri(g,head,head+Vector2(-98,61),head+Vector2(330,-90),mid)
			for i in 5:
				var p := Vector2(-552,-42+52*i)
				g.draw_line(p,p+Vector2(1230,-332),Color(PAPER,0.32),1.3,true)
		1: # Concertina springs opening under a lifted sheet
			for j in 5:
				g.draw_arc(Vector2(0,90+drift),243+j*49,PI,TAU,80,mid,3 if j%2 else 1,true)
			for side in [-1,1]:
				for j in 8:
					var y := 262-j*(57+drift*0.26)
					var a := Vector2(side*(196+j*32),y)
					var b := Vector2(side*(474+j*39),y-94)
					var c := Vector2(a.x+side*28,y-61)
					Fold.tri(g,a,b,c,mid if j%3 else tone)
					Fold.tri(g,c,b,b-Vector2(0,44),dim)
					g.draw_line(a,b,Color(PAPER,0.42),1.5,true)
			g.draw_line(Vector2(-span,235),Vector2(span,235),tone,3,true)
		2: # Mirrored skyline with a narrow waterline
			for side in [-1,1]:
				for j in 38:
					var x := (j-19)*54
					var h := 60+posmod(j*233,199)+drift*cos(j)
					var a := Vector2(x,side*height)
					var b := Vector2(x,side*(298-h))
					if side==-1: b.x+=22
					Fold.tri(g,a,b,b+Vector2(46,side*18),dim)
					Fold.tri(g,a,a+Vector2(50,0),b+Vector2(46,side*18),mid)
					if j%3==0: g.draw_line(b,b+Vector2(46,side*18),tone,3,true)
			for j in 9:
				var p := Vector2(-530+125*j,drift*sin(j))
				g.draw_line(p,p+Vector2(102,0),Color(PAPER,0.5),1.6,true)
			g.draw_arc(Vector2.ZERO,258,0,TAU,120,tone,2,true)
		3: # Phase through staggered vertical veils
			for j in range(-9,10):
				var x := j*106+sin(j+t*0.5)*26
				var a := Vector2(x+89,-height)
				var b := Vector2(x-89,height)
				var hinge := Vector2(x+82,145*sin(j*1.1+t*0.36))
				Fold.tri(g,a,b,hinge,mid if j%3==0 else dim)
				Fold.tri(g,a,hinge,a+Vector2(90,0),Color(tone,0.14))
				g.draw_line(a,b,Color(PAPER,0.32),1.3,true)
			for j in 3:
				var point := Vector2((j-1)*223,drift*(j-1))
				g.draw_polyline([point+Vector2(0,-221),point+Vector2(135,0),point+Vector2(0,221),point+Vector2(-135,0),point+Vector2(0,-221)],Color(tone,0.58),2,true)
		4: # A bridge annotated like a drafting plate
			for j in range(-24,25):
				g.draw_line(Vector2(j*46,-height),Vector2(j*46,height),Color(tone,0.12),1,true)
			for j in range(-14,15):
				g.draw_line(Vector2(-span,j*46),Vector2(span,j*46),Color(tone,0.12),1,true)
			for i in 4:
				var p := Vector2.from_angle(i*PI/2)*282
				g.draw_circle(p,7,tone)
				g.draw_arc(p,16,0,TAU,32,PAPER,1.6,true)
				g.draw_line(p,p.rotated(PI/2),Color(tone,0.72),2,true)
			for j in 20:
				var x := (j-10)*78
				var p := Vector2(x,164+drift*cos(j))
				Fold.tri(g,p,p+Vector2(77,0),p+Vector2(38,62),mid)
				g.draw_line(p,p+Vector2(74,0),PAPER,3,true)
		5: # Cable rig with opposing counterweights
			for j in 5:
				var p := Vector2(-392+j*191,-183-56*cos(j+t*0.6))
				var q := Vector2(409-j*186,222+drift)
				g.draw_line(p+Vector2(0,-height),p,tone,2,true)
				g.draw_line(p,q,mid,8,true)
				g.draw_line(p,q,Color(PAPER,0.64),2,true)
				g.draw_circle(p,34,mid,true,-1,true)
				g.draw_arc(p,24,t*0.43,t*0.43+5.5,42,tone,4,true)
				g.draw_circle(p,9,INK)
				Fold.tri(g,q,q+Vector2(-53,87),q+Vector2(53,87),mid)
				Fold.tri(g,q,q+Vector2(-53,87),q+Vector2(4,87),tone)
		6: # An unprinted eclipse
			for j in 24:
				var a := Vector2.from_angle(j*TAU/24+t*0.035)
				Fold.tri(g,a*195,a*810,a.rotated(0.12)*660,Color(tone,0.06+0.025*(j%4)))
			g.draw_circle(Vector2.ZERO,232,INK,true,-1,true)
			for i in 5:
				var a := i*1.4+t*0.14
				g.draw_arc(Vector2.ZERO,242+i*15,a,a+2.3,66,tone,1.6,true)
	if edition==2:
		for side in [-1,1]:
			Fold.tri(g,Vector2(-span,side*height),Vector2(0,side*190),Vector2(span,-side*height),Color(tone,0.23))
	g.draw_set_transform(Vector2.ZERO)
	# The caption always sits on the same ink density, even over a light veil.
	var corner := Vector2(640-minf(800,g.bounds.size.x/g.scale.x*0.5-35)-24,20)
	Fold.cut(g,[corner,corner+Vector2(366,0),corner+Vector2(327,98),corner+Vector2(0,98)],Color(INK,0.81))
	g.draw_line(corner+Vector2(0,6),corner+Vector2(0,91),tone,5)

static func portrait(g,id:int,pos:Vector2,t:float,edition:int) -> void:
	var c := Geometries.get_def(id).color if id<6 else Color("94989e")
	if edition==1: c=c.lerp(PAPER,0.23)
	var half := Vector2(140,140)
	if id==1: half=Vector2(87,174)
	if id==3: half=Vector2(76,168)
	if id==4: half=Vector2(132,132)
	var angle:float=ANGLES[id]+(PI/4 if id==4 else 0.0)+0.035*sin(t*0.8)
	var w := half.x
	var h := half.y
	var shape := PackedVector2Array([Vector2(-w,-h),Vector2(w,-h),half,Vector2(-w,h)])
	if id==5:
		shape=PackedVector2Array([Vector2(-w,-h),Vector2(w,-h),Vector2(w,-51),Vector2(31,-51),Vector2(31,51),Vector2(w,51),half,Vector2(-w,h)])
	for layer in [2,1,0]:
		var offset: Vector2 = Vector2(1,0.62)*layer*(33 if edition==2 else 11)
		g.draw_set_transform(pos+offset,angle)
		var dye := (INK if layer==2 else Color(ACCENT[id]).darkened(0.42)) if layer else c
		if id==6:
			g.draw_arc(Vector2.ZERO,130,0,TAU,100,dye,56,true)
			continue
		Fold.cut(g,shape,dye,layer==0)
	if id==6:
		for j in 24:
			var a := Vector2.from_angle(j*TAU/24)
			var b := a.rotated(TAU/24)
			Fold.tri(g,a*102,a*158,b*158,PAPER if j%4==1 else c.lightened(0.16))
	else:
		Fold.tri(g,Vector2(-w,-h),Vector2(w-31 if id==5 else w,-h),Vector2(-w,h),Color(PAPER,0.16))
		Fold.tri(g,Vector2(-w,h),Vector2(w,h),Vector2(-w+37,h-51),Color(INK,0.18))
		Fold.tri(g,Vector2(-w,-h),Vector2(-w+39,-h),Vector2(-w,-h+38),c.darkened(0.25))
		g.draw_polyline(shape+PackedVector2Array([shape[0]]),INK,7,true)
		match id:
			0: g.draw_rect(Rect2(-86,-96,34,103),PAPER)
			1:
				for y in [19,65]: g.draw_rect(Rect2(-w,y,w*2,13),INK)
			2:
				g.draw_rect(Rect2(-18,-66,36,132),PAPER)
				g.draw_rect(Rect2(-66,-18,132,36),PAPER)
			3:
				g.draw_rect(Rect2(-14,-99,28,132),INK)
				g.draw_rect(Rect2(-14,-76,28,19),PAPER)
			4: g.draw_rect(Rect2(-67,-67,134,134),INK,false,13)
			5: g.draw_rect(Rect2(-68,-54,21,108),INK)
	g.draw_set_transform(Vector2.ZERO)
