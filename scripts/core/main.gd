class_name Main
extends Node3D

const Chapters = preload("res://scripts/journey/chapters.json")
# Append only. Save IDs refer to this registry, not the order of scene children.
const STREET_IDS = preload("res://data/streets.json")
const INDEX = preload("res://data/room_index.json")
static var content_ids := {}

static func content_id(key: String) -> int:
	if content_ids.is_empty():
		for i in STREET_IDS.data.size(): content_ids[INDEX.data[STREET_IDS.data[i]].id] = i
	return content_ids.get(key,-1)

static func edge(id: int,direction: String) -> int:
	return content_id(INDEX.data[STREET_IDS.data[id]][direction])

func illustration(id: int) -> CitySection:
	return city.illustration(id,streets[id])

var streets: Array[CitySection] = []

func street(id: int) -> CitySection:
	if expedition.album.room and id==index: return expedition.album.room
	if expedition.workshop.instance and id==index: return expedition.workshop.instance
	return streets[id]

const SCORE := ["prologue","act1","act2","act3","act4","act5","act6"]
static var order: Array[int] = []

static func itinerary() -> Array[int]:
	if order.is_empty():
		order.resize(Chapters.data.size())
		for i in order.size():
			order[int(Chapters.data[i].rank)] = i
	return order

static func following(n: int) -> int:
	return edge(n,"east")

func era() -> int:
	if expedition.album.active: return 0
	return int(Chapters.data[index].get("after",index+1))-1

var well_art := preload("res://scripts/art/well_ink.gd").new()
var wells := preload("res://scripts/world/wells.gd").new()
var follow := preload("res://scripts/core/follow_camera.gd").new()
var expedition := preload("res://scripts/journey/expedition.gd").new()
var sound := preload("res://scripts/fx/paper_sound.gd").new()
var duet := preload("res://scripts/journey/duet.gd").new()
var helpers := preload("res://scripts/core/companions.gd").new()
var chapter := preload("res://scripts/journey/first_chapter.gd").new()
const Samples = preload("res://scripts/core/performance_samples.gd")
var samples: Samples
var pipeline := preload("res://scripts/core/physics_pipeline.gd").new()
var controls := PlayerInput.new()
var autosave := preload("res://scripts/core/journey_checkpoint.gd").new()
var settings := SettingsManager.new()
var journeys := preload("res://scripts/core/journey_slots.gd").new()
var abilities := Abilities.new()
var devices := Mechanisms.new()
var index := 0
var window_ids := []
var section: CitySection
var crossed_seam := false
var returning := false
var running: bool:
	get: return session.running
var clock := 0.0
var city_time := 0.0
var still := 0.0
const Track = preload("res://scripts/ui/caption_track.gd")
var captions := Track.new()
var session := preload("res://scripts/core/session_controller.gd").new()
var arrival: int:
	get: return session.epoch
var echo_life: float:
	get:
		var life := 0.0
		for p in players:
			life = maxf(life,p.run.remaining)
		return life
var save_path := SettingsManager.PATH
var players: Array[Player]:
	get: return roster.players
@onready var roster: RosterController = $Roster
@onready var city = $City
@onready var camera: Camera3D = $Camera
@onready var overlay = $Interface/Overlay
@onready var paper = $Print/CityInk
@onready var music: Ambience = $Ambience

func _enter_tree() -> void:
	if "--frame-stats" in OS.get_cmdline_user_args(): samples = Samples.new()
	Ui.init_font()

func _ready() -> void:
	if STREET_IDS.data.size()!=Chapters.data.size():
		push_error("Street registry and chapter table disagree")
		get_tree().quit(1)
		return
	var ranks := {}
	for entry in Chapters.data:
		var rank := int(entry.get("rank",-1))
		if rank<0 or rank>=Chapters.data.size() or ranks.has(rank):
			push_error("Invalid itinerary rank %d"%rank)
			get_tree().quit(1)
			return
		ranks[rank] = true
	for key in STREET_IDS.data:
		var room := city.get_node_or_null(NodePath(key)) as CitySection
		if not room or room in streets:
			push_error("Unknown or duplicate street: "+str(key))
			get_tree().quit(1)
			return
		streets.append(room)
	get_window().title = "方块主义   /   BLOCKISM"
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	Sfx.init(self)
	add_child(sound)
	settings.restore(save_path)
	duet.state = session
	helpers.game = self
	chapter.game = self
	abilities.game = self
	devices.game = self
	wells.game = self
	overlay.connect_game(self)
	paper.game = self
	$Interface.add_child(expedition)
	expedition.setup(self)
	journeys.setup(self)
	overlay.collection.refresh(self)
	overlay.turn_cover()
	Ui.use_language(settings.cfg.get_value("access","language",0))
	var folds := preload("res://scripts/ui/page_folds.gd").new()
	folds.name = "PageFolds"
	folds.game = self
	$Interface.add_child(folds)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _exit_tree() -> void:
	duet.link.close()
	overlay.wheel.cancel()
	settings.drain()

func title_text() -> String:
	return Chapters.data[index].title

func story_line(id: int) -> String:
	var room: CitySection = street(id)
	return room.narration if not room.narration.strip_edges().is_empty() else Chapters.data[id].caption

func toast(text: String) -> void:
	captions.factor = settings.option("reading")
	captions.post(text)

func play() -> void:
	if running: to_title()
	session.start()
	overlay.open("play")
	# Saves predating the junctions followed a single compulsory sequence.
	if not settings.cfg.has_section("wells"):
		settings.cfg.set_value("wells","legacy",Chapters.data.size()-1 if settings.finished() else int(Chapters.data[settings.checkpoint()].rank))
	var guest: bool = settings.cfg.get_value("wells","guest",false)==true
	var back: bool = settings.cfg.get_value("resume","back",false)==true
	var saved_street := int(settings.cfg.get_value("chapter1","street",-1))
	if saved_street==settings.checkpoint() and chapter.cross(saved_street,true): return
	enter(settings.checkpoint(),false,back,guest,true)
	wells.restore()
	if not wells.inside:
		autosave.restore(self)
	Sfx.play("start", -6)

func to_title() -> void:
	duet.close(self)
	chapter.dialogue.clear()
	if overlay.screen=="play":
		autosave.tick(self,0,true)
	settings.drain()
	session.invalidate(self)
	session.begin_exit()
	helpers.coop = false
	helpers.reset()
	chapter.stop()
	expedition.workshop.close(self)
	expedition.restore()
	wells.leave()
	abilities.reset()
	session.home()
	roster.clear_team()
	devices.reset()
	section = null
	window_ids.clear()
	city.retain([])
	paper.speed_ink.update(paper,players)
	overlay.open("title")

func previous_strip() -> int:
	var rank := int(Chapters.data[index].rank)
	return edge(index,"west") if not chapter.active and rank>0 and not expedition.active and not wells.inside else -1

func frontier() -> int:
	if not expedition.active and not chapter.active:
		for rank in range(itinerary().size()-1,int(Chapters.data[index].rank),-1):
			var id := order[rank]
			if settings.cfg.has_section_key("seen",str(id)):
				return id
	return index

func reset_room(room: CitySection) -> void:
	session.reset_room(self,room)

func enter(n: int, seamless: bool, backwards := false, via_well := false, restoring := false) -> void:
	if session.changing or n<0 or n>=streets.size() or n>=Chapters.data.size() or duet.active: return
	if expedition.album.active or expedition.workshop.live: return
	var window := [edge(n,"west"),n,edge(n,"east")]
	if expedition.active and n==expedition.route[expedition.cursor]: window = expedition.neighbors()
	window.erase(-1)
	session.submit(self,arrival,_enter_street.bind(n,seamless,backwards,via_well,restoring),_prepare_window.bind(window))

func _prepare_window(window: Array) -> bool:
	var started := Time.get_ticks_usec() if samples else 0
	var prepared: bool = city.prepare(self,window)
	if samples: samples.loads.append(Time.get_ticks_usec()-started)
	if not prepared: return false
	window_ids = window
	return true

func _enter_street(n: int,seamless: bool,backwards: bool,via_well: bool,restoring: bool) -> void:
	if chapter.active:
		chapter.stop()
		if settings.cfg.has_section_key("chapter1","street"): settings.cfg.erase_section_key("chapter1","street")
	wells.leave()
	session.locate(session.Place.STREET)
	index = n
	reset_room(street(n))
	crossed_seam = seamless and not expedition.active
	returning = backwards and not expedition.active
	if returning:
		section.open_return_path()
	roster.assemble(wells.street_team(via_well),section.position,seamless,section.length if returning else 0.0)
	helpers.reset()
	if not seamless:
		follow.reset()
		camera.position = Vector3(section.position.x + 5.6,2.15,16)
		camera.reset_physics_interpolation()
	if expedition.active:
		chapter.dialogue.clear()
		music.set_motif("relay")
		paper.refresh()
		return
	chapter.approach(n)
	if not restoring and settings.cfg.has_section_key("wells","at"):
		settings.cfg.erase_section_key("wells","at")
	if wells.guest>=0:
		settings.cfg.set_value("wells","guest",true)
	elif settings.cfg.has_section_key("wells","guest"):
		settings.cfg.erase_section_key("wells","guest")
	var key := str(n)
	if not settings.cfg.has_section_key("seen",key):
		settings.cfg.set_value("seen",key,true)
		if n != 32:
			captions.post(story_line(n),Track.Kind.STORY)
	else:
		captions.post(section.landmark,Track.Kind.PLACE)
		if backwards and not restoring and wells.guest<0 and Ui.Lang.language==0 and settings.claim_return_line(key):
			captions.post(overlay.teller.lines["return"][n],Track.Kind.STORY)
	if wells.guest>=0:
		toast(Geometries.get_def(wells.guest).name+"已同行   ·   寻找高处的天窗")
	if returning:
		toast("回到 " + section.landmark + "   ·   召回全队可回到入口")
	if not restoring:
		autosave.begin(self)
	settings.advance(n,true)
	music.set_motif(SCORE[PrintArt.act(n)])
	paper.refresh()

func recall() -> void:
	if expedition.workshop.live:
		expedition.workshop.start(self,expedition.workshop.selected)
		return
	if duet.active:
		if not duet.guest: duet.enter(self,duet.index)
		return
	overlay.wheel.cancel()
	if expedition.active:
		expedition.recalls += 1
	if chapter.active:
		controls.clear()
		chapter.build()
		return
	if wells.inside:
		enter(index,false)
		overlay.deck.clear()
		Sfx.play("recall")
		return
	crossed_seam = false
	returning = false
	follow.reset()
	abilities.reset()
	devices.reset()
	section.reset()
	roster.assemble(wells.street_team(wells.guest>=0),section.position,false)
	clock = 0
	if session.street:
		autosave.begin(self)
		settings.save_progress()
	controls.clear()
	Sfx.play("recall")
	session.invalidate(self)
	helpers.reset()
	overlay.encounter.clear()
	toast("同伴已归队")

func on_player_died(p: Player) -> void:
	if duet.active and not duet.guest and not duet.finished: duet.falls += 1
	if expedition.workshop.live: expedition.workshop.faults += 1
	helpers.note("fall%d"%p.index)
	if p==helpers.partner:
		helpers.second.clear()
	roster.release_links(p)
	if p.is_active:
		controls.taps.clear()
		controls.handoff()
		overlay.wheel.cancel()
		wells.cancel_request()
		p.run.freeze(p.def.color)
		section.mistakes += 1
		if expedition.active:
			expedition.falls+=1
			if not expedition.standard: expedition.bonus+=expedition.effects.adjust("fall",-2000)
			expedition.speed_chain=0

func _physics_process(dt: float) -> void:
	if not running:
		return
	if expedition.workshop.live and not expedition.workshop.settled: expedition.workshop.tick(self,expedition.GameTime.realtime(dt))
	if expedition.ready_time>0:
		controls.clear()
		return
	if duet.active and not duet.guest and not duet.finished: duet.seconds += expedition.GameTime.realtime(dt)
	clock += dt
	city_time += dt
	captions.tick(dt)
	if duet.guest: return
	var started := Time.get_ticks_usec() if samples else 0
	var epoch := arrival
	if not pipeline.prepare(self,dt): return
	if not roster.leader().dying:
		resolve_room(roster.leader(),dt)
	pipeline.integrate(self,dt,epoch)
	if samples: samples.ticks.append(Time.get_ticks_usec()-started)

func resolve_room(p: Player,dt: float) -> void:
	if helpers.available() and not chapter.active and not helpers.checkpoint and section.circuits.size()>0 and p.is_on_floor():
		helpers.remember(true)
	still = still+dt if absf(p.velocity.x)<0.05 and p.is_on_floor() else 0.0
	if chapter.active:
		if duet.active: duet.step(self,dt)
		else: chapter.step(dt)
		return
	if wells.update(p):
		return
	autosave.tick(self,dt)
	if wells.inside:
		return
	var local_x := p.position.x-section.position.x
	if local_x <= -0.95 and previous_strip()>=0 and controls.move_axis() < -0.1 and p.is_on_floor() and p.gravity_dir>0 and not p.hidden_body():
		var previous := previous_strip()
		# A junction can skip an unvisited puzzle. Enter it at the start,
		# without silently releasing locks meant only for cleared passages.
		var known := wells.reached(int(Chapters.data[previous].rank))
		enter(previous,known,known)
		if not known:
			overlay.deck.clear()
		return
	if (local_x > section.length or local_x < 0) and p.phase:
		p.phase = false
		abilities.resolve_phase(p)
	var final_strip := expedition.album.active or following(index)<0 or (expedition.active and expedition.cursor==expedition.route.size()-1)
	if p.position.x >= section.position.x + section.length + (-0.75 if final_strip else 1.45) and p.gravity_dir > 0 and p.is_on_floor() and not p.hidden_body():
		if expedition.active:
			expedition.advance()
		elif following(index)<0:
			if not section.opened("A"):
				return
			Sfx.play("complete",-6)
			settings.drain()
			returning = false
			autosave.begin(self)
			settings.advance(Chapters.data.size())
			overlay.open("ending")
		elif (returning and wells.reached(int(Chapters.data[following(index)].rank))) or not chapter.cross(index):
			enter(following(index),true)

func _process(dt: float) -> void:
	settings.poll_save()
	if not running:
		return
	follow.update(self,dt)

func nearby() -> Array:
	if wells.inside or chapter.active:
		return []
	if expedition.active and index==expedition.route[expedition.cursor]:
		return expedition.neighbors()
	return window_ids
