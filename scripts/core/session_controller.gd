extends RefCounted
enum Type { NONE, JOURNEY, DUET, RELAY }
enum Life { HOME, RUNNING, PAUSED }
enum Place { STREET, SHAFT, PAGE }
enum Mode { HOME, STREET, SHAFT, CHAPTER, DUET, RELAY }
# The numeric index is only meaningful inside its current owner.
var room_key := ""
var journey: bool:
	get: return running and session_type==Type.JOURNEY
var street: bool:
	get: return journey and location==Place.STREET

func identify(g: Main) -> String:
	var xp := g.expedition
	if xp.workshop.live:
		return ("pair/" if g.duet.active else "skill/")+str(xp.workshop.row.id)
	if g.duet.active: return "duet/"+str(g.duet.Protocol.ROOMS.data[g.duet.index].id).trim_prefix("duet.")
	if xp.album.active: return "resonance/"+str(xp.album.BOOK.data[g.index].id)
	if location==Place.PAGE: return "chapter/"+str(g.chapter.ROOMS.data[g.chapter.stage].id)
	if location==Place.SHAFT: return "shaft/%d"%hub
	return ("relay/" if xp.active else "journey/")+str(Main.INDEX.data[Main.STREET_IDS.data[g.index]].id)

var session_type := Type.NONE
var lifecycle := Life.HOME
var location := Place.STREET
var pause_reason := ""
var hub := -1
var epoch := 0
var changing := false
var running: bool:
	get: return lifecycle!=Life.HOME

func start(kind := Type.JOURNEY) -> void:
	session_type = kind
	lifecycle = Life.RUNNING
	pause_reason = ""

func locate(place: Place, shaft := -1) -> void:
	assert((place==Place.SHAFT)==(shaft>=0))
	location = place
	hub = shaft

func leave_shaft() -> void:
	if location==Place.SHAFT: locate(Place.STREET)

func end_mode(kind: Type) -> void:
	if session_type==kind: session_type = Type.NONE

func begin_exit() -> void:
	lifecycle = Life.HOME

func home() -> void:
	room_key = ""
	session_type = Type.NONE
	location = Place.STREET
	hub = -1
	lifecycle = Life.HOME
	pause_reason = ""

func pause_for(tree: SceneTree, page: String) -> void:
	pause_reason = page if running and page!="play" else ""
	if running: lifecycle = Life.PAUSED if pause_reason else Life.RUNNING
	tree.paused = not pause_reason.is_empty()

func mode(_g: Main) -> Mode:
	if not running: return Mode.HOME
	if session_type==Type.DUET: return Mode.DUET
	if session_type==Type.RELAY: return Mode.RELAY
	if location==Place.PAGE: return Mode.CHAPTER
	return Mode.SHAFT if location==Place.SHAFT else Mode.STREET

# Commands are synchronous. A queued command carries its original epoch,
# so retries and stale callbacks cannot reset an already replaced room.
class TransitionRequest:
	var expected: int
	var command: Callable
	var prepare: Callable
	var consumed := false

	func _init(at: int, commit: Callable, stage := Callable()):
		expected = at
		command = commit
		prepare = stage

func submit(g: Main, expected: int, command: Callable, prepare := Callable()) -> bool:
	return execute(g,TransitionRequest.new(expected,command,prepare))

func execute(g: Main, request: TransitionRequest) -> bool:
	if request.consumed: return false
	request.consumed = true
	var command := request.command
	if changing or epoch!=request.expected or not command.is_valid(): return false
	changing = true
	if not request.prepare.is_null() and (not request.prepare.is_valid() or not request.prepare.call()):
		changing = false
		return false
	command.call()
	g.city.retain(g.nearby())
	changing = false
	if not g.section or g.players.is_empty() or not g.roster.leader():
		g.to_title()
		return false
	return true

func can_travel(g: Main) -> bool:
	return not changing and mode(g)==Mode.STREET

func can_use_port(g: Main) -> bool:
	return not changing and mode(g) in [Mode.STREET,Mode.SHAFT]

func allows(g: Main, target: String) -> bool:
	match target:
		"travel": return can_travel(g)
		"atlas","book","assist": return not g.duet.active
		"play","pause": return g.running
	return true

func invalidate(g: Main) -> void:
	epoch += 1
	g.overlay.wheel.cancel()
	g.overlay.held.clear()
	g.overlay.swipe_from.clear()
	g.overlay.widgets.clear()
	g.controls.taps.erase("passage")
	g.wells.cancel_request()
	g.helpers.second.clear()
	g.overlay.encounter.clear()

func reset_room(g: Main, room: CitySection) -> void:
	invalidate(g)
	room_key = identify(g)
	g.captions.clear()
	g.captions.factor = g.settings.option("reading")
	g.crossed_seam = false
	g.returning = false
	g.abilities.reset()
	g.devices.reset()
	g.clock = 0
	room.runtime = g
	g.section = room
	room.reset()
	room.mistakes = 0
	g.still = 0
