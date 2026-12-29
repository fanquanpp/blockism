extends RefCounted
## Derived from the live owners so transitional subrooms (duet uses chapter
## geometry, wells use a campaign save) cannot claim two modes at once.
enum Mode { HOME, STREET, SHAFT, CHAPTER, DUET, RELAY }
var epoch := 0
var changing := false

func mode(g: Main) -> Mode:
	if not g.running: return Mode.HOME
	if g.duet.active: return Mode.DUET
	if g.expedition.active: return Mode.RELAY
	if g.chapter.active: return Mode.CHAPTER
	return Mode.SHAFT if g.wells.inside else Mode.STREET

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
	changing = true
	invalidate(g)
	g.captions.clear()
	g.captions.factor = g.settings.option("reading")
	g.crossed_seam = false
	g.returning = false
	g.abilities.reset()
	g.devices.reset()
	g.clock = 0
	g.section = room
	room.reset()
	room.mistakes = 0
	g.still = 0
	changing = false
