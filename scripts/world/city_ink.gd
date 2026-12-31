extends Node2D
## Canvas background is drawn behind the original orthographic MeshInstances.
var game: Main
var speed_ink := preload("res://scripts/art/speed_ink.gd").new()
var light := preload("res://scripts/art/actor_light.gd").new()
var shade: ColorRect
var sun_at := Vector2.ZERO
var scale_px := 70.0
var offset := Vector2.ZERO
var extent := Vector2.ZERO
var accent := PrintArt.RED
var current_act := -1
var current_site := Vector2i(-1,-1)
const Daylight = preload("res://scripts/art/daylight.gd")
var dial: Daylight
var sky: Node2D
var layers: Array[Node2D] = []
var reference_x := 0.0
var tram: Node2D
var depth_rise := 0.0
const SCROLL := [2.6,7.0,13.0,21.0,32.0]
var decor: Node2D
const DECOR_HZ := [15.0,20.0,30.0]
var decor_age := 0.0
var visual_time := 0.0
var parallax := Vector2.INF
var last_size := Vector2.ZERO
var decor_key := Vector4.INF
var decor_origin := Vector2.ZERO
var breeze: Node2D
var high := false
var quiet := false
var quality := 1
var veil_alpha := 0.0
var bloom := 0.0
const STYLE = preload("res://data/ui/presentation.tres")
const Stock = preload("res://scripts/art/folded_stock.gd")
const Scan = preload("res://scripts/art/scan_ink.gd")
const Regions = preload("res://scripts/art/environment_ink.gd")
const Inlays = preload("res://scripts/art/inlays.gd")
const Machines = preload("res://scripts/art/paper_machines.gd")
const PAPER := Ink.PAPER
const DARK := Ink.NIGHT

func refresh() -> void:
	# Camera positions already come from the rendered frame.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parallax = Vector2.INF
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	build_sky(game.wells.scenery(),game.section.position.x,game.wells.inside)

func build_sky(record: int, origin: float, well := false, blend := true) -> void:
	var act := PrintArt.act(record)
	var site := Vector2i(record,int(well))
	if current_act == act and current_site == site:
		if game and game.chapter.active:
			reference_x = origin
		return
	accent = Color(PrintArt.TINT[act])
	current_act = act
	current_site = site
	var old := sky
	sky = Node2D.new()
	sky.show_behind_parent = true
	sky.draw.connect(PrintArt.world.bind(sky,record,act))
	add_child(sky)
	dial = Daylight.new()
	dial.settings = game.settings if game else null
	dial.name = "Daylight"
	dial.act = act
	dial.dye = accent
	sky.add_child(dial)
	dial.update_time(0,SettingsManager.reduced_motion,quality)
	reference_x = origin
	layers.clear()
	for i in PrintArt.PLANES.size():
		var sheet := Node2D.new()
		sheet.name = PrintArt.PLANES[i]
		if i==1:
			var stock := ShaderMaterial.new()
			stock.shader = preload("res://shaders/district_stock.gdshader")
			stock.set_shader_parameter("grain",preload("res://assets/ink/stock.png"))
			sheet.material = stock
		sky.add_child(sheet)
		layers.append(sheet)
		sheet.draw.connect(PrintArt.scenery.bind(sheet,i,act,record,well))
		if i==2:
			tram = Node2D.new()
			tram.name = "Tram"
			sky.add_child(tram)
			tram.draw.connect(PrintArt.Horizon.tram.bind(tram,accent))
	if not shade:
		shade = ColorRect.new()
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.show_behind_parent = true
		shade.material = ShaderMaterial.new()
		(shade.material as ShaderMaterial).shader = preload("res://shaders/cut_shadow.gdshader")
		add_child(shade)
	move_child(shade,-1)
	if game:
		if not decor:
			breeze = Node2D.new()
			breeze.show_behind_parent = true
			breeze.draw.connect(draw_breeze)
			add_child(breeze)
			decor = Node2D.new()
			decor.show_behind_parent = true
			decor.draw.connect(draw_decor)
			# Keep dark machinery a step behind the load-bearing edges.
			decor.self_modulate = Color(0.83,0.83,0.86)
			add_child(decor)
		move_child(breeze,-1)
		move_child(decor,-1)
		decor_key = Vector4.INF
	(shade.material as ShaderMaterial).set_shader_parameter("tint",Color("060912").lerp(accent,0.035))
	(shade.material as ShaderMaterial).set_shader_parameter("light_color",accent.lerp(PAPER,0.32))
	if old:
		if blend and not SettingsManager.reduced_motion:
			sky.modulate.a = 0
			var tw := create_tween()
			tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(sky,"modulate:a",1.0,STYLE.skyline)
			tw.tween_callback(old.queue_free)
		else:
			old.queue_free()

func _process(dt: float) -> void:
	if not game or not game.running:
		return
	extent = get_viewport_rect().size
	quiet = SettingsManager.reduced_motion
	high = game.settings.option("contrast")
	quality = game.settings.option("quality")
	if game.index==33 and game.section.opened("A"):
		bloom = 1.0 if quiet else move_toward(bloom,1.0,dt*0.98)
	else:
		bloom = 0
	var shift := Vector2.ZERO if quiet else Vector2(game.camera.position.x-reference_x,game.camera.position.y-1.96)
	# Stabilize each axis separately. One world unit moves the nearest plane 32 px.
	if quiet or not parallax.is_finite() or extent!=last_size:
		parallax = shift
		last_size = extent
	else:
		var epsilon := 0.12*720.0/(32.0*maxf(extent.y,1.0))
		if absf(shift.x-parallax.x)>epsilon: parallax.x=shift.x
		if absf(shift.y-parallax.y)>epsilon: parallax.y=shift.y
	if not quiet: visual_time+=minf(dt,0.05)
	# A narrow overlap at a mist edge must not flash the entire skyline.
	veil_alpha = move_toward(veil_alpha,1.0 if game.devices.veiled else 0.0,1.0 if quiet else dt/float(Mechanisms.EnvironmentRules.RULES.data.veil.fade))
	move_sky(parallax.x,parallax.y,visual_time,veil_alpha>=1.0)
	tram.modulate.a = 1.0-veil_alpha
	scale_px = extent.y / game.camera.size
	offset = extent/2 - Vector2(game.camera.position.x,-game.camera.position.y) * scale_px
	if decor:
		update_decor(dt)
	speed_ink.update(self,game.players)
	queue_redraw()

func move_sky(shift: float, rise: float, time: float, veiled: bool) -> void:
	var z := maxf(extent.x / 1980.0, extent.y / 720.0)
	sky.scale = Vector2(z,extent.y / 720.0)
	var left := (extent.x - 1280*z)/2
	var solar := Vector2(-56.0*tanh(shift/128.0),rise*0.9)
	sky.position = Vector2(left,0)+solar*sky.scale
	# Compress vertical travel high in a shaft so the skyline stays visible.
	depth_rise = 9.0*tanh(rise/12.0)
	layers[3].visible = quality>0
	for i in layers.size():
		var span: float = PrintArt.PERIODS[i]
		var x := wrapf(-shift*SCROLL[i],-span*0.5,span*0.5)
		layers[i].position = Vector2(x,depth_rise*SCROLL[i])-solar
	tram.visible = quality>0 and not high and not veiled
	var travel := 0.0 if quiet else time*54.0
	tram.position = Vector2(wrapf(180+travel-shift*SCROLL[2],-730,2010)-solar.x,layers[2].position.y)
	dial.update_time(time,quiet,quality)
	sun_at = sky.position+dial.position*sky.scale
	shade.visible = quality>0 and not high
	if shade.visible:
		shade.size = extent
		(shade.material as ShaderMaterial).set_shader_parameter("sun",sun_at/extent.maxf(1.0))

func screen(p: Vector3) -> Vector2:
	return offset + Vector2(p.x,-p.y) * scale_px

# panorama() places the press at (-40*x, 40*rise) in 720-high print units.
# Reuse its commands between samples, translating by the exact camera delta.
func update_decor(dt: float) -> void:
	decor.visible = quality>0 and not high and veil_alpha<1.0
	breeze.visible = not quiet and not high and veil_alpha<1.0
	if not decor.visible and not breeze.visible:
		decor_key = Vector4.INF
		return
	decor_age += dt
	var key := Vector4(extent.x,extent.y,quality if not quiet else -quality-1,game.section.circuits.size())
	var origin := Vector2(-reference_x-parallax.x,depth_rise)
	var period: float = 1.0/DECOR_HZ[quality]
	decor.modulate.a = 1.0-veil_alpha
	breeze.modulate.a = 1.0-veil_alpha
	var delta := (origin-decor_origin)*40.0
	var invalid := decor_key!=key or absf(delta.x)>180 or absf(delta.y)>180
	if invalid or (not quiet and decor_age+0.000001>=period):
		decor_key = key
		decor_origin = origin
		decor_age = 0.0 if invalid else fposmod(maxf(0.0,decor_age-period),period)
		decor.position = Vector2.ZERO
		if decor.visible: decor.queue_redraw()
		if breeze.visible: breeze.queue_redraw()
	else:
		decor.position = delta*(extent.y/720.0)

func draw_decor() -> void:
	if game.running and game.section:
		var started := Time.get_ticks_usec() if game.samples else 0
		Machines.panorama(decor,current_act,-decor_origin.x,0.0 if quiet else visual_time,extent,game.section.circuits.size(),decor_origin.y*40)
		if game.samples: game.samples.decor.append(Time.get_ticks_usec()-started)

func draw_breeze() -> void:
	if quiet or not game.running: return
	if quality>0:
		Stock.wind(breeze,extent,sun_at,parallax,visual_time,accent,quality)
	for i in int([9,28,41][quality]):
		var a := i * 53.16
		var u := fposmod(a + visual_time*0.005 - (reference_x+parallax.x)*0.011,1)
		var v := fposmod(a*7.53 - visual_time*0.013,1)
		var q := Vector2(u*extent.x,v*extent.y)
		var drift := 1.1+0.55*sin(a+visual_time*0.78)
		q.x += 6*sin(a+visual_time*0.36)
		breeze.draw_colored_polygon(PackedVector2Array([q+Vector2(-drift,0),q+Vector2(0,-1.7),q+Vector2(drift,0),q+Vector2(0,1.7)]),Color(PAPER,0.20+0.14*sin(a+visual_time)))

var preview_anchor: CityPiece

func _draw() -> void:
	if not game or not game.running or not game.section:
		return
	var started := Time.get_ticks_usec() if game.samples else 0
	preview_anchor = null
	var tether := game.abilities
	var lead := game.roster.leader()
	if lead and lead.index==5 and (not tether.owner or (tether.anchor.kind=="swing" and not tether.owner.is_on_floor())):
		preview_anchor = tether.target(lead,tether.owner!=null)
	var near := game.nearby()
	if not high and quality>0:
		if veil_alpha<1.0:
			for id in near:
				if id<34:
					continue
				var strip: CitySection = game.street(id)
				for j in 3:
					if j==1 and quality==1:
						continue
					var pos := screen(strip.position+Vector3(strip.length*(0.13+j*0.36),6.25+(id+j)%3*0.43,0))
					if pos.x> -2*scale_px and pos.x<extent.x+2*scale_px:
						Machines.mobile(self,pos,scale_px,0.0 if quiet else game.city_time,id+j,accent)
	if current_act==6 and not game.wells.inside:
		var base := screen(game.section.position+Vector3(game.section.length-2.45,0.0,0.0))
		var notes: int = game.devices.sequence.get("A",0)
		Machines.blossom(self,base,scale_px,0.0 if quiet else game.city_time,notes,smoothstep(0,1,bloom))
	if high or veil_alpha>0:
		draw_rect(Rect2(Vector2.ZERO,extent),Color(DARK,lerpf(0.56 if high else 0.0,0.82,smoothstep(0,1,veil_alpha))))
	# Keep the crossed arch in place while the opposite direction becomes available.
	if game.crossed_seam and not quiet and game.clock<0.48:
		var x := game.section.length-0.95 if game.returning else 1.45
		var arrival := screen(game.section.position+Vector3.RIGHT*x)
		var fade := 1.0-smoothstep(0.0,0.48,game.clock)
		Inlays.arch(self,arrival,scale_px,game.city_time,accent.lerp(PAPER,0.42) if game.returning else accent,true,false,game.returning,fade,null,fade)
	if game.previous_strip()>=0:
		var back := screen(game.section.position-Vector3.RIGHT*0.95)
		if back.x>-scale_px and back.x<extent.x+scale_px:
			Inlays.arch(self,back,scale_px,0.0 if quiet else game.city_time,accent.lerp(PAPER,0.42),true,false,true,0)
	var goal := game.expedition.album.active or game.chapter.active or game.index==33 or (game.expedition.active and game.expedition.cursor==game.expedition.route.size()-1)
	var end := screen(game.section.position+Vector3(game.section.length+(-0.75 if goal else 1.45),0,0))
	if not game.wells.inside and end.x<extent.x+scale_px*2 and end.x> -scale_px*2:
		var gate_open := game.section.opened("A") if game.chapter.active or game.index==33 else true
		Inlays.arch(self,end,scale_px,0.0 if quiet else game.city_time,Ink.GOLD if goal else accent,gate_open,goal,false,bloom*0.2)
	if game.wells.inside:
		near = [game.index]
		game.well_art.shaft(self)
	if game.chapter.active:
		near = [game.index]
		game.chapter.draw_room(self)
	for idx in near:
		var strip: CitySection = game.section if game.wells.inside or game.chapter.active else game.street(idx)
		for zone in strip.zones:
			if zone.kind in ["grey","veil"]:
				Regions.draw(self,zone,game.roster.leader(),screen(zone.global_position))
		for layer in strip.paint_layers:
			for item: CityPiece in layer:
				var at := screen(item.get_global_transform_interpolated().origin if item.kind=="mover" else item.global_position)
				if game.chapter.active and game.chapter.event()=="fold" and item.kind=="lift":
					continue
				if item.kind=="fold":
					var open := not item.circuit or strip.opened(item.circuit)
					var burst := maxf(0,1.0-(game.city_time-item.sparked)*1.7) if item.sparked>=0 and not quiet else 0.0
					for side in 2:
						var base := at+Vector2(item.width/2+side*item.travel.x,-side*item.travel.y)*scale_px
						if base.x> -100 and base.x<extent.x+100:
							Inlays.arch(self,base,scale_px,0.0 if quiet else game.city_time,item.dye(Ink.MINT if side else Ink.GOLD),open,false,side==1,burst,item)
					continue
				var pad := 100.0 + (absf(item.travel.x)*scale_px if item.kind=="eye" else 0.0)
				if at.x > extent.x+pad or at.x+item.width*scale_px < -pad:
					continue
				paint(item,at,idx)
	if not game.expedition.active and not game.chapter.active:
		game.well_art.doors(self)
	var active := game.roster.leader()
	if active.index==0 and not active.dying and not active.is_on_floor() and game.settings.option("notes"):
		var center := screen(active.position)
		var facing := Vector2(active.facing,0)
		var color := Color(Ink.GOLD if active.wind else PAPER,0.9 if active.dash_ready or active.wind else 0.29)
		for j in (2 if active.wind and active.dash_ready else 1):
			var tip := center+facing*(scale_px*0.36+9+j*8)
			draw_polyline(PackedVector2Array([tip-facing*5+Vector2(0,-5),tip,tip-facing*5+Vector2(0,5)]),color,2,true)
	if game.devices.footholds.has(active):
		var saved: Vector3 = game.devices.footholds[active]
		var pin := screen(saved-Vector3(0,active.def.height_units()*0.5,0))+Vector2(0,17)
		draw_circle(pin,10,DARK,true,-1,true)
		draw_arc(pin,8,0,TAU,20,Ink.MINT,1.6,true)
		draw_circle(pin,3,PAPER)
	for item in game.abilities.trails:
		var a := screen(item.position)
		var tint := Geometries.get_def(item.trail_color).color if item.trail_color>=0 else PrintArt.RED
		draw_line(a,a+Vector2(item.width*scale_px,0),Color(tint,minf(1,item.timer*2)),6,true)
		if item.timer<1 and not quiet:
			for j in 4:
				var dot := a+Vector2(item.width*scale_px*j/4.0,(1-item.timer)*(8+j*4))
				draw_rect(Rect2(dot,Vector2(3,3)),tint)
	if game.abilities.fading>0 and game.helpers.available():
		for point in game.abilities.violet_path:
			draw_circle(screen(point),3,Color(Geometries.get_def(3).color,minf(0.7,game.abilities.fading)))
	if game.abilities.anchor:
		var a := screen(game.abilities.owner.position)
		var b := screen(game.abilities.anchor.midpoint())
		var line := game.abilities.line
		if line:
			a = screen(line.global_position)
			b = a+Vector2(line.width*scale_px,0)
			if line.enabled:
				draw_rect(Rect2(a,Vector2(b.x-a.x,line.height*scale_px)),Color("ff9038",0.72))
				draw_line(a,b,PAPER,2,true)
			else:
				Ink.dash(self,a,b,Color(Ink.GOLD,0.64),2)
			draw_circle(b,4,Ink.GOLD)
		else:
			if game.abilities.anchor.kind=="swing":
				var normal := (a-b).normalized().orthogonal()
				draw_line(a+normal*3,b+normal*3,Color("4c2421"),4,true)
				for i in range(1,8):
					var tick := a.lerp(b,i*0.125)
					draw_line(tick-normal*4,tick+normal*4,Ink.GOLD,1.7,true)
			draw_line(a,b,Color("ff9038"),4 if a.distance_to(b)<(game.abilities.reach()-0.4)*scale_px else 2,true)
		draw_circle(a,5,Ink.GOLD)
	if game.settings.option("echo"):
		for body in game.players:
			var replay := body.run
			if replay.remaining<=0 or replay.echo.size()<3:
				continue
			var path := PackedVector2Array()
			for v in replay.echo:
				path.append(screen(v))
			var fade := replay.remaining/replay.LIFE
			draw_polyline(path,Color(replay.color,0.55*fade),2,true)
			if not quiet:
				draw_circle(path[mini(floori((1-fade)*path.size()),path.size()-1)],4,Color(replay.color,fade))
	var sides := [0,0]
	for p in game.players:
		if p.dying:
			continue
		var pos := screen(p.get_global_transform_interpolated().origin)
		var half := p.def.size * scale_px * 0.005
		if not p.is_active and (pos.x < 0 or pos.x > extent.x):
			var left := pos.x < 0
			var at := Vector2(32.0 if left else extent.x-32,clampf(pos.y,194,extent.y-238))
			if game.overlay.touch() and left==bool(game.settings.option("lefty")):
				at.x += 154 if left else -154
			at.y = 206 + sides[int(left)]*minf(68,(extent.y-360)/4)
			sides[int(left)] += 1
			draw_circle(at,21,Color(DARK,0.88),true,-1,true)
			Ink.actor(self,p.index,at,25)
			Ink.stamp(self,"back" if left else "play",at+Vector2(0,-33),23,Ink.PAPER)
			continue
		light.draw(self,p,pos,half,sun_at)
		for lamp in game.devices.patrols:
			var exposure: float = lamp.exposure.get(p.index,0.0)
			if exposure<=0 or lamp.lit:
				continue
			var pin := pos-Vector2(0,(half.y+30)*p.gravity_dir)
			draw_arc(pin,9,0,TAU,24,DARK,5,true)
			draw_arc(pin,9,-PI/2,-PI/2+TAU*exposure/CityPiece.LOCK_TIME,24,Ink.GOLD,3,true)
			break
		if p.is_active:
			var dot := pos - Vector2(0,(half.y + 15) * p.gravity_dir)
			var h := 7 * p.gravity_dir
			if p.index==0 and not p.dash_ready and not p.wind:
				draw_polyline(PackedVector2Array([dot+Vector2(-7,-h),dot+Vector2(0,h*0.3),dot+Vector2(7,-h)]),Ink.MUTED,2,true)
				continue
			draw_colored_polygon(PackedVector2Array([dot + Vector2(-8,-h),dot+Vector2(8,-h),dot+Vector2(0,h*0.3)]),PAPER)
	if game.samples: game.samples.world.append(Time.get_ticks_usec()-started)

func paint(item: CityPiece, at: Vector2, idx: int) -> void:
	var w := item.width * scale_px
	var h := item.height * scale_px
	var r := Rect2(at,Vector2(w,h))
	var mid := at + Vector2(w/2,0)
	var c := Ink.MINT if item.lit or item.occupants > 0 else accent
	c = item.dye(c)
	if item.kind=="cinder" and not item.enabled:
		c = PrintArt.RED
	if item.sparked>=0 and not quiet:
		var u := clampf((game.city_time-item.sparked)/0.77,0,1)
		if u<1 and item.kind not in ["floor","fold","eye"]:
			var root := mid
			if item.kind in ["mark","chime","ghost","gravity"]:
				root.y -= h/2
			elif item.kind=="catch":
				root = screen(item.catch_center())
			elif item.kind in ["wall","door"]:
				root.y += h-60
			elif item.kind=="rope":
				root.y -= 33
			burst_ink(root,u,c,w,item.kind)
	match item.kind:
		"chime","ghost":
			var glyph := mid-Vector2(0,h*0.5)
			var tone := item.dye(Ink.MINT if item.lit else Ink.GOLD)
			var path := PackedVector2Array()
			for dir in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				path.append(glyph+dir*r.size/2)
			draw_colored_polygon(path.slice(0,4),Color(DARK.lerp(tone,0.35 if item.lit else 0.09),0.93))
			for i in 4:
				var inward := glyph.lerp((path[i]+path[i+1])*0.5,0.58)
				var lightness: float = [0.52,0.25,0.40,0.85][i]
				draw_colored_polygon(PackedVector2Array([path[i],path[i+1],inward]),DARK.lerp(tone,lightness))
			draw_polyline(path,DARK,3,true)
			draw_polyline(path,tone.lightened(0.18),1.5,true)
			if item.lit:
				draw_arc(glyph,minf(w,h)*0.28,0,TAU,32,Ink.MINT,2,true)
			var icon := minf(minf(w,h)*0.62,42)
			Ink.stamp(self,item.kind,glyph,icon,tone.lightened(0.22))
			if item.pigment>=0 and not item.lit:
				Ink.actor(self,item.pigment,glyph+Vector2(w*0.28,h*0.26),minf(icon*0.65,24))
		"floor","mover":
			var dissolve := 0.0 if high else smoothstep(0,1,veil_alpha)
			if dissolve<1:
				if quality>0 and not high:
					var dx := clampf((mid.x-sun_at.x)*0.024,-13,13)
					var drift := Vector2(dx,scale_px*0.19)
					for i in 3:
						var extra := 2.0+i*1.8
						draw_rect(Rect2(at+drift+Vector2(0,extra),r.size).grow(extra),Color("060913",0.09*(1-dissolve)))
				var folded := Rect2(at,Vector2(w,maxf(1.0,h*(1-dissolve))))
				PrintArt.slab(self,folded,item.dye(accent),item.joined_left,item.joined_right)
			if dissolve>0:
				Ink.dash(self,at,at+Vector2(w,0),Color(PAPER,dissolve))
				for side in 2:
					var corner := at+Vector2(w*side,0)
					draw_line(corner,corner+Vector2(0,minf(12,h)),Color(PAPER,dissolve),2,true)
			if item.kind == "mover":
				var origin := screen(item.get_parent().position+item.base)+r.size*0.5
				var far := origin + Vector2(item.travel.x,-item.travel.y)*scale_px
				Ink.dash(self,origin,far,Color(PAPER,0.5))
				for stop in [origin,far]:
					draw_circle(stop,4,Color(PAPER,0.75),false,1.5,true)
				Ink.stamp(self,"mover",mid+Vector2(0,h/2),22)
		"thin","memory","trace","pigment","lift","timed","cinder":
			var visibility := 1.0
			if item.kind == "memory" and not (game.devices.insight or high or game.settings.option("reveal")):
				visibility = [0.14,0.22,0.32,0.48,0.48,0.74,0.74,0.74,0.92][mini(game.section.mistakes,8)]
			var actor := game.roster.leader()
			var rope := game.abilities.line
			if item.kind=="lift" and not item.enabled and rope and absf(rope.global_position.y-item.global_position.y)<0.055 and rope.global_position.x<=item.global_position.x and rope.global_position.x+rope.width>=item.global_position.x+item.width:
				return
			var accepts := actor and not actor.hidden_body() and actor.gravity_dir>0 and (item.pigment<0 or actor.index==item.pigment)
			if item.kind in ["trace","cinder"] and not item.lit and item.timer < 1 and not quiet:
				visibility = 0.83 + sin(game.clock * 8) * 0.13
			if item.enabled:
				Stock.deck(self,r,scale_px,c,visibility,accepts)
				if item.kind in ["trace","cinder"] and not item.lit:
					var life := clampf(item.timer/(6 if item.kind=="cinder" else (8 if game.expedition.has(7) else 4)),0,1)
					draw_rect(Rect2(at,Vector2(w*life,5)),Ink.GOLD if item.timer>1 else PrintArt.RED)
					if item.timer<=1:
						for j in 6:
							var f := fposmod(j*0.37+(0.0 if quiet else game.city_time*1.5),1.0)
							var a := at+Vector2(w*(j+0.5)/6,8+f*16)
							Regions.cut(self,a,a+Vector2(6,3),a+Vector2(2,7),Color(PAPER,1-f))
				if item.kind == "timed":
					var fraction := clampf(1-item.progress/Mechanisms.EnvironmentRules.duty(game),0,1)
					preload("res://scripts/ui/fold_meter.gd").draw(self,at+Vector2(0,2),w,fraction,Ink.GOLD if fraction>0.2 else PrintArt.RED,PAPER,0.55)
			else:
				Ink.dash(self,at,at+Vector2(w,0),Color(c if item.role()>=0 else PAPER,0.8))
				if item.kind=="timed":
					var threshold := Mechanisms.EnvironmentRules.duty(game)
					var remaining := clampf((1-item.progress)/(1-threshold),0,1)
					draw_line(at,at+Vector2(w*(1-remaining),0),Color(Ink.MINT,0.8),2)
				elif item.kind=="trace" and actor and actor.index==4 and game.abilities.distance(actor,item)<=game.abilities.brush():
					draw_line(at,at+Vector2(0,9),Ink.MINT,2)
					draw_line(at+Vector2(w,0),at+Vector2(w,9),Ink.MINT,2)
			if item.kind=="cinder":
				signage(mid+Vector2(0,27),"cinder",c)
				Ink.actor(self,5,mid-Vector2(0,39),33)
				if not item.enabled:
					Ink.stamp(self,"dash",mid-Vector2(0,113),37,PrintArt.RED)
			elif item.kind == "pigment":
				Ink.actor(self,item.pigment,mid+Vector2(0,25),26)
			elif item.kind not in ["thin","memory"]:
				Ink.stamp(self,item.kind,mid+Vector2(0,26),25,c)
		"wall","door":
			# Wall colliders extend through the deck. Finish the visible jamb at its surface.
			var ground := item.position.y-item.height
			for deck in item.get_parent().pieces:
				if deck.kind!="floor" or deck.position.y>4.0 or deck.position.y<ground:
					continue
				if item.position.x+item.width/2>=deck.position.x and item.position.x+item.width/2<=deck.position.x+deck.width:
					ground=deck.position.y
			h=(item.position.y-ground)*scale_px
			r.size.y=h
			if item.enabled:
				Stock.jamb(self,r,c)
				if item.kind=="door":
					var seam := mid+Vector2(0,h)
					var shine := 0.3 if quiet else 0.35+0.12*sin(game.city_time*2)
					draw_line(mid,seam,Color(c,shine*0.37),w+12)
					for rib in 5:
						var a := mid.lerp(seam,rib/5.0)
						var b := mid.lerp(seam,(rib+1)/5.0)
						var wing := Vector2(w*0.48*(1 if rib%2 else -1),0)
						draw_colored_polygon([a-wing,a+wing,b-wing],Color(PAPER,shine*0.5))
						draw_line(a+wing,b-wing,Color(c,0.74),1.7,true)
					draw_line(mid,seam,Color(PAPER,shine),1.6)
					for side in [-1,1]:
						var shoe := seam+Vector2(side*w*0.5,0)
						draw_colored_polygon(PackedVector2Array([shoe,shoe+Vector2(0,-29),shoe+Vector2(side*11,0)]),c)
				signage(mid+Vector2(0,h-64),item.kind,c)
				if item.kind=="door":
					var j := 0
					for source in item.get_parent().buses.get(item.circuit,[]):
						if source==item or source.circuit!=item.circuit or source.kind not in ["pad","pigment","gravity","trace","cinder","negative","keys","catch","ghost","chime","stamp","scale","bellows","relay"]:
							continue
						var icon_at := mid+Vector2(0,h-119-j*42)
						var lit: bool = source.occupants!=0 or source.lit
						draw_circle(icon_at,18,DARK,true,-1,true)
						draw_arc(icon_at,18,0,TAU,32,Ink.MINT if lit else source.dye(Color(PAPER,0.55)),2,true)
						if source.pigment>=0:
							Ink.actor(self,source.pigment,icon_at,25)
						elif source.kind=="keys" or source.kind=="catch":
							Ink.center(self,icon_at,str(source.order),18,Ink.MINT if lit else PAPER,true,35)
						else:
							Ink.stamp(self,source.kind,icon_at,21)
						j+=1
					if item.circuit in ["boost","gift"]:
						signage(mid+Vector2(0,h-119),"jump",Ink.GOLD)
			else:
				var lift := 1.0 if quiet else smoothstep(0.0,0.28,game.city_time-item.sparked)
				if lift<1:
					# The middle is traversable from the instant the lock opens.
					for edge in [at,at+Vector2(w,0)]:
						draw_line(edge,edge+Vector2(0,h*(1-lift)),Color(Ink.MINT,1-lift),2,true)
				draw_rect(Rect2(at+Vector2(0,h),Vector2(w,5)),Ink.MINT)
				var foot := mid+Vector2(0,h)
				for j in 6:
					var fade := fposmod(j*0.62+(0.0 if quiet else game.city_time*0.52),1)
					var mote := foot+Vector2(sin(j*5)*w*0.5,-scale_px*fade*2)
					draw_line(mote,mote+Vector2(0,-7),Color(Ink.MINT,(1-fade)*0.7),1.8)
		"pad","keys","ice","speed","water","stamp","scale","relay","bellows":
			Inlays.tile(self,item,at,scale_px,c,0.0 if quiet else game.city_time,idx==33)
			if item.kind in ["water","speed","ice"]:
				Regions.surface(self,item,at,game.roster.leader())
			if item.kind=="water" and game.roster.leader().index==2 and game.abilities.nearest(game.roster.leader(),["water"],game.roster.leader().def.ability.water_reach)==item:
				draw_line(at,at+Vector2(w,0),Ink.MINT,3,true)
				Ink.stamp(self,"tide",mid-Vector2(0,25),24,Ink.MINT)
		"negative":
			var tone := c.lightened(0.32) if item.lit else c
			var frame_h := scale_px*(Geometries.get_def(item.pigment).height_units()+0.08) if item.pigment>=0 else scale_px
			draw_rect(Rect2(at-Vector2(0,frame_h),Vector2(w,frame_h)),Color(tone,0.10))
			draw_rect(Rect2(at-Vector2(0,frame_h),Vector2(w,frame_h)),tone,false,1.5)
			draw_line(at,at+Vector2(w,0),tone,4,true)
			signage(mid-Vector2(0,frame_h+29),"negative",tone)
			if not item.lit:
				Ink.actor(self,4,mid-Vector2(0,frame_h+72),36 if item.occupants else 25)
		"eye":
			var foot := mid+Vector2(item.sweep_offset()*scale_px,0)
			var fold := 1.0 if quiet else smoothstep(0,0.22,game.city_time-item.sparked)
			Scan.beam(self,mid-Vector2(0,h),foot,w/2,item.timer/CityPiece.LOCK_TIME,clampf(scale_px*0.35,18,30),item.lit or (item.get_parent() as CitySection).opened(item.circuit),accent,fold)
		"gravity","swing","rope","knot":
			var lock := mid
			if item.kind=="gravity":
				lock.y -= h/2
				var edge := c
				for side in [-1,1]:
					var corner := mid+Vector2(side*w/2,0)
					draw_polyline(PackedVector2Array([corner-Vector2(side*10,0),corner,corner-Vector2(0,h),corner-Vector2(side*10,h)]),Color(edge,0.85),2,true)
			elif item.kind=="rope":
				lock.y -= 33
				draw_line(mid,lock,c,2.5,true)
			var linked := game.abilities.anchor==item
			var can_link := item==preview_anchor
			signage(lock,item.kind,c)
			if linked or item.lit or item.occupants:
				draw_arc(lock,25,0,TAU,36,Ink.MINT,2,true)
			if can_link:
				if item.kind=="swing":
					var tint := Ink.GOLD if not game.abilities.owner else Ink.MINT
					var gap := 0.0 if quiet else sin(game.clock*4)*1.8
					draw_arc(lock,30+gap,-2.6,-0.55,24,tint,3,true)
					draw_arc(lock,30+gap,0.56,2.59,24,tint,3,true)
				for side in [-1,1]:
					var pin := lock+Vector2(side*26,0)
					draw_polyline(PackedVector2Array([pin+Vector2(side*6,-6),pin,pin+Vector2(side*6,6)]),PAPER,2,true)
		"mark":
			if not (game.expedition.seals.has(idx) if game.expedition.active else game.settings.cfg.has_section_key("marks",str(idx))):
				var pulse := 0.0 if quiet else sin(game.clock*2)
				var seal := mid-Vector2(0,h/2)
				Scan.seal_print(self,seal,r.size/2,pulse)
				if idx==game.index and seal.y<0 and absf(seal.x-extent.x/2)<extent.x*0.36:
					var pin := Vector2(seal.x,extent.y*0.155+3*pulse)
					draw_circle(pin,16,DARK,true,-1,true)
					Ink.stamp(self,"mark",pin,22,Ink.GOLD)
					draw_polyline(PackedVector2Array([pin+Vector2(-7,-18),pin-Vector2(0,24),pin+Vector2(7,-18)]),Ink.GOLD,2,true)
		"catch":
			if item.order>game.devices.lights+1:
				Ink.dash(self,at,at+Vector2(w,0),Color(Ink.GOLD,0.64))
			elif not item.lit:
				var d := screen(item.catch_center())
				if d.y<60:
					Ink.stamp(self,"fall",Vector2(mid.x,85),38,Ink.GOLD)
				draw_circle(d,scale_px*0.47,Color(Ink.GOLD,0.1),true,-1,true)
				Ink.dash(self,mid,d,Color(PAPER,0.5))
				draw_circle(d,scale_px*CityPiece.CATCH_RADIUS,Color(Ink.GOLD,0.24))
				draw_arc(d,scale_px*CityPiece.CATCH_RADIUS,0,TAU,28,Ink.GOLD if item.progress>=CityPiece.CATCH_START else Ink.MUTED,1.6,true)
				draw_circle(d,scale_px*0.14,PAPER)
				draw_line(at,at+Vector2(w,0),Ink.GOLD,5)
			else:
				Ink.stamp(self,"catch",mid-Vector2(0,68),48,Ink.MINT)

func burst_ink(root: Vector2, u: float, dye: Color, width: float, kind: String) -> void:
	var fade := 1.0-u
	var spread := 1.0-fade*fade*fade
	var radius := scale_px*(0.18+spread*0.94)
	draw_circle(root,radius,Color(dye,0.24*fade*fade))
	draw_arc(root,radius,0,TAU,36,Color(dye,fade),1+3*fade,true)
	if kind in ["door","wall"]:
		for side in [-1,1]:
			var beam := root+Vector2(side*width/2,scale_px*0.7)
			draw_line(beam,beam+Vector2.UP*scale_px*spread*5,Color(dye,fade*0.62),1+fade*6,true)
	elif kind in CityPiece.INLAYS or kind in ["trace","lift","pigment","cinder"]:
		var span := Vector2.RIGHT*width*0.5*spread
		draw_line(root-span,root+span,Color(PAPER,fade),2+fade*6,true)
	if quality==0:
		return
	# Folded scraps lift off, turn edge-on, then settle under gravity.
	for i in (8 if quality==1 else 15):
		var ray := Vector2.from_angle(i*2.4)
		var flight := ray*spread*(0.53+0.23*(i%5))+Vector2.UP*(2.8*u-3.1*u*u)
		var tip := root+flight*scale_px
		var edge := ray.rotated(u*5)*scale_px*0.095
		var wing := edge.orthogonal()*cos(i+u*10)*0.62
		var ink := dye if i%3 else PAPER
		draw_colored_polygon(PackedVector2Array([tip-edge,tip+wing,tip+edge,tip-wing]),Color(ink,fade))

func signage(at: Vector2, icon: String, color: Color) -> void:
	draw_circle(at,21,DARK,true,-1,true)
	draw_arc(at,21,0,TAU,36,color,1.6,true)
	Ink.stamp(self,icon,at,26,color)
