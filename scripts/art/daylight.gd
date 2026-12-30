extends Node2D
## Clock-driven plate, cached independently of all five skyline layers.
const STOCK = preload("res://assets/ink/stock.png")
const PAPER := Color("fff0cd")
var act := 0
var dye := Color.WHITE
var hour := -1.0
var phase := 0.0
var next_read := 0
var last_frame := -1
var preview := -1.0
var clock_mode := -1
var sun_style := 0
var moon_style := 0

var settings: SettingsManager
func mode() -> int:
	return settings.option("sky_mode") if settings else 0

static func local_hour(setting := 0) -> float:
	match setting:
		1: return 12.0
		2: return 0.0
	var now := Time.get_time_dict_from_system()
	return now.hour+now.minute/60.0+now.second/3600.0

static func light(h: float) -> float:
	return smoothstep(5.5,7.0,h)*(1.0-smoothstep(17.5,19.0,h))

func update_time(t: float, quiet: bool, quality: int) -> void:
	var ticks := Time.get_ticks_msec()
	var refresh := clock_mode!=mode() or ticks>=next_read or hour<0 or (preview>=0 and hour!=preview)
	if refresh:
		clock_mode = mode()
		hour = preview if preview>=0 else local_hour(clock_mode)
		next_read = ticks+10000
	var arc := (hour-6.0)*TAU/24.0
	phase = 0.0 if quiet else t
	var target := Vector2(800-145*(act%3)-109*cos(arc)*sin(arc),260-53*absf(sin(arc)))
	if not quiet:
		target += Vector2(9*sin(phase*0.11),6*cos(phase*0.17))
	position = target
	var frame := int(phase*(6 if quality==0 else 16))
	if refresh or frame!=last_frame:
		last_frame = frame
		queue_redraw()

func _draw() -> void:
	stamp(self,dye,act,hour,phase,Color("14171e").lerp(dye,0.055),sun_style,moon_style)

static func stamp(g: Node2D, ink: Color, index: int, h: float, t: float, sky: Color, solar := 0, lunar := 0) -> void:
	var sun := light(h)
	var tone := ink.lerp(Color("c9dcf8"),0.55).lerp(ink.lerp(Color("ffac46"),0.32),sun)
	var travel := sin(t*0.21+index)
	for j in 3:
		g.draw_circle(Vector2.ZERO,144+j*14+travel*3,Color(tone,0.035))
		g.draw_arc(Vector2.ZERO,147+j*12,0,TAU,96,Color(tone,0.36),1.1,true)
	if solar==1 and sun>0:
		for i in 16:
			var axis := Vector2.from_angle(i*TAU/16+t*0.034)
			var wing := axis.orthogonal()*12
			var tip := axis*(201+7*sin(i*1.5+t))
			g.draw_colored_polygon(PackedVector2Array([axis*138,axis*143+wing,tip]),Color(tone,sun*0.89))
			g.draw_colored_polygon(PackedVector2Array([axis*138,axis*143-wing,tip]),Color(PAPER,sun*0.39))
	var cuts := 36+index*4
	for i in cuts:
		var ray := Vector2.from_angle(i*TAU/cuts+t*0.028)
		var reach := 9+sun*12+5*sin(i*0.65+t*0.46) if i%3==0 else 4.0
		g.draw_line(ray*161,ray*(161+reach),Color(tone,0.52),2.4 if i%3==0 else 1.0,true)
	var disc := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 88:
		var v := Vector2.from_angle(TAU*i/88)
		disc.append(v*134)
		uv.append(v*0.5+Vector2.ONE*0.5)
	g.draw_colored_polygon(disc,tone.darkened(0.23))
	g.draw_colored_polygon(disc,Color(Color.WHITE,0.18),uv,STOCK)
	g.draw_colored_polygon(PackedVector2Array([Vector2(-126,42),Vector2(-36,-128),Vector2(58,-120)]),Color(PAPER,0.17))
	for j in 13:
		var y := 13+j*9+travel*2
		var w := sqrt(134*134-y*y)
		g.draw_line(Vector2(-w,y),Vector2(w,y),Color(sky,0.85),1+j*0.37,true)
	if solar==2 and sun>0:
		g.draw_circle(Vector2.ZERO,109,Color(sky,sun),true,-1,true)
		g.draw_arc(Vector2.ZERO,116,-0.75+t*0.12,2.3+t*0.12,64,Color(PAPER,sun*0.9),4,true)
		g.draw_line(Vector2(-157,65),Vector2(157,-65),Color(tone,sun),3,true)
	if lunar==1 and sun<1:
		for i in 7:
			var mark := Vector2.from_angle(i*2.4+index)*(28+i*13)
			var radius := 7.0+(i%3)*5
			g.draw_circle(mark,radius,Color(sky,(1-sun)*0.25),true,-1,true)
			g.draw_arc(mark,radius,0.4,2.64,16,Color(PAPER,(1-sun)*0.62),2,true)
	elif sun<1:
		var center := Vector2(37+travel*4,-22) if lunar==0 else Vector2.ZERO
		if lunar==2:
			g.draw_arc(Vector2.ZERO,143,-PI*0.16,PI*0.69,64,Color(PAPER,1-sun),3,true)
			for i in 3:
				var node := Vector2.from_angle(i*TAU/3+t*0.15)
				g.draw_circle(node*157,8-i*2,Color(PAPER,1-sun),true,-1,true)
		g.draw_circle(center,111,Color(sky,1-sun),true,-1,true)
		for i in 5:
			var p := center+Vector2.from_angle(i*2.4+index)*(23+i*13)
			var r := (3+sin(t*1.2+i))*1.3
			g.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r*1.6,p+Vector2.RIGHT*r,p+Vector2.DOWN*r*1.6,p+Vector2.LEFT*r]),Color(PAPER,(1-sun)*0.76))
	g.draw_arc(Vector2.ZERO,134,-3.0,-0.69,60,Color(PAPER,0.53),1.4,true)
