extends RefCounted
## Capture only the initiating finger/button. Other releases still reach PlayerInput.
const NONE := -99
var source := ""
var tap := ""
var finger := NONE
var origin := Vector2.ZERO
var vector := Vector2.ZERO
var age := 0.0
var pressed_at := 0
var visible := false
var selected := -1
const GameTime = preload("res://scripts/core/game_time.gd")
var time := GameTime.new()
var arrival := -1
var port := -1
var directions := {}
var sticks := [Vector2.ZERO,Vector2.ZERO]
var active_stick := -1
const STOCK = preload("res://assets/ink/stock.png")
const DARK := Color("191f28")
const CREAM := Color("f4e8ce")
const INKS := [Color("db402e"),Color("f6ba29"),Color("3279b3"),Color("9666ae"),Color("c3bda9"),Color("ec782d")]
var opened_at := 0
var picked_at := 0
var using_drag := false

func begin(ui, key: String, action: String, id := NONE, point := Vector2.ZERO, device := -1) -> void:
	source = key
	tap = action
	finger = id
	origin = point
	port = device
	arrival = ui.game.arrival
	age = 0
	pressed_at = Time.get_ticks_usec()
	vector = Vector2.ZERO
	sticks.fill(Vector2.ZERO)
	active_stick = -1
	directions.clear()
	using_drag = false

func cancel() -> void:
	time.release()
	source = ""
	visible = false
	selected = -1
	finger = NONE

func finish(ui, aborted := false) -> void:
	if not aborted and arrival == ui.game.arrival:
		if not visible:
			ui.game.controls.taps[tap] = true
		elif selected >= 0 and ui.game.roster.member(selected) not in [ui.game.roster.leader(),ui.game.helpers.partner]:
			ui.game.controls.taps["slot"+str(selected)] = true
	cancel()

func tick(ui, dt: float) -> void:
	if source.is_empty():
		return
	if ui.screen!="play" or arrival!=ui.game.arrival or ui.game.players.size()<2:
		cancel()
		return
	if visible and selected>=0:
		var current := ui.game.roster.member(selected) as Player
		if not current or current.dying:
			aim(ui,vector)
	if not visible:
		age = maxf(age+GameTime.realtime(dt),(Time.get_ticks_usec()-pressed_at)*0.000001)
		if age < ui.game.settings.option("wheel_delay"):
			return
		visible = true
		opened_at = Time.get_ticks_msec()
		if not ui.expedition.active and not ui.game.duet.active:
			time.slow()
		ui.controller.stop()
		Sfx.play("ui_open",-8)
		aim(ui,vector)

func aim(ui, delta: Vector2) -> void:
	vector = delta
	if not visible:
		return
	var best := 0.82
	var choice := -1
	if delta.length() > (0.23 if selected>=0 else 0.34):
		for p in ui.game.players:
			if p.dying or p==ui.game.helpers.partner:
				continue
			var score := delta.normalized().dot(Vector2.UP.rotated(p.index*TAU/6))
			# A small angular margin prevents chatter between adjacent folds.
			if p.index==selected:
				score += 0.075
			if score > best:
				choice = p.index
				best = score
	if choice!=selected:
		selected = choice
		picked_at = Time.get_ticks_msec()
		if choice>=0:
			Sfx.play("ui_hover",-8)

func handle(ui, e: InputEvent) -> bool:
	var game: Main = ui.game
	if not source.is_empty() and game.arrival!=arrival:
		cancel()
	if game.players.size()<2 or game.expedition.ready_time>0:
		return false
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		var touch := e is InputEventScreenTouch
		if not touch and e.button_index!=MOUSE_BUTTON_LEFT:
			if visible and e.pressed:
				cancel()
				return true
			return false
		var id: int = e.index if touch else -1
		var pos: Vector2 = ui.to_local(e.position)
		if not e.pressed and id==finger:
			# On touchscreens the last motion can be coalesced into the release.
			var centered := visible and pos.distance_to(ui.bounds.get_center())<=53*scale_for(ui)
			if visible and not centered and not e.canceled and pos.distance_to(origin)>2:
				var hub: Vector2 = ui.bounds.get_center()
				var absolute := using_drag or pos.distance_to(hub)<minf(ui.bounds.size.y*0.36,280)
				aim(ui,(pos-hub)/(230.0*scale_for(ui)) if absolute else (pos-origin)/maxf(42,ui.bounds.size.y*0.085))
			finish(ui,e.canceled or centered or (not visible and pos.distance_to(origin)>50))
			return true
		if e.pressed and source.is_empty():
			var target_action: String = ui.over(pos)
			if touch:
				ui.detected = true
			if not target_action and (touch or ui.touch()) and ui.deck.positions.has("team"):
				target_action = ui.deck.hit(pos,game.players.size())
				if target_action.begins_with("slot"):
					target_action = "slot"+str(game.roster.slots[int(target_action.right(1))])
			if target_action.begins_with("slot"):
				ui.pad = false
				begin(ui,"pointer",target_action,id,pos)
				return true
		return false
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		var id: int = e.index if e is InputEventScreenDrag else -1
		if id==finger or (visible and id==-1 and finger==NONE):
			var hub: Vector2 = ui.bounds.get_center()
			if visible and id==finger and (ui.to_local(e.position) as Vector2).distance_to(hub)<minf(ui.bounds.size.y*0.36,280):
				using_drag = true
			var relative := id==finger and not using_drag
			var center: Vector2 = origin if relative else hub
			var span := maxf(42,ui.bounds.size.y*0.085) if relative else 230.0*scale_for(ui)
			aim(ui,(ui.to_local(e.position)-center)/span)
			return true
	if e is InputEventJoypadMotion and port==e.device and source and e.axis in [0,1,2,3]:
		var side := int(e.axis)>>1
		sticks[side][int(e.axis)%2] = e.axis_value
		var axis: Vector2 = sticks[side]
		# Ignore drift and movement from the other stick until the first is centred.
		if side==active_stick or (active_stick==-1 and axis.length()>0.34):
			active_stick = side if axis.length()>0.23 else -1
			aim(ui,axis)
		if visible:
			if e.axis==0:
				game.controls.axis = 0
			return true
	if not (e is InputEventKey or e is InputEventJoypadButton):
		return false
	var pad := e is InputEventJoypadButton
	var key: int = ui.controller.MENU.get(e.button_index,0) if pad else (e.keycode if e.keycode else e.physical_keycode)
	if visible and pad and port>=0 and port!=e.device:
		return e.pressed
	if visible and not pad:
		var movement := game.settings.mapped_key(e.physical_keycode if e.physical_keycode else key)
		if movement=="left": key = KEY_LEFT
		if movement=="right": key = KEY_RIGHT
	var src: String = ui.button_source(e)
	if not e.pressed:
		if source==src:
			finish(ui)
			return true
		directions.erase(key)
		return false
	if e.is_echo() or ui.blocked_keys.has(src):
		return false
	var action: String = ui.controller.play_action(e.button_index,game.settings) if pad else game.settings.mapped_key(e.physical_keycode if e.physical_keycode else key)
	if visible:
		if key==KEY_ESCAPE or action=="pause":
			cancel()
			return true
		if action.begins_with("slot"):
			var wanted := int(action.right(1))
			var candidate := game.roster.member(wanted)
			picked_at = Time.get_ticks_msec()
			selected = wanted if candidate and not candidate.dying else -1
			return true
		var arrows := {KEY_LEFT:Vector2.LEFT,KEY_A:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_D:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_W:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_S:Vector2.DOWN}
		if arrows.has(key):
			directions[key] = arrows[key]
			var v := Vector2.ZERO
			for d in directions.values():
				v += d
			aim(ui,v)
		return true
	if source and action in ["jump","skill","prev","next","recall"]:
		finish(ui)
	if action in ["prev","next"] and source.is_empty():
		ui.pad = pad
		if pad:
			ui.controller.owner = e.device
		begin(ui,src,action,NONE,Vector2.ZERO,e.device if pad else -1)
		return true
	return false

func paper(ui, pts: PackedVector2Array, color: Color, grain := 0.19) -> void:
	ui.draw_colored_polygon(pts,color)
	var coords := PackedVector2Array()
	for v in pts:
		coords.append((v+Vector2(138,260))/290.0)
	ui.draw_colored_polygon(pts,Color(Color.WHITE,grain),coords,STOCK)

func blade(ui, hub: Vector2, fit: float, id: int, progress: float, lift: float) -> void:
	var angle := id*TAU/6
	var ray := Vector2.UP.rotated(angle)
	var p: Player = ui.game.roster.member(id)
	var active := selected==id
	var leader: bool = p!=null and p==ui.game.roster.leader()
	var pigment: Color = INKS[id]
	var dist := lift*11-9*(1-progress)
	var base := hub+ray*dist*fit
	ui.draw_set_transform(base,angle,Vector2.ONE*fit)
	if not p or p.dying:
		paper(ui,[Vector2(-48,-91),Vector2(48,-91),Vector2(70,-130),Vector2(-70,-130)],Color("36383c"),0.08)
		ui.draw_line(Vector2(-10,-110),Vector2(10,-110),Color(CREAM,0.4),2)
		return
	var a := Vector2(-48,-91)
	var b := Vector2(48,-91)
	var c := Vector2(114,-204)
	var d := Vector2(53,-246)
	var e := Vector2(-114,-204)
	var f := Vector2(-56,-183)
	var g := Vector2(56,-207)
	var outline := PackedVector2Array([a,b,c,d,e])
	var shadow := PackedVector2Array()
	for v in outline:
		shadow.append(v+Vector2(3,6+lift*4).rotated(-angle))
	ui.draw_colored_polygon(shadow,Color("090d1599"))
	var face := CREAM if active else Color("303541")
	paper(ui,outline,face,0.13)
	paper(ui,[e,d,c,g,f],pigment if active or leader else pigment.darkened(0.18))
	paper(ui,[d,c,g],pigment.darkened(0.42))
	paper(ui,[e,f,a],pigment.darkened(0.24))
	paper(ui,[b,c,g],face.darkened(0.22))
	ui.draw_line(f,g,Color(Color.WHITE,0.36),1,true)
	if leader:
		paper(ui,[a,b,Vector2(0,-112)],pigment)
	if active:
		ui.draw_polyline(PackedVector2Array([e,d,c]),CREAM,2,true)
		ui.draw_colored_polygon(PackedVector2Array([Vector2(-9,-79),Vector2(0,-90),Vector2(9,-79)]),pigment)
	ui.draw_set_transform(hub,0,Vector2.ONE*fit)
	var at := ray*((146 if id in [2,3,4] else 154)+dist)
	Ink.actor(ui,id,at-Vector2(0,9),57 if active else 51)
	Ink.center(ui,at+Vector2(0,26),str(id+1)+"  "+p.def.name,17,DARK if active else CREAM,true,88)

func scale_for(ui) -> float:
	return minf(1.25,minf(ui.bounds.size.x,ui.bounds.size.y)/626.0)

func draw(ui) -> void:
	if not visible:
		return
	var game: Main = ui.game
	var hub: Vector2 = ui.bounds.get_center()
	var fit := scale_for(ui)
	var now := Time.get_ticks_msec()
	var progress := 1.0 if SettingsManager.reduced_motion else lerpf(0.65,1.0,smoothstep(0,100,now-opened_at))
	var lift := 1.0 if SettingsManager.reduced_motion else smoothstep(0,132,now-picked_at)
	# Keep the street at its normal exposure around the selector.
	ui.draw_circle(hub,fit*(236+23*progress),Color(DARK,0.58*progress),true,-1,true)
	ui.draw_set_transform(hub,0,Vector2.ONE*fit)
	for i in 6:
		var angle := i*TAU/6-PI*0.5
		var arc := 0.45*progress
		var ink: Color = INKS[i] if game.roster.member(i) else Color(CREAM,0.14)
		ui.draw_arc(Vector2.ZERO,260,angle-arc,angle+arc,20,ink,5 if i==selected else 1.6,true)
		if i==selected:
			var ray := Vector2.from_angle(angle)
			var wing := ray.orthogonal()*10
			ui.draw_colored_polygon([ray*267+wing,ray*267-wing,ray*253],CREAM)
	var hex := PackedVector2Array()
	for id in 6:
		hex.append(Vector2.RIGHT.rotated(id*TAU/6)*116)
	paper(ui,hex,DARK,0.09)
	for id in 6:
		if id!=selected:
			blade(ui,hub,fit,id,progress,0)
	if selected>=0:
		blade(ui,hub,fit,selected,progress,lift)
	ui.draw_set_transform(hub,0,Vector2.ONE*fit)
	var leader := game.roster.leader()
	var mate := game.roster.member(selected)
	if mate:
		var diff := mate.position-leader.position
		var state: String = ui.LABELS[selected]
		if game.abilities.owner==mate: state = "维持绳索"
		elif mate.armed: state = "已蓄力"
		elif mate.hidden_body(): state = "隐没"
		elif mate.gravity_dir<0: state = "倒挂"
		elif mate.index==0 and not mate.dash_ready: state = "恢复中"
		for part in game.section.pieces:
			if part.kind in ["pad","relay","scale","keys"] and (part.occupants & (1<<selected)) and absf(part.midpoint().x-mate.position.x)<part.width/2+0.3 and absf(part.global_position.y-mate.position.y)<0.8:
				state = "踏板上"
		var color: Color = INKS[selected].lightened(0.25)
		var action := "P2" if mate==game.helpers.partner else ("当前同伴" if mate==leader else "松开切换")
		Ink.center(ui,Vector2(0,-48),action,15,color,true,112)
		Ink.center(ui,Vector2(0,-14),state,24,CREAM,true,150)
		ui.draw_line(Vector2(-36,8),Vector2(36,8),Color(CREAM,0.3),1)
		Ink.center(ui,Vector2(0,30),"%.1f m"%diff.length(),18,CREAM)
		var dir := Vector2(diff.x,-diff.y).normalized()
		if dir.length_squared()>0:
			var head := Vector2(0,58)+dir*11
			var tail := head-dir*20
			var wing := dir.orthogonal()*7
			ui.draw_colored_polygon(PackedVector2Array([head,tail+wing,tail+dir*5,tail-wing]),color)
	else:
		Ink.center(ui,Vector2(0,-17),"切换同伴",23,CREAM,true,146)
		Ink.center(ui,Vector2(0,20),"松开取消",16,Ink.MUTED)
	ui.draw_set_transform(Vector2.ZERO)
