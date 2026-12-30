extends RefCounted
## Cut stock, staggered creases and two-sided folds. Keep hit boxes stationary.
const MILK := Color("f1e6cc")
const DARK := Color("191f2a")
const RED := Color("d94031")
const SLATE := Color("283443")
const SHADE := Color("090d16aa")
const SEA := Color("76cbb6")
const GOLD := Color("edb35e")
const SKY := Color("8badd8")
const CLAY := Color("ee8061")
const TONERS := [SEA,GOLD,CLAY,SKY]

static func phase(ui,i:=0) -> float:
	return 1.0 if SettingsManager.reduced_motion or not ui.navigation.revealing_root else smoothstep(0,0.34,ui.age-0.026*(i%4))

static func cut(ui,pts:PackedVector2Array,c:Color,grain:=false) -> void:
	ui.draw_colored_polygon(pts,c)
	if not grain or ui.game.settings.option("contrast"): return
	var uv := PackedVector2Array()
	for p in pts: uv.append((p-pts[0])/Vector2(1250,720)+Vector2(0.08,0.05))
	ui.draw_colored_polygon(pts,Color(Color.WHITE,0.105 if c.get_luminance()>0.4 else 0.055),uv,ui.FIBRES)

static func tri(ui,p:Vector2,q:Vector2,r:Vector2,c:Color) -> void:
	ui.draw_colored_polygon([p,q,r],c)

static func hinge(r:Rect2,k:float,i:int) -> Transform2D:
	if k>=1.0: return Transform2D.IDENTITY
	var right := i%2!=0
	var axis := Vector2(r.end.x if right else r.position.x,r.get_center().y)
	var lift := 1.0-k
	var x := Vector2(1-0.105*lift,(-1 if right else 1)*lift*8.0/r.size.x)
	return Transform2D(x,Vector2.DOWN,axis-x*axis.x-Vector2.DOWN*axis.y)

static func stock(ui,r:Rect2,c:Color,accent:Color,k:float,raised:=false) -> void:
	var p := r.position
	var q := r.end
	var h := clampf(r.size.y*0.19,10,26)
	var drift := 0.0 if SettingsManager.reduced_motion or not raised else 1.6*sin(ui.elapsed*2.1+r.position.x*0.01)
	var lift := (1-k)*16+float(raised)*4+drift
	var bottom := Vector2(p.x,q.y)
	var tip := Vector2(q.x-h,p.y)
	var end := Vector2(q.x,p.y+h)
	var offset := Vector2(-2,4+lift*0.45)
	cut(ui,[p+offset,tip+offset,end+offset,q+offset,bottom+offset],SHADE)
	cut(ui,[bottom,bottom+Vector2(0,3),q+Vector2(-2,3),q],accent.darkened(0.46))
	cut(ui,[p,tip,end,q,bottom],c,true)
	var fold := tip+Vector2(-lift,h+lift*0.46)
	tri(ui,tip,fold+Vector2(-5,6),end,Color("0c142050"))
	tri(ui,tip,fold,end,accent)
	if k<0.985 and r.size.y>100:
		var tail := q-Vector2(0,12)
		var depth := minf(48,r.size.x*0.09)*(1-k)
		tri(ui,end,tail,tail-Vector2(depth,0),Color(DARK,0.24))
		tri(ui,end,tail-Vector2(depth*0.72,0),tail-Vector2(0,depth),Color(accent,0.45))
		ui.draw_line(end,tail-Vector2(depth*0.72,0),Color(MILK,0.24),1,true)
	ui.draw_line(p,tip,Color(MILK,0.22),1,true)
	ui.draw_line(tip,end,Color(MILK,0.64),1,true)
	tri(ui,bottom,Vector2(q.x,q.y),q-Vector2(0,minf(r.size.y*0.27,46)),Color(DARK,0.06))

# One die cut for hubs and narrow tab bars. right is the furthest red tip.
static func masthead(ui,title:String,sub:String,right:float,extra:=0.0) -> void:
	var narrow := right<400
	var x := 56.0-extra if narrow else 69.0-extra
	var bevel := 40.0 if narrow else 69.0
	var stripe := 22.0 if narrow else 33.0
	var tip := right-stripe-13
	var a := Vector2(tip,19)
	var b := Vector2(tip-bevel,114)
	var left := Vector2(-1400,19)
	var edge := Vector2(-1400,114)
	var shadow := Vector2(3,6)
	cut(ui,[left+shadow,a+shadow,b+shadow,edge+shadow],SHADE)
	cut(ui,[left,a,b,edge],MILK,true)
	tri(ui,b,a,b+Vector2(bevel*0.83,0),Color("a52d28"))
	cut(ui,[b+Vector2(13,0),a+Vector2(13,0),Vector2(right,19),b+Vector2(stripe+13,0)],RED)
	for i in 3:
		var start := Vector2(x-36+i*8,19)
		ui.draw_line(start,start+Vector2(-bevel,95),RED,3,true)
	var width := b.x-x+10
	Ink.text(ui,Vector2(x,72),title,33 if narrow else 37,DARK,true,width)
	Ink.text(ui,Vector2(x+2,99),sub,14 if narrow else 15,Color("86372b"),true,width-8)

static func header(ui,title:String,sub:String) -> void:
	var k := phase(ui)
	ui.draw_rect(Rect2(-1300,-1000,3900,2800),Color("141b26"))
	for side in [-1,1]:
		var x:int = 640+side*616
		tri(ui,Vector2(x,0),Vector2(x+side*540,0),Vector2(x+side*65,720),Color("232c38"))
		tri(ui,Vector2(x,720),Vector2(x+side*600,720),Vector2(x+side*155,70),Color("303b49"))
		for i in 5:
			ui.draw_line(Vector2(x+side*(26+12*i),0),Vector2(x+side*(149+12*i),720),Color(MILK,0.12),1,true)
	masthead(ui,title,sub,572)
	# A pleated fan opens behind the masthead, clear of the course code.
	var base := Vector2(891,111)
	var category:String = ui.expedition.phase
	if category in ["pairs","duet_end"]:
		var book:int = ui.expedition.workshop.volume
		if category=="duet_end": book=ui.game.duet.first/6
		var dye:Color = TONERS[book]
		for i in 3:
			var p := Vector2(820+i*61,102)
			var h := 34+(8+43*float(i==book))*phase(ui,i)
			cut(ui,[p,p+Vector2(0,-h),p+Vector2(35,-h+12),p+Vector2(35,0)],dye if i==book else Color("485467"))
			tri(ui,p+Vector2(35,0),p+Vector2(35,-h+12),p+Vector2(54,0),dye.darkened(0.41) if i==book else Color("344154"))
			Ink.center(ui,p+Vector2(17,-15),"%02d"%(i+1),16,DARK if i==book else MILK,true,33)
	elif category in ["board","proof","puzzles"]:
		var w=ui.expedition.workshop
		var role:int=w.board.role if category!="puzzles" else w.calendar.page%6
		var glyph:Color=[CLAY,GOLD,SKY,Color("c49adb"),MILK,Color("ff9a56")][role]
		var center:=Vector2(893,68)
		var sides:int=[3,6,4,5,4,8][role]
		for j in sides:
			var angle:=TAU*j/sides+0.47*k+role*0.26
			var v:=Vector2.from_angle(angle)*(39+8*k)
			var edge:=center+v.rotated(TAU/sides)*0.9
			tri(ui,center,center+v,edge,glyph.darkened(0.4) if j%2 else glyph)
			tri(ui,center+v,edge,center+v.rotated(PI/sides)*(1.04+0.15*(j%2)),glyph.darkened(0.64))
		Ink.actor(ui,role,center,39)
	else: fan(ui,base,k)
	ui.chip(Rect2(1053,41,154,65),"返回","back")

static func fan(ui,base:Vector2,k:float) -> void:
	for i in 7:
		var ang := -2.52+(i*0.36)*(0.65+0.35*k)
		var p := base+Vector2.from_angle(ang)*96
		var q := base+Vector2.from_angle(ang+0.36*(0.65+0.35*k))*96
		tri(ui,base,p,q,[RED,Color("962f29"),CLAY,Color("a64436"),MILK,Color("bdab8c"),GOLD][i])

static func footer(ui) -> void:
	ui.draw_line(Vector2(66,606),Vector2(1210,606),Color(MILK,0.3))
	for i in 3:
		var p := Vector2(68+i*12,606)
		tri(ui,p+Vector2(0,-6),p+Vector2(11,0),p+Vector2(0,6),RED)
	ui.draw_dashed_line(Vector2(1115,612),Vector2(1210,612),Color(MILK,0.4),2,5)

static func button(ui,r:Rect2,label:String,action:String,selected:bool) -> void:
	var down:bool = ui.held.values().has(action)
	var active:bool = selected or down or ui.hot==action
	var k := phase(ui,int(r.position.x/240))
	var face := r
	face.position.y+=roundf(6*(1-k))+(2 if down else 0)
	var dye := GOLD if down else MILK if active else Color("303d4d")
	stock(ui,face,dye,RED if active else Color("657582"),k,active)
	if active:
		var p := face.position
		tri(ui,p,p+Vector2(20,0),p+Vector2(0,face.size.y),RED)
	Ink.center(ui,face.get_center(),label,22,DARK if active else MILK,true,r.size.x-32)
	ui.register(r,action)

static func poster(ui,r:Rect2,c:Color,k:float,kind:int,light:bool) -> void:
	# Offset-printed sun, mountain folds and contrasting reverse faces.
	var o := r.end
	var w := r.size.x
	var h := r.size.y
	var paper := DARK if light else MILK
	var a := o-Vector2(w*(0.44+0.06*k),0)
	var b := o-Vector2(w*0.28,h)
	var center := o-Vector2(w*0.205,h*0.52)
	var rad := minf(w*0.157,h*0.41)
	cut(ui,[a,b,o-Vector2(30,h),o-Vector2(0,h-30),o],Color(c,0.17))
	match kind:
		0:
			ui.draw_circle(center,rad,c,true,-1,true)
			ui.draw_arc(center,rad+6,PI*0.78,PI*1.91,42,Color(paper,0.5),1.4,true)
		1:
			for i in 5:
				var p := center+Vector2(-99+i*32,64)
				tri(ui,p,p+Vector2(35,0),p+Vector2(58,-104-i%2*20),c if i%2==0 else c.darkened(0.29))
		2:
			ui.draw_arc(center+Vector2(0,15),rad,PI,TAU,42,c,16,true)
			ui.draw_arc(center+Vector2(0,15),rad+13,PI,TAU,42,Color(paper,0.5),2,true)
		3:
			for j in 4:
				var p := center+Vector2.from_angle(j*PI/2)*66
				tri(ui,p,center,center+(p-center).orthogonal(),c if j%2 else c.darkened(0.25))
	var peak := o-Vector2(w*0.115,h*(0.34+0.09*k))
	var valley := o-Vector2(w*0.25,h*0.14)
	var ridge := o-Vector2(w*0.334,h*(0.37 if kind%2==0 else 0.57))
	tri(ui,a,ridge,valley,c.darkened(0.32))
	tri(ui,a,valley,o,c.darkened(0.54))
	tri(ui,valley,peak,o,c.lightened(0.22))
	tri(ui,peak,o-Vector2(0,h*0.22),o,c.darkened(0.33))
	ui.draw_line(a,ridge,Color(MILK,0.55),1,true)
	ui.draw_line(valley,peak,Color(MILK,0.7),1,true)
	for i in 3:
		var p := a+Vector2(11*i,-18)
		ui.draw_line(p,p+Vector2(21,-38),Color(paper,0.36),1.4,true)

static func emblem(ui,o:Vector2,n:int,k:float,c:Color) -> void:
	# Four silhouettes cut from folded stock.
	match n:
		0:
			for i in 3:
				var p := o+Vector2(i*39-77,39-26*i*k)
				cut(ui,[p,p+Vector2(41,0),p+Vector2(41,10),p+Vector2(0,10)],c)
				tri(ui,p+Vector2(41,10),p+Vector2(41,27),p,c.darkened(0.43))
			Ink.actor(ui,0,o+Vector2(22,18-54*k),42)
		1:
			for i in 6:
				var p := o+Vector2((i-3)*(16+7*k),-33+17*(i%2))
				var q := p+Vector2(16+7*k,17 if i%2==0 else -17)
				cut(ui,[p,q,q+Vector2(0,59),p+Vector2(0,59)],c if i%2==0 else Color("996735"))
				ui.draw_line(p,q,MILK,2,true)
		2:
			var left := o+Vector2(-80,26)
			var right := o+Vector2(77,8)
			tri(ui,left,right,o+Vector2(-11,49),c)
			tri(ui,right,o+Vector2(-11,49),o+Vector2(34,24),c.darkened(0.46))
			Ink.actor(ui,1,o+Vector2(-61+30*k,-5),49)
			Ink.actor(ui,0,o+Vector2(62-34*k,-13),44)
		3:
			for i in 4:
				var p := o+Vector2.from_angle(PI*0.5*i)*(46+12*(1-k))
				var v := (p-o).orthogonal()
				tri(ui,p,p+v,o,c if i%2 else c.darkened(0.38))
			Ink.actor(ui,2,o,39)

static func technique(ui,o:Vector2,i:int,tier:int,k:float,light:bool) -> void:
	var dye:Color = [CLAY,GOLD,SKY,Color("be99dc"),SEA,Color("f29c50")][i]
	var ink := DARK if light else MILK
	var pos := o
	match tier:
		0:
			ui.draw_circle(o,51,dye,true,-1,true)
			ui.draw_arc(o,57,PI*0.63,PI*1.88,32,Color(ink,0.5),1.4,true)
		1:
			for j in 4:
				var delta := Vector2.from_angle(PI*0.5*j)*63
				tri(ui,o,o+delta,o+delta.orthogonal(),dye if j%2==0 else dye.darkened(0.24))
		2:
			for j in 5:
				var v := o+Vector2(-70+j*27,52)
				tri(ui,v,v+Vector2(28,0),v+Vector2(15,-101-12*(j%2)),dye if j%2 else dye.darkened(0.24))
	var shadow := dye.darkened(0.58)
	match i:
		0:
			for j in 3:
				var y:float = [[41,23,4],[19,19,44],[5,28,47]][tier][j]
				var p := o+Vector2(-72+j*48,y)
				tri(ui,p,p+Vector2(49,0),p+Vector2(36,19),shadow)
				ui.draw_line(p,p+Vector2(47,0),MILK,2,true)
			pos+=Vector2(19*k,-20 if tier==0 else -5)
			for j in 3:
				var p := pos-Vector2(54,11-9*j)
				ui.draw_line(p,p+Vector2(22+j*3,0),DARK,2,true)
		1:
			for j in 4:
				var p := o+Vector2(-34,54-j*(6+4*k))
				tri(ui,p,p+Vector2(68,0),p+Vector2(34,-14),shadow if j%2 else MILK)
			pos.y-=19*k
			if tier==2:
				for sign_x in [-1,1]:
					var p := o+Vector2(sign_x*48,52)
					tri(ui,p,p+Vector2(sign_x*17,0),p-Vector2(0,96),shadow)
		2:
			for sign_y in [-1,1]:
				var p := o+Vector2(-54,39*sign_y)
				tri(ui,p,p+Vector2(108,0),p+Vector2(23 if sign_y>0 else 85,17*sign_y),shadow)
			pos.y-=15*k
			ui.draw_arc(o,33,0,PI,25,DARK,2,true)
			if tier==1: ui.draw_line(o+Vector2(-65,24),o+Vector2(65,24),MILK,4,true)
		3:
			for j in 3:
				var p := o+Vector2(-38+j*36,-48+j*5)
				tri(ui,p,p+Vector2(16,87),p+Vector2(-6,104),shadow)
			pos.x+=22*k
			ui.draw_dashed_line(o-Vector2(63,0),pos,MILK,2,6)
			if tier==1: Ink.stamp(ui,"eye",o+Vector2(-24,-25),26,DARK)
		4:
			for j in 4:
				var p := o+Vector2(-72+j*36,26+9*(j%2))
				tri(ui,p,p+Vector2(36,0),p+Vector2(19,20),shadow)
				ui.draw_dashed_line(p,p+Vector2(36,0),MILK,3,4)
			ui.draw_line(o+Vector2(-66,24),o+Vector2(-66+130*k,24),DARK,2,true)
			pos.y-=2
			if tier==2: ui.draw_circle(pos,30,MILK,false,2,true)
		5:
			pos+=Vector2(-24*k,19)
			for j in (2 if tier==1 else 1):
				var anchor := o+Vector2(38-68*j,-35 if tier!=2 else 16)
				ui.draw_line(pos,anchor,DARK,3,true)
				ui.draw_circle(anchor,9,shadow,true,-1,true)
				ui.draw_circle(anchor,5,MILK,true,-1,true)
			if tier!=1: tri(ui,o+Vector2(-65,41),o+Vector2(61,41),o+Vector2(-17,62),shadow)
	Ink.actor(ui,i,pos,44)

## Stationary hit area with a cut shoulder, a folded spine and an offset backing.
static func leaf(ui,r:Rect2,paper:Color,dye:Color,active:bool) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	var c := minf(19,h*0.32)
	var a := p+Vector2(w-c,0)
	var b := p+Vector2(w,c)
	var d := p+Vector2(c*0.58,h)
	var e := p+Vector2(0,h-c*0.6)
	var q := r.end
	var offset := Vector2(-2,3)
	cut(ui,[p+offset,a+offset,b+offset,q+offset,d+offset,e+offset],dye.darkened(0.48) if active else SHADE)
	cut(ui,[p,a,b,q,d,e],paper,true)
	var hinge := a+Vector2(-c*0.36,c*1.17)
	tri(ui,a,b,hinge+Vector2(1,4),SHADE)
	tri(ui,a,b,hinge,dye)
	tri(ui,a,hinge,a+Vector2(0,c*0.52),dye.darkened(0.38))
	tri(ui,d,p+Vector2(w*0.39,0),p+Vector2(w*0.62,0),Color(MILK,0.08))
	tri(ui,p+Vector2(w*0.59,h),b,q,Color(DARK,0.12))
	tri(ui,p,p+Vector2(9,0),e,dye if active else Color(dye,0.47))
	ui.draw_line(p,a,Color(MILK,0.32),1,true)
	ui.draw_line(a,b,Color(MILK,0.75),1,true)
