extends RefCounted
## Store a location relative to an authored floor, never a physics snapshot.
var cooldown := 0.0

func begin(g: Main) -> void:
	if not g.session.street: return
	cooldown = 0.25
	var cfg := g.settings.cfg
	if cfg.has_section("resume"):
		cfg.erase_section("resume")
	if g.returning:
		cfg.set_value("resume","street",Main.STREET_IDS.data[g.index])
		cfg.set_value("resume","back",true)

func stable(g: Main, p: Player, slab: CityPiece, pos: Vector3) -> bool:
	if slab.kind not in ["floor","thin"] or not slab.enabled:
		return false
	var local := pos-g.section.position
	var d := pos-slab.global_position
	if local.x<0.5 or local.x>g.section.length-0.5 or minf(d.x,slab.width-d.x)<0.62:
		return false
	if absf(d.y-p.def.height_units()*0.5)>0.055:
		return false
	return g.devices.safe_for(p,pos,true)

func latched(room: CitySection) -> PackedStringArray:
	var ids := PackedStringArray()
	for item in room.pieces:
		if item.circuit and room.opened(item.circuit) and item.circuit not in ids:
			ids.append(item.circuit)
	for item: CityPiece in room.by_kind.get("relay",[]):
		if item.circuit in ids:
			ids.remove_at(ids.find(item.circuit))
	return ids

func tick(g: Main, dt: float, force := false) -> void:
	if not g.session.journey or g.chapter.active or g.index!=g.settings.checkpoint() or g.players.is_empty():
		return
	cooldown -= dt
	if cooldown>0 and not force:
		return
	cooldown = 0.25
	var cfg := g.settings.cfg
	var p := g.roster.leader()
	if g.wells.inside:
		var port := g.wells.port
		if port>=0 and port<=g.wells.PREV and p.is_on_floor() and not p.dying and p.index==0:
			var stop := Vector2i(g.wells.hub,port)
			if cfg.get_value("wells","at",stop)!=stop:
				cfg.set_value("wells","at",stop)
				g.settings.save_progress()
		return
	var changed := false
	if not g.returning:
		var seals := latched(g.section)
		if cfg.get_value("resume","seals",PackedStringArray())!=seals:
			cfg.set_value("resume","seals",seals)
			changed = true
	if (p.is_on_floor() and not p.dying and not p.rider_of and p.gravity_dir>0
			and not p.hidden_body() and not p.locked() and not p.settling
			and p.dash<=0 and p.rush_time<=0):
		for slab in g.section.landings:
			if stable(g,p,slab,p.position):
				var spot := p.position.x-slab.global_position.x
				var old = cfg.get_value("resume","offset",-99.0)
				if (cfg.get_value("resume","floor","")!=str(slab.name)
						or cfg.get_value("resume","role",-1)!=p.index
						or not old is float or absf(spot-old)>(0.05 if force else 3.0)):
					cfg.set_value("resume","floor",str(slab.name))
					cfg.set_value("resume","offset",spot)
					cfg.set_value("resume","role",p.index)
					changed = true
				break
	if changed:
		cfg.set_value("resume","street",Main.STREET_IDS.data[g.index])
		g.settings.save_progress()
		cooldown = 0.85

func restore(g: Main) -> void:
	if not g.session.street: return
	var cfg := g.settings.cfg
	var key: String = Main.STREET_IDS.data[g.index]
	if cfg.get_value("resume","street",key)!=key: return
	var seals = cfg.get_value("resume","seals",PackedStringArray())
	if seals is PackedStringArray and not g.returning:
		for item in g.section.pieces:
			if item.kind=="relay" and item.circuit in seals:
				seals.remove_at(seals.find(item.circuit))
		for item in g.section.pieces:
			if item.circuit in seals:
				g.section.seal(item.circuit,true)
				if item.kind=="catch":
					g.devices.lights = 3
					g.devices.caught = true
				if item.kind=="keys":
					g.devices.sequence[item.circuit] = maxi(item.order,g.devices.sequence.get(item.circuit,0))
	var role = cfg.get_value("resume","role",-1)
	var offset = cfg.get_value("resume","offset",-1.0)
	if not role is int or not offset is float or not is_finite(offset):
		return
	var p := g.roster.member(role)
	if not p:
		return
	var floor_id = cfg.get_value("resume","floor","")
	for slab in g.section.landings:
		if str(slab.name)!=floor_id:
			continue
		var at := slab.global_position+Vector3(offset,p.def.height_units()*0.5+0.018,Player.PLANE_Z)
		if stable(g,p,slab,at):
			g.roster.assign_leader(role)
			p.recall_to(at)
			g.devices.footholds[p] = at
			g.follow.reset()
		return
