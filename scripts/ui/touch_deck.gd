class_name TouchDeck
extends RefCounted
const NAMES := ["stick","jump","skill","team","recall","pause","book"]
const BASE := [77.0,61.0,48.0,36.0,30.0,30.0,30.0]
var safe := Rect2(0,0,1280,720)
var contacts := {}
var grab := ""
var drag := Vector2.ZERO
var drag_id := -10
var origin := Vector2.ZERO
var finger := -10
var stick := Vector2.ZERO
var prefs: SettingsManager
var inputs: PlayerInput
var positions := {}
var radii := {}
var valid_drop := true
var touch_center := Vector2.ZERO
var layout_size := -1.0
var mirrored := false
var saved_layout := false
var grab_offset := Vector2.ZERO

func setup(g) -> void:
	prefs = g.game.settings
	inputs = g.game.controls

func layout(bounds: Rect2) -> void:
	# Overlay asks every frame. Re-evaluate geometry only when its inputs change.
	var size_factor: float = prefs.option("size")
	var lefty: bool = prefs.option("lefty")
	var custom := prefs.cfg.has_section("layout")
	if grab.is_empty() and safe==bounds and size_factor==layout_size and lefty==mirrored and custom==saved_layout:
		return
	layout_size = size_factor if grab.is_empty() else -1.0
	mirrored = lefty
	saved_layout = custom
	safe = bounds
	var s := safe.size
	var edge := [Vector2(163,s.y-119),s-Vector2(118,112),s-Vector2(260,100),Vector2(s.x-76,s.y*0.395),Vector2(144,56),Vector2(61,56),Vector2(s.x-61,56)]
	var factor := minf(1.0,minf(s.y/720.0,s.x/1130.0))
	for i in NAMES.size():
		var key: String = NAMES[i]
		var saved = prefs.cfg.get_value("layout",key,false) if custom else false
		var at: Vector2 = edge[i]
		if saved is Vector2 and saved.is_finite():
			at = saved*s
		if prefs.option("lefty"):
			at.x = s.x-at.x
		var radius: float = BASE[i]*factor*(size_factor if i<4 else 1.0)
		radii[key] = radius
		positions[key] = bounded(key,at+safe.position)
	if grab:
		positions[grab] = bounded(grab,drag)
		valid_drop = clear_space(grab,positions[grab])
	# In an old save, enlarged controls can collide after rotating or switching device.
	# Only change the computed projection, never mutate the stored layout.
	elif count_overlaps():
		for idx in [3,1,2,0,4,5,6]:
			var k: String = NAMES[idx]
			if clear_space(k,positions[k]):
				continue
			var target: Vector2 = edge[idx]
			if prefs.option("lefty"):
				target.x = s.x-target.x
			var home := bounded(k,target+safe.position)
			if clear_space(k,home):
				positions[k] = home
				continue
			for sample in 48:
				var trial := bounded(k,home+Vector2.from_angle(sample*2.4)*sqrt(sample+1.0)*26.0)
				if clear_space(k,trial):
					positions[k] = trial
					break

func count_overlaps() -> bool:
	for key in NAMES:
		if not clear_space(key,positions[key]):
			return true
	return false

func clear_space(key: String, pos: Vector2) -> bool:
	for other in NAMES:
		if key==other:
			continue
		var threshold: float = (radii[key]+radii[other])*1.02
		if key!="team" and other!="team":
			if pos.distance_squared_to(positions[other]) < threshold*threshold:
				return false
			continue
		for i in 3:
			var a := pos + Vector2(0,(i-1)*radii.team*2.26 if key=="team" else 0.0)
			var b: Vector2 = team_pos(i,3) if other=="team" else positions[other]
			if a.distance_squared_to(b) < threshold*threshold:
				return false
	return true

func bounded(key: String, at: Vector2) -> Vector2:
	var margin: Vector2 = Vector2.ONE * (radii[key] + 10)
	if key == "team":
		margin.y += radii[key]*2.3
	return at.clamp(safe.position + margin, safe.end - margin)

func team_pos(i: int, count: int) -> Vector2:
	return positions.team + Vector2(0,(i-(count-1)*0.5)*radii.team*2.26)

func hit(at: Vector2, count: int, edit := false) -> String:
	for i in (count if count>1 else 0):
		if at.distance_to(team_pos(i,count)) <= radii.team*1.12:
			return "team" if edit else "slot"+str(i)
	var nearest := ""
	var best := 1.20
	for key in ["jump","skill","pause","book","recall","stick"]:
		var score: float = at.distance_to(positions[key])/radii[key]
		if key=="stick":
			score = maxf(absf(at.x-positions[key].x)/radii[key],absf(at.y-positions[key].y)/(radii[key]*0.79))
		if score<best:
			best = score
			nearest = key
	if nearest:
		return nearest
	if not edit and not prefs.option("fixed"):
		var local := (at - safe.position) / safe.size
		if local.y > 0.46 and (local.x > 0.57 if prefs.option("lefty") else local.x < 0.43):
			return "stick"
	return ""

func clear() -> void:
	layout_size = -1.0
	contacts.clear()
	grab = ""
	drag_id = -10
	finger = -10
	stick = Vector2.ZERO
	inputs.clear()

func move(id: int, at: Vector2) -> void:
	if id == drag_id:
		drag = at+grab_offset
	elif id == finger:
		# A horizontal game should retain full stride even as a thumb drifts vertically.
		var offset := at-touch_center
		stick = Vector2(clampf(offset.x/radii.stick,-1,1),0)
		inputs.stick.x = signf(stick.x)*clampf((absf(stick.x)-0.12)/0.52,0,1)

	elif contacts.get(id,"") in ["jump","skill"]:
		# The thumb has to enter the other button's core to transfer.
		var other := "jump" if contacts[id]=="skill" else "skill"
		if at.distance_to(positions[other]) < radii[other]*0.88:
			var source := "touch"+str(id)
			inputs.release(source)
			inputs.press(source,other)
			contacts[id] = other

func press(g, id: int, at: Vector2, editing: bool) -> void:
	var target := hit(at,3 if editing else g.game.players.size(),editing)
	if target.is_empty():
		return
	if editing:
		if grab.is_empty():
			grab = target
			grab_offset = positions[target]-at
			drag = at+grab_offset
			drag_id = id
		return
	match target:
		"stick":
			if finger != -10:
				return
			finger = id
			touch_center = positions.stick if prefs.option("fixed") else at
			origin = bounded("stick",touch_center)
			move(id,at)
		"pause","book":
			g.open(target)
			return
		_:
			inputs.press("touch"+str(id),target)
	contacts[id] = target

func release(id: int) -> void:
	if drag_id == id:
		layout_size = -1.0
		var dest := bounded(grab,drag)
		if clear_space(grab,dest):
			var saved := (dest-safe.position)/safe.size
			if prefs.option("lefty"):
				saved.x = 1.0-saved.x
			prefs.cfg.set_value("layout",grab,saved)
			prefs.commit()
		else:
			Sfx.play("ui_error")
		grab = ""
		drag_id = -10
	if id == finger:
		stick = Vector2.ZERO
		inputs.stick = stick
		finger = -10
	contacts.erase(id)
	inputs.release("touch"+str(id))

## Faces follow the same two clipped corners and diagonal grain as the paper menu.
## Keep the actual hit radii generous even when the visible print is compact.
func facet(g, at: Vector2, r: float, c: Color, on: bool, opacity: float, cut := 0.48) -> void:
	var d := r*(0.77 if on else 0.81)
	var m := d*(1.0-cut)
	var poly := PackedVector2Array([at+Vector2(-d,-m),at+Vector2(-m,-d),at+Vector2(d,-d),at+Vector2(d,m),at+Vector2(m,d),at+Vector2(-d,d)])
	g.draw_colored_polygon(poly,Color(Ink.NIGHT,opacity*0.84))
	g.draw_colored_polygon(poly,Color(c,opacity*(0.32 if on else 0.055)))
	g.draw_colored_polygon(PackedVector2Array([poly[0],poly[1],poly[2],poly[5]]),Color(c,opacity*0.065))
	g.draw_line(poly[4],poly[5],Color(c,opacity*0.40),2,true)
	g.draw_line(poly[5],poly[0],Color(c,opacity*0.53),2,true)
	g.draw_polyline(poly.slice(0,5),Color(c,opacity*0.85),2 if on else 1.6,true)
	g.draw_line(poly[0]+Vector2(-3,-3),poly[1]+Vector2(-3,-3),Color(c,opacity),3,true)
	if on:
		g.draw_line(poly[3]+Vector2(3,3),poly[4]+Vector2(3,3),Color(Ink.PAPER,opacity),3,true)

func meter_line(g, at: Vector2, r: float, ratio: float) -> void:
	var left := at+Vector2(-r*0.82,r*0.96)
	var width := r*1.5
	g.draw_line(left,left+Vector2(width,0),Ink.NIGHT,6,true)
	g.draw_line(left,left+Vector2(width*ratio,0),Ink.GOLD,4,true)

func draw(g, edit: bool) -> void:
	var alpha: float = 1 if edit else prefs.option("alpha")
	var c := Ink.PAPER
	var at: Vector2 = positions.stick if finger == -10 else origin
	var r: float = radii.stick
	var axis := inputs.stick.x
	var track := PackedVector2Array()
	for v in [Vector2(-1,0),Vector2(-0.63,-0.42),Vector2(0.63,-0.42),Vector2(1,0),Vector2(0.63,0.42),Vector2(-0.63,0.42)]:
		track.append(at+v*r)
	g.draw_colored_polygon(track,Color(Ink.NIGHT,alpha*0.63))
	g.draw_line(track[1],track[2],Color(c,alpha*0.43),1.5,true)
	g.draw_line(track[4],track[5],Color(c,alpha*0.43),1.5,true)
	for i in [-1,1]:
		var hi: bool = i*axis>0.0
		for j in 2:
			var pt := at+Vector2(r*(0.97-j*0.16)*i,0)
			g.draw_polyline(PackedVector2Array([pt+Vector2(-i*0.20*r,-0.235*r),pt,pt+Vector2(-i*0.20*r,0.235*r)]),Color(Ink.GOLD if hi else c,alpha*(1.0 if hi else 0.7)),3 if j==0 else 1.6,true)
		var a := at+Vector2(0,r*i*0.42)
		g.draw_line(a,a+Vector2(axis*r*0.58,0),Color(Ink.GOLD,alpha),3,true)
	var knob := at+Vector2(axis*r*0.5,0)
	facet(g,knob,r*0.405,Ink.GOLD if finger!=-10 else c,finger!=-10,alpha)
	g.draw_rect(Rect2(knob-Vector2(r*0.107,r*0.16),Vector2(r*0.214,r*0.32)),Color(c,alpha))
	var p: Player = null if edit else g.game.roster.leader()
	for key in ["jump","skill","recall","pause","book"]:
		at = positions[key]
		r = radii[key]
		var color := c
		var icon: String = key
		if key == "skill":
			icon = "dash" if edit else ("tide" if p.index == 2 else p.def.slug)
			color = Ink.GOLD if edit else p.def.color.lightened(0.43)
		elif key == "jump" and p and p.def.can_swap:
			icon = "fall"
		var lit: bool = inputs.held(key) or grab == key
		var ready := true
		var gauge := 0.0
		if p and key=="skill":
			match p.index:
				0: ready = p.dash_ready or (p.wind and p.dash<=0)
				1:
					ready = p.silence==0 and p.is_on_floor()
					lit = lit or p.armed
					gauge = p.silence/(1.5 if g.game.expedition.has(3) else 3.0) if p.silence>0 else clampf(p.charging,0,1)
				2:
					ready = g.game.abilities.still_water or g.game.abilities.nearest(p,["water"],2.4)!=null
					lit = g.game.abilities.still_water
				3: lit = p.hidden_body()
				4: ready = g.game.abilities.can_ink(p)
				5:
					lit = g.game.abilities.owner == p
					ready = lit or g.game.abilities.nearest(p,["knot","rope","swing"],g.game.abilities.reach())!=null
		if p and key=="jump":
			ready = p.has_leap()
		var opacity: float = alpha if ready or lit else alpha*0.46
		if edit and grab==key and not valid_drop:
			color = PrintArt.RED
		facet(g,at,r,color,lit,opacity,0.65 if key=="jump" else 0.43)
		Ink.stamp(g,icon,at,r*(0.83 if lit else 0.97),Color(color,opacity))
		if gauge>0:
			meter_line(g,at,r,gauge)
		var charges := 0
		var left := 0
		if p and key=="jump" and p.def.can_jump:
			charges = 3 if g.game.expedition.has(1) else 2
			left = p.leaps_left()
		elif p and key=="skill" and p.index==0 and g.game.expedition.has(0):
			charges = 2
			left = int(p.dash_ready)+int(p.wind)
		for i in charges:
			var stride := 0.72*r/charges
			g.draw_rect(Rect2(at+Vector2(i*stride-0.43*r,r*0.58),Vector2(stride-3,4)),color if left>i else Color(color,0.21))
	var count: int = 3 if edit else g.game.players.size()
	if count < 2:
		return
	for i in count:
		var geo: GeometryDef = Geometries.get_def(i) if edit else g.game.players[i].def
		var active: bool = i == 0 if edit else g.game.players[i] == p
		at = team_pos(i,count)
		r = radii.team
		facet(g,at,r,geo.color.lightened(0.4) if active else c,active,alpha)
		Ink.actor(g,geo.index,at,r*1.06,Color(Color.WHITE,alpha))
		if active:
			var sign_x := 1.0 if prefs.option("lefty") else -1.0
			var point := at+Vector2(r*sign_x*1.17,0)
			g.draw_colored_polygon(PackedVector2Array([point,point+Vector2(-sign_x*10,-8),point+Vector2(-sign_x*10,8)]),c)
		if not edit:
			var member: Player = g.game.players[i]
			if member.silence>0 or member.armed or member.outlined>0:
				var silence_time := 1.5 if g.game.expedition.has(3) else 3.0
				var outline_time := 8.0 if g.game.expedition.has(7) else 4.0
				var meter := member.silence/silence_time if member.silence>0 else (1.0 if member.armed else member.outlined/outline_time)
				meter_line(g,at,r,clampf(meter,0,1))
