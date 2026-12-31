extends "res://scripts/world/city_ink.gd"
## An independent camera over the same cached artwork used on the street.
const RECORDS := [0,2,9,16,23,30,33]
var time := 0.0
var shift := Vector2.ZERO
const PaperCity = preload('res://scripts/art/paper_city.gd')
var preview_hour := -1
var frozen := false
var clean := false

const Wells = preload("res://scripts/world/wells.gd")
const Names = preload("res://data/streets.json")
const Fold = preload("res://scripts/ui/fold_print.gd")
const PER_DISTRICT := 7
var streets := false
var index_open := false
var district := 0
var slot := 0
var on_list := false
var bookmark := -1
var thumbnails := {}

func record_at(page: int) -> int:
	var block := page/PER_DISTRICT
	return Main.itinerary()[block*6+(page%PER_DISTRICT)%6]

func location(page: int) -> String:
	if page%PER_DISTRICT==6: return Wells.NAMES[page/PER_DISTRICT]
	return String(Names.data[record_at(page)]).get_slice("_",1)

func remember() -> void:
	get_parent().guide.remember_sky(bookmark,preview_hour,time,frozen)

func show_index() -> void:
	var ui = get_parent()
	district = ui.guide.street_page/PER_DISTRICT
	slot = ui.guide.street_page%PER_DISTRICT
	on_list = false
	index_open = true
	ui.widgets.clear()
	ui.held.clear()
	ui.queue_redraw()

func select_index(action: String) -> void:
	var ui = get_parent()
	if action.begins_with("street_area_"):
		district = action.trim_prefix("street_area_").to_int()
		on_list = true
	elif action.begins_with("street_row_"):
		slot = action.trim_prefix("street_row_").to_int()
		remember()
		ui.guide.street_page = district*PER_DISTRICT+slot
		index_open = false
		turn(0)
	ui.widgets.clear()
	ui.held.clear()
	ui.queue_redraw()

func index_key(key: int) -> void:
	match key:
		KEY_UP,KEY_W,KEY_DOWN,KEY_S:
			var step := -1 if key in [KEY_UP,KEY_W] else 1
			if on_list: slot = posmod(slot+step,PER_DISTRICT)
			else: district = posmod(district+3*step,Wells.NAMES.size())
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
			if on_list: on_list = false
			else: district = posmod(district+(-1 if key in [KEY_LEFT,KEY_A] else 1),Wells.NAMES.size())
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
			select_index(("street_row_"+str(slot)) if on_list else ("street_area_"+str(district)))
	get_parent().queue_redraw()

func turn(step: int) -> void:
	var ui = get_parent()
	if index_open and step!=0:
		district = posmod(district+step,Wells.NAMES.size())
		on_list = false
		ui.queue_redraw()
		return
	if step!=0: remember()
	var record: int
	var well := false
	if streets:
		var page := posmod(int(ui.guide.street_page)+step,FieldGuide.street_count())
		ui.guide.street_page = page
		record = record_at(page)
		well = page%PER_DISTRICT==6
		# The first seven keys belong to the original act previews.
		bookmark = PrintArt.ACT.size()+(Names.data.size()+page/PER_DISTRICT if well else record)
		if index_open: show_index()
	else:
		bookmark = posmod(int(ui.guide.page)+step,PrintArt.ACT.size())
		ui.guide.pick(bookmark)
		record = RECORDS[bookmark]
	var act := PrintArt.act(record)
	var state: Array = ui.guide.panoramas.get(bookmark,[-1,0.0])
	preview_hour = state[0]
	time = state[1]
	frozen = ui.guide.sky_paused
	ui.guide.pending_save = 0.7
	build_sky(record,0,well,not streets and step!=0)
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
	if dt>0 and (index_open or frozen or quiet) and extent==get_viewport_rect().size/get_parent().scale:
		return
	if not index_open and not frozen and not quiet:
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
	if index_open:
		draw_index(ui)
		return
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
		var page: int = ui.guide.street_page if streets else current_act
		var count := FieldGuide.street_count() if streets else PrintArt.ACT.size()
		var title: String = location(page) if streets else PrintArt.ACT[current_act]
		if streets:
			PaperCity.link(ui,Rect2(left,360-size.y*0.5+40,186,64),"街景索引","street_index",Ink.GOLD)
		Ink.text(ui,Vector2(left,y+7),"%02d   /   %02d"%[page+1,count],15,Ink.MINT,true,145)
		Ink.text(ui,Vector2(left,y+52),title,26,PAPER,true,right-left-837)
		PaperCity.link(ui,Rect2(right-808,y,126,65),"上一页" if streets else "上一幕","sky_prev")
		PaperCity.link(ui,Rect2(right-679,y,126,65),"下一页" if streets else "下一幕","sky_next")
		PaperCity.link(ui,Rect2(right-550,y,137,65),"日夜预览","sky_light",Ink.GOLD,preview_hour>=0)
		if not quiet:
			PaperCity.link(ui,Rect2(right-408,y,138,65),"播放动效" if frozen else "暂停动效","sky_freeze",Ink.MINT,frozen)
		PaperCity.link(ui,Rect2(right-263,y,137,65),"隐藏界面","sky_clean")
		PaperCity.link(ui,Rect2(right-110,y,110,65),"返回","back",Ink.PAPER,true)

func draw_index(ui) -> void:
	var size: Vector2 = ui.bounds.size/ui.scale
	ui.draw_rect(Rect2(Vector2(640,360)-size/2,size),Color(DARK,0.94))
	var accent_ink := Color(PrintArt.TINT[PrintArt.act(record_at(district*PER_DISTRICT))])
	Ink.text(ui,Vector2(66,82),"街景索引",35,PAPER,true,368)
	Ink.text(ui,Vector2(343,80),"%d %s    /    %d %s"%[Wells.NAMES.size(),Ui.Lang.text("分区"),FieldGuide.street_count(),Ui.Lang.text("地点")],19,Ink.MUTED,true,488)
	PaperCity.link(ui,Rect2(1050,37,161,65),"返回","back",PAPER,true)
	Ink.text(ui,Vector2(68,143),"分区",20,Ink.MUTED,true,340)
	Ink.text(ui,Vector2(813,143),"地点",20,Ink.MUTED,true,136)
	Ink.text(ui,Vector2(957,143),Wells.NAMES[district],21,accent_ink,true,250)
	for i in Wells.NAMES.size():
		var box := Rect2(66+i%3*242,165+(i/3)*83,231,73)
		var id := "street_area_"+str(i)
		var tint := Color(PrintArt.TINT[PrintArt.act(record_at(i*PER_DISTRICT))])
		var active := i==district
		var color := DARK if active else PAPER
		Fold.leaf(ui,box,PAPER if active else DARK.lerp(tint,0.15 if ui.hot!=id else 0.32),tint,active)
		var at := box.position
		Ink.text(ui,at+Vector2(16,24),"%02d"%(i+1),15,DARK if active else tint,true,46)
		Ink.text(ui,at+Vector2(16,55),Wells.NAMES[i],21,color,true,122)
		if not thumbnails.has(i):
			thumbnails[i] = PrintArt.Districts.new().thumbnail(i,tint)
		var model = thumbnails[i]
		ui.draw_set_transform(at+Vector2(179,16))
		RenderingServer.canvas_item_add_triangle_array(ui.get_canvas_item(),model.indices,model.points,model.inks)
		ui.draw_set_transform(Vector2.ZERO)
		ui.register(box,id)
	for i in PER_DISTRICT:
		var page := district*PER_DISTRICT+i
		var box := Rect2(811,165+i*71,401,64)
		var id := "street_row_"+str(i)
		var active := on_list and slot==i
		var color := DARK if active else PAPER
		var tint := Color(PrintArt.TINT[PrintArt.act(record_at(page))])
		if active or ui.hot==id:
			Fold.leaf(ui,box,Ink.MINT if active else DARK.lerp(tint,0.23),tint,active)
		else:
			ui.draw_line(box.position,box.position+Vector2(400,0),Color(PAPER,0.21),1)
		Ink.text(ui,box.position+Vector2(10,40),"%03d"%(page+1),18,DARK if active else tint,true,48)
		Ink.text(ui,box.position+Vector2(70,40),location(page),21,color,true,208 if i==6 else 277)
		if i==6:
			Ink.center(ui,box.position+Vector2(317,32),"井道",16,DARK if active else tint,true,72)
		Ink.stamp(ui,"play" if page!=ui.guide.street_page else "mark",box.position+Vector2(371,32),22,color)
		ui.register(box,id)
