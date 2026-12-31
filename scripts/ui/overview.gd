extends RefCounted
## Fixed hit areas in the safe 1280x720 canvas. Only the illustration floats.
const City = preload("res://scripts/art/paper_city.gd")
const Fold = preload("res://scripts/ui/fold_print.gd")
const Stock = preload("res://scripts/art/story_print.gd")
const Portrait = preload("res://scripts/art/portrait_scenes.gd")
const Points := [Vector2(216,232),Vector2(604,212),Vector2(990,226),Vector2(302,479),Vector2(688,459),Vector2(1064,473)]
const Catalog=preload("res://scripts/ui/overview_catalog.gd")

static func paper(ui,t:float) -> void:
	var area := Rect2(ui.to_local(Vector2.ZERO),ui.get_viewport_rect().size/ui.scale).grow(4)
	ui.draw_rect(area,Color("171c26"))
	Stock.grain(ui,area,0.06)
	for i in 42:
		var p := Vector2(45+fposmod(i*317.0+t*(1+i%3),1190),98+fposmod(i*173.0,515))
		var a := Vector2(3+i%4,0)
		Fold.tri(ui,p-a,p+a,p+Vector2(2,-3),Color(Ink.PAPER,0.13))

static func header(ui,title:String,section:String,index:int,t:float) -> void:
	paper(ui,t)
	Ink.text(ui,Vector2(57,74),title,35,Ink.PAPER,true,412)
	Ink.text(ui,Vector2(58,100),"BLOCKISM    /    "+section+"    +    %02d"%(index+1),15,Fold.CLAY,true,410)
	City.link(ui,Rect2(1113,33,114,65),"返回","back",Ink.PAPER,true)

static func tag(ui,i:int,label:String,action:String,on:bool,c:Color,t:float) -> Vector2:
	var p:Vector2 = Points[i]
	ui.register(Rect2(p-Vector2(152,108),Vector2(304,226)),action)
	var at:=p+Vector2(0,96)
	Ink.center(ui,at,"%02d   "%(i+1)+Ui.Lang.text(label),22,c if on else Ink.PAPER,true,298)
	if on:
		ui.draw_line(at+Vector2(-43,20),at+Vector2(43,20),c,3,true)
		var a:=t*0.37+i
		for j in 2: ui.draw_arc(p,96,a+j*PI,a+j*PI+2.1,42,Color(c,0.49),1.5,true)
	if SettingsManager.reduced_motion: return p
	var drift:=sin(t*(0.9+i*0.09)+i*1.72)
	return p+Vector2(drift*2,drift*5+12*(1-Fold.phase(ui,i))+(4 if ui.held.values().has(action) else -5 if on else 0))

static func foot(ui,hint:String,label:String,action:String,c:Color) -> void:
	Ink.text(ui,Vector2(57,676),hint,20,Ink.MUTED,false,830)
	City.link(ui,Rect2(934,631,293,64),label,action,c,true)

static func leaves(ui,p:Vector2,c:Color,t:float,i:int) -> void:
	# Each pair shares a spine. A moving crease reveals the reverse of the stock.
	for side in [-1,1]:
		var a:=p+Vector2(0,47)
		var b:=a+Vector2(119*side,-21+7*sin(t+i+side))
		var d:=a+Vector2(87*side,18)
		Fold.cut(ui,[a,b,d],c.darkened(0.16 if side<0 else 0.38),true)
		Fold.cut(ui,[a,b,a+Vector2(36*side,-28)],c.lightened(0.31),true)
		Fold.tri(ui,a,d,a+Vector2(0,25),c.darkened(0.51))
		ui.draw_line(a,b,Color(Ink.PAPER,0.72),1.5,true)

static func vignette(ui,p:Vector2,c:Color,t:float,i:int) -> void:
	var o:=p-Vector2(0,17)
	var phase:=t*1.3+i
	var light:=c.lerp(Ink.PAPER,0.57)
	var shade:=c.darkened(0.48)
	var sun:=o+Vector2(-47,-25)
	var r:=56.0
	ui.draw_circle(sun,r,c.darkened(0.24),true,-1,true)
	ui.draw_arc(sun,r+6,phase*0.15,phase*0.15+4.6,52,Color(light,0.52),1.4,true)
	for j in 10:
		var y:=j*9-38.0
		var x:=sqrt(r*r-y*y)
		Fold.tri(ui,sun+Vector2(-x,y),sun+Vector2(x,y),sun+Vector2(x,y+4),Color(light,0.26))
	match i:
		0: # Offset lithographic speed trails
			for j in 6:
				var a:=o+Vector2(-133+15*sin(phase+j),52-j*16)
				Fold.cut(ui,[a,a+Vector2(97,-32),a+Vector2(100,-19)],light if j%2 else shade,true)
			for j in 3:
				var a:=o+Vector2(52+24*j,49-22*j)
				Fold.tri(ui,a,a+Vector2(27,-8),a+Vector2(7,20),c)
		1: # Concertina springs
			for side in [-1,1]:
				for j in 6:
					var a:=o+Vector2(side*(70+j*5),61-j*(13+2*sin(phase)))
					var b:=a+Vector2(side*27,-17)
					Fold.cut(ui,[a,b,a+Vector2(-side*32,-12)],light if j%2 else c,true)
					Fold.tri(ui,a,b,a+Vector2(side*12,9),shade)
		2: # Inverted skyline
			for side in [-1,1]:
				for j in 7:
					var a:=o+Vector2((j-3)*33,side*(64+6*cos(phase+j)))
					var tip:=a+Vector2(19,-side*(22+posmod(31*j,37)))
					Fold.cut(ui,[a,tip,a+Vector2(17,0)],shade,true)
					Fold.tri(ui,a+Vector2(17,0),tip,a+Vector2(32,0),light)
		3: # Moving translucent curtains
			for j in 7:
				var a:=o+Vector2(-116+j*35+4*sin(phase+j),65)
				var b:=a+Vector2(25,-112+24*sin(j))
				Fold.cut(ui,[a,b,a+Vector2(14,-4)],shade,true)
				Fold.tri(ui,b,a+Vector2(14,-4),a+Vector2(39,3),Color(c,0.53))
				ui.draw_line(a,b,light,1.3,true)
		4: # Bridge reconstructed from pencil lines
			for j in 7:
				var a:=o+Vector2(-123+j*35,36+sin(j+phase)*7)
				Fold.tri(ui,a,a+Vector2(36,0),a+Vector2(19,32),shade)
				Fold.tri(ui,a,a+Vector2(19,32),a+Vector2(6,12),light)
				ui.draw_line(a,a+Vector2(34,0),Ink.PAPER,3,true)
			ui.draw_dashed_line(o+Vector2(-114,36),o+Vector2(106,-61),light,2,6)
		5: # Suspension rings and counterweights
			for side in [-1,1]:
				var a:=o+Vector2(88*side,-49+13*sin(phase+side))
				var b:=o+Vector2(115*side,41)
				ui.draw_polyline([o,a,b],c,3,true)
				ui.draw_circle(a,19,shade,true,-1,true)
				ui.draw_arc(a,14,phase,phase+5.2,32,light,3,true)
				ui.draw_circle(a,4,Ink.PAPER)
				Fold.tri(ui,b,b+Vector2(-20,24),b+Vector2(21,27),c)
				Fold.tri(ui,b,b+Vector2(-20,24),b+Vector2(2,26),shade)
	for j in 8:
		var a:=o+Vector2(96+24*cos(j*31+phase*0.4),-67+fposmod(j*37-phase*8,129))
		if j%2==0: a.x=2*o.x-a.x
		Fold.tri(ui,a,a+Vector2(6,-5),a+Vector2(1,-8),light)
	Fold.tri(ui,o+Vector2(-100,77),o+Vector2(96,70),o+Vector2(15,90),Color(c,0.38))

static func prop(ui,p:Vector2,i:int,t:float,c:Color) -> void:
	var o:=p-Vector2(0,12)
	var phase:=t*1.6+i
	match i:
		0:
			for j in 3:
				var at:=o+Vector2(-87+39*j,-4-20*j)
				Fold.tri(ui,at,at-Vector2(0,31),at+Vector2(27,0),c.darkened(0.4))
		1:
			for j in 4:
				var a:=o+Vector2(-96+64*j,0)
				var h:=64+13*cos(phase+j)
				Fold.cut(ui,[a-Vector2(0,h),a+Vector2(22,0),a+Vector2(0,h)],c.darkened(0.42),true)
		2:
			ui.draw_arc(o,72,PI,TAU,48,Color(c,0.72),2,true)
			for side in [-1,1]:
				var a:=o+Vector2(89*side,25)
				Fold.tri(ui,a,a+Vector2(26*side,-47),a+Vector2(0,42),c)
		3:
			for j in 4:
				var d:=Vector2.from_angle(j*PI/2+phase*0.15)
				Fold.cut(ui,[o+d*51,o+d*93,o+d*52+d.orthogonal()*48],c.darkened(0.29),true)
		4:
			ui.draw_circle(o-Vector2(44,23),55,c.darkened(0.36),true,-1,true)
			for j in 5:
				var v:=o+Vector2(0,44-15*j)
				var tip:=v-Vector2(0,10+5*sin(phase+j))
				for side in [-1,1]:
					var a:=v+Vector2(93*side,-34)
					Fold.cut(ui,[v,a,a+Vector2(14*side,28),v+Vector2(0,24)],c.darkened(0.26 if side>0 else 0.09),true)
					Fold.tri(ui,v,a,tip,Ink.PAPER)
					ui.draw_line(v,a,Ink.PAPER,1.8,true)
			Ink.stamp(ui,"mark",o-Vector2(0,53+sin(phase)*5),43,Ink.GOLD)
		5:
			for j in 12:
				var d:=Vector2.from_angle(j*PI/6+t*0.23)
				Fold.tri(ui,o+d*52,o+d*76,o+d*52+d.orthogonal()*26,c.darkened(0.27))
			ui.draw_circle(o,54,c,true,-1,true)
			ui.draw_circle(o,36,Ink.NIGHT,true,-1,true)
			for side in [-1,1]:
				var a:=o+Vector2(63*side,33)
				Fold.tri(ui,a,a+Vector2(57*side,0),a+Vector2(21*side,32),c)
				ui.draw_line(a,a+Vector2(57*side,0),Ink.GOLD,5,true)
			Ink.actor(ui,0,o+Vector2(68*cos(phase),-11-absf(sin(phase))*42),53)
	Fold.tri(ui,o+Vector2(-91,64),o+Vector2(95,61),o+Vector2(14,76),Color(c,0.36))

static func collection(ui,guide) -> void:
	var kind:int=guide.index_kind
	var n:int=guide.index_cursor
	var t:float=0 if SettingsManager.reduced_motion else ui.elapsed
	header(ui,["同行者","角色立绘","悬浮纸城"][kind],["CAST","PORTRAIT","CITY"][kind],n,t)
	if kind!=2:
		City.link(ui,Rect2(696,33,200,65),"角色立绘" if kind==0 else "同行者","index_switch",Ink.MINT)
		City.link(ui,Rect2(902,33,204,65),"灰 · 守页人","island_6",Ink.GOLD,n==6)
	for i in 6:
		var c:=Color(City.COLORS[i]).lightened(0.27) if kind==2 else Geometries.get_def(i).color.lightened(0.38)
		var title:String=City.NAMES[i] if kind==2 else Geometries.get_def(i).full_name
		var p:=tag(ui,i,title,"island_"+str(i),n==i,c,t)
		if kind==2:
			ui.travel.model(i,false).draw(ui,p,0.78,t,n==i,1.0)
		else:
			vignette(ui,p,c,t,i)
			Portrait.portrait(ui,i,p-Vector2(0,15),t+i,0,0.36 if kind==0 else 0.42)
			if kind==0: Ink.stamp(ui,["dash","jump","gravity","ghost","chalk","rope"][i],p+Vector2(110,13),36,Ink.PAPER)
	var name_text:String=City.NAMES[n] if kind==2 else "灰 · 守页人" if n==6 else Geometries.get_def(n).full_name
	foot(ui,name_text,["查看能力","全屏欣赏","展开纸城"][kind],"overview_open",Ink.GOLD)

static func hub(ui,b) -> void:
	var studio:bool=b.xp.phase=="studio"
	var actions:Array=b.controls
	var pitch:=159 if studio else 190
	var t:float=0 if SettingsManager.reduced_motion else ui.elapsed
	header(ui,"纸艺工坊" if studio else "纸城档案","PLAY" if studio else "ARCHIVE",b.focus,t)
	for i in range(6,actions.size()):
		var name_text:String=Catalog.STUDIO[actions[i]][0] if studio else Catalog.ARCHIVE[actions[i]]
		City.link(ui,Rect2(1105-(actions.size()-i)*pitch,33,pitch-6,65),name_text,"xp_"+b.controls[i],Ink.GOLD,b.focus==i)
	for i in 6:
		var c:=Color(City.COLORS[i]).lightened(0.22)
		var on:bool=b.focus==i
		var label:String=Catalog.STUDIO[actions[i]][0] if studio else Catalog.ARCHIVE[actions[i]]
		if studio and b.progress[i]: label+="   "+b.progress[i]
		var p:=tag(ui,i,label,"xp_"+b.controls[i],on,c,t)
		if not studio and i==3:
			ui.travel.model(0,false).draw(ui,p,0.73,t,on,1.0)
			continue
		if studio:
			prop(ui,p,i,t,c)
		else: leaves(ui,p,c,t,i)
		var o:=p-Vector2(0,14)
		if studio:
			if i<4:
				ui.draw_set_transform(o,0,Vector2.ONE*1.17)
				Fold.emblem(ui,Vector2.ZERO,i,0.7+0.3*cos(t*1.6+i),c)
				ui.draw_set_transform(Vector2.ZERO)
		elif i in [0,2]: preload("res://scripts/art/archive_marks.gd").draw(ui,i,o,c,t,on)
		elif i==5: Stock.plate(ui,Rect2(o-Vector2(82,51),Vector2(164,102)),4)
		elif i==4: Portrait.portrait(ui,3,o,t,0,0.32)
		else:
			for j in 3: Ink.actor(ui,j,o+Vector2((j-1)*55,12 if j!=1 else -12),81)
	var selected:String=actions[b.focus]
	foot(ui,Catalog.STUDIO[selected][1] if studio else "选择浮岛，查看档案",Catalog.STUDIO[selected][0] if studio else Catalog.ARCHIVE[selected],"overview_open",Ink.GOLD)
