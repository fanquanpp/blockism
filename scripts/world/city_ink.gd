extends Node2D
## Canvas background is drawn behind the original orthographic MeshInstances.
var game: Main
var light := preload("res://scripts/art/actor_light.gd").new()
var shade: ColorRect
var sun_at := Vector2.ZERO
var scale_px := 70.0
var offset := Vector2.ZERO
var extent := Vector2.ZERO
var accent := PrintArt.RED
var current_act := -1
var sky: Node2D
var layers: Array[Node2D] = []
var reference_x := 0.0
const SPACING := [1584.0,1572.0,2310.0]
const SCROLL := [7.0,13.0,21.0]
var high := false
var quiet := false
var quality := 1
var bloom := 0.0
const Scan = preload("res://scripts/art/scan_ink.gd")
const Inlays = preload("res://scripts/art/inlays.gd")
const Machines = preload("res://scripts/art/paper_machines.gd")
const PAPER := Ink.PAPER
const DARK := Ink.NIGHT

func refresh() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var act := PrintArt.act(game.index)
	if current_act == act:
		return
	accent = Color(PrintArt.TINT[act])
	current_act = act
	var old := sky
	sky = Node2D.new()
	sky.show_behind_parent = true
	var record := game.index
	sky.draw.connect(PrintArt.world.bind(sky,record,act))
	add_child(sky)
	reference_x = game.section.position.x
	layers.clear()
	for i in 3:
		var sheet := Node2D.new()
		sheet.name = ["Silhouette","Bridge","FoldedRoofs"][i]
		sky.add_child(sheet)
		layers.append(sheet)
		if i!=1 or act==4:
			sheet.draw.connect(PrintArt.scenery.bind(sheet,i,act))
	if not shade:
		shade = ColorRect.new()
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.show_behind_parent = true
		shade.material = ShaderMaterial.new()
		(shade.material as ShaderMaterial).shader = preload("res://shaders/cut_shadow.gdshader")
		add_child(shade)
	move_child(shade,-1)
	(shade.material as ShaderMaterial).set_shader_parameter("tint",Color("060912").lerp(accent,0.035))
	(shade.material as ShaderMaterial).set_shader_parameter("light_color",accent.lerp(PAPER,0.32))
	if old:
		if not SettingsManager.reduced_motion:
			sky.modulate.a = 0
			var tw := create_tween()
			tw.tween_property(sky,"modulate:a",1.0,0.85)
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
	var z := maxf(extent.x / 1980.0, extent.y / 720.0)
	sky.scale = Vector2(z,extent.y / 720.0)
	sky.position = Vector2((extent.x - 1280*z)/2,0)
	var cx := game.camera.position.x
	var shift := 0.0 if quiet else cx-reference_x
	var rise := 0.0 if quiet else game.camera.position.y-1.96
	var solar := Vector2(-56.0*tanh(shift/128.0),rise*0.9)
	sky.position += solar*sky.scale
	for i in layers.size():
		var span: float = SPACING[i]
		var x := wrapf(-shift*SCROLL[i],-span*0.5,span*0.5)
		layers[i].position = Vector2(x,rise*SCROLL[i]*0.45)-solar
	sun_at = sky.position+Vector2(800-145*(current_act%3),284)*sky.scale
	shade.visible = quality>0 and not high
	if shade.visible:
		shade.size = extent
		(shade.material as ShaderMaterial).set_shader_parameter("sun",sun_at/extent.maxf(1.0))
	scale_px = extent.y / game.camera.size
	offset = extent/2 - Vector2(game.camera.position.x,-game.camera.position.y) * scale_px
	queue_redraw()

func screen(p: Vector3) -> Vector2:
	return offset + Vector2(p.x,-p.y) * scale_px

func _draw() -> void:
	if not game or not game.running or not game.section:
		return
	var near := game.nearby()
	if not high and quality>0:
		Machines.panorama(self,current_act,reference_x if quiet else game.camera.position.x,0.0 if quiet else game.city_time,extent,game.section.circuits.size())
		if not game.devices.veiled:
			for id in near:
				if id<34:
					continue
				var strip: CitySection = game.city.get_child(id)
				for j in 3:
					if j==1 and quality==1:
						continue
					var pos := screen(strip.position+Vector3(strip.length*(0.13+j*0.36),6.25+(id+j)%3*0.43,0))
					if pos.x> -2*scale_px and pos.x<extent.x+2*scale_px:
						Machines.mobile(self,pos,scale_px,0.0 if quiet else game.city_time,id+j,accent)
	if current_act==6:
		var base := screen(game.section.position+Vector3(game.section.length-2.45,0.0,0.0))
		var notes: int = game.devices.sequence.get("A",0)
		Machines.blossom(self,base,scale_px,0.0 if quiet else game.city_time,notes,smoothstep(0,1,bloom))
	if high or game.devices.veiled:
		draw_rect(Rect2(Vector2.ZERO,extent),Color(DARK,0.82 if game.devices.veiled else 0.56))
	if not quiet:
		for i in int([9,28,41][quality]):
			var a := i * 53.16
			var u := fposmod(a + game.city_time*0.005 - game.camera.position.x*0.011,1)
			var v := fposmod(a*7.53 - game.city_time*0.013,1)
			var q := Vector2(u*extent.x,v*extent.y)
			var drift := 1.1+0.55*sin(a+game.city_time*0.78)
			q.x += 6*sin(a+game.city_time*0.36)
			draw_colored_polygon(PackedVector2Array([q+Vector2(-drift,0),q+Vector2(0,-1.7),q+Vector2(drift,0),q+Vector2(0,1.7)]),Color(PAPER,0.20+0.14*sin(a+game.city_time)))
	var goal := game.index==33 or (game.expedition.active and game.expedition.cursor==7)
	var end := screen(game.section.position+Vector3(game.section.length+(-0.75 if goal else 1.45),0,0))
	if end.x<extent.x+scale_px*2 and end.x> -scale_px*2:
		var ready := game.index!=33 or game.section.opened("A")
		Inlays.arch(self,end,scale_px,0 if quiet else game.city_time,Ink.GOLD if goal else accent,ready,goal,false,bloom*0.2)
	for idx in near:
		var strip: CitySection = game.city.get_child(idx)
		for layer in strip.paint_layers:
			for item: CityPiece in layer:
				var at := screen(item.get_global_transform_interpolated().origin if item.kind=="mover" else item.global_position)
				if item.kind=="fold":
					var open := not item.circuit or strip.opened(item.circuit)
					var burst := maxf(0,1.0-(game.city_time-item.sparked)*1.7) if item.sparked>=0 and not quiet else 0.0
					for side in 2:
						var base := at+Vector2(item.width/2+side*item.travel.x,-side*item.travel.y)*scale_px
						if base.x> -100 and base.x<extent.x+100:
							Inlays.arch(self,base,scale_px,0 if quiet else game.city_time,Ink.MINT if side else Ink.GOLD,open,false,side==1,burst,item)
					continue
				var pad := 100.0 + (absf(item.travel.x)*scale_px if item.kind=="eye" else 0.0)
				if at.x > extent.x+pad or at.x+item.width*scale_px < -pad:
					continue
				paint(item,at,idx)
	var active := game.roster.leader()
	if game.devices.footholds.has(active):
		var saved: Vector3 = game.devices.footholds[active]
		var pin := screen(saved-Vector3(0,active.def.height_units()*0.5,0))+Vector2(0,17)
		draw_circle(pin,10,DARK,true,-1,true)
		draw_arc(pin,8,0,TAU,20,Ink.MINT,1.6,true)
		draw_circle(pin,3,PAPER)
	for item in game.abilities.trails:
		var a := screen(item.position)
		draw_line(a,a+Vector2(item.width*scale_px,0),Color(PrintArt.RED,minf(1,item.timer*2)),6,true)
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
			draw_line(a,b,Color("ff9038"),4 if a.distance_to(b)<(game.abilities.reach()-0.4)*scale_px else 2,true)
		draw_circle(a,5,Ink.GOLD)
	if game.echo_life > 0 and game.settings.option("echo") and game.echo.size() > 2:
		var path := PackedVector2Array()
		for v in game.echo:
			path.append(screen(v))
		var col := game.roster.leader().def.color
		draw_polyline(path,Color(col,0.55 * game.echo_life / 3),2,true)
		draw_circle(path[clampi(floori((3-game.echo_life)*60),0,path.size()-1)],4,col)
	var sides := [0,0]
	for p in game.players:
		if p.dying:
			continue
		var pos := screen(p.get_global_transform_interpolated().origin)
		var half := p.def.size * scale_px * 0.005
		if not p.is_active and (pos.x < 0 or pos.x > extent.x):
			var left := pos.x < 0
			var at := Vector2(32 if left else extent.x-32,clampf(pos.y,194,extent.y-238))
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

func paint(item: CityPiece, at: Vector2, idx: int) -> void:
	var w := item.width * scale_px
	var h := item.height * scale_px
	var r := Rect2(at,Vector2(w,h))
	var mid := at + Vector2(w/2,0)
	var c := Ink.MINT if item.lit or item.occupants > 0 else accent
	if item.pigment >= 0 and not item.lit and not item.occupants:
		c = Geometries.get_def(item.pigment).color.lightened(0.27)
	if item.sparked>=0 and not quiet:
		var u := clampf((game.city_time-item.sparked)/0.77,0,1)
		if u<1 and item.kind not in ["floor","fold"]:
			var root := mid
			if item.kind in ["mark","chime","ghost","gravity"]:
				root.y -= h/2
			elif item.kind=="eye":
				root.y -= h
			elif item.kind=="catch":
				root = screen(item.catch_center())
			elif item.kind in ["wall","door"]:
				root.y += h-60
			draw_arc(root,20+u*64,0,TAU,48,Color(Ink.MINT,(1-u)*0.68),2,true)
			for i in 9:
				var ray := Vector2.from_angle(TAU/9*i+u*0.45)
				var tip := root + ray*(22+u*(44+(i%3)*14))
				draw_line(tip,tip-ray*11,Color(Ink.GOLD,1-u),3,true)
	match item.kind:
		"chime","ghost":
			var glyph := mid-Vector2(0,h*0.5)
			var tone := Ink.MINT if item.lit else (c if item.pigment>=0 else Ink.GOLD)
			var path := PackedVector2Array()
			for dir in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				path.append(glyph+dir*r.size/2)
			draw_colored_polygon(path.slice(0,4),Color(tone,0.09))
			draw_polyline(path,tone,1.8,true)
			var icon := minf(minf(w,h)*0.62,42)
			Ink.stamp(self,item.kind,glyph,icon,tone.lightened(0.22))
			if item.pigment>=0 and not item.lit:
				Ink.actor(self,item.pigment,glyph+Vector2(w*0.28,h*0.26),minf(icon*0.65,24))
		"floor","mover":
			if not game.devices.veiled or high:
				if quality>0 and not high:
					var dx := clampf((mid.x-sun_at.x)*0.024,-13,13)
					var drift := Vector2(dx,scale_px*0.19)
					for i in 3:
						var extra := 2.0+i*1.8
						draw_rect(Rect2(at+drift+Vector2(0,extra),r.size).grow(extra),Color("060913",0.09))
				PrintArt.slab(self,r,accent)
			else:
				Ink.dash(self,at,at+Vector2(w,0),PAPER)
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
				draw_rect(r,Color(c,visibility*(0.54 if accepts else 0.19)))
				if accepts:
					draw_line(at,at+Vector2(w,0),Color(PAPER,visibility),4,true)
				else:
					Ink.dash(self,at,at+Vector2(w,0),Color(c,visibility),2.5)
				if item.kind in ["trace","cinder"] and not item.lit:
					draw_rect(Rect2(at,Vector2(w*item.timer/(6 if item.kind=="cinder" else (8 if game.expedition.has(7) else 4)),5)),Ink.GOLD)
				if item.kind == "timed":
					var fraction := clampf(1-item.progress/(0.85 if game.expedition.has(2) else 0.7),0,1)
					draw_rect(Rect2(at,Vector2(w*fraction,4)),Ink.GOLD if fraction>0.2 else PrintArt.RED)
			else:
				Ink.dash(self,at,at+Vector2(w,0),Color(PAPER,0.52))
				if item.kind=="timed":
					var threshold := 0.85 if game.expedition.has(2) else 0.7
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
				draw_rect(r,Color(DARK,0.84))
				draw_rect(r,Color(c,0.22))
				for i in range(0,int(h),18):
					draw_line(at + Vector2(0,i),at+Vector2(w,i-9),Color(c,0.6),1,true)
				draw_rect(r,c,false,2)
				if item.kind=="door":
					var seam := mid+Vector2(0,h)
					var shine := 0.3 if quiet else 0.35+0.12*sin(game.city_time*2)
					draw_line(mid,seam,Color(c,shine*0.37),w+12)
					draw_line(mid,seam,Color(PAPER,shine),1.6)
					for side in [-1,1]:
						var shoe := seam+Vector2(side*w*0.5,0)
						draw_colored_polygon(PackedVector2Array([shoe,shoe+Vector2(0,-29),shoe+Vector2(side*11,0)]),c)
				signage(mid+Vector2(0,h-64),item.kind,c)
				if item.kind=="door":
					var j := 0
					for source in item.get_parent().pieces:
						if source==item or source.circuit!=item.circuit or source.kind not in ["pad","pigment","gravity","trace","cinder","negative","keys","catch","ghost","chime","stamp","scale","bellows","relay"]:
							continue
						var icon_at := mid+Vector2(0,h-119-j*42)
						var lit: bool = source.occupants!=0 or source.lit
						draw_circle(icon_at,18,DARK,true,-1,true)
						draw_arc(icon_at,18,0,TAU,32,Ink.MINT if lit else Color(PAPER,0.55),2,true)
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
			if item.kind=="water" and game.roster.leader().index==2 and game.abilities.nearest(game.roster.leader(),["water"],2.4)==item:
				draw_line(at,at+Vector2(w,0),Ink.MINT,3,true)
				Ink.stamp(self,"tide",mid-Vector2(0,25),24,Ink.MINT)
		"negative":
			var tone := Ink.MINT if item.lit else (PAPER if item.occupants else c)
			var frame_h := scale_px*(Geometries.get_def(item.pigment).height_units()+0.08) if item.pigment>=0 else scale_px
			draw_rect(Rect2(at-Vector2(0,frame_h),Vector2(w,frame_h)),Color(tone,0.10))
			draw_rect(Rect2(at-Vector2(0,frame_h),Vector2(w,frame_h)),tone,false,1.5)
			draw_line(at,at+Vector2(w,0),tone,4,true)
			signage(mid-Vector2(0,frame_h+29),"negative",tone)
			if item.occupants and not item.lit:
				Ink.actor(self,4,mid-Vector2(0,frame_h+76),36)
		"grey","veil":
			draw_rect(Rect2(at-Vector2(0,h),r.size),Color(PAPER,0.11))
			for i in range(0,int(w),17):
				Ink.dash(self,at+Vector2(i,0),at+Vector2(i,-h),Color(PAPER,0.23),1.3)
			signage(mid-Vector2(0,h-35),item.kind,PAPER)
		"eye":
			var foot := mid+Vector2(item.sweep_offset()*scale_px,0)
			Scan.beam(self,mid-Vector2(0,h),foot,w/2,item.timer/CityPiece.LOCK_TIME,clampf(scale_px*0.35,18,30),item.lit)
		"gravity","swing","rope","knot":
			var lock := mid
			if item.kind=="gravity":
				lock.y -= h/2
				var edge := Ink.MINT if item.lit or item.occupants else Ink.GOLD
				for side in [-1,1]:
					var corner := mid+Vector2(side*w/2,0)
					draw_polyline(PackedVector2Array([corner-Vector2(side*10,0),corner,corner-Vector2(0,h),corner-Vector2(side*10,h)]),Color(edge,0.85),2,true)
			elif item.kind=="rope":
				lock.y -= 33
				draw_line(mid,lock,Ink.GOLD,2.5,true)
			var linked := game.abilities.anchor==item
			var can_link := item.kind!="gravity" and game.roster.leader().index==5 and not game.abilities.owner and game.abilities.nearest(game.roster.leader(),["rope","swing","knot"],game.abilities.reach())==item
			signage(lock,item.kind,Ink.MINT if linked or item.lit or item.occupants else Ink.GOLD)
			if can_link:
				for side in [-1,1]:
					var pin := lock+Vector2(side*26,0)
					draw_polyline(PackedVector2Array([pin+Vector2(side*6,-6),pin,pin+Vector2(side*6,6)]),PAPER,2,true)
		"mark":
			if not (game.expedition.seals.has(idx) if game.expedition.active else game.settings.cfg.has_section_key("marks",str(idx))):
				var pulse := 0.0 if quiet else sin(game.clock*2)
				Scan.seal_print(self,mid-Vector2(0,h/2),r.size/2,pulse)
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

func signage(at: Vector2, icon: String, color: Color) -> void:
	draw_circle(at,21,DARK,true,-1,true)
	draw_arc(at,21,0,TAU,36,color,1.6,true)
	Ink.stamp(self,icon,at,26,color)
