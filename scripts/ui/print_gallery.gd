extends "res://scripts/ui/print_memory.gd"
## A viewing copy of the city plates. Browsing never writes discovery flags.
const City = preload("res://scripts/art/paper_city.gd")
const Stock = preload("res://scripts/art/story_print.gd")
const Fold = preload("res://scripts/ui/fold_print.gd")
const Duets = preload("res://scripts/ui/duet_cutouts.gd")
const Shape = preload("res://scripts/art/chapter_geometry.gd")
const Scenes = preload("res://scripts/art/portrait_scenes.gd")
const PLATES := ["屋顶晨光","没有地址的信","墨点种子","破纸而生","向光开花","潮汐刻度","风轮工厂","山谷折线","单程票根","消失的笔迹","纸纤维","密集街区","空心日轮","叠页之间"]
const VERSIONS := ["原色套印","夜间反印","折痕分解"]
var drag_id := -2
var anchor := Vector2.ZERO
var turned := false

func release_drag() -> void:
	drag_id=-2
	turned=false

func has_model(page:int) -> bool:
	return page>=START[1] and page<START[2]-1

func rotating(page:int) -> bool:
	return has_model(page) and not (clean and flat_print)

func grab(id:int,at:Vector2) -> void:
	if drag_id!=-2: return
	drag_id=id
	anchor=at
	turned=false

func rotate_by(delta:Vector2) -> void:
	rotation.x=wrapf(rotation.x+delta.x*0.011,-PI,PI)
	rotation.y=clampf(rotation.y+delta.y*0.008,-1.35,1.35)

func drag(id:int,at:Vector2) -> bool:
	if id!=drag_id: return false
	var delta:=at-anchor
	if not turned:
		if delta.length()<10: return true
		delta -= delta.normalized()*10
	turned=true
	rotate_by(delta)
	anchor=at
	return true

func drop(id:int) -> bool:
	if id!=drag_id: return false
	drag_id=-2
	return turned
const Portrait = preload("res://scripts/ui/portrait_press.gd")

func update(ui,book,dt:float) -> void:
	if not book.index_open and not SettingsManager.reduced_motion and not stopped: clock+=minf(dt,0.07)
	var n:int=book.page-START[1]
	if book.index_open or not rotating(book.page):
		if ui.portrait:
			ui.portrait.queue_free()
			ui.portrait=null
		return
	if not ui.portrait:
		ui.portrait=Portrait.new()
		ui.add_child(ui.portrait)
	var yaw:float=[-0.39,0.74,-0.78][variant_id]
	var frame:=snappedf(clock,1.0/30.0) if drag_id==-2 else clock
	var pitch:=0.24+0.09*cos(frame)
	yaw+=0.29*sin(frame*0.82)
	if variant_id==0 and n>=3:
		# Keep the prism's end cap and the two diamond silhouettes legible.
		pitch=0.5+0.06*cos(frame) if n==3 else 0.055+0.052*cos(frame)
		yaw=-0.13+0.11*sin(frame*0.82) if n==3 else 0.12*sin(frame*0.82)
	ui.portrait.pose(n,Vector3(pitch+rotation.y,yaw+rotation.x,-0.09),variant_id==2)

static func caption(ui,page:int) -> String:
	var n:int = page-START[group(page)]
	match group(page):
		0: return City.NAMES[n]
		1: return Geometries.get_def(n).full_name if n<6 else "灰 · 守页人"
		2: return PLATES[n]
		_: return ui.game.duet.TITLES[n] if n<6 else ui.game.duet.Protocol.ROOMS.data[n].title

func command(book,action:String) -> void:
	match action:
		"art_clean":
			clean = not clean
			release_drag()
		"art_medium":
			if clean and has_model(book.page):
				release_drag()
				flat_print=not flat_print
				book.pending_save=0.7
		"art_variant": variant_id = (variant_id+1)%3
		"art_motion":
			book.pending_save = 0.7
			if SettingsManager.reduced_motion: clock+=0.6
			else: stopped = not stopped
		_:
			if action.begins_with("art_set_"):
				var key := action.trim_prefix("art_set_")
				if key.is_valid_int(): book.open_series(key.to_int())

func draw(ui,book) -> void:
	var page:int = book.page
	var series:=group(page)
	var n:int=page-START[series]
	var quiet:=SettingsManager.reduced_motion
	var t:=clock
	var night:=variant_id==1
	var split:=variant_id==2
	var dye:=Color(City.COLORS[n%6])
	if series==1: dye=Shape.tint(n)
	var center:=Vector2(640,360) if clean else Vector2(809,360)
	var zoom:=1.42 if clean else 1.0
	var panel:=Rect2(402,143,810,438)
	if clean:
		panel=Rect2(-1010,-750,3300,2220)
	var mount := Color("101829") if night else Color("233445") if split else Color("333441")
	if clean: ui.draw_rect(panel,mount)
	else: Fold.stock(ui,panel,mount,dye,1.0)
	var origin:=center+Vector2(0,9)*zoom
	var grain_box: Rect2 = Rect2(ui.to_local(Vector2.ZERO),ui.get_viewport_rect().size/ui.scale) if clean else panel
	var custom := clean and series==1
	if custom:
		Scenes.plate(ui,n,t,variant_id,grain_box.grow(3))
	else:
		for i in 12:
			var x:float=(i-5.5)*57*zoom
			ui.draw_line(origin+Vector2(x,-203*zoom),origin+Vector2(x,181*zoom),Color(Ink.PAPER,0.065),1)
		for side in [-1,1]:
			var edge:=center+Vector2(side*291,0)*zoom
			for i in 5:
				var root:=edge+Vector2(13*side*i,0)*zoom
				var tip:=root+Vector2(-side*(68+19*cos(t*0.81+i*0.45)+int(split)*27),52-i*21)*zoom
				Fold.tri(ui,root+Vector2.UP*186*zoom,tip,root+Vector2.DOWN*186*zoom,Color(dye,0.08+0.026*i))
				ui.draw_line(root+Vector2.UP*186*zoom,tip,Color(Ink.PAPER,0.24),1,true)
		ui.draw_arc(origin,171*zoom,-2.45,2.6,96,Color(dye,0.55),1.7,true)
		for j in 36:
			var ray:=Vector2.from_angle(j*TAU/36)
			ui.draw_line(origin+ray*174*zoom,origin+ray*(184 if j%3==0 else 178)*zoom,Color(Ink.PAPER,0.45),1,true)
	var pos:=origin+Vector2(0,5*sin(t*1.2))*zoom
	if series==1: Stock.grain(ui,grain_box,0.08)
	match series:
		0:
			var city=ui.travel.model(n,false)
			if split:
				ui.draw_set_transform(pos+Vector2(24,-14)*zoom,0,Vector2.ONE*1.21*zoom)
				RenderingServer.canvas_item_add_triangle_array(ui.get_canvas_item(),city.indices,city.vertices,PackedColorArray([Color(dye,0.26)]))
				ui.draw_set_transform(Vector2.ZERO)
			city.draw(ui,pos+Vector2.DOWN*19*zoom,1.21*zoom,t,true,0.0 if night else 1.0)
		1:
			if not custom:
				ui.draw_circle(pos,140*zoom,dye.darkened(0.74 if night else 0.44),true,-1,true)
				for j in 8:
					var dir:=Vector2.from_angle(j*TAU/8+t*0.13)
					var end:=pos+dir*(159 if split else 138)*zoom
					Fold.tri(ui,pos,end,end+dir.orthogonal()*52*zoom,Color(dye,0.32 if j%2 else 0.12))
			if custom and (flat_print or n==6):
				Scenes.portrait(ui,n,pos,t,variant_id)
			elif n<6:
				var size:=Vector2.ONE*336*zoom
				var rect:=Rect2(pos-size/2,size)
				if ui.portrait and ui.portrait.role==n:
					var stamp:Texture2D=ui.portrait.get_texture()
					for j in [2,1]:
						var shift:Vector2=Vector2(1,0.48)*zoom*j*(28 if split else 6)
						ui.draw_texture_rect(stamp,Rect2(rect.position+shift,size),false,Color(Ink.NIGHT,0.52))
					ui.draw_texture_rect(stamp,rect,false)
				else: Ink.actor(ui,n,pos,237*zoom)
			else: Shape.draw(ui,n,pos,1.65*zoom)
		2:
			var size:=Vector2(444,278)*zoom
			for j in [2,1,0]:
				var v:Vector2=Vector2(-1,0.48)*j*zoom*(24 if split else 7)
				var sheet:=Rect2(pos-size/2+v,size)
				if j: Fold.stock(ui,sheet,dye.darkened(j*0.3),dye,1.0)
				else:
					Stock.plate(ui,sheet,n,n*7)
					if night: ui.draw_rect(sheet,Color("142c6066"))
					Stock.grain(ui,sheet,0.17)
		3:
			Duets.render(ui,Rect2(),ui.game.duet.Protocol.ROOMS.data[n],n,0.78+0.2*cos(t),false,Transform2D(0,Vector2.ONE*(2.12 if split else 2.4)*zoom,0,pos-Vector2(90,70)*(2.12 if split else 2.4)*zoom))
	if series!=1: Stock.grain(ui,grain_box,0.08)
	if clean:
		var extent: Vector2 = ui.bounds.size/ui.scale
		var left := 640-minf(800,extent.x*0.5-35)
		var right := 1280-left
		var bottom := 360+minf(420,extent.y*0.5)-108
		City.link(ui,Rect2(left,315,158,90),"上一页","previous",Ink.PAPER)
		City.link(ui,Rect2(right-158,315,158,90),"下一页","following",Ink.PAPER)
		City.link(ui,Rect2(left,bottom,182,80),"切换差分","art_variant",Ink.GOLD)
		City.link(ui,Rect2(right-182,bottom,182,80),"下一帧" if quiet else ("播放" if stopped else "暂停"),"art_motion",Ink.MINT,stopped)
		if has_model(page):
			City.link(ui,Rect2(534,bottom,212,80),"3D 模型" if flat_print else "2D 立绘","art_medium",Ink.MINT)
			if not ui.touch() and not ui.pad: ui.controller.badge(ui,Vector2(728,bottom+3),"G")
		City.link(ui,Rect2(right-151,34,151,78),"返回","art_clean",Ink.PAPER)
		Ink.text(ui,Vector2(left+4,65),caption(ui,page),25,Ink.PAPER,true,303)
		Ink.text(ui,Vector2(left+4,98),folio_number(page),18,Ink.GOLD,true,150)
		return
	Ink.text(ui,Vector2(425,180),"PL.  "+folio_number(page),17,Ink.PAPER,true,170)
	Ink.text(ui,Vector2(423,553),VERSIONS[variant_id],18,Ink.PAPER,true,208)
	ui.register(panel,"art_clean")
	if series<2: City.link(ui,Rect2(955,504,231,65),"角色总览" if series==1 else "悬浮纸城","show_index",Ink.MINT)
	Ink.text(ui,Vector2(66,170),"PAPER CITY     /     ATELIER",17,Ink.GOLD,true,318)
	Ink.text(ui,Vector2(65,225),caption(ui,page),34,Ink.PAPER,true,315)
	for i in SERIES.size():
		var box:=Rect2(64,252+i*65,314,62)
		var on:=i==series
		Fold.leaf(ui,box,Fold.MILK if on else Fold.SLATE.lightened(0.10) if ui.hot=="art_set_"+str(i) else Fold.SLATE,Fold.RED if on else Fold.GOLD,on)
		Ink.text(ui,box.position+Vector2(24,39),SERIES[i],21,Ink.NIGHT if on else Ink.PAPER,true,218)
		Ink.text(ui,box.position+Vector2(246,38),"%02d"%(START[i+1]-START[i]),18,Fold.RED if on else Ink.GOLD,true,48)
		ui.register(box,"art_set_"+str(i))
	var total: int = START[series+1]-START[series]
	for i in total:
		var pitch := 307.0/total
		var at := Vector2(68+pitch*i,545)
		var h := 16.0 if i==n else 7.0
		Fold.cut(ui,[at,at+Vector2(pitch-4,0),at+Vector2(pitch-7,h),at+Vector2(-3,h)],Fold.RED if i==n else Color(Ink.MUTED,0.48))
	var commands := ["previous","following","art_variant","art_motion","art_clean"]
	var labels:=["上一页","下一页","切换差分","下一帧" if quiet else ("播放" if stopped else "暂停"),"全屏欣赏"]
	for i in 5:
		City.link(ui,Rect2(63+i*231,610,224,73),labels[i],commands[i],Ink.GOLD if i==2 else Ink.PAPER,commands[i]==book.current(ui))
