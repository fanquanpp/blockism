extends RefCounted
## Validate destinations before releasing controls. Preserve each page’s return origin.
signal interacted
var revealing_root := false
const ROOT_SECTIONS := ["studio","cabinet","home"]

# Default to an immediate cut. Settings, overlays and file pickers can share
# a screen with a hub without inheriting its entrance animation.
func major_transition(source: String, target: String, old_section: String, section: String, exiting: bool) -> bool:
	if source==target: return false
	if target=="title":
		return exiting or source in ["play","ending","book","chapter"] or (source=="expedition" and old_section in ROOT_SECTIONS)
	if source=="title":
		return target in ["book","chapter"] or (target=="expedition" and section in ROOT_SECTIONS)
	return source=="play" and target=="ending"

enum Context { MENU, WORLD, READING, SETTINGS, MODAL }
var context := Context.MENU
var stack: Array[String] = ["title"]

func track(next: String) -> void:
	if next in ["play","title","ending"]:
		stack.clear()
	var previous := stack.find(next)
	if previous>=0: stack.resize(previous+1)
	else: stack.append(next)
	match next:
		"play": context = Context.WORLD
		"book","gallery","chapter","assist","atlas","travel","help": context = Context.READING
		"settings","layout","pad_layout","credits": context = Context.SETTINGS
		"leave","pause","quick": context = Context.MODAL
		_: context = Context.MENU

func origin(fallback: String) -> String:
	return stack[-2] if stack.size()>1 else fallback

func enter(ui, next: String) -> void:
	if not ui.game.session.allows(ui.game,next): return
	if next=="gallery" and (ui.screen not in ["book","leave"] or ui.guide.tab!=3 or ui.guide.page<0 or ui.guide.page>=PrintArt.ACT.size()):
		return
	if ui.screen in ["book","gallery"] and next!=ui.screen:
		ui.save_reader()
	ui.guide.exhibition.release_drag()
	ui.pair_deck.clear()
	ui.game.helpers.second.clear()
	ui.game.helpers.report = false
	if ui.game.chapter.active and next in ["book","atlas"] and ui.screen in ["play","pause"]:
		ui.game.chapter.read_book()
		return
	ui.wheel.cancel()
	if next!="title":
		ui.opening.finish()
	ui.prefs.release(ui,true)
	if ui.screen in ["title","pause","settings","quick"]:
		ui.remembered[ui.screen] = ui.focus
	# Coming back from a sub-page retains its row. After resuming the run, a
	# fresh pause always offers Continue before any action that can reset it.
	if ui.screen=="play" and next!="play":
		ui.game.autosave.tick(ui.game,0,true)
		ui.game.settings.flush()
	if next=="pause" and ui.screen=="play":
		ui.remembered["pause"] = 0
	if next=="assist" and ui.screen!="leave": ui.assist_from = ui.screen
	if next=="help" and ui.screen!="leave":
		ui.help_from = ui.screen
	if next=="book" and ui.screen not in ["gallery","leave"]:
		ui.guide.index_open=false
		ui.guide.origin_page=FieldGuide.Origin.READER
		ui.collection.refresh(ui.game)
		ui.collection.action = 0
		ui.guide.command_index = 0
	if next=="book" and ui.screen not in ["leave","gallery","atlas","travel"]:
		ui.book_from = ui.screen
		if ui.screen=="play" and ui.game.wells.guide_key()!="":
			ui.game.settings.cfg.set_value("learned",ui.game.wells.guide_key(),true)
			ui.guide.route_page(ui.game.wells.guide_key())
		elif ui.screen=="play" and ui.encounter.focus:
			ui.guide.choose(1)
			ui.guide.pick(ui.encounter.page)
	if next=="title":
		ui.expedition.workshop.route_parent = ""
		ui.expedition.workshop.direct_files = false
		ui.expedition.book.lobby_action = ""
		ui.encounter.clear()
		ui.collection.refresh(ui.game)
		if ui.screen in ["play","pause","ending"] or ui.cover_act not in ui.collection.available:
			ui.turn_cover()
		else: ui.plate.queue_redraw()
	ui.controller.stop()
	var previous: String = ui.screen
	track(next)
	ui.screen = next
	if next!="book": ui.music_book.close()
	ui.collection.clip.hide()
	ui.plate.visible = next == "title"
	ui.gallery.visible = next=="gallery"
	if ui.gallery.visible:
		if previous!="leave": ui.gallery.clean = false
		ui.gallery.turn(0)
	ui.game.session.pause_for(ui.get_tree(),next)
	ui.focus = 0
	if ui.screen=="quick" and ui.remembered.has("quick"):
		ui.focus = clampi(ui.remembered["quick"],0,ui.quick.entries(ui.game).size()-1)
	elif ui.screen in ["title","settings","pause"]:
		ui.focus = clampi(ui.remembered.get(ui.screen,0),0,ui.actions().size()-1)
	ui.moved = 0
	ui.age = 0
	ui.pad_idle = 0
	ui.prefs.key_capture = ""
	ui.prefs.confirm = 0
	ui.prefs.repair_until = 0
	ui.prefs.repair_message = ""
	ui.swipe_from.clear()
	ui.hot = ""
	ui.deck.clear()
	ui.held.clear()
	ui.widgets.clear()
	ui.adjust()
	ui.queue_redraw()

func back(ui) -> void:
	if ui.screen=="book" and ui.guide.origin_page!=FieldGuide.Origin.READER:
		match ui.guide.origin_page:
			FieldGuide.Origin.ABILITY:
				ui.guide.index_kind=0
				ui.guide.open_item(ui,ui.guide.page-6)
			FieldGuide.Origin.MAP:
				ui.guide.exhibition.clean=false
				ui.guide.origin_page=FieldGuide.Origin.READER
				ui.open(ui.book_from)
			_: ui.guide.show_index(ui)
		return
	if ui.screen=="gallery" and ui.gallery.streets and not ui.gallery.clean and not ui.gallery.index_open:
		ui.gallery.show_index()
		return
	if ui.screen=="gallery" and ui.gallery.clean:
		ui.trigger("sky_clean")
		return
	if ui.screen=="book" and ui.guide.tab==5 and ui.guide.exhibition.clean:
		ui.trigger("art_clean")
		return
	if ui.screen=="quick":
		ui.open(ui.quick.source)
		return
	if ui.screen in ["assist","chapter"]:
		ui.game.chapter.back(ui)
		return
	if ui.prefs.key_capture:
		ui.prefs.capture(ui,KEY_ESCAPE)
		return
	match ui.screen:
		"leave":
			ui.open(ui.leave_from)
			if ui.screen=="title" and ui.actions()[ui.focus]=="exit":
				ui.focus = 0
		"travel","atlas": ui.travel.back(ui)
		"pause": ui.open("play")
		"play": ui.open("pause")
		"layout","pad_layout","credits": ui.open(origin("settings"))
		"expedition":
			if ui.expedition:
				ui.expedition.back(ui)
			else:
				ui.open("pause" if ui.game.running else "title")
		"book": ui.open(ui.book_from if ui.book_from in ["title","pause","play","atlas","travel","ending","quick","expedition"] else ("pause" if ui.game.running else "title"))
		"gallery": ui.open(origin("book"))
		"help": ui.open(origin(ui.help_from))
		"settings": ui.open(origin("pause" if ui.game.running else "title"))
		"ending": ui.ask_leave(false)
		"title": return
	Sfx.play("ui_back")
