extends RefCounted
## One timeline, shared geometry with the live cover. Time is measured in seconds.
const Cover = preload("res://scripts/journey/cover.gd")
const PAPER := Ink.PAPER
const NIGHT := Ink.NIGHT
const END := 2.88
const SUN := Vector2(942,317)
const OFFSETS := [-218,-140,-74,-13,63,157,242]
const NOTES := ["D4","E4","G4","A4","B4","D5","E5"]
var points := PackedVector2Array()
var impulses := PackedFloat32Array([0,0,0,0,0,0,0])

func play_at(point: Vector2, volume: float) -> bool:
	if active() or points.size()!=7:
		return false
	var closest := -1
	var distance := 53.0
	for i in 7:
		var d := points[i].distance_to(point)
		if d<distance:
			distance = d
			closest = i
	if closest<0:
		return false
	impulses[closest] = 1
	Sfx.play_note(NOTES[closest],true,volume)
	return true

func tint(id: int) -> Color:
	return Geometries.get_def(id).color if id<6 else Color("b6b6b1")

var t := 0.0
var skip_time := -1.0
var quiet := false

func active() -> bool:
	return t<END or skip_time>=0.0

func finish() -> void:
	t = END
	skip_time = -1.0

func skip() -> void:
	if skip_time<0:
		skip_time = 0

func tick(dt: float) -> void:
	if skip_time>=0:
		skip_time += dt
		t = END
		if skip_time>=0.23:
			finish()
		return
	if quiet:
		t = minf(END,t+dt*END/0.42)
		return
	var before := t
	t = minf(END,t+minf(dt,0.07)*0.74)
	if before<0.22 and t>=0.22:
		Sfx.play("paper",-10)
	if before<0.81 and t>=0.81:
		Sfx.play("land",-7)
	if before<1.68 and t>=1.68:
		Sfx.play("ui_page",-9)

func curtain(g: Node2D, amount: float) -> void:
	if amount>0:
		g.draw_rect(Rect2(-2000,-1300,5280,3320),Color(NIGHT,amount))

func bars(g: Node2D, amount: float) -> void:
	for i in 7:
		g.draw_rect(Rect2(572+i*20,340,16,40),Color(tint(i),amount))

func draw(g: Node2D, act: int, clock: float) -> void:
	points.clear()
	var palette: int = g.cover_palette() if g.has_method("cover_palette") else act
	var motion := END if quiet else t
	var travel := smoothstep(1.48,2.47,motion)
	var reveal := smoothstep(2.06,2.57,motion)
	var punch := smoothstep(0.06,0.62,motion)
	var origin := Vector2(650,294).lerp(Cover.ORIGIN,travel)
	origin.x += 64*sin(travel*PI)
	origin.y -= 25*sin(travel*PI)
	var angle := lerpf(-0.355,Cover.ANGLE,travel)
	var center := Vector2(683,210).lerp(SUN,travel)
	center.x += 64*sin(travel*PI)
	var radius := lerpf(116,233,travel)
	curtain(g,1.0-reveal)
	if motion<2.63 and reveal>0:
		g.draw_rect(Rect2(-600,-300,1174,1320),Color(NIGHT,1.0-smoothstep(2.34,2.63,motion)))
	if motion<2.57:
		print_sun(g,center,radius,punch,1.0-reveal,travel,palette)
	if motion<1.68 and not quiet:
		var sweep := smoothstep(0.0,0.78,motion)
		var fade := sweep*(1.0-smoothstep(0.87,1.68,motion))
		for i in 12:
			var dir := Vector2.from_angle(i*TAU/12-0.72+sweep*0.48)
			var side := dir.orthogonal()
			var tip := center+dir*(radius+24+sweep*(75 if i%3 else 118))
			var foot := center+dir*(radius+3)
			var ridge := foot.lerp(tip,0.68)+side*(13+8*sweep)
			var dye := tint(i%6)
			g.draw_colored_polygon([foot,tip,ridge],Color(dye,0.61*fade))
			g.draw_colored_polygon([foot,foot+side*39,ridge],Color(dye.darkened(0.37),0.65*fade))
			g.draw_line(foot,ridge,Color(PAPER,fade*0.48),1.3,true)
	var extend := smoothstep(0.17,0.66,motion)
	if extend>0:
		Cover.ramp(g,palette,origin,angle,Vector2(lerpf(0.51,1,travel)*extend,lerpf(0.73,1,travel)*extend),reveal)
	for i in 7:
		var color := tint(i)
		var phase := smoothstep(0.09+0.035*i,0.73+0.035*i,motion)
		var a := clock*0.15+i*TAU/7
		var orbit := center+Vector2.from_angle(a)*lerpf(143,266,travel)
		var start := Vector2(580+20*i,360)
		if phase<1.0:
			var at := start.lerp(orbit,phase)
			at.y -= sin(phase*PI)*52
			g.draw_set_transform(at,phase*PI)
			var size := Vector2(16,40).lerp(Vector2(10,10),phase)
			g.draw_rect(Rect2(-size/2,size),color)
			g.draw_colored_polygon([-size/2,size/2,Vector2(-size.x,size.y)/2],color.darkened(0.36))
			g.draw_line(-size/2,size/2,Color(PAPER,0.63),1.1,true)
			g.draw_set_transform(Vector2.ZERO)
		else:
			g.draw_circle(orbit,lerpf(5,6,travel),color)
		var entry := smoothstep(2.06+i*0.067,2.37+i*0.067,motion) if i else smoothstep(0.24,0.81,motion)
		if entry<=0:
			continue
		var height := Geometries.get_def(i).height_units()*144 if i<6 else 70.0
		var x := float(OFFSETS[i])
		var rise := pow(maxf(0,sin(clock*1.65-i*0.85)),5)*14*travel
		if i==0:
			height = lerpf(104,height,travel)
			x = lerpf(-39,x,smoothstep(1.48,2.22,motion))-170*(1-entry)
			rise += 91*sin(PI*entry)
		else:
			rise += 52*(1-entry)
		var response := impulses[i]
		if not quiet:
			rise += 29*sin(response*PI)*response
		var foot := origin+Vector2(x,0).rotated(angle)
		var squash := 1.0
		if i==0 and motion>=0.81 and motion<1.04:
			squash -= 0.12*sin((motion-0.81)*PI/0.23)
		g.draw_set_transform(foot,angle)
		g.draw_rect(Rect2(-height*0.18,0,height*0.46,5),Color(NIGHT,entry*0.35/(1+rise*0.1)))
		g.draw_set_transform(foot+Vector2(0,-height*0.49*squash-rise).rotated(angle),angle,Vector2(1/squash,squash))
		points.append(foot+Vector2(0,-height*0.49*squash-rise).rotated(angle))
		if i==6:
			g.draw_arc(Vector2.ZERO,27,0,TAU,60,Color(NIGHT,entry),18,true)
			g.draw_arc(Vector2.ZERO,27,0,TAU,60,Color(color,entry),13,true)
			g.draw_arc(Vector2.ZERO,27,-2.8,-0.6,30,Color(PAPER,entry),13,true)
		else:
			Ink.actor(g,i,Vector2.ZERO,height,Color(Color.WHITE,entry))
		if response>0:
			g.draw_arc(Vector2.ZERO,42+(0.0 if quiet else (1-response)*31),0,TAU,48,Color(PAPER,response*0.85),2,true)
			g.draw_set_transform(points[-1]-Vector2(0,62.0 if quiet else 62+(1-response)*26),0)
			Ink.center(g,Vector2.ZERO,NOTES[i],18,Color(PAPER,response),true,62)
		g.draw_set_transform(Vector2.ZERO)
	var stamp := smoothstep(0.51,0.97,motion)
	# Slide clear of the ramp before lifting the type into the menu.
	var title := Ui.Lang.text("方块主义")
	var title_x: float = g.title_left() if g.has_method("title_left") else 68.0
	var center_x: float = 640-preload("res://scripts/art/fold_type.gd").width_for(title)*0.5
	var base := Vector2(lerpf(center_x,title_x,smoothstep(1.32,1.96,motion)),lerpf(493,199 if OS.has_feature("mobile") else 217,smoothstep(1.92,2.36,motion)))
	preload("res://scripts/art/fold_type.gd").wordmark(g,base,stamp,title)
	if travel<1:
		var strength := smoothstep(0.72,1.1,motion)*(1-smoothstep(1.32,1.67,motion))
		Ink.center(g,Vector2(640,548),"P A P E R   C I T Y" if Ui.Lang.language==1 else "B L O C K I S M",23,Color(PAPER,strength),true,340)
		for side in [-1,1]:
			g.draw_line(Vector2(640+side*112,548),Vector2(640+side*184,548),Color(PAPER,0.45*strength),1,true)
		Ink.center(g,Vector2(640,611),"存在与连接",18,Color(Ink.MUTED,strength),false,270)
	if quiet and t<END:
		var opacity := 1-smoothstep(0,END,t)
		curtain(g,opacity)
		bars(g,opacity)

func print_sun(g: Node2D, center: Vector2, radius: float, amount: float, alpha: float, travel: float, act: int) -> void:
	if amount<=0:
		return
	var dye := Color("ffbd35").lerp(Cover.color_for(act),travel)
	var r := radius*amount
	for i in 7:
		g.draw_circle(center,r+48-i*6,Color(dye,0.012*amount*alpha))
	g.draw_circle(center,r,Color(dye,alpha*amount),true,-1,true)
	var fold := PackedVector2Array([Vector2(-0.98,0.17),Vector2(-0.33,-0.94),Vector2(0.48,-0.87)])
	g.draw_set_transform(center,0,Vector2.ONE*r)
	g.draw_colored_polygon(fold,Color(PAPER,0.25*alpha*amount))
	g.draw_set_transform(Vector2.ZERO)
	for j in 10:
		var y := r*(0.12+0.085*j)
		var width := sqrt(r*r-y*y)
		g.draw_line(center+Vector2(-width,y),center+Vector2(width,y),Color(NIGHT,alpha),1+j*0.55,true)
	for ring in [1.17,1.23,1.36]:
		g.draw_arc(center,r*float(ring),-1.87,-1.87+5.86*amount,112,Color(PAPER,0.25*alpha*amount),1,true)
	for j in 48:
		var v := Vector2.from_angle(j*TAU/48)
		g.draw_line(center+v*r*1.23,center+v*(r*1.23+(9 if j%4==0 else 3)),Color(PAPER,0.32*alpha*amount),1,true)
