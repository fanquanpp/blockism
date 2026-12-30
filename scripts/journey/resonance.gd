extends RefCounted
const BOOK = preload("res://data/resonance.json")
const Effects = preload("res://scripts/journey/run_effects.gd")
const FORMATS := ["mini","album"]
var active := false
var room: CitySection
var seed_code := 0
var opening := false
var compact := false
var last_gift := -1
var age := 0.0
var fresh_pick := false

static func sequence(code: int,short_run: bool) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = code>>1
	var sections: Array[int] = []
	for band in [[0,6],[6,6],[12,6],[18,3],[21,3]]:
		var first := rng.randi_range(0,band[1]-1)
		sections.append(first+band[0])
		sections.append((first+rng.randi_range(1,band[1]-1))%band[1]+band[0])
	var side := code&1
	if short_run: return [sections[0],sections[2],sections[6+side],sections[8]]
	# Both editions share the opening and binding. The second spread changes focus.
	return [sections[0],sections[2],sections[1] if side==0 else sections[3],sections[4],sections[1] if side==1 else sections[3],sections[6+side],sections[5],sections[8]]

func prepare(xp) -> void:
	seed_code = maxi(2,xp.random_code()&~1)
	compact = false

func enter(xp) -> void:
	var g: Main = xp.game
	g.session.submit(g,g.arrival,build.bind(g))

func build(g: Main) -> void:
	var xp := g.expedition
	if room:
		g.remove_child(room)
		room.queue_free()
	g.index = xp.route[xp.cursor]
	var data: Dictionary = BOOK.data[g.index]
	room = CitySection.new()
	room.length = data.length
	room.cast = PackedInt32Array(data.cast)
	room.landmark = data.title[Ui.Lang.language]
	room.hint = data.task[Ui.Lang.language]
	for spec in data.pieces:
		var item := CityPiece.new()
		item.kind = spec[0]
		item.position = Vector3(spec[1],spec[2],0)
		item.width = spec[3]
		item.height = spec[4]
		if spec.size()>5: item.circuit = spec[5]
		if spec.size()>6: item.pigment = spec[6]
		item.name = "part_%d"%room.get_child_count()
		room.add_child(item)
	g.add_child(room)
	g.window_ids = [g.index]
	g.controls.clear()
	g.reset_room(room)
	g.roster.assemble(room.cast,room.position,false)
	g.helpers.reset()
	g.follow.reset()
	g.camera.position = Vector3(5.6,2.15,16)
	g.camera.reset_physics_interpolation()
	g.paper.refresh()
	g.music.set_motif("relay")
	g.overlay.open("play")
	xp.begin_goal()
	xp.goal = int(data.goal)
	xp.furthest = -10
	xp.last_landing = -100
	xp.flow_label = 0
	age = 0
	g.toast(room.landmark)

func close(g: Main) -> void:
	if room:
		room.queue_free()
		room = null
		g.section = null
	g.index = g.settings.checkpoint()
	g.paper.current_act = -1
	active = false
	opening = false
	last_gift = -1
	fresh_pick = false

static func useful(link: int,route: Array,first: int) -> bool:
	for n in range(first,route.size()):
		var data: Dictionary = BOOK.data[route[n]]
		var cast := PackedInt32Array(data.cast)
		match link:
			Effects.Link.SPRING_TRAIL:
				if 0 in cast and cast.size()>1: return true
			Effects.Link.LONG_BRIDGE:
				if 5 in cast and 4 in cast: return true
			Effects.Link.LAUNCH:
				if 0 in cast and 1 in cast: return true
			Effects.Link.REVERSE:
				if 2 in cast: return true
			Effects.Link.FLOATING_INK:
				if 3 in cast and cast.size()>1: return true
			Effects.Link.DASH_RESET:
				if 0 in cast: return true
	return false

func draft(xp,initial := false) -> void:
	deal(xp,initial)
	xp.book.page(xp.game.overlay,"draft")
	xp.game.overlay.open("expedition")

# At least one pick should have a trigger in the very next room.
static func applies(id: int,stage_data: Dictionary,picked: Array) -> bool:
	var cast := PackedInt32Array(stage_data.cast)
	match id:
		Effects.Id.WIND,Effects.Id.DASH_TRAIL: return 0 in cast
		Effects.Id.CHARGE,Effects.Id.SHOCK: return 1 in cast and cast.size()>1
		Effects.Id.EXTRA_FLIP: return 2 in cast
		Effects.Id.INSIGHT: return 2 in cast and Effects.Id.EXTRA_FLIP in picked
		Effects.Id.PHASE_TRAIL: return 3 in cast and cast.size()>1
		Effects.Id.TETHER,Effects.Id.FIX_LINE: return 5 in cast and stage_data.pieces.any(func(p): return p[0]=="rope")
		Effects.Id.INK:
			return (4 in cast and stage_data.pieces.any(func(p): return p[0]=="trace")) or (3 in cast and Effects.Id.PHASE_TRAIL in picked) or (5 in cast and Effects.Id.FIX_LINE in picked)
		Effects.Id.BOUNCE_INK:
			return (0 in cast and Effects.Id.DASH_TRAIL in picked) or stage_data.pieces.any(func(p): return p[0]=="trace")
		Effects.Id.CIRCUIT: return stage_data.pieces.any(func(p): return p[0]=="door")
		Effects.Id.AIR_JUMP,Effects.Id.COYOTE,Effects.Id.RHYTHM: return cast.size()>1 or cast[0]!=2
		Effects.Id.MAGNET: return stage_data.pieces.any(func(p): return p[0]=="mark")
	return id in [Effects.Id.GUARD,Effects.Id.DOUBLE_STAMP]

func deal(xp,initial := false) -> void:
	opening = initial
	var from: int = 0 if opening else xp.cursor+1
	var rng := RandomNumberGenerator.new()
	rng.seed = xp.course*31+from
	var pool := []
	var immediate := []
	for id in Effects.GIFTS.size():
		if id in xp.perks: continue
		for n in range(from,xp.route.size()):
			if applies(id,BOOK.data[xp.route[n]],xp.perks):
				pool.append(id)
				if n==from: immediate.append(id)
				break
	xp.picks.clear()
	var linked := []
	for pair in Effects.PAIRS:
		if not useful(Effects.PAIRS.find(pair),xp.route,from): continue
		for side in 2:
			if pair[side] in xp.perks and pair[1-side] in pool and pair[1-side] not in linked:
				linked.append(pair[1-side])
	if linked:
		var id: int = linked[rng.randi_range(0,linked.size()-1)]
		pool.erase(id)
		xp.picks.append(id)
	else:
		var leads := []
		for pair in Effects.PAIRS:
			if pair[0] in pool and pair[1] not in xp.perks and useful(Effects.PAIRS.find(pair),xp.route,from+2): leads.append(pair[0])
		if leads:
			var lead: int = leads[rng.randi_range(0,leads.size()-1)]
			pool.erase(lead)
			xp.picks.append(lead)
	if immediate and (xp.picks.is_empty() or xp.picks[0] not in immediate):
		var now: int = immediate[rng.randi_range(0,immediate.size()-1)]
		xp.picks.append(now)
		pool.erase(now)
	while xp.picks.size()<3: xp.picks.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
