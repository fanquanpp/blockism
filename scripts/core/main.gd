class_name Main
extends Node3D

const Chapters = preload("res://scripts/journey/chapters.json")
const SCORE := ["prologue","act1","act2","act3","act4","prologue","act1"]
static var order: Array[int] = []

static func itinerary() -> Array[int]:
	if order.is_empty():
		order.resize(Chapters.data.size())
		for i in order.size():
			order[int(Chapters.data[i].rank)] = i
	return order

static func following(n: int) -> int:
	return itinerary()[int(Chapters.data[n].rank)+1] if n!=33 else -1

func era() -> int:
	return int(Chapters.data[index].get("after",index+1))-1

static var I: Main
var expedition := preload("res://scripts/journey/expedition.gd").new()
var sound := preload("res://scripts/fx/paper_sound.gd").new()
var controls := PlayerInput.new()
var settings := SettingsManager.new()
var abilities := Abilities.new()
var devices := Mechanisms.new()
var index := 0
var section: CitySection
var running := false
var clock := 0.0
var city_time := 0.0
var still := 0.0
var caption := ""
var caption_time := 0.0
var echo := PackedVector3Array()
var trail := PackedVector3Array()
var echo_life := 0.0
var save_path := SettingsManager.PATH
var players: Array[Player]:
	get: return roster.players
@onready var roster: RosterController = $Roster
@onready var city: Node3D = $City
@onready var camera: Camera3D = $Camera
@onready var overlay = $Interface/Overlay
@onready var paper = $Print/CityInk
@onready var music: Ambience = $Ambience

func _enter_tree() -> void:
	I = self
	Ui.init_font()

func _ready() -> void:
	get_window().title = "方块主义   /   BLOCKISM"
	Sfx.init(self)
	add_child(sound)
	settings.restore(save_path)
	abilities.game = self
	devices.game = self
	overlay.connect_game(self)
	paper.game = self
	$Interface.add_child(expedition)
	expedition.setup(self)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _exit_tree() -> void:
	if I == self:
		I = null

func title_text() -> String:
	return Chapters.data[index].title

func toast(text: String) -> void:
	caption = text
	caption_time = 2.65

func play() -> void:
	running = true
	overlay.open("play")
	enter(settings.checkpoint(),false)
	Sfx.play("start", -6)

func to_title() -> void:
	running = false
	expedition.restore()
	abilities.reset()
	for p in players:
		p.queue_free()
	players.clear()
	music.set_motif("title")
	overlay.open("title")

func enter(n: int, seamless: bool) -> void:
	abilities.reset()
	devices.reset()
	clock = 0
	echo_life = 0
	trail.clear()
	echo.clear()
	index = n
	section = city.get_child(n)
	section.reset()
	section.mistakes = 0
	roster.assemble(section.cast,section.position,seamless)
	if not seamless:
		camera.position = Vector3(section.position.x + 5.6,2.15,16)
		camera.reset_physics_interpolation()
	still = 0
	if expedition.active:
		caption_time = 0
		music.set_motif(SCORE[PrintArt.act(n)])
		paper.refresh()
		return
	var key := str(n)
	if not settings.cfg.has_section_key("seen",key):
		settings.cfg.set_value("seen",key,true)
		if n != 32:
			toast(Chapters.data[n].caption)
	else:
		caption_time = 0
	settings.advance(n)
	music.set_motif(SCORE[PrintArt.act(n)])
	paper.refresh()

func recall() -> void:
	abilities.reset()
	devices.reset()
	section.reset()
	roster.assemble(section.cast, section.position,false)
	clock = 0
	controls.clear()
	echo_life = 0
	trail.clear()
	Sfx.play("recall")
	toast("同伴已归队")

func on_player_died(p: Player) -> void:
	if abilities.owner == p:
		abilities.unbind()
	if p.is_active:
		echo = trail.duplicate()
		trail.clear()
		echo_life = 3.0
		section.mistakes += 1
		if expedition.active:
			expedition.falls+=1
			expedition.bonus-=2000
			expedition.speed_chain=0
	for mate in players:
		if mate.rider_of == p:
			mate.rider_of = null

func _physics_process(dt: float) -> void:
	if not running:
		return
	if expedition.ready_time>0:
		controls.clear()
		return
	clock += dt
	city_time += dt
	caption_time -= dt
	echo_life -= dt
	if controls.take("recall"):
		recall()
		return
	for i in players.size():
		if controls.take("slot" + str(i)):
			roster.switch_to(i)
	if controls.take("next"):
		roster.rotate(1)
	elif controls.take("prev"):
		roster.rotate(-1)
	abilities.tick(dt)
	devices.step(dt)
	var p := roster.leader()
	if p.dying:
		return
	still = still+dt if absf(p.velocity.x)<0.05 and p.is_on_floor() else 0.0
	if p.position.x > section.position.x + section.length and p.phase:
		p.phase = false
		abilities.resolve_phase(p)
	if trail.size() >= 180:
		trail.remove_at(0)
	trail.append(p.position)
	var final_strip := index==33 or (expedition.active and expedition.cursor==expedition.route.size()-1)
	if p.position.x >= section.position.x + section.length + (-0.75 if final_strip else 1.45) and p.gravity_dir > 0 and p.is_on_floor() and not p.hidden_body():
		if expedition.active:
			expedition.advance()
		elif index == 33:
			if not section.opened("A"):
				return
			Sfx.play("complete",-6)
			settings.advance(Chapters.data.size())
			overlay.open("ending")
		else:
			enter(following(index),true)

func _process(dt: float) -> void:
	if not running:
		return
	var p := roster.leader()
	var pos := p.get_global_transform_interpolated().origin
	var lead := 0.0 if SettingsManager.reduced_motion else clampf(p.velocity.x*0.16,-1.05,1.3)
	var target := Vector3(maxf(section.position.x + 4.2,pos.x + 2.05 + lead), clampf(pos.y*0.40+1.59, 1.38, 3.60),16)
	var distance := absf(camera.position.x-target.x)
	var ease := 1.0 if distance> (4.0 if SettingsManager.reduced_motion else 10.0) else 1.0-exp(-dt*(11 if distance>5 else 7))
	camera.position = camera.position.lerp(target,ease)
	camera.size = maxf(10.65 if overlay.touch() else 10.2, 15.5 * get_viewport().get_visible_rect().size.aspect() ** -1)

func nearby() -> Array:
	if expedition.active:
		return expedition.neighbors()
	var rank := int(Chapters.data[index].rank)
	return itinerary().slice(maxi(0,rank-1),rank+2)
