extends SceneTree
## Mechanics regression. Fixtures position bodies only at the beginning of each
## observation, then wait for normal contact, input, death and signal processing.
## Run with --headless --fixed-fps 60 --script tests/interaction_check.gd
var g: Main
var tested := 0
var issues := 0
var path := "user://.interactions_%d_%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	tested += 1
	if not ok:
		issues += 1
		print("FAILED ",label," @ ",g.section.landmark," / ",g.section.circuits)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func visit(id: int) -> void:
	g.controls.clear()
	g.enter(id-1,false)
	await frames(10)

func place(p: Player, x: float, floor_y := 0.0) -> void:
	p.recall_to(g.section.position+Vector3(x,floor_y+p.def.height_units()/2+0.012,Player.PLANE_Z))

func tap(action: String) -> void:
	g.controls.press(action,action)
	g.controls.release(action)

func item(kind: String, circuit := "") -> CityPiece:
	for part in g.section.pieces:
		if part.kind==kind and (circuit.is_empty() or part.circuit==circuit):
			return part
	return null

func wall_contacts() -> void:
	await visit(1)
	var p := g.roster.leader()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.6,4,1.6)
	wall.add_child(shape)
	g.add_child(wall)
	wall.position = g.section.position+Vector3(2.5,1.8,Player.PLANE_Z)
	for angle in [0,9,-9]:
		wall.rotation.z = deg_to_rad(angle)
		place(p,1.77,1.4)
		g.controls.press("walk","right")
		var hit := false
		var attached := false
		for frame in 17:
			await frames(1)
			for j in p.get_slide_collision_count():
				if p.get_slide_collision(j).get_collider()==wall:
					hit = true
					attached = attached or p._climbing
		verify(hit and attached==(angle==0),"wall contact "+str(angle)+" hit "+str(hit)+" cling "+str(attached))
		g.controls.clear()
	wall.queue_free()

func input_and_respawn() -> void:
	await visit(3)
	var yellow := g.players[0]
	var red := g.players[1]
	# Both events arrive between the same two ticks, as on high refresh displays.
	for key in [KEY_1,KEY_SPACE]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = true
		root.push_input(e,true)
	await frames(9)
	verify(red.is_active and red.position.y>0.8 and red.velocity.y>0,"same-frame selection and jump")
	verify(not yellow.is_active and yellow.is_on_floor(),"old leader does not consume jump")
	g.controls.clear()
	place(red,7.5)
	await frames(8)
	var stand := red.position
	verify(g.devices.footholds.has(red) and g.devices.respawn_for(red).distance_to(stand)<0.05,"safe touchdown recorded for active actor")
	verify(not g.devices.footholds.has(yellow),"inactive companion keeps personal checkpoint")
	# Falling below the city invokes regular death, tween and collision recovery.
	place(red,13.8,-6)
	await frames(30)
	verify(red.position.distance_to(stand)<0.08 and not red.dying and red.is_on_floor(),"return to last safe span")
	verify(g.section.mistakes==1 and g.echo_life>0 and red.collision_layer==2,"fall counted once and collisions restored")
	place(red,13.8,-6)
	place(yellow,7.5)
	await frames(28)
	verify(red.position.distance_to(stand)>1 and red.is_on_floor() and red.rider_of==null,"occupied checkpoint rejected")
	verify(yellow.position.distance_to(stand)<0.5,"uncontrolled companion stays in place")
	verify(red.position.x>stand.x-2.4 and red.position.x<stand.x,"occupied rest uses same floor behind it")
	red.die()
	g.recall()
	place(red,4.4)
	await frames(23)
	verify(not red.dying and red.opacity==1.0 and absf(red.position.x-g.section.position.x-4.4)<0.15,"old death tween cannot warp after recall")
	g.recall()
	await frames(8)
	verify(g.devices.footholds.is_empty(),"full recall clears local checkpoints")
	# A companion can move to the initial spawn before a first local checkpoint.
	place(red,yellow.spawn_pos.x-g.section.position.x)
	place(yellow,13.8,-6)
	await frames(35)
	verify(absf(red.position.x-yellow.spawn_pos.x)<0.05,"respawn does not displace companion on original spawn")
	verify(yellow.is_on_floor() and red.is_on_floor() and absf(yellow.position.x-red.position.x)>0.44,"occupied original spawn cannot merge actors")
	await visit(11)
	var purple := g.players[0]
	place(purple,7.9)
	await frames(8)
	verify(purple.hidden_body() and not g.devices.footholds.has(purple),"grey mist is not a safe checkpoint")
	await visit(12)
	purple = g.players[0]
	place(purple,8.15)
	await frames(12)
	verify(item("eye").timer>0 and not g.devices.footholds.has(purple),"no checkpoint inside patrol sweep")
	await frames(65)
	verify(g.section.mistakes==1 and purple.is_on_floor() and purple.position.distance_to(purple.spawn_pos)<0.1,"patrol death returns to safe ground")
	await visit(1)
	red = g.players[0]
	place(red,7.35)
	await frames(9)
	verify(not g.devices.footholds.has(red),"edge cannot become checkpoint")
	place(red,21.25,0.52)
	await frames(5)
	verify(not g.devices.footholds.has(red),"speed gate cannot become checkpoint")

func twin() -> void:
	await visit(5)
	var yellow := g.players[1]
	var blue := g.players[2]
	var bridge := item("lift","twin")
	var door := item("door","twin")
	place(yellow,4.4)
	await frames(10)
	verify(item("pad","twin").occupants!=0 and not bridge.enabled and door.enabled,"yellow alone cannot raise bridge")
	place(yellow,2.6)
	tap("slot2")
	tap("jump")
	await frames(70)
	verify(blue.gravity_dir<0 and blue.is_on_floor(),"blue flips onto ceiling")
	g.controls.press("walk","right")
	for i in 320:
		await frames(1)
		if blue.position.x>g.section.position.x+7.45:
			break
	g.controls.release("walk")
	await frames(8)
	verify(item("gravity","twin").occupants!=0 and not bridge.enabled and door.enabled,"blue alone cannot raise bridge")
	place(yellow,4.4)
	await frames(8)
	verify(g.section.opened("twin") and bridge.enabled and not door.enabled,"concurrent contact raises bridge")
	verify(not g.section.opened("A") and item("door","A").enabled,"red plate remains independent")
	place(yellow,2.6)
	await frames(10)
	verify(bridge.enabled and not door.enabled,"completed circuit remains active")

func outline() -> void:
	await visit(19)
	var white := g.players[0]
	var purple := g.players[1]
	var box := item("negative")
	place(white,14.1)
	place(purple,16.3)
	await frames(8)
	tap("skill")
	await frames(5)
	verify(not box.lit and purple.outlined==0 and not purple.hidden_body(),"solid purple cannot be framed")
	tap("slot3")
	tap("skill")
	await frames(6)
	verify(purple.hidden_body() and box.occupants!=0 and not box.lit,"invisible silhouette alone leaves light on")
	place(white,3)
	tap("slot4")
	tap("skill")
	await frames(5)
	verify(not box.lit and purple.outlined==0,"distant brush cannot tag purple")
	place(white,14.1)
	await frames(6)
	tap("skill")
	await frames(6)
	verify(purple.outlined>3.5 and box.lit and item("eye").lit,"chalk outlines hidden purple and shuts down patrol")
	verify(not item("door","portrait").enabled and item("door","B").enabled,"only portrait circuit opened")

func flame() -> void:
	await visit(28)
	var red := g.players[0]
	var orange := g.players[1]
	var line := item("cinder")
	place(red,8.5,2.3)
	await frames(4)
	verify(not line.enabled and not line.lit,"passive crossing cannot activate cinder")
	tap("skill")
	await frames(5)
	verify(line.enabled and line.timer>5.8 and not line.lit,"dash ignites temporary surface")
	place(red,9.1,0.84)
	await frames(6)
	verify(not line.lit and not g.section.opened("embers"),"red cannot latch orange foothold")
	place(red,5.4)
	await frames(375)
	verify(not line.enabled and line.timer==0 and not line.lit,"missed cinder expires")
	place(red,8.55,2.4)
	await frames(5)
	tap("skill")
	await frames(5)
	verify(line.enabled and not line.lit,"dash can rekindle")
	place(red,5.4)
	place(orange,9.25,0.84)
	tap("slot5")
	await frames(10)
	verify(orange.is_on_floor() and line.lit and g.section.opened("embers"),"orange catches cinder")
	place(orange,3.1)
	await frames(380)
	verify(line.enabled and line.lit and not item("door","embers").enabled,"latched cinder outlasts timer")
	g.recall()
	await frames(9)
	verify(not line.enabled and not line.lit,"recall clears cinder")

func finale() -> void:
	await visit(33)
	var yellow := g.players[0]
	var gate := item("door","A")
	place(yellow,17.9,3.16)
	await frames(216)
	verify(g.devices.lights==0 and gate.enabled,"out-of-order catch rejected")
	place(yellow,20.4)
	g.controls.press("walk","right")
	await frames(162)
	g.controls.release("walk")
	verify(g.index==32 and yellow.position.x<gate.global_position.x,"running straight into closed light gate cannot skip relay")
	place(yellow,6.5)
	await frames(402)
	verify(g.devices.lights==1 and gate.enabled,"one location never counts twice")
	place(yellow,12,1.62)
	await frames(210)
	verify(g.devices.lights==2 and not g.devices.caught and gate.enabled,"two lights insufficient")
	place(yellow,17.9,3.16)
	await frames(210)
	verify(g.devices.lights==3 and g.devices.caught and not gate.enabled,"third light releases gate")
	place(yellow,25.5)
	g.controls.press("walk","right")
	await frames(71)
	g.controls.clear()
	verify(g.chapter.active and g.chapter.stage==9 and not g.settings.finished(),"last story fold before finale")
	# The full three-pair route is exercised by chapter_traverse.
	if g.chapter.active: g.chapter.continue_street()
	await frames(10)
	verify(g.index==33 and not g.settings.finished(),"last strip entered without completing story")
	if g.index!=33:
		return
	var red := g.players[0]
	place(red,34.6)
	await frames(9)
	verify(not g.settings.finished() and g.overlay.screen=="play","end position alone cannot finish")
	var keys: Array[CityPiece] = []
	for piece in g.section.pieces:
		if piece.kind=="keys":
			keys.append(piece)
	place(red,keys.back().position.x+0.7,keys.back().position.y)
	await frames(9)
	verify(not keys.back().lit and not g.section.opened("A"),"out-of-order final key rejected")
	for i in keys.size():
		var key := keys[i]
		place(red,key.position.x+0.75,key.position.y)
		await frames(8)
		verify(key.lit and g.devices.sequence.get("A",0)==i+1,"key order "+str(i+1))
		verify(g.section.opened("A")== (i==5),"key threshold "+str(i+1))
	place(red,34.6)
	await frames(10)
	verify(g.settings.finished() and g.overlay.screen=="ending","six keys and paper edge complete story")
	g.to_title()

func gifts() -> void:
	var before := g.settings.checkpoint()
	g.expedition.launch(21706825)
	g.expedition.perks.assign([0,1,3,4,7])
	await visit(3)
	var yellow := g.players[0]
	var red := g.players[1]
	g.controls.press("hold","skill")
	await frames(34)
	g.controls.clear()
	verify(yellow.armed,"warmth reduces charge to half second")
	place(red,3.5)
	tap("slot0")
	await frames(10)
	verify(red.wind and red.leaps_left()==3,"air dash and extra jump armed")
	g.controls.press("hop","jump")
	await frames(9)
	g.controls.release("hop")
	verify(red.leaps_left()==2,"two remaining extra jumps in air")
	tap("skill")
	await frames(12)
	verify(not red.dash_ready and red.wind,"first dash retains wind")
	tap("skill")
	await frames(3)
	verify(not red.wind and red.dash>0,"second dash consumes wind")
	verify(g.abilities.brush()==6 and g.abilities.reach()==10,"perk distances")
	await visit(17)
	var trace := item("trace","A")
	# At 4.55 m the normal brush cannot reach this span.
	tap("skill")
	await frames(6)
	verify(trace.enabled and trace.timer>7.5,"extended reach and duration of drawn paper")
	g.expedition.perks.assign([2,5,6])
	await visit(12)
	place(g.players[0],8.15)
	await frames(55)
	verify(g.section.mistakes==0 and item("eye").timer>0.4,"borrowed time delays patrol")
	await frames(55)
	verify(g.section.mistakes==1,"patrol is delayed, not disabled")
	verify(g.devices.insight,"night vision enabled")
	var goal := item("mark")
	var earned := g.expedition.bonus
	place(g.players[0],goal.position.x-0.8,goal.position.y)
	await frames(7)
	verify(g.expedition.bonus-earned==5000 and g.expedition.seals.has(g.index),"magnet collects distant mark and credits time once")
	verify(not g.settings.cfg.has_section_key("marks",str(g.index)),"challenge pickups do not overwrite story")
	g.to_title()
	verify(g.abilities.brush()==4 and g.abilities.reach()==8 and g.settings.checkpoint()==before,"no run perks or checkpoints leak into story")

func universal_motion() -> void:
	await visit(1)
	var rail := item("speed")
	var origin := rail.position
	rail.position = Vector3(4.7,0,0)
	for id in 6:
		g.controls.clear()
		g.roster.assemble(PackedInt32Array([id]),g.section.position,false)
		var p := g.roster.leader()
		await frames(12)
		g.controls.stick.x = 1
		await frames(36)
		var run := p.velocity.x
		verify(p.sprinting and not p.speed_buffed and run>p.def.base_speed*3.0+0.3,"touch sprint "+str(id))
		await frames(26)
		print("TOUCH ",id," ",run," -> ",p.velocity.x)
		verify(p.speed_buffed and p.velocity.x>run+0.45,"wind stacks above sprint "+str(id))
		g.controls.clear()
		place(p,2)
		g.controls.press("run","right")
		g.controls.press("fast","sprint")
		await frames(36)
		verify(p.sprinting and is_equal_approx(run,p.velocity.x),"manual sprint "+str(id))
	rail.position = origin
	g.controls.clear()
	var cast := PackedInt32Array([0,1,2,3,4,5])
	g.roster.assemble(cast,g.section.position,false)
	g.roster.switch_to(5)
	g.roster.assemble(cast,g.section.position,true)
	verify(g.roster.leader().index==5 and g.roster.slots==cast and g.players[0].index==0,"retain lead without reordering the puzzle")
	var tile := CityPiece.new()
	tile.kind = "ice"
	tile.width = 5.6
	g.section.add_child(tile)
	g.section.pieces.append(tile)
	g.section.zones.append(tile)
	for p in g.players:
		place(p,0.65+p.index*0.82)
	await frames(18)
	for p in g.players:
		verify(p.skiing,"ice "+str(p.index))
	g.section.zones.erase(tile)
	tile.kind = "bellows"
	tile.occupants = 0
	await frames(3)
	for p in g.players:
		verify(not p.skiing and p.spring_jump and p.velocity.y>2,"shared bellows "+str(p.index))
	g.section.pieces.erase(tile)
	tile.queue_free()

func environment_edges() -> void:
	await visit(1)
	var p := g.roster.leader()
	var zone := CityPiece.new()
	zone.kind = "veil"
	zone.width = 3
	g.section.add_child(zone)
	g.section.zones.append(zone)
	zone.position.x = 2
	var margin: float = Mechanisms.EnvironmentRules.RULES.data.veil.exit_margin
	for y in [-3.0,6.5]:
		place(p,3,y)
		verify(Mechanisms.EnvironmentRules.zones_for(p,[zone],0),"full-height veil at "+str(y))
	place(p,5+p.def.size.x*0.005+maxf(0.01,margin/2))
	verify(not Mechanisms.EnvironmentRules.zones_for(p,[zone],0),"outside veil entry")
	if margin>0.02:
		verify(Mechanisms.EnvironmentRules.zones_for(p,[zone],margin),"veil exit hysteresis")
	place(p,3)
	await frames(2)
	verify(g.devices.veiled,"veil enters through normal step")
	g.section.zones.erase(zone)
	zone.queue_free()
	await frames(2)
	verify(not g.devices.veiled and not p.skiing and not p.forced_phase,"zone exit clears actor and scene")

func wind_rail() -> void:
	await visit(1)
	var rail := item("speed")
	var origin := rail.position
	rail.position=Vector3(4.7,0,0)
	for id in 6:
		g.controls.clear()
		g.roster.assemble(PackedInt32Array([id]),g.section.position,false)
		var actor := g.roster.leader()
		await frames(12)
		g.controls.press("run","right")
		await frames(45)
		var slow := actor.velocity.x
		verify(not actor.speed_buffed,"no premature boost")
		await frames(27)
		print("RAIL ",id," ",slow," -> ",actor.velocity.x)
		verify(actor.speed_buffed and actor.velocity.x>slow+0.5,"faster on rail "+str(id))
		g.controls.clear()
		place(actor,5.5)
		await frames(12)
		verify(actor.speed_buffed and absf(actor.velocity.x)<0.01,"rail respects neutral")
		place(actor,2)
		verify(not actor.speed_buffed,"clear after respawn")
	rail.position=origin
	await visit(1)
	var red := g.roster.leader()
	var e := InputEventKey.new()
	e.keycode=KEY_SHIFT
	e.physical_keycode=KEY_SHIFT
	e.pressed=true
	root.push_input(e,true)
	await frames(3)
	verify(red.sprinting and red.dash==0 and red.dash_ready,"Shift runs without spending dash")
	e.pressed=false
	root.push_input(e,true)
	e.keycode=KEY_F
	e.physical_keycode=KEY_F
	e.pressed=true
	root.push_input(e,true)
	await frames(3)
	verify(not red.sprinting and red.dash>0 and red.velocity.x>9.0,"F dashes without running")
	e.pressed=false
	root.push_input(e,true)
	await frames(14)
	verify(red.dash==0 and not red.sprinting,"release ends sprint")
	await frames(7)
	verify(absf(red.velocity.x)<1.2,"neutral catches the landing after a dash")
	await visit(1)
	red = g.roster.leader()
	red.facing = -1
	g.controls.axis = 1.0
	tap("skill")
	await frames(2)
	g.controls.axis = -1.0
	await frames(3)
	verify(red.velocity.x>9.0,"same tick input wins, direction locked for burst")
	await frames(17)
	verify(red.velocity.x<0.0,"reverse steering brakes during recovery")
	g.controls.axis = 0.0

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.play()
	await visit(1)
	for slot in [5,3,4,1,2,0]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_1+slot
		key.keycode = key.physical_keycode
		key.pressed = true
		root.push_input(key,true)
		await frames(2)
		key.pressed = false
		root.push_input(key,true)
		verify(g.roster.leader().index==0 and g.players.size()==1,"number cannot summon "+str(slot))
	await frames(20)
	verify(g.players.size()==1,"solo cast stays solo")
	await visit(4)
	tap("slot0")
	await frames(3)
	for mate in g.players:
		verify(mate.is_on_floor() and not mate.dying,"safe landings")
	tap("prev")
	await frames(3)
	verify(g.roster.leader().index==2,"backward wrap skips missing yellow")
	tap("next")
	await frames(3)
	verify(g.roster.leader().index==0,"forward wrap")
	await wall_contacts()
	await universal_motion()
	await environment_edges()
	await wind_rail()
	await input_and_respawn()
	await twin()
	await outline()
	await flame()
	await finale()
	await gifts()
	g.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp",".profile"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("INTERACTION CHECK ",tested," assertions, ",issues," failed")
	quit(1 if issues else 0)
