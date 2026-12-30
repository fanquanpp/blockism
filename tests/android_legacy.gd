extends Node
## Only installed into the isolated QA build by tools/acceptance_apk.py.
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/name")!="Blockism Acceptance 25": return
	process_mode = Node.PROCESS_MODE_ALWAYS
	while not get_tree().current_scene is Main: await get_tree().process_frame
	var g = get_tree().current_scene
	g.overlay.opening.finish()
	g.play()
	g.enter(2,false)
	for i in 30: await get_tree().process_frame
	var cfg: ConfigFile = g.settings.cfg
	cfg.set_value("marks","2",true)
	cfg.set_value("chapter1","read",2)
	cfg.set_value("cover","palette",1)
	g.settings.change("music",0.35)
	var ghost = g.expedition.ghost
	ghost.load_best(g.settings.path,22446688,false)
	ghost.samples = PackedByteArray([1,2,3,4])
	ghost.save_best(22446688,13900)
	g.to_title()
	print("QA LEGACY ",g.settings.flush()," street=",g.settings.checkpoint()," best=",ghost.best)
