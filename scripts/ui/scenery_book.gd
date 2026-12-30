extends "res://scripts/world/city_ink.gd"
## An independent camera over the same cached artwork used on the street.
const RECORDS := [0,2,9,16,23,30,33]
var time := 0.0
var shift := Vector2.ZERO
const PaperCity = preload('res://scripts/art/paper_city.gd')
var preview_hour := -1
var frozen := false
var clean := false

func remember() -> void:
	get_parent().guide.remember_sky(current_act,preview_hour,time,frozen)

func turn(step: int) -> void:
	var ui = get_parent()
	var pages := range(PrintArt.ACT.size())
	var act: int = pages[posmod(pages.find(ui.guide.page)+step,pages.size())]
	if step!=0: remember()
	ui.guide.pick(act)
	var state: Array = ui.guide.panoramas.get(act,[-1,0.0])
	preview_hour = state[0]
	time = state[1]
	frozen = ui.guide.sky_paused
	ui.guide.pending_save = 0.7
	if step==0 and sky and current_act not in pages:
		sky.hide()
	build_sky(RECORDS[act],0)
	dial.settings = ui.game.settings
	dial.sun_style = ui.collection.sky[1]
	dial.moon_style = ui.collection.sky[2]
	var sample: bool = ui.collection.preview>=0 and ui.collection.sample==act
	dial.preview = ui.collection.hour(sample) if sample or ui.collection.sky[0]!=0 else -1.0
	if preview_hour>=0: dial.preview = float(preview_hour)
	dial.next_read = 0
	dial.last_frame = -1
	_process(0)

func _process(dt: float) -> void:
	if not visible or not sky:
		return
	quiet = SettingsManager.reduced_motion
	if dt>0 and (frozen or quiet) and extent==get_viewport_rect().size/get_parent().scale:
		return
	if not frozen and not quiet:
		time += dt
	extent = get_viewport_rect().size/get_parent().scale
	position = Vector2(640,360)-extent/2
	shift = Vector2(4,0) if quiet else Vector2(4+6*sin(time*0.13),0.82*sin(time*0.21))
	move_sky(shift.x,shift.y,time,false)
	queue_redraw()

func _draw() -> void:
	if current_act<0:
		return
	if not quiet:
		Stock.wind(self,extent,sun_at,shift,time,accent,quality)
	Machines.panorama(self,current_act,shift.x,time,extent,0,depth_rise*40)

func daylight() -> void:
	get_parent().guide.pending_save = 0.7
	var current: float = dial.preview if dial.preview>=0 else get_parent().collection.hour(false)
	preview_hour = 0 if current>=6 and current<18 else 12
	dial.preview = float(preview_hour)
	dial.next_read = 0
	dial.last_frame = -1
	_process(0)

func controls(ui) -> void:
	if not clean:
		var size: Vector2 = ui.bounds.size/ui.scale
		var left := 640-minf(size.x*0.5-56,760)
		var right := 1280-left
		var y := 360+size.y*0.5-104
		var band := Rect2(left-90,y-16,right-left+180,140)
		ui.draw_rect(band,Color(DARK,0.91))
		preload("res://scripts/art/story_print.gd").grain(ui,band,0.075)
		ui.draw_line(band.position,Vector2(band.end.x,y-16),Color(PAPER,0.27),1.5)
		var tab := Vector2(right-834,y-16)
		ui.draw_colored_polygon([tab,tab+Vector2(-50,126),tab+Vector2(4,126)],Color(Color.BLACK,0.22))
		ui.draw_colored_polygon([tab,tab+Vector2(-28,126),tab+Vector2(-12,126)],Color(PAPER,0.08))
		Ink.text(ui,Vector2(left,y+7),"%02d   /   %02d"%[current_act+1,PrintArt.ACT.size()],15,Ink.MINT,true,145)
		Ink.text(ui,Vector2(left,y+52),PrintArt.ACT[current_act],26,PAPER,true,right-left-837)
		PaperCity.link(ui,Rect2(right-808,y,126,65),"上一幕","sky_prev")
		PaperCity.link(ui,Rect2(right-679,y,126,65),"下一幕","sky_next")
		PaperCity.link(ui,Rect2(right-550,y,137,65),"日夜预览","sky_light",Ink.GOLD,preview_hour>=0)
		if not quiet:
			PaperCity.link(ui,Rect2(right-408,y,138,65),"播放动效" if frozen else "暂停动效","sky_freeze",Ink.MINT,frozen)
		PaperCity.link(ui,Rect2(right-263,y,137,65),"隐藏界面","sky_clean")
		PaperCity.link(ui,Rect2(right-110,y,110,65),"返回","back",Ink.PAPER,true)
