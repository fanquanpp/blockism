extends RefCounted
## Cache only geometry. The streaming city may evict its preview at any time.
const Print = preload("res://scripts/art/story_print.gd")
const Gate = preload("res://scripts/art/fold_gate.gd")
var record := -1
var decks: Array[Rect2] = []
var hooks := PackedVector2Array()
var route := PackedVector2Array()
var crest := Vector2.ZERO
var cast := PackedInt32Array()
var motif := 0

func prepare(strip:CitySection, id:int, line:String) -> void:
	record = id
	decks.clear()
	hooks.clear()
	route.clear()
	crest = Vector2.ZERO
	cast = PackedInt32Array(strip.cast)
	motif = Print.motif(id%Print.STAGES.size(),line)
	if "滴水" in line: motif = Print.SEA
	var unit := 332.0/strip.length
	for piece in strip.pieces:
		var x := clampf(piece.base.x,0,strip.length)
		var right := clampf(piece.base.x+piece.width,0,strip.length)
		var at := Vector2(14+x*unit,clampf(211-piece.base.y*8,157,231))
		var width := (right-x)*unit
		match piece.kind:
			"floor","thin","trace","lift","memory","pigment","timed","mover","ice","speed":
				if width>0: decks.append(Rect2(at,Vector2(width,7 if piece.kind=="floor" else 3)))
			"mark": crest = at+Vector2(width/2,-12)
			"swing": hooks.append(at+Vector2(width/2,-10))
	# One contour sample per two pixels, interpolating a jump across each void.
	for i in 167:
		var x := 14+i*2
		var y := INF
		for deck in decks:
			if x>=deck.position.x and x<=deck.end.x: y=minf(y,deck.position.y)
		if y==INF: continue
		if route.size()>0:
			var prev := route[-1]
			var gap := x-prev.x
			for k in range(2,int(gap),2):
				var u := k/gap
				route.append(Vector2(prev.x+k,lerpf(prev.y,y-12,u)-sin(PI*u)*minf(29,gap*0.7)))
		route.append(Vector2(x,y-12))

func draw(g,origin:Vector2,id:int,line:String,time:float,dye:Color,seen:bool,marked:bool) -> void:
	var r := Rect2(origin+Vector2(19,55),Vector2(360,254))
	if not seen:
		Print.sheet(g,r,Color("dcd0ba"),25)
		Ink.stamp(g,"book",r.get_center(),72,Ink.NIGHT)
		return
	if record!=id: prepare(g.game.illustration(id),id,line)
	Print.plate(g,Rect2(r.position,Vector2(360,166)),motif,id)
	g.draw_set_transform(r.position)
	var dark := Color("19212b")
	g.draw_colored_polygon([Vector2(0,134),Vector2(280,115),Vector2(360,129),Vector2(360,254),Vector2(0,254)],dark)
	g.draw_colored_polygon([Vector2(0,134),Vector2(280,115),Vector2(185,137)],dye.darkened(0.24))
	g.draw_colored_polygon([Vector2(280,115),Vector2(360,129),Vector2(185,137)],dye.darkened(0.53))
	for deck in decks:
		var p := deck.position
		var tip := Vector2(deck.end.x,p.y)
		g.draw_colored_polygon([p,tip,Vector2(tip.x,250)],Color(dye,0.14))
		g.draw_rect(deck,dye)
		g.draw_line(p,tip,Ink.PAPER,1.8)
	for hook in hooks: g.draw_arc(hook,4,0,TAU,16,Ink.GOLD,2,true)
	if crest!=Vector2.ZERO:
		if marked: Gate.mark(g,crest,time,0.68)
		else: Ink.stamp(g,"mark",crest,21,Ink.MUTED)
	if route.size()>1:
		var n := clampf(time/4.3,0,1)*(route.size()-1)
		var k := int(n)
		for i in cast.size():
			var a := maxi(0,k-i*11)
			var at := route[a].lerp(route[mini(a+1,route.size()-1)],n-k)
			if i>0 and k<i*11: continue
			Ink.actor(g,cast[i],at,22)
	g.draw_set_transform(Vector2.ZERO)
	Print.grain(g,r,0.09)
