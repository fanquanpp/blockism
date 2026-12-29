extends SceneTree

const LAN = preload("res://scripts/journey/lan_protocol.gd")
const Schema = preload("res://scripts/journey/save_schema.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func check_refs(value) -> void:
	check(typeof(value)!=TYPE_OBJECT,"snapshot cannot retain objects")
	if value is Dictionary:
		for key in value:
			check_refs(key)
			check_refs(value[key])
	elif value is Array:
		for item in value: check_refs(item)

func run() -> void:
	var g: Main = load("res://scenes/Main.tscn").instantiate()
	var file := "user://.architecture_%d.cfg"%OS.get_process_id()
	g.save_path = file
	root.add_child(g)
	g.overlay.pause_on_blur = false
	g.play()
	g.roster.assemble(PackedInt32Array([0,1,2,3,4,5]),g.section.position,false)
	var t := MovementTuning.I
	var dt := 1.0/60
	for p in g.players:
		var cap := p.def.base_speed
		var old := t.base_accel*MovementCore.accel_factor(p)*dt
		var first := MovementCore.horizontal_step(Vector2.ZERO,p,Vector2.RIGHT,cap,true,dt)
		check(first>old and first<=cap*t.run_speed,"launch %d"%p.index)
		check(is_equal_approx(first,-MovementCore.horizontal_step(Vector2.ZERO,p,Vector2.LEFT,cap,true,dt)),"symmetry")
		check(is_equal_approx(old,MovementCore.horizontal_step(Vector2.ZERO,p,Vector2.RIGHT,cap,true,dt,true)),"jump")
		check(MovementCore.horizontal_step(Vector2.ZERO,p,Vector2.RIGHT*0.04,cap,true,dt)<=cap*t.run_speed*0.04+0.001,"analog")
		print("role ",p.index," px/s ",old," -> ",first)
	var p := g.players[0]
	g.devices.footholds[p] = p.position
	g.helpers.remember(true)
	var snapshot := g.helpers.checkpoint
	check(g.helpers.valid_snapshot(snapshot),"valid")
	check_refs(snapshot)
	for index in 7:
		var corrupt := snapshot.duplicate(true)
		match index:
			0: corrupt.devices.footholds[NodePath("role/0")] = Vector3.INF
			1: corrupt.devices.launch_times[NodePath("role/0")] = {0:1.0}
			2: corrupt.circuits["A"] = "open"
			3: corrupt.line = 1
			4: corrupt.skills.violet_path = [Vector3.INF]
			5: corrupt.bodies[NodePath("role/1")].rider_of = NodePath("role/1")
			6: corrupt.bodies[NodePath("role/0")].collision_mask = -1
		g.helpers.Snapshot.seal(corrupt)
		check(not g.helpers.valid_snapshot(corrupt),"invalid plan %d"%index)
		g.helpers.undo = corrupt
		g.helpers.restore()
		g.helpers.remember(true)
		check(snapshot.recursive_equal(g.helpers.checkpoint,32),"inert rejection %d"%index)
	var guarded := g.session.TransitionRequest.new(g.arrival,g.to_title,func(): return false)
	check(not g.session.execute(g,guarded) and g.running and not g.session.changing,"failed preparation")
	check(not g.session.execute(g,guarded),"consumed request")
	var codec := g.helpers.Snapshot.new()
	var nested = codec.refs([{"nested":[p,g.section.pieces[0]]}],false)
	check(nested[0].nested[0] is NodePath and nested[0].nested[1] is NodePath,"nested refs")
	var invalid := snapshot.duplicate(true)
	invalid.trails.append([Vector3.ZERO,-2.0,INF,7])
	g.helpers.Snapshot.seal(invalid)
	g.helpers.checkpoint = invalid
	var before := p.position
	g.helpers.restore(true)
	check(p.position==before and not g.session.changing and g.abilities.trails.is_empty(),"failed restore is inert")
	g.helpers.checkpoint = snapshot
	var broken := snapshot.duplicate(true)
	broken.bodies.erase(NodePath("role/0"))
	check(not g.helpers.valid_snapshot(broken),"missing body")
	p.die()
	g.helpers.restore(true)
	check(not p.dying and g.devices.footholds.has(p),"restore after death")
	g.helpers.remember(true)
	check(g.helpers.checkpoint.recursive_equal(snapshot,32),"snapshot roundtrip")
	g.helpers.partner = p
	check(g.helpers.partner==null,"seat exclusivity")
	var epoch := g.arrival
	g.enter(1,false)
	check(not g.session.submit(g,epoch,g.recall),"stale transition")
	check(not g.helpers.valid_snapshot(snapshot),"expired room")
	for id in 19:
		check(g.expedition.effects.grant(id) and not g.expedition.effects.grant(id),"unique effect")
		check(not g.expedition.has(id),"isolated run")
	var sample := CityPiece.new()
	for prop in sample.get_property_list():
		if prop.name=="kind":
			check(Array(prop.hint_string.split(","))==CityPiece.Catalog.KINDS,"catalog matches inspector")
	sample.free()
	var cfg := ConfigFile.new()
	cfg.set_value("story","next",1)
	cfg.set_value("resume","street",Main.STREET_IDS.data[0])
	cfg.set_value("chapter1","stage","broken")
	Schema.migrate(cfg)
	check(not cfg.has_section("resume") and not cfg.has_section_key("chapter1","stage"),"partial recovery")
	check(LAN.newer(0,65535,65535) and not LAN.newer(65535,0,65535),"wrap")
	var packet := g.duet.link.frame(4)
	packet.encode_float(8,-55)
	packet.encode_float(20,-54)
	check(LAN.positions(packet).size()==2,"peer state")
	check(LAN.decode_team(packet)!=null,"valid frame")
	packet.encode_s16(34,3100)
	check(LAN.decode_team(packet)==null,"reject impossible velocity")
	packet.encode_s16(34,0)
	packet[29] = 255
	check(LAN.decode_team(packet)==null,"reject invalid pad mask")
	packet[29] = 0
	packet.encode_float(24,NAN)
	check(LAN.positions(packet).is_empty(),"atomic rejection")
	g.to_title()
	g.free()
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(file+suffix): DirAccess.remove_absolute(file+suffix)
	print("ARCHITECTURE failures=",failures)
	quit(int(failures>0))
