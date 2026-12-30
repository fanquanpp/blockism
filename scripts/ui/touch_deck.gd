class_name TouchDeck
extends RefCounted
const Keys = preload("res://scripts/ui/paper_keys.gd")
const GameTime = preload("res://scripts/core/game_time.gd")
var pressure := {"jump":0.0,"skill":0.0,"sprint":0.0}
var flashes := {}
const NAMES := ["stick","jump","skill","team","recall","pause","book","sprint","atlas","help"]
const BASE := [77.0,61.0,48.0,30.0,30.0,30.0,30.0,40.0,30.0,30.0]
var safe := Rect2(0,0,1280,720)
var contacts := {}
var grab := ""
var start_drag := Vector2.ZERO
var drag := Vector2.ZERO
var drag_id := -10
var origin := Vector2.ZERO
var finger := -10
var stick := Vector2.ZERO
var prefs: SettingsManager
var inputs: PlayerInput
var show_sprint := false
var subtitle_cache := Rect2()
var subtitle_count := -1
var subtitle_sprint := false
var positions := {}
var radii := {}
var valid_drop := true
var touch_center := Vector2.ZERO
const CAPTIONS := ["移动","跳跃","能力","同伴","召回","暂停","图鉴","疾跑","纸城地图","操作指南"]
var selected := "jump"
var layout_size := -1.0
var mirrored := false
var saved_layout := false
var grab_offset := Vector2.ZERO

var duet
func setup(g) -> void:
	duet = g.game.duet
	prefs = g.game.settings
	inputs = g.game.controls

const SCALE_MIN := 0.7
const SCALE_MAX := 1.4
const SCALE_STEP := 0.05

func scale_stops() -> int:
	return 1+roundi((SCALE_MAX-SCALE_MIN)/SCALE_STEP)

func scale_index() -> int:
	return roundi((scale_for(selected)-SCALE_MIN)/SCALE_STEP)

func scale_for(key: String) -> float:
	var raw = prefs.cfg.get_value("layout","scale_"+key,1.0)
	return clampf(raw,SCALE_MIN,SCALE_MAX) if (raw is float or raw is int) and is_finite(raw) else 1.0

func resize_step(direction: int) -> void:
	if grab:
		return
	var value := clampf(snappedf(scale_for(selected)+direction*SCALE_STEP,SCALE_STEP),SCALE_MIN,SCALE_MAX)
	prefs.cfg.set_value("layout","scale_"+selected,value)
	layout_size = -1.0
	layout(safe)
	prefs.commit()

func layout(bounds: Rect2) -> void:
	# Overlay asks every frame. Re-evaluate geometry only when its inputs change.
	var size_factor: float = prefs.option("size")
	var lefty: bool = prefs.option("lefty")
	var custom := prefs.cfg.has_section("layout")
	if grab.is_empty() and safe==bounds and size_factor==layout_size and lefty==mirrored and custom==saved_layout:
		return
	subtitle_count = -1
	layout_size = size_factor if grab.is_empty() else -1.0
	mirrored = lefty
	saved_layout = custom
	safe = bounds
	var s := safe.size
	var edge := [Vector2(163,s.y-119),s-Vector2(123,137),s-Vector2(255,94),Vector2(s.x-95,s.y*0.395),Vector2(61,56),Vector2(s.x-61,56),Vector2(s.x-155,56),s-Vector2(252,211),Vector2(s.x-233,56),Vector2(s.x-311,56)]
	var factor := minf(1.0,minf(s.y/720.0,s.x/1130.0))
	for i in NAMES.size():
		var key: String = NAMES[i]
		var saved = prefs.cfg.get_value("layout",key,false) if custom else false
		var at: Vector2 = edge[i]
		if saved is Vector2 and saved.is_finite():
			at = saved*s
		if lefty and (saved is Vector2 or i<4 or key=="sprint"):
			at.x = s.x-at.x
		var radius: float = BASE[i]*factor*clampf(scale_for(key)*(size_factor if i<4 or key=="sprint" else 1.0),0.7,1.68)
		radii[key] = radius
		positions[key] = bounded(key,at+safe.position)
	if grab:
		positions[grab] = bounded(grab,drag)
		valid_drop = clear_space(grab,positions[grab])
	# In an old save, enlarged controls can collide after rotating or switching device.
	# Only change the computed projection, never mutate the stored layout.
	elif count_overlaps():
		for idx in [8,9,7,3,1,2,0,4,5,6]:
			var k: String = NAMES[idx]
			if clear_space(k,positions[k]):
				continue
			var target: Vector2 = edge[idx]
			if lefty and (idx<4 or k=="sprint"):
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
		var threshold: float = (radii.get(key,34.0)+radii[other])*1.02
		if key!="team" and other!="team":
			if pos.distance_squared_to(positions[other]) < threshold*threshold:
				return false
			continue
		for i in Geometries.PATHS.size():
			var a := pos + (team_offset(i,Geometries.PATHS.size()) if key=="team" else Vector2.ZERO)
			var b: Vector2 = team_pos(i,Geometries.PATHS.size()) if other=="team" else positions[other]
			if a.distance_squared_to(b) < threshold*threshold:
				return false
	return true

func bounded(key: String, at: Vector2) -> Vector2:
	var margin: Vector2 = Vector2.ONE * (radii[key] + 10)
	if key == "team":
		margin.y += radii[key]*2.3
		margin.x += radii[key]*1.13
	return at.clamp(safe.position + margin, safe.end - margin)

func team_offset(i: int, count: int) -> Vector2:
	if count<=3:
		return Vector2(0,(i-(count-1)*0.5)*radii.team*2.26)
	return Vector2((i%2-0.5)*(-1 if mirrored else 1),floori(i/2.0)-1)*radii.team*2.26

func team_pos(i: int, count: int) -> Vector2:
	return positions.team + team_offset(i,count)

# Reserve both subtitle lines between mirrored or repositioned controls.
func subtitle_area(count: int) -> Rect2:
	if subtitle_count==count and subtitle_sprint==show_sprint:
		return subtitle_cache
	subtitle_count = count
	subtitle_sprint = show_sprint
	# Reserve two wrapped lines for both the caption and the teaching card.
	var band := Rect2(safe.position.x+15,safe.end.y-224,safe.size.x-30,188)
	var best := Rect2()
	for step in 3:
		var gaps := [band]
		for key in NAMES:
			if key=="sprint" and not show_sprint:
				continue
			for i in (count if key=="team" else 1):
				if key=="team" and count<2:
					continue
				var at: Vector2 = team_pos(i,count) if key=="team" else positions[key]
				var r: float = radii[key]+12
				var block := Rect2(at-Vector2.ONE*r,Vector2.ONE*2*r)
				for j in range(gaps.size()-1,-1,-1):
					var gap: Rect2 = gaps[j]
					if gap.intersects(block):
						gaps.remove_at(j)
						if block.position.x>gap.position.x:
							gaps.append(Rect2(gap.position,Vector2(block.position.x-gap.position.x,gap.size.y)))
						if block.end.x<gap.end.x:
							gaps.append(Rect2(block.end.x,gap.position.y,gap.end.x-block.end.x,gap.size.y))
		for gap: Rect2 in gaps:
			if gap.size.x>best.size.x:
				best=gap
		if best.size.x>=480:
			break
		band.position.y-=54
	subtitle_cache = best if best.has_area() else band
	return subtitle_cache

func hit(at: Vector2, count: int, edit := false) -> String:
	if not edit and duet.active: count = 0
	for i in (count if count>1 else 0):
		if at.distance_to(team_pos(i,count)) <= radii.team*1.12:
			return "team" if edit else "slot"+str(i)
	var nearest := ""
	var best := 1.20
	for key in ["jump","skill","sprint","pause","book","atlas","help","recall","stick"]:
		if not edit and duet.active and (key in ["book","atlas"] or (key=="recall" and duet.guest)): continue
		if key=="sprint" and not edit and (not show_sprint or prefs.option("touch_sprint")):
			continue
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
	flashes.clear()
	pressure.jump = 0.0
	pressure.skill = 0.0
	pressure.sprint = 0.0
	grab = ""
	drag_id = -10
	finger = -10
	stick = Vector2.ZERO
	inputs.clear()

# Resolve gameplay fingers before pointer hover, wheel selection and UI sound.
# A captured drag or release never changes menu focus or another finger's hold.
func route_action(ui, event: InputEvent) -> bool:
	var id: int = event.index
	if event is InputEventScreenDrag:
		if not contacts.has(id): return false
		move(id,ui.to_local(event.position))
		return true
	if not event.pressed:
		if not contacts.has(id): return false
		release(id)
		return true
	if contacts.has(id): return true
	if not positions.has("jump"): return false
	var at: Vector2 = ui.to_local(event.position)
	var target := hit(at,ui.game.roster.slots.size())
	if target not in ["jump","skill","sprint","stick","recall"]: return false
	var widget: String = ui.over(at)
	if widget:
		if not (widget.begins_with("portal_") or widget in ["passage","quick"]): return false
		if target=="stick" and at.distance_to(positions.stick)>=radii.stick*1.22: return false
	ui.detected = true
	ui.pad = false
	press(ui,id,at,false,target)
	ui.queue_redraw()
	ui.impression(event.position)
	Sfx.play("key_press",-13)
	return true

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
			flashes[other] = true
			contacts[id] = other

func press(g, id: int, at: Vector2, editing: bool, resolved := "") -> void:
	var team: PackedInt32Array = g.game.roster.slots
	var target := resolved if resolved else hit(at,Geometries.PATHS.size() if editing else team.size(),editing)
	if target.begins_with("slot"):
		target = "slot"+str(team[int(target.right(1))])
	if target.is_empty():
		return
	if editing:
		if grab.is_empty():
			selected = target
			grab = target
			start_drag = positions[target]
			grab_offset = positions[target]-at
			drag = at+grab_offset
			drag_id = id
		return
	match target:
		"stick":
			if finger != -10:
				return
			finger = id
			# The printed arrows accept a direct tap even in floating mode.
			var local: Vector2 = (at-positions.stick)/radii.stick
			var arrow := absf(local.y)<0.40 and absf(local.x)>=0.30 and absf(local.x)<=1.08
			touch_center = positions.stick if prefs.option("fixed") or arrow else at
			origin = bounded("stick",touch_center)
			# Float the input from the real contact, keep the print in the thumb lane.
			if not prefs.option("fixed"):
				origin.y = maxf(origin.y,positions.stick.y-radii.stick*0.48)
			move(id,at)
		"pause","book","atlas","help":
			g.trigger(target)
			return
		_:
			inputs.press("touch"+str(id),target)
			if target in pressure: flashes[target] = true
	contacts[id] = target

func release(id: int) -> void:
	if drag_id == id:
		layout_size = -1.0
		var dest := bounded(grab,drag)
		if dest.distance_to(start_drag)<4.0:
			pass
		elif clear_space(grab,dest):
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

func meter_line(g, at: Vector2, r: float, ratio: float) -> void:
	var left := at+Vector2(-r*0.82,r*0.96)
	var width := r*1.5
	preload("res://scripts/ui/fold_meter.gd").draw(g,left,width,ratio,Ink.GOLD,Ink.NIGHT,0.62)

func draw(g, edit: bool) -> void:
	var alpha: float = 1 if edit else prefs.option("alpha")
	if prefs.option("contrast"):
		alpha = maxf(alpha,0.92)
	var c := Ink.PAPER
	if edit:
		var top: Vector2 = team_pos(0,Geometries.PATHS.size()) if selected=="team" else positions[selected]
		var y := maxf(safe.position.y+12,top.y-radii[selected]-10.0)
		var tag := Vector2(top.x,y)
		Keys.plate(g,tag,10,[-0.8,-0.5,0.8,-0.5,0,0.5],Ink.GOLD)
	var at: Vector2 = positions.stick if finger == -10 else origin
	var r: float = radii.stick
	var axis := inputs.stick.x
	Keys.slider(g,at,r,axis,alpha,finger!=-10)
	var p: Player = null if edit else g.game.roster.leader()
	show_sprint = edit or (p and p.def.can_sprint and not prefs.option("touch_sprint"))
	for key in ["jump","skill","recall","pause","book","sprint","atlas","help"]:
		if not edit and g.game.duet.active and (key in ["book","atlas"] or (key=="recall" and g.game.duet.guest)): continue
		if key=="sprint" and not show_sprint:
			continue
		at = positions[key]
		r = radii[key]
		var color := c
		var icon: String = key
		if key == "skill":
			icon = "dash" if edit else ("tide" if p.index == 2 else p.def.slug)
			color = Ink.GOLD if edit else p.def.color.lightened(0.43)
		elif key=="sprint":
			icon = "speed"
			color = Ink.BLUE
		elif key == "jump" and p and p.def.can_swap:
			icon = "fall"
		var lit: bool = inputs.held(key) or grab == key
		var ready := true
		var gauge := 0.0
		if p and key=="skill":
			match p.index:
				0: ready = p.dash_ready or (p.wind and p.dash<=0)
				1:
					ready = p.silence==0 and (bool(p.remote_status&4) if g.game.duet.guest else p.is_on_floor())
					lit = lit or p.armed
					gauge = p.silence/(1.5 if g.game.expedition.has(3) else 3.0) if p.silence>0 else clampf(p.charging,0,1)
				2:
					ready = g.game.abilities.still_water or g.game.abilities.nearest(p,["water"],2.4)!=null
					lit = lit or g.game.abilities.still_water
				3: lit = lit or p.hidden_body()
				4: ready = g.game.abilities.can_ink(p)
				5:
					lit = lit or g.game.abilities.owner == p
					ready = lit or g.game.abilities.target(p)!=null
		if p and key=="jump":
			ready = p.has_leap()
			if p.index==5 and g.game.abilities.owner==p and g.game.abilities.anchor.kind=="swing" and not p.is_on_floor() and g.game.abilities.target(p,true):
				ready = true
				color = Ink.MINT
				g.draw_arc(at,r*1.1,-2.9,-0.24,32,Ink.MINT,3,true)
		var opacity: float = alpha if ready or lit else alpha*0.58
		if edit and grab==key and not valid_drop:
			color = PrintArt.RED
		if key not in pressure:
			Keys.utility(g,at,r,key,opacity,lit)
			continue
		# Keep a tap visible for one draw even when down and up shared a tick.
		var flash := flashes.erase(key)
		var depth := 1.0 if lit or flash else 0.0
		if not SettingsManager.reduced_motion:
			if depth==0.0:
				depth = move_toward(pressure[key],0.0,GameTime.realtime(g.get_process_delta_time())*20)
			at.y += 3*depth
			r *= 1.0-0.07*depth
		pressure[key] = depth
		Keys.action(g,at,r,key=="jump",icon,color,opacity,depth)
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
			var stride := 0.21*r
			var meter := Keys.INK if key=="jump" or depth>0.5 else color
			var pip := at+Vector2((i-(charges-1)*0.5)*stride,r*0.51)
			Keys.plate(g,pip,r,[0,-0.067,0.068,0,0,0.067,-0.068,0],Color(meter,alpha if left>i else alpha*0.22))
	var count: int = Geometries.PATHS.size() if edit else g.game.roster.slots.size()
	if count < 2 or (not edit and g.game.duet.active):
		return
	for i in count:
		var geo := Geometries.get_def(i if edit else g.game.roster.slots[i])
		var member: Player = null if edit else g.game.roster.member(geo.index)
		var active: bool = i == 0 if edit else member == p
		var waiting := not edit and member.dying
		at = team_pos(i,count)
		r = radii.team
		Keys.tab(g,at,r,geo.color.lightened(0.21),active,alpha*0.62 if waiting else alpha)
		Ink.actor(g,geo.index,at,r*(0.93 if waiting else 1.16),Color(Color.WHITE,alpha*(0.68 if waiting else 1.0)))
		if active:
			var sign_x := 1.0 if prefs.option("lefty") else -1.0
			var point := at+Vector2(r*sign_x*1.06,0)
			g.draw_colored_polygon(PackedVector2Array([point,point+Vector2(-sign_x*10,-8),point+Vector2(-sign_x*10,8)]),c)
		if member:
			if member.silence>0 or member.armed or member.outlined>0:
				var silence_time := 1.5 if g.game.expedition.has(3) else 3.0
				var outline_time := 8.0 if g.game.expedition.has(7) else 4.0
				var meter := member.silence/silence_time if member.silence>0 else (1.0 if member.armed else member.outlined/outline_time)
				meter_line(g,at,r,clampf(meter,0,1))
