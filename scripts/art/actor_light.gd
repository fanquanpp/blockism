extends RefCounted
## The canvas is behind the original meshes. Project onto the nearest valid face,
## never onto an opening, an unpowered bridge or a mismatched colour plate.
const NIGHT := Color("060910")
const WIND := Color("80eeff")
var soft := GradientTexture2D.new()

func _init() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0,0.35,0.72,1.0])
	grad.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.75),Color(1,1,1,0.17),Color(1,1,1,0)])
	soft.gradient = grad
	soft.width = 96
	soft.height = 96
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5,0.5)
	soft.fill_to = Vector2(1.0,0.5)

func pool(g: Node2D, pos: Vector2, radius: Vector2, dye: Color) -> void:
	g.draw_texture_rect(soft,Rect2(pos-radius,radius*2),false,dye)

func footing(game: Main, p: Player, foot: Vector3) -> Vector3:
	var best := Vector3(5.0,0,0)
	if p.rider_of:
		var base := p.rider_of
		var hw := base.def.size.x*0.005
		return Vector3(0,base.position.x-hw,base.position.x+hw)
	for id in ([game.index] if game.wells.inside else game.nearby()):
		var strip: CitySection = game.section if game.wells.inside else game.city.get_child(id)
		for part in strip.pieces:
			if part.collider and part.enabled and part.kind not in ["door","wall"]:
				best = project_face(part,p,foot,best)
	for part in game.abilities.trails:
		best = project_face(part,p,foot,best)
	if game.abilities.line and game.abilities.line.enabled:
		best = project_face(game.abilities.line,p,foot,best)
	return best

func project_face(part: CityPiece, p: Player, foot: Vector3, best: Vector3) -> Vector3:
	var surface := part.get_global_transform_interpolated().origin if part.kind=="mover" else part.global_position
	var left := surface.x
	var reach := p.def.size.x*0.005
	if foot.x+reach<=left or foot.x-reach>=left+part.width:
		return best
	if part.kind in CityPiece.THIN and (p.gravity_dir<0 or p.passages.has(part.collider) or (part.pigment>=0 and part.pigment!=p.index)):
		return best
	var y := surface.y-(part.height if p.gravity_dir<0 else 0.0)
	var gap := (foot.y-y)*p.gravity_dir
	if gap>=-0.055 and gap<best.x:
		return Vector3(maxf(0,gap),left,left+part.width)
	return best

func draw(g, p: Player, pos: Vector2, half: Vector2, sun: Vector2) -> void:
	var px: float = g.scale_px
	var unit := px/70.0
	var gravity := float(p.gravity_dir)
	var floor_at := pos+Vector2(0,half.y*gravity)
	var dye := p.def.color.lightened(0.34)
	var now: float = g.game.city_time
	var offset := clampf((pos.x-sun.x)/(px*5.0),-1,1)
	var hidden := p.hidden_body()
	if not hidden:
		# Paper thickness, then a diffuse cast shadow offset away from the sun.
		var shape := Vector2(p.body.scale.x,p.body.scale.y)*px*0.5
		if g.quality>0:
			pool(g,pos+Vector2(offset*7,6*gravity)*unit,shape*1.86,Color(NIGHT,0.62))
			var drop := Vector2(offset*3.4,3.2*gravity)*unit
			var cast := Rect2(pos+drop-shape-Vector2(0,p.body.position.y*px),shape*2)
			var ink := Color(NIGHT,0.58*p.focus_alpha*p.opacity)
			if p.def.shape in [GeometryDef.Shape.DIAMOND,GeometryDef.Shape.NOTCHED]:
				g.draw_texture_rect(Ink.asset(p.def.slug+"_print"),cast,false,ink)
			else:
				g.draw_rect(cast,ink)
			pool(g,pos-Vector2(offset*2,2*gravity)*unit,shape*1.65,Color(dye,0.14 if p.is_active else 0.07))
		var foot := p.get_global_transform_interpolated().origin-Vector3.UP*gravity*p.def.height_units()*0.5
		var plane := footing(g.game,p,foot)
		if plane.x<4.6:
			var weight := 1.0-smoothstep(0.0,4.6,plane.x)
			var x := pos.x+offset*px*minf(plane.x*0.16,0.44)
			var left: float = plane.y*px+g.offset.x
			var right: float = plane.z*px+g.offset.x
			var radius := half.x*(1.55+plane.x*0.17)
			var lo := maxf(x-radius,left)
			var hi := minf(x+radius,right)
			var center := Vector2((lo+hi)/2,floor_at.y+gravity*(plane.x*px+2*unit))
			var width := (hi-lo)/2
			if width>1.0:
				pool(g,center,Vector2(width,unit*(6+plane.x*2.6)),Color(NIGHT,0.94*weight))
			if plane.x<0.065 and (p.is_on_floor() or p.rider_of):
				var sole := p.def.sole_half()*px
				var first := maxf(left,pos.x-sole)
				var last := minf(right,pos.x+sole)
				var shine := (last-first)/2
				if shine>1:
					var edge := Vector2((first+last)/2,center.y-gravity*unit)
					g.draw_line(edge-Vector2(shine,0),edge+Vector2(shine,0),Color(NIGHT,0.9),4*unit,true)
					g.draw_line(edge-Vector2(shine*0.85,0),edge+Vector2(shine*0.85,0),dye,2*unit,true)
				var u := (now-p.last_touch)/0.26
				if not g.quiet and u>=0 and u<1 and p.contact_force>0.25:
					for side in [-1,1]:
						var a := floor_at+Vector2(side*(half.x+unit*26*u),0)
						g.draw_line(a,a+Vector2(side*9,-gravity*4)*unit,Color(dye,1-u),2.2*unit,true)
	if p.rush_time>0 and not g.quiet and g.quality>0:
		var alpha := p.rush_time/0.17
		for i in p.rush_line.size():
			var q: Vector2 = g.screen(p.rush_line[i])
			var k := (i+1.0)/p.rush_line.size()
			var h := half.y*(0.35+0.65*k)
			g.draw_rect(Rect2(q-Vector2(half.x,h),Vector2(2*half.x,2*h)),Color(dye,0.05+0.16*k)*Color(1,1,1,alpha))
			if i%3==0:
				g.draw_line(q-Vector2(0,h),q+Vector2(0,h),Color(Ink.PAPER,k*alpha*0.66),1.5,true)
	if p.speed_buffed or p.sprinting:
		var tone := WIND if p.speed_buffed else Ink.GOLD
		var dir := signf(p.velocity.x) if absf(p.velocity.x)>0.3 else p.facing
		var tail := pos-Vector2(dir*(half.x+7*unit),0)
		var stride := 0.0 if g.quiet else minf(1,absf(p.velocity.x)*0.23)
		for j in 2:
			var q := tail-Vector2(dir*j*7*unit,0)
			g.draw_polyline(PackedVector2Array([q-Vector2(dir*4,-6)*unit,q,q-Vector2(dir*4,6)*unit]),Color(tone,0.96-j*0.28),2.1*unit,true)
		if stride>0.15 and g.quality>0:
			for j in 3:
				var u := fposmod(now*2.6+j*0.34,1)
				var a := tail-Vector2(dir*(14+21*u),(j-1)*9)*unit
				g.draw_line(a,a-Vector2(dir*stride*(17-6*u),0)*unit,Color(tone,stride*(1-u)*0.72),1.4*unit,true)
	if hidden or p.outlined>0 or p.armed or p.charging>0 or p.silence>0:
		var tint := Ink.GOLD if p.armed or p.charging>0 else (Ink.MINT if p.outlined>0 else dye)
		var bounds := half+Vector2.ONE*4*unit
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2.ONE]:
			var q: Vector2 = pos+bounds*corner
			g.draw_polyline(PackedVector2Array([q-Vector2(corner.x*7,0)*unit,q,q-Vector2(0,corner.y*7)*unit]),tint,2.0*unit,true)
		if p.silence>0 or p.charging>0:
			var ratio := p.silence/(1.5 if g.game.expedition.has(3) else 3.0) if p.silence>0 else p.charging
			var bar := pos+Vector2(bounds.x+5*unit,bounds.y)
			g.draw_line(bar,bar-Vector2(0,2*bounds.y),NIGHT,5*unit)
			g.draw_line(bar,bar-Vector2(0,2*bounds.y*ratio),tint,3*unit)
