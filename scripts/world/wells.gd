extends RefCounted
## Physical junctions live outside City so story IDs, races and old saves stay stable.
const NAMES := ["印刷中井","倒影井","琴室塔","邮路塔","风琴塔","合奏井",
	"背光塔","影子井","墨河塔","白纸井","巡查塔","缺页井",
	"静水井","雾港塔","牵引井","星火塔","回音井","纸外塔"]
const INTRO := [0,6,10,32,54,76]
# Source, destination and required companion. Each district has one west passage.
const LINKS := [[0,1,1],[2,4,2],[3,7,3],[5,10,4],[6,13,5],[8,11,2],[9,12,1],[14,16,3],[15,17,4]]
const CLUES := ["","黄蓄力后，让红跳到黄头顶","蓝翻转到顶面，碰亮蓝色触点","紫隐没后，穿过墙上的暗记","白给虚线描边，再跳上白桥","橙靠近上方的结，系线开门"]
# Stable scene ID, upper gallery number, lower street ID, guest.
const WINDOWS := [[0,2,38,1],[34,2,72,2],[36,2,43,3],[37,3,80,4],
	[2,3,25,5],[40,1,79,2],[19,3,92,5],[22,3,96,5]]
const WINDOW := 10
const PITCH := 3.4
const WEST := 6
const NEXT := 7
const PREV := 8
const STREET := 9
const STREET_X := 2.85
const HEIGHT := 26.0

var game: Main
var hub: int:
	get: return game.session.hub if game else -1
var rooms := {}
var port := -1
var intent := -1
var intent_owner := -1
var intent_until := -1.0

func cancel_request() -> void:
	intent = -1
	intent_owner = -1
	intent_until = -1
	port = -1

func point(stop: int) -> Vector2:
	return window_at if stop==WINDOW else landing(district(),stop)

func request(stop := -1) -> void:
	if not game.session.can_use_port(game) or game.overlay.screen!="play": return
	var actor := game.roster.leader()
	if not actor or actor.dying: return
	intent = port if stop<0 else stop
	intent_owner = actor.index
	intent_until = game.city_time+0.24

var window := []
var window_at := Vector2.ZERO
var guest := -1
var selected := 0
var inside: bool:
	get: return hub>=0

func scenery() -> int:
	return floor_id(hub,0) if inside else game.index

func guide_key() -> String:
	if game.expedition.active:
		return ""
	match port:
		WINDOW: return "skylight"
		STREET: return "well"
		PREV,NEXT: return "shortcut"
		WEST: return "wing"
	if inside:
		return "wing" if game.roster.leader().position.x-game.section.position.x<14 else "well"
	return ""

func district() -> int:
	return hub if inside else int(Main.Chapters.data[game.index].rank)/6

func visited(n: int) -> bool:
	return game.settings.cfg.get_value("wells","visit_"+str(n),false)==true

func met(role: int) -> bool:
	return role==0 or reached(INTRO[role])

func link(n: int) -> Array:
	for route in LINKS:
		if n==route[0] or n==route[1]:
			return route
	return []

func connected(key: String) -> bool:
	return game.settings.cfg.get_value("passages",key,false)==true

func open_link(key: String) -> void:
	game.settings.cfg.set_value("passages",key,true)
	game.settings.save_progress()

func wing_key(n: int) -> String:
	return "wing_"+str(link(n)[0])

func latch(n: int) -> String:
	return "latch_"+str(n)

func floor_id(n: int, level: int) -> int:
	return Main.itinerary()[n*6+level]

func floor_name(n: int, level: int) -> String:
	var room: CitySection = game.street(floor_id(n,level))
	return room.landmark

func reached(rank: int) -> bool:
	var legacy = game.settings.cfg.get_value("wells","legacy",-1)
	return game.settings.cfg.has_section_key("seen",str(Main.itinerary()[rank])) or (legacy is int and legacy>=rank and legacy<Main.itinerary().size())

func barred(rank: int) -> bool:
	# Always meet new companions on their story route. Keep the finale in sequence.
	for threshold in [6,10,32,54,76,106,107]:
		if rank>=threshold and not reached(threshold):
			return true
	return false

func available(n: int, stop: int) -> bool:
	if stop<6:
		return not barred(n*6+stop)
	if stop==PREV:
		return n>0
	if stop==NEXT:
		return n<NAMES.size()-1 and connected(latch(n))
	return connected(wing_key(n))

func landing(n: int, stop: int) -> Vector2:
	match stop:
		STREET: return Vector2(STREET_X,0)
		WEST: return Vector2(2.1,0)
		NEXT: return Vector2(28,2*PITCH)
		PREV: return Vector2(28,4*PITCH)
	var left_floors: int = [0b010101,0b110010,0b001101][n%3]
	var side := -1 if left_floors & (1<<stop) else 1
	return Vector2(20+side*(3.0+0.45*(n%3)),stop*PITCH)

func piece(room: CitySection, kind: String, x: float, y: float, w: float, h: float, circuit := "", role := -1, rise := 0.0) -> void:
	var k := CityPiece.new()
	k.kind = kind
	k.position = Vector3(x,y,0)
	k.width = w
	k.height = h
	k.circuit = circuit
	k.pigment = role
	k.travel.y = rise
	room.add_child(k)

func build(n: int) -> CitySection:
	var room := CitySection.new()
	room.name = "Well"+str(n)
	room.landmark = NAMES[n]
	room.position.x = -100.0-60*n
	room.upper_limit = HEIGHT
	room.length = 32
	piece(room,"floor",0,0,32,0.62)
	for edge in [-0.4,32.0]:
		piece(room,"floor",edge,HEIGHT,0.4,HEIGHT)
	for level in 6:
		var at := landing(n,level)
		if level>0:
			var left := minf(at.x-1.8,19.25)
			var right := maxf(at.x+1.8,20.75)
			if level in [2,4]:
				right = 30.0
			piece(room,"thin",left,at.y,right-left,0.16)
		if level<5:
			# The central stair is reachable by a single full jump. Its open
			# sides let players drop past several landings on the way down.
			var offset := sin((level+n)*1.7)*0.8
			piece(room,"thin",18.55+offset,at.y+PITCH/2,2.9,0.15)
	# Three alternative ascent patterns on the outer wall. The express lane
	# never overlaps the transfer gates or the central practice stair.
	match n%3:
		0:
			piece(room,"bellows",27.2,0,1.6,0.2,"",-1,7.7)
			piece(room,"bellows",25.15,2*PITCH,1.45,0.2,"",-1,7.7)
		1:
			for j in 2:
				piece(room,"mover",29.8,0.35+2*j*PITCH,1.95,0.28,"",-1,5.88)
		2:
			for j in [1,3]:
				piece(room,"timed",26.2,PITCH*j,3.3,0.22)
	var route := link(n)
	var role: int = route[2]
	var key := "gift" if role==1 else "west"
	piece(room,"door",4.4,HEIGHT,0.36,HEIGHT,key)
	if route[0]==n:
		match role:
			1: piece(room,"thin",7.1,4.9,4.2,0.16)
			2:
				piece(room,"floor",5,5.9,9,0.5)
				piece(room,"gravity",8,4.15,3.1,1.3,key,2)
			3:
				piece(room,"wall",8.5,8,0.42,8,key)
				piece(room,"ghost",7.9,0,1.65,1.75,key,3)
			4: piece(room,"trace",6.1,1.3,4.3,0.2,key,4)
			5: piece(room,"knot",6.9,2.7,0.7,0.5,key,5)
	game.add_child(room)
	rooms[n] = room
	return room

func find_window(id: int) -> Array:
	for row in WINDOWS:
		if id==row[0] or id==row[2]:
			return row
	return []

func window_key(row: Array) -> String:
	return "roof_"+str(row[0])

func street_team(via_well: bool) -> PackedInt32Array:
	var team := game.section.cast.duplicate()
	if game.expedition.active:
		return team
	window = find_window(game.index)
	if window.is_empty():
		return team
	if game.index==window[0]:
		var ledge: CityPiece = game.section.get_node("gallery_"+str(window[1]))
		window_at = Vector2(ledge.position.x+ledge.width/2,ledge.position.y)
		var role: int = window[3]
		if via_well and met(role) and role not in team:
			team.append(role)
			guest = role
	else:
		window_at = Vector2(5.05,0)
	return team

func window_ready() -> bool:
	return connected(window_key(window)) or (game.index==window[0] and game.roster.member(window[3])!=null and not barred(Main.Chapters.data[window[2]].rank))

func other_end(row: Array, id: int) -> int:
	return row[2] if id==row[0] else row[0]

func cross_window() -> void:
	var id := other_end(window,game.index)
	if not connected(window_key(window)):
		open_link(window_key(window))
	game.enter(id,false)
	var p := game.roster.leader()
	var spot := game.section.position+Vector3(window_at.x,window_at.y+p.def.height_units()/2+0.018,Player.PLANE_Z)
	p.recall_to(spot)
	game.overlay.deck.clear()
	game.follow.reset()
	game.toast("天窗   ·   "+game.section.landmark)
	Sfx.play("arrive",-6)

func leave() -> void:
	window = []
	guest = -1
	game.session.hub = -1
	if game.session.location==game.session.Place.SHAFT: game.session.location = game.session.Place.STREET
	cancel_request()

func restore() -> void:
	var place = game.settings.cfg.get_value("wells","at",false)
	if place is Vector2i and place.x>=0 and place.x<NAMES.size() and place.y>=0 and place.y<=PREV and visited(place.x):
		arrive(place.x,place.y)

func arrive(n: int, stop: int) -> void:
	if n<0 or n>=NAMES.size() or stop<0 or stop>PREV or game.session.changing: return
	game.session.submit(game,game.arrival,_arrive.bind(n,stop))

func _arrive(n: int,stop: int) -> void:
	var room: CitySection = rooms[n] if rooms.has(n) else build(n)
	var route := link(n)
	var role: int = route[2]
	leave()
	game.session.hub = n
	game.session.location = game.session.Place.SHAFT
	game.reset_room(room)
	for id in rooms.keys():
		if id!=n:
			rooms[id].queue_free()
			rooms.erase(id)
	var team := PackedInt32Array([0])
	if route[0]==n and met(role):
		team.append(role)
	room.cast = team
	room.hint = "两侧可以跳下，沿中间的薄台向上跳"
	if connected(wing_key(n)):
		for k in room.pieces:
			if k.circuit:
				room.circuits[k.circuit] = true
				k.lit = true
				if k.kind in ["door","wall"]:
					k.set_solid(false)
				elif k.kind=="trace":
					k.set_solid(true)
	if stop==WEST and not connected(wing_key(n)):
		stop = 0
	var start := landing(n,stop)
	game.roster.assemble(team,room.position,false)
	game.helpers.reset()
	for p in game.players:
		var spot := start if p.index==0 else Vector2(12.2,0)
		p.spawn_pos = room.position+Vector3(spot.x,spot.y+p.def.height_units()/2+0.018,Player.PLANE_Z)
		p.recall_to(p.spawn_pos)
	game.overlay.deck.clear()
	game.follow.reset()
	game.camera.position = room.position+Vector3(start.x,start.y+1.5,16)
	game.camera.reset_physics_interpolation()
	game.autosave.begin(game)
	game.settings.cfg.set_value("wells","visit_"+str(n),true)
	game.settings.cfg.set_value("wells","at",Vector2i(n,stop))
	game.settings.save_progress()
	game.toast(room.landmark+"   ·   中间向上，两侧向下")
	game.music.set_motif(Main.SCORE[PrintArt.act(scenery())])
	game.paper.refresh()
	Sfx.play("arrive",-6)

func update(p: Player) -> bool:
	port = -1
	var use := game.controls.take("passage")
	if intent_owner!=p.index or game.city_time>intent_until: intent_owner = -1
	if game.expedition.active:
		return false
	if inside:
		var route := link(hub)
		if hub==route[0] and not connected(wing_key(hub)) and met(route[2]) and game.section.opened("gift" if route[2]==1 else "west"):
			open_link(wing_key(hub))
			game.toast("侧门已打开   ·   "+NAMES[route[1]])
	if not p.is_on_floor() or p.gravity_dir<0 or p.hidden_body() or p.locked() or p.rider_of:
		return false
	var delta := p.position-game.section.position
	var foot := Vector2(delta.x,delta.y-p.def.height_units()/2)
	# Select the nearest landing at this height. A captured touch can never
	# turn into a different exit when two enlarged entry areas overlap.
	var nearest := 1.65 if inside else 1.52
	for i in range(0 if inside else STREET,9 if inside else (WINDOW if window.is_empty() else WINDOW+1)):
		if (i==NEXT and hub==NAMES.size()-1) or (i==PREV and hub==0): continue
		var d := foot-point(i)
		if absf(d.y)<=0.18 and absf(d.x)<nearest:
			nearest = absf(d.x)
			port = i
	if intent_owner>=0 and port>=0 and (intent<0 or intent==port):
		use = true
		intent_owner = -1
	if not use or port<0:
		return false
	if port==WINDOW:
		if not window_ready():
			game.toast(block_reason(district(),WINDOW))
			return false
		cross_window()
	elif port==STREET:
		arrive(district(),int(Main.Chapters.data[game.index].rank)%6)
	elif not available(hub,port):
		game.toast(block_reason(hub,port))
		return false
	elif port<6:
		game.enter(floor_id(hub,port),false,false,true)
		game.overlay.deck.clear()
		Sfx.play("arrive",-6)
	elif port==WEST:
		var route := link(hub)
		arrive(route[1] if hub==route[0] else route[0],WEST)
	elif port==PREV:
		var fresh := not connected(latch(hub-1))
		open_link(latch(hub-1))
		arrive(hub-1,NEXT)
		if fresh:
			game.toast("近路已从这一侧打开   ·   双向通行")
	else:
		arrive(hub+1,PREV)
	return true

func block_reason(n: int, stop: int) -> String:
	if stop==WINDOW:
		if game.index!=window[0]:
			var source: CitySection = game.street(window[0])
			return "从"+source.landmark+"上方打开"
		var who := Geometries.get_def(window[3]).name
		if not met(window[3]):
			return "先与"+who+"相遇，再从井道回来"
		if game.roster.member(window[3])==null:
			return "从井道带"+who+"回到这里"
		return "沿主路前进，先与新同伴相遇"
	if stop<6:
		for role in range(1,6):
			if not met(role) and 6*n+stop>=INTRO[role]:
				return "先走过"+floor_name((INTRO[role]-1)/6,(INTRO[role]-1)%6)+"，与"+Geometries.get_def(role).name+"相遇"
		return "沿主路前进，完成终章"
	if stop==NEXT:
		return "从"+NAMES[n+1]+"的 5 层打开"
	var route := link(n)
	if n!=route[0]:
		return "从"+NAMES[route[0]]+"的侧门打开"
	return CLUES[route[2]] if met(route[2]) else "先与"+Geometries.get_def(route[2]).name+"相遇，再回到这里"

func label(n: int, stop: int) -> String:
	if stop==WINDOW:
		var target: CitySection = game.street(other_end(window,game.index))
		return "天窗  ·  "+target.landmark
	if stop==STREET:
		return "下井  ·  "+NAMES[n]+"  ·  "+str(int(Main.Chapters.data[game.index].rank)%6+1)+" 层"
	if stop<6:
		return "%d  ·  %s"%[stop+1,floor_name(n,stop)]
	if stop==WEST:
		var route := link(n)
		return "侧门  ·  "+NAMES[route[1] if n==route[0] else route[0]]
	return ("开通  ·  " if stop==PREV and not connected(latch(n-1)) else "近路  ·  ")+NAMES[n+1 if stop==NEXT else n-1]
