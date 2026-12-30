extends RefCounted
## The drawing origin is always the walkable surface. All dimensions scale with the world.
const D := Ink.NIGHT
const W := Ink.PAPER
const CUT := Color("080e19")

static func tile(g: Node2D, k: CityPiece, at: Vector2, unit: float, c: Color, t: float, finale: bool) -> void:
	var w := k.width*70.0
	var active := k.lit or k.occupants!=0
	# A persistent solved circuit is not a held pressure plate.
	if k.kind in ["relay","scale","stamp","ice","speed"]:
		active = k.occupants!=0
	var refill := 1.0
	if k.kind=="bellows" and g.game and g.game.roster.leader():
		var times: Dictionary = g.game.devices.launch_times.get(k,{})
		refill = Mechanisms.EnvironmentRules.refill(times,g.game.city_time,g.game.roster.leader().index)
		active = refill>=1
	var ink := Ink.MINT if active else (Ink.BLUE if k.kind in ["ice","speed","water"] else c)
	if k.role()>=0:
		ink = c.lightened(0.26) if active else c
	var h := 37.0 if k.kind=="water" else 28.0
	var center := Vector2(w/2,h/2)
	g.draw_set_transform(at,0,Vector2.ONE*(unit/70))
	var fold := minf(12.0,w*0.2)
	var depth := h*(0.78 if active and k.kind!="water" else 1.0)
	PrintArt.face(g,[0,0,w,0,w-fold,h,fold*0.6,h],D)
	PrintArt.face(g,[0,0,w,0,w-fold,depth,fold*0.6,depth],D.lerp(ink,0.49 if active else 0.30))
	PrintArt.face(g,[0,0,w*0.7,0,fold*0.6,depth],Color(W,0.12))
	PrintArt.face(g,[0,0,fold*1.45,0,fold*0.6,depth],ink)
	PrintArt.face(g,[w,0,w-fold,depth,w-fold*1.55,depth],ink.darkened(0.22))
	if w>46 and k.kind!="water":
		var band := depth*0.84
		var offset := 0.41 if active else 0.59
		for i in 3:
			var a := Vector2(8+(w-16)*i/3,band)
			var b := a+Vector2((w-16)/3,0)
			var seam := a.lerp(b,offset)+Vector2(0,depth-band)
			g.draw_colored_polygon([a,b,seam],Color(ink,0.57 if active else 0.25))
			g.draw_line(a,seam,Color(W,0.42),1.0)
	g.draw_line(Vector2(0,1.5),Vector2(w,1.5),W.lerp(ink,0.5),3)
	match k.kind:
		"water":
			# Three refracted cuts. Only the reflected light moves, never the platform edge.
			for j in 3:
				var path := PackedVector2Array([Vector2(6,h-5)])
				var n := maxi(4,ceili(w/12))
				for a in n+1:
					var x := 6+(w-12)*a/n
					path.append(Vector2(x,8+j*7+2.4*sin(t*1.9+j+x*0.125)))
				path.append(Vector2(w-6,h-5))
				g.draw_colored_polygon(path,[Color("79dfed"),Color("3898c3"),Color("245978")][j])
			for i in maxi(1,int(w/32)):
				var x := 7+fposmod(i*37-t*14,w-20)
				g.draw_line(Vector2(x,9),Vector2(x+8,9),W,1.4)
			Ink.stamp(g,"water",center,25,W)
		"speed":
			var n := maxi(1,floori((w-8)/40))
			for i in n:
				var p := Vector2(w*(i+0.5)/n,h*0.5)
				var intensity := 0.25+0.75*pow(0.5+0.5*cos(i*1.6-t*5),2)
				var wing := ink.lerp(W,intensity)
				PrintArt.face(g,[p.x-10,5,p.x+12,13,p.x-4,14],wing)
				PrintArt.face(g,[p.x-4,14,p.x+12,13,p.x-10,23],wing.darkened(0.24))
		"ice":
			for j in maxi(1,int(w/18)):
				var x := 7+j*18
				PrintArt.face(g,[x,22,minf(x+12,w-6),5,minf(x+16,w-5),5],ink)
		_:
			var symbol := center-Vector2(11 if k.pigment>=0 or k.kind=="keys" else 0,0)
			Ink.stamp(g,k.kind,symbol,22,ink.lightened(0.32))
			if k.pigment>=0:
				Ink.actor(g,k.pigment,center+Vector2(12,0),20)
			if k.kind=="keys":
				Ink.center(g,center+Vector2(12,0),str(k.order),18,W,true,20)
				if finale and k.lit:
					Ink.actor(g,k.order-1,Vector2(w/2,-87+7*sin(t*2+k.order)),38)
			if k.kind=="scale":
				var total := maxi(2,k.order)
				for j in total:
					g.draw_rect(Rect2(6+j*(w-12)/total,h-5,(w-12)/total-2,3),Ink.MINT if k.progress*total>j else Ink.MUTED)
	if k.kind in ["pad","stamp","relay","keys","bellows","scale"]:
		var next_key: bool = k.kind!="keys" or k.order==int(g.game.devices.sequence.get(k.circuit,0))+1
		var pulse := 0.5+0.5*cos(t*3.4)
		var edge := Ink.MINT if active else (Ink.GOLD if next_key else Ink.MUTED)
		for j in 2:
			var tip := Vector2(w*j,0)
			var dir := 1-j*2
			var n := 6.0 if active else 8.0+3*pulse
			if active:
				g.draw_line(tip,tip+Vector2(0,-7),edge,2,true)
				g.draw_line(tip+Vector2(0,-7),tip+Vector2(dir*7,-7),edge,2,true)
			elif next_key:
				g.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(dir*n,0),tip-Vector2(0,n)]),edge)
	if refill<1:
		g.draw_rect(Rect2(4,3,w-8,3),CUT)
		g.draw_rect(Rect2(4,3,(w-8)*refill,3),Ink.GOLD)
	if active:
		g.draw_rect(Rect2(4,3,w-8,3),Color(W,0.75))
	g.draw_set_transform(Vector2.ZERO)

static func arch(g: Node2D, base: Vector2, unit: float, t: float, color: Color, opened: bool, final_gate: bool, exit_side: bool, burst: float, piece: CityPiece = null, opacity := 1.0) -> void:
	var r := piece.width*35.0 if piece else (51.0 if final_gate else 46.0)
	var h := piece.height*70.0 if piece else (213.0 if final_gate else 152.0)
	var dye := color if opened else Ink.MUTED
	dye.a *= opacity
	g.draw_set_transform(base,0,Vector2.ONE*unit/70)
	var outline := PackedVector2Array([Vector2(-r,0),Vector2(-r,35-h),Vector2(0,-h),Vector2(r,35-h),Vector2(r,0)])
	g.draw_colored_polygon(outline,Color(D,0.43*opacity))
	for j in 3:
		g.draw_polyline(outline,Color(dye,(0.06+burst*0.09)*opacity),32-j*9,true)
	g.draw_polyline(outline,Color(D,opacity),11,true)
	g.draw_polyline(outline,dye,2.7,true)
	for side in [-1,1]:
		var x: float = r*side
		PrintArt.face(g,[x,0,x-11*side,-21,x-11*side,45-h,x,35-h],Color(dye,0.42*opacity))
		g.draw_line(Vector2(x,0),Vector2(x,35-h),dye,4,true)
		for n in 4:
			var y := -29-n*17
			g.draw_line(Vector2(x+3*side,y),Vector2(x+10*side,y+5),dye,2,true)
	# Accordion shutters recede into the jambs as the passage opens.
	for side in [-1,1]:
		var x: float = side*(r-6)
		var spread := (0.18+0.065*cos(t*2.1+side)+burst*0.17) if opened else 0.88
		var a := Vector2(x,39-h)
		var b := Vector2(x,-9)
		var ridge := Vector2(x*(1-spread),-h*0.43)
		var seam := Vector2(x*(1-spread*0.46),-h*0.63)
		g.draw_colored_polygon([a,b,ridge],Color(dye,opacity*0.38))
		g.draw_colored_polygon([a,seam,ridge],Color(dye.lightened(0.24),opacity*0.68))
		g.draw_line(b,ridge,Color(dye,opacity*0.8),1.6,true)
	if opened:
		for i in 12:
			var u := fposmod(i*0.618+t*0.24,1.0)
			var x := (r-14)*sin(i*27.8)
			var y := -u*(h-38)
			g.draw_line(Vector2(x,y),Vector2(x,y-6-i%5*2),Color(dye,sin(u*PI)*0.75*opacity),1.8,true)
	var pivot := Vector2(0,25-h+4*sin(2*t))
	for j in 2:
		var a := 24-j*7
		g.draw_polyline(PackedVector2Array([pivot+Vector2(-a,0),pivot+Vector2(0,-a),pivot+Vector2(a,0),pivot+Vector2(0,a),pivot+Vector2(-a,0)]),dye,2,true)
	var backwards: bool = exit_side and (not piece or not g.game.expedition.active)
	var icon := "back" if backwards else "fold"
	Ink.stamp(g,"mark" if final_gate else (icon if opened else "door"),pivot,23,Color(W,opacity))
	if exit_side:
		for side in [-1,1]:
			g.draw_line(Vector2(side*7,-8),Vector2(side*20,-8),Color(W,0.8*opacity),2,true)
	if opened and (not exit_side or backwards):
		var direction := -1 if exit_side else 1
		for j in 2:
			var q := Vector2(-10+j*12+3*sin(2*t),-49)
			g.draw_polyline(PackedVector2Array([q-Vector2(direction*6,9),q+Vector2(direction*4,0),q+Vector2(-direction*6,9)]),Color(dye,0.78*opacity),3,true)
	g.draw_line(Vector2(-r,0),Vector2(r,0),dye,4,true)
	if not piece:
		g.draw_line(Vector2(0,-7),Vector2(0,2),Color(W,opacity),3,true)
	g.draw_set_transform(Vector2.ZERO)
