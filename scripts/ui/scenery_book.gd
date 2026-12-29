extends "res://scripts/world/city_ink.gd"
## An independent camera over the same cached artwork used on the street.
const RECORDS := [0,2,9,16,23,30,33]
var time := 0.0
var shift := Vector2.ZERO
var frozen := false
var clean := false

func turn(step: int) -> void:
	var ui = get_parent()
	var pages: Array[int] = ui.collection.available
	var act: int = pages[posmod(pages.find(ui.guide.page)+step,pages.size())]
	ui.guide.pick(act)
	if step==0 and sky and current_act not in pages:
		sky.hide()
	build_sky(RECORDS[act],0)
	dial.sun_style = ui.collection.sky[1]
	dial.moon_style = ui.collection.sky[2]
	dial.preview = -1.0 if ui.collection.preview<0 and ui.collection.sky[0]==0 else ui.collection.hour(true)
	dial.next_read = 0
	dial.last_frame = -1
	_process(0)

func _process(dt: float) -> void:
	if not visible or not sky:
		return
	quiet = SettingsManager.reduced_motion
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

func controls(ui) -> void:
	if not clean:
		ui.facet(Rect2(64,46,570,66),Color(DARK,0.90))
		Ink.center(ui,Vector2(130,79),"%02d / %02d"%[ui.collection.available.find(current_act)+1,ui.collection.available.size()],20,Ink.GOLD,true)
		Ink.text(ui,Vector2(198,87),PrintArt.ACT[current_act],24,PAPER,true,415)
		ui.chip(Rect2(1050,46,165,66),"返回","back")
		ui.chip(Rect2(64,598,215,64),"上一幕","sky_prev")
		ui.chip(Rect2(1001,598,215,64),"下一幕","sky_next")
		if not quiet:
			ui.chip(Rect2(382,598,224,64),"播放动效" if frozen else "暂停动效","sky_freeze")
		ui.chip(Rect2(500 if quiet else 618,598,280,64),"隐藏界面","sky_clean")
	ui.register(Rect2(-1500,-1000,4280,2720),"sky_clean")
