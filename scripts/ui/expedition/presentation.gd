extends RefCounted

static func update(ui) -> void:
	var model:=-1
	var turn:=0.0
	var seconds:float=ui.elapsed
	if ui.screen=="chapter" and ui.game.chapter.mode=="trail" and ui.game.chapter.trail.panel=="battle":
		var b=ui.game.chapter.trail.battle
		if b.page in ["camp","win","loss","help","refund","abandon"]:
			model=b.hero
			turn=b.turn
		elif b.page in ["fight","pause"] and b.arena.boss and b.arena.enemies:
			model=6+b.arena.zone
			seconds=b.arena.time
	if ui.fighting() and DisplayServer.get_name()!="headless":
		if not ui.miniature:
			ui.miniature=preload("res://scripts/ui/expedition_press.gd").new()
			ui.miniature.small=true
			ui.miniature.compact=ui.game.settings.option("quality")==0
			ui.add_child(ui.miniature)
		var actor=ui.game.chapter.trail.battle.arena
		var tilt:float=0.0 if SettingsManager.reduced_motion else (0.32 if actor.spring>0 else 0.14)*actor.face
		ui.miniature.pose(actor.hero,0,tilt-0.258)
	elif ui.miniature:
		ui.miniature.queue_free()
		ui.miniature=null
	if model>=0 and DisplayServer.get_name()!="headless":
		if not ui.relief:
			ui.relief=preload("res://scripts/ui/expedition_press.gd").new()
			ui.relief.compact=ui.game.settings.option("quality")==0
			ui.add_child(ui.relief)
		ui.relief.pose(model,0.0 if SettingsManager.reduced_motion else snappedf(seconds,1.0/30.0),turn)
	elif ui.relief:
		ui.relief.queue_free()
		ui.relief=null
