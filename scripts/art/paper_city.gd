extends RefCounted
## Six paper cuts, each reusing the same indexed triangles at every zoom level.
const STOCK = preload("res://assets/ink/stock.png")
const COLORS := ["ec6650","edb742","579bc5","b493db","80c8bc","ef8c4f"]
const NAMES := ["印刷纸城","风琴纸城","背光纸城","留白纸城","雾港纸城","星火纸城"]
var style: int
var ivory: Color
var vertices := PackedVector2Array()
var colors := PackedColorArray()
var coords := PackedVector2Array()
var indices := PackedInt32Array()
var dye: Color
const DARK := Color("1b2230")
const CREAM := Color("faf0d7")

func tri(a: Vector2,b: Vector2,c: Vector2,color: Color) -> void:
	for pt in [a,b,c]:
		indices.append(vertices.size())
		vertices.append(pt)
		colors.append(color)
		coords.append((pt+Vector2(156,148))/312)

func face(a: Vector2,b: Vector2,c: Vector2,d: Vector2,color: Color) -> void:
	tri(a,b,c,color)
	tri(c,d,a,color)

func _init(id: int, faded: bool) -> void:
	style = id
	cut_sky()
	dye = Color(COLORS[id]) if not faded else Color(COLORS[id]).lerp(Color("737e8c"),0.62)
	var paper := CREAM if not faded else Color("91999f")
	ivory = paper
	var left := Vector2(-143,0)
	var right := Vector2(143,-6)
	var ridge := Vector2(-14+id*6,29)
	var root := Vector2([-32,9,42,-17,14,-45][id],[89,116,96,105,125,110][id])
	var seam := Vector2(root.x*0.5,61)
	# Broken hanging facets and small loose chads below the central keel.
	for i in 9:
		var t := (i+1)/10.0
		var pt := left.lerp(right,t)
		pt.y += (1-absf(t*2-1))*57
		var tip := pt+Vector2(8-i,12+posmod(29*i+id*13,38))
		tri(pt-Vector2(21,17),pt+Vector2(13,-13),tip,dye.lerp(DARK,0.32+(i%4)*0.14))
		if i%3==id%3:
			tri(tip+Vector2(2,6),tip+Vector2(9,1),tip+Vector2(4,17),dye.darkened(0.3))
	tri(left,ridge,root,dye.darkened(0.42))
	tri(ridge,right,root,dye.lerp(DARK,0.68))
	tri(left,ridge,seam,dye)
	tri(ridge,right,seam,dye.darkened(0.24))
	tri(left,Vector2(-49,36),root,dye.lerp(DARK,0.72))
	tri(ridge,seam,root,paper.darkened(0.30))
	tri(seam,Vector2(93,18),root,dye.darkened(0.52))
	tri(left,ridge,Vector2(3,-39),paper)
	tri(ridge,right,Vector2(3,-39),dye.lightened(0.26))
	# Each skyline has its own construction, with a low street in front.
	match id:
		0:
			for i in 3:
				var a := Vector2(-91+31*i,0)
				var b := a+Vector2(0,-66-i*24)
				face(a-Vector2(12,0),b-Vector2(6,0),b+Vector2(6,0),a+Vector2(12,0),dye)
				tri(a,b,b+Vector2(6,0),DARK)
				for j in 2:
					var l := b+Vector2(-7,8+j*16)
					face(l,l+Vector2(14,0),l+Vector2(14,6),l+Vector2(0,6),paper)
			for i in 5:
				var v := Vector2(-125+i*32,-8)
				face(v,v+Vector2(32,-34),v+Vector2(32,4),v+Vector2(0,6),dye.darkened(0.45))
				tri(v,v+Vector2(32,-34),v+Vector2(32,-26),paper)
		1:
			for i in 11:
				var a := Vector2(-46+i*9,0)
				var b := Vector2(-120+i*22,-48-sin(i*PI/10)*68)
				tri(a,b,b+Vector2(11,-6),paper.lerp(dye,i%3*0.23))
				tri(a,b+Vector2(11,-6),b+Vector2(22,0),dye.darkened(0.18+i%2*0.3))
				tri(a,b+Vector2(22,0),a+Vector2(10,0),dye)
		2:
			for side in [-1,1]:
				var h := Vector2(side*54,-114 if side<0 else -92)
				var v := Vector2(side*29,0)
				tri(v,h,Vector2(side*88,0),dye.darkened(0.45))
				tri(v,h,Vector2(side*41,0),paper)
				tri(Vector2(side*64,0),Vector2(side*120,-61),Vector2(side*109,0),dye)
				tri(Vector2(side*64,0),Vector2(side*120,-61),Vector2(side*84,0),paper)
			face(Vector2(-60,-52),Vector2(62,-44),Vector2(60,-39),Vector2(-57,-45),paper)
		3:
			# The empty page opens into a crane.
			var keel := Vector2(0,-14)
			var neck := Vector2(-77,-93)
			tri(keel,Vector2(-56,-26),neck,paper)
			tri(keel,neck,Vector2(-28,-60),dye)
			tri(neck,Vector2(-112,-64),Vector2(-61,-77),dye.lightened(0.36))
			tri(keel,Vector2(-32,-108),Vector2(32,-43),dye.darkened(0.35))
			tri(keel,Vector2(24,-54),Vector2(133,-73),paper)
			tri(keel,Vector2(133,-73),Vector2(69,-25),dye)
			tri(keel,Vector2(-49,-51),Vector2(28,-58),paper)
		4:
			var top := Vector2(32,-94)
			face(top,top+Vector2(20,0),Vector2(64,1),Vector2(17,1),paper)
			tri(top+Vector2(20,0),Vector2(64,1),Vector2(39,1),dye.darkened(0.44))
			tri(top-Vector2(10,0),top+Vector2(10,-22),top+Vector2(31,0),dye)
			face(top+Vector2(-6,13),top+Vector2(26,13),top+Vector2(20,20),top+Vector2(1,20),DARK)
			for i in 2:
				var v := Vector2(-98+i*51,-9)
				tri(v,v+Vector2(29,-62-i*16),v+Vector2(28,0),paper)
				tri(v+Vector2(32,0),v+Vector2(32,-55),v+Vector2(59,0),dye)
				tri(v-Vector2(8,0),v+Vector2(65,0),v+Vector2(25,12),DARK)
		5:
			for i in 7:
				var a := Vector2(-123+34*i,1)
				var tip := a+Vector2(41,-43-i*29%52)
				tri(a,tip,a+Vector2(31,0),dye.darkened(0.46))
				tri(a,tip,a+Vector2(12,0),paper.lerp(dye,0.4))
	for i in 9:
		var h := 11.0+posmod(i*13+id*5,19)
		var x := (i-4)*26.0+5
		var base := Vector2(x,18-absf(x)*0.13)
		var w := 12.0+posmod(i*7+id,6)
		var a := base+Vector2(-w,-5)
		var b := base+Vector2(w,-6)
		var top := base+Vector2(-4,-h)
		var l := top+Vector2(-w+4,6)
		var r := top+Vector2(w+4,5)
		var shade := dye.lerp(DARK,0.23+0.14*((i+id+1)%4))
		var bright := paper.lerp(dye,0.22*((i+1)%4))
		face(a,l,top,base,bright)
		face(base,top,r,b,shade)
		tri(a,top,base,dye.lerp(bright,0.65))
		tri(base,r,b,shade.lightened(0.1))
		if (i+id)%3==0:
			var peak := top+Vector2(3,-minf(27,h*0.34))
			tri(l,peak,top,dye)
			tri(top,peak,r,DARK)
		else: tri(l,top,r,paper)
		for j in mini(7,int((h-8)/9)):
			var slit := top+Vector2(3,10+j*8)
			face(slit,slit+Vector2(7,2),slit+Vector2(7,4),slit+Vector2(0,2),paper if j%3 else dye)
	tri(left,ridge,Vector2(-53,21),paper)
	tri(ridge,right,Vector2(54,19),paper.darkened(0.12))
	tri(ridge,Vector2(-49,29),Vector2(-89,11),dye.darkened(0.14))

const ORBITS := [Vector2(64,-65),Vector2(-92,-84),Vector2(0,-69),Vector2(90,-81),Vector2(-84,-89),Vector2(76,-80)]
const RADII := [47,35,49,41,40,39]

var disc := PackedVector2Array()
var rim := PackedVector2Array()
var disc_uv := PackedVector2Array()
var rim_uv := PackedVector2Array()
var disc_faces := PackedInt32Array()
var rim_faces := PackedInt32Array()

# Reuse the paper cuts. Only the transform and ink change with the clock.
func cut_sky() -> void:
	for i in 48:
		disc.append(Vector2.from_angle(TAU*i/48))
		disc_uv.append(Vector2.ONE*0.5+disc[i]*0.48)
	disc_faces = Geometry2D.triangulate_polygon(disc)
	if style not in [0,3,4]: return
	for i in 33:
		rim.append(Vector2.from_angle(PI*(0.5+i/32.0)))
	for i in range(31,0,-1):
		var f := i*PI/32
		rim.append(Vector2(-sin(f)*0.54,cos(f)))
	for p in rim: rim_uv.append(Vector2.ONE*0.5+p*0.48)
	rim_faces = Geometry2D.triangulate_polygon(rim)

func stamp(ui,center: Vector2,radius: float,angle: float,ink: Color,cut: bool) -> void:
	var xform := Transform2D(angle,Vector2.ONE*radius,0,center)
	var outline := xform*(rim if cut else disc)
	var faces := rim_faces if cut else disc_faces
	var rid: RID = ui.get_canvas_item()
	RenderingServer.canvas_item_add_triangle_array(rid,faces,outline,PackedColorArray([ink]))
	var grain := PackedColorArray([Color(Color.WHITE,0.18*ink.a)])
	RenderingServer.canvas_item_add_triangle_array(rid,faces,outline,grain,rim_uv if cut else disc_uv,PackedInt32Array(),PackedFloat32Array(),STOCK.get_rid())

func sky(ui, t: float, day: float) -> void:
	var center: Vector2 = ORBITS[style]+Vector2(5*sin(t*0.25+style),3*cos(t*0.31+style))
	var radius: float = RADII[style]
	var crescent := style in [0,3,4]
	var opacity := day if crescent else 1.0
	var warm := dye.lerp(Color("ffca63"),0.29)
	var cold := dye.lerp(Color("d3e7ff"),0.64)
	var color := cold.lerp(warm,day)
	var phase := t*0.17+style
	ui.draw_circle(center,radius+8,Color(color,0.07),true,-1,true)
	if opacity>0: stamp(ui,center,radius,0,Color(color,opacity),false)
	var a := center+Vector2.from_angle(-1.93)*radius
	var b := center+Vector2.from_angle(0.14)*radius
	var c := center+Vector2.from_angle(2.88)*radius
	ui.draw_colored_polygon([a,b,c],Color(ivory,0.25*opacity))
	ui.draw_colored_polygon([c,b,center+Vector2(0,radius)],Color(DARK,0.18*opacity))
	if day>0:
		var light := Color(ivory,day)
		match style:
			0: # press roller
				for i in 6:
					var ray := Vector2.from_angle(t*0.41+i*PI/3)
					ui.draw_line(center+ray*10,center+ray*43,light,4,true)
			1: # pleated fan
				for i in 12:
					var ray := Vector2.from_angle(i*TAU/12+phase)
					ui.draw_colored_polygon([center+ray*29,center+ray*35+ray.orthogonal()*6,center+ray*48],light)
			2: # partial eclipse
				ui.draw_circle(center+Vector2(10*sin(t*0.53),-7),39,Color(DARK,day),true,-1,true)
				ui.draw_arc(center,55,phase,phase+4.7,44,light,1.6,true)
			3: # loose leaves
				for i in 3:
					var ray := Vector2.from_angle(phase+i*TAU/3)
					ui.draw_colored_polygon([center+ray*31,center+ray*50,center+ray.rotated(0.57)*44],light)
			4: # low tide
				for i in 5:
					var y := i*7.0+3
					var span := sqrt(radius*radius-y*y)
					ui.draw_line(center+Vector2(-span,y),center+Vector2(span,y),Color(DARK,day*0.81),2+i*0.6,true)
			5:
				for i in 8:
					var ray := Vector2.from_angle(i*PI/4-phase)
					ui.draw_colored_polygon([center+ray*22,center+ray*48,center+ray*32+ray.orthogonal()*7],light)
	if day<1:
		var moon := Color(cold,1-day)
		var shade := Color(Color("191f2b"),1-day)
		match style:
			0,3,4:
				# A cut-out moon leaves the grain and drifting sky visible through it.
				var angle: float = [-0.46,0,0,PI+0.38,-1.31][style]
				stamp(ui,center,radius,angle+0.09*sin(phase),moon,true)
				if style==3:
					var star := center+Vector2(-6,-6+3*cos(phase*4))
					ui.draw_colored_polygon([star+Vector2(0,-12),star+Vector2(5,0),star+Vector2(0,12),star+Vector2(-5,0)],moon)
				if style==4:
					for i in 3:
						var p := center+Vector2(-38+6*sin(t+i),radius+6+i*5)
						ui.draw_line(p,p+Vector2(57-i*12,0),moon,2,true)
			1:
				for i in 4:
					var x := -23+i*14.0
					var h := sqrt(radius*radius-x*x)
					ui.draw_line(center+Vector2(x,-h),center+Vector2(x,h),shade,3,true)
			2:
				for i in 2:
					var angle := phase+i*PI
					ui.draw_arc(center,56,angle,angle+2.45,26,moon,1.5,true)
					ui.draw_circle(center+Vector2.from_angle(angle)*56,4,moon)
			5:
				ui.draw_circle(center,radius-9,shade,true,-1,true)
				for i in 4:
					var ray := Vector2.from_angle(phase+i*PI/2)
					ui.draw_colored_polygon([center+ray.orthogonal()*6,center+ray*25,center-ray.orthogonal()*6],moon)

func draw(ui, at: Vector2, zoom: float, t: float, selected: bool, day: float) -> void:
	ui.draw_set_transform(at,0,Vector2.ONE*zoom)
	sky(ui,t,day)
	if style==4:
		var beam := Vector2(42,-87)
		var reach := Vector2(113*cos(t*0.84),-6)
		if absf(reach.x)>1:
			ui.draw_polygon([beam,beam+reach-Vector2(0,22),beam+reach+Vector2(0,24)],[Color(ivory,0.78),Color(ivory,0.02),Color(ivory,0.02)])
	if selected:
		for j in 2:
			var a := t*0.25+PI*j
			ui.draw_arc(Vector2.ZERO,113,a,a+1.9,50,Color(dye,0.48),1.4,true)
	var rid: RID = ui.get_canvas_item()
	RenderingServer.canvas_item_add_triangle_array(rid,indices,vertices,colors)
	RenderingServer.canvas_item_add_triangle_array(rid,indices,vertices,PackedColorArray([Color(Color.WHITE,0.17)]),coords,PackedInt32Array(),PackedFloat32Array(),STOCK.get_rid())
	match style:
		1,5:
			var hub := Vector2(29,-53) if style==1 else Vector2(-18,-65)
			var blades := 4 if style==1 else 8
			for i in blades:
				var dir := Vector2.RIGHT.rotated(i*TAU/blades+t*(0.63 if style==1 else -0.18))
				var tip: Vector2 = hub+dir*(54.0 if style==1 else 48+10*cos(t*2.2+i*PI))
				var edge := hub+dir*18+dir.orthogonal()*(26 if style==1 else 10)
				ui.draw_colored_polygon([hub,tip,edge],ivory)
				ui.draw_colored_polygon([hub,tip,hub+dir*19-dir.orthogonal()*9],dye.darkened(0.27))
			ui.draw_circle(hub,6,DARK)
		3:
			var tip := Vector2(70+12*cos(t*1.6),-96-26*sin(t*1.6))
			ui.draw_colored_polygon([Vector2(0,-14),Vector2(-22,-47),tip],ivory)
			ui.draw_colored_polygon([Vector2(0,-14),Vector2(41,-39),tip],dye.lightened(0.21))
		4:
			for i in 3:
				var p := Vector2(-121+27*sin(t+i)+i*66,-18-i*8)
				ui.draw_colored_polygon([p,p+Vector2(110,-4),p+Vector2(56,5)],Color(ivory,0.61))
	for i in 6:
		var f := fposmod(i/6.0+t*(0.13+style*0.011),1.0)
		var p := Vector2((i%2*2-1)*(103+22*sin(i+t)),32-f*137)
		if style==0: p = Vector2(-91+(i%3)*31+52*f,-66-(i%3)*24-32*f)
		var a := Vector2.RIGHT.rotated(t+i)*(4+i%4)
		ui.draw_colored_polygon([p-a,p+a,p+a.orthogonal()*0.83],Color(ivory,sin(PI*f)*0.86))
	ui.draw_set_transform(Vector2.ZERO)

static func link(ui,rect: Rect2,text: String,action: String,accent := Ink.PAPER,on := false) -> void:
	# The backing sheet and hit target stay put as the folded leaf lifts.
	var pressed: bool = ui.held.values().has(action)
	var hover: bool = ui.hot==action
	var lit := on or hover or pressed
	var motion := not SettingsManager.reduced_motion
	var lift := 0.0 if not motion else (3.0 if pressed else (-3.0 if hover else 0.0))
	var paper := CREAM.lerp(accent,0.32) if lit else Color("303947")
	if pressed: paper = accent.lerp(CREAM,0.21)
	var edge := accent.darkened(0.25 if lit else 0.55)
	var base := rect.position+Vector2(5,5)
	var w := rect.size.x-11
	var h := rect.size.y-13
	var fold := 18.0+(4.0 if hover else 0.0)
	var tip := Vector2(w-fold,0)
	var corner := Vector2(w,fold)
	var knee := Vector2(w-fold,fold)
	var bottom := Vector2(w,h)
	var foot := Vector2(0,h)
	var shape := PackedVector2Array([Vector2.ZERO,tip,corner,bottom,foot])
	ui.draw_set_transform(base+Vector2(3,7))
	ui.draw_colored_polygon(shape,Color("060910c4"))
	ui.draw_set_transform(base+Vector2(-2,4))
	ui.draw_colored_polygon([Vector2(0,2),tip,corner,bottom+Vector2(2,-2),foot+Vector2(0,2)],edge)
	ui.draw_set_transform(base+Vector2(0,lift))
	ui.draw_colored_polygon(shape,paper)
	ui.draw_colored_polygon([Vector2.ZERO,Vector2(w*0.56,0),Vector2(w*0.27,h),foot],Color(CREAM,0.13 if lit else 0.055))
	ui.draw_colored_polygon([Vector2(w*0.58,h),corner,bottom],Color(DARK,0.085))
	ui.draw_line(Vector2.ZERO,tip,Color(CREAM,0.6),1.2,true)
	ui.draw_line(foot,bottom,Color(DARK,0.38),1.3,true)
	# Cast shadow, exposed verso and a narrow ridge on the dog-ear.
	ui.draw_colored_polygon([tip,corner,knee+Vector2(-5,5)],Color(DARK,0.42))
	ui.draw_colored_polygon([tip,corner,knee],edge)
	ui.draw_colored_polygon([tip,corner,knee+Vector2(2,-2)],accent)
	ui.draw_line(tip,corner,CREAM,1.1,true)
	var uv := PackedVector2Array()
	for pt in shape: uv.append((pt+Vector2(9,47))/384.0)
	ui.draw_colored_polygon(shape,Color(Color.WHITE,0.21 if lit else 0.145),uv,STOCK)
	# Directional folds are mirrored so paired navigation reads at a glance.
	var prev := action in ["previous","sky_prev","travel_prev","music_prev"]
	var next := action in ["following","sky_next","travel_next","music_next"]
	var offset := 0.0
	if prev or next:
		var dir := -1.0 if prev else 1.0
		var x := 17.0 if prev else w-17.0
		var arrow := Vector2(x,h*0.53)
		var tip_at := arrow+Vector2(dir*6,0)
		var tail := arrow-Vector2(dir*4,0)
		var ink := DARK if lit else accent
		ui.draw_colored_polygon([tip_at,tail+Vector2(0,-10),tail],ink)
		ui.draw_colored_polygon([tip_at,tail+Vector2(0,10),tail],ink.lerp(paper,0.42))
		offset = -dir*9
	ui.draw_set_transform(Vector2.ZERO)
	Ink.center(ui,rect.get_center()+Vector2(offset-1,lift-1),text,21,DARK if lit else Ink.PAPER,true,w-(36 if prev or next else 18))
	ui.register(rect,action)
