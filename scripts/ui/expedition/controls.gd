extends RefCounted
## The expedition consumes the same physical bindings as street play.
const Keys=preload("res://scripts/ui/paper_keys.gd")
const ACTIONS=["left","right","jump","use_port"]
var buttons:Array[Rect2]=[]
var mode:=""

func reset() -> void:
	buttons.clear()
	mode=""

func layout(ui,r:Rect2) -> void:
	var s:SettingsManager=ui.game.settings
	var width:=r.size.x

	var side:=clampf(112*s.option("size"),92,minf(148,width*0.15))
	var a:=r.position.x+8
	var z:=r.end.x-8
	var y:=r.get_center().y-3
	var lefty:bool=s.option("lefty")
	var x:=z-2*side if lefty else a
	var outer:=a if lefty else z-side
	var inner:=outer+(side+9)*(1 if lefty else -1)
	buttons=[Rect2(x,y-49,side,98),Rect2(x+side,y-49,side,98),Rect2(outer,y-54,side,108),Rect2(inner,y-44,side,88)]

func input(ui,b,e:InputEvent) -> bool:
	var settings:SettingsManager=ui.game.settings
	var id:Variant
	var act:=-1
	var pause:=false
	if e is InputEventKey:
		if e.echo:return true
		var key:int=e.physical_keycode if e.physical_keycode else e.keycode
		id="key"+str(key)
		var action:=settings.mapped_key(key)
		act=ACTIONS.find(action)
		if key==KEY_DOWN and action=="":act=3
		pause=e.pressed and (key==KEY_ESCAPE or action=="pause" or (action=="" and key in [KEY_ENTER,KEY_KP_ENTER]))
		mode="keys"
	elif e is InputEventJoypadButton:
		id="joy"+str(e.device)+"."+str(e.button_index)
		var action:String=ui.controller.play_action(e.button_index,settings)
		act=ACTIONS.find(action)
		if action=="skill" or e.button_index==JOY_BUTTON_B or (e.button_index==JOY_BUTTON_DPAD_DOWN and act<0):act=3
		pause=e.button_index==JOY_BUTTON_START and e.pressed
		mode="pad"
	elif e is InputEventJoypadMotion:
		if e.axis==JOY_AXIS_LEFT_X:
			if absf(e.axis_value)<settings.option("deadzone"):b.held.erase("axis")
			else:
				mode="pad"
				b.held["axis"]=int(e.axis_value>0)
		return true
	elif e is InputEventMouseMotion:return true
	elif e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton:
		var mouse:=e is InputEventMouseButton
		id="mouse"+str(e.button_index) if mouse else e.index
		var pos:Vector2=ui.to_local(e.position)
		var drag:=e is InputEventScreenDrag
		if not mouse:
			ui.pad=false
			mode="touch"
			ui.detected=true
		elif mode!="touch" and not ui.touch():mode="keys"
		if drag or e.is_pressed():
			if not mouse or (ui.touch() and mode in ["","touch"]):
				for k in buttons.size():
					if buttons[k].has_point(pos):act=k
			if not drag:pause=ui.widgets.get("sheet_0",Rect2()).has_point(pos)
		if mouse and e.pressed and not pause and (act<0 or e.button_index!=MOUSE_BUTTON_LEFT):
			act={MOUSE_BUTTON_LEFT:2,MOUSE_BUTTON_RIGHT:3}.get(e.button_index,-1)
		if e is InputEventScreenTouch and e.canceled:act=-1
	else:return false
	if pause:
		ui.game.chapter.trail.leave(ui,ui.game.chapter)
		return true
	if not e is InputEventScreenDrag and not e.is_pressed():act=-1
	if act<0:b.held.erase(id)
	else:
		if b.held.get(id,-1)!=act:b.keys[act]=true
		b.held[id]=act
	return true

func hint(ui) -> String:
	if mode=="pad" or (not mode and ui.pad):
		return "←  →     "+ui.controller.binding(ui,"jump")+"  跳跃     "+ui.controller.binding(ui,"skill")+"  下穿"
	var s:SettingsManager=ui.game.settings
	return "%s  %s    移动       %s  跳跃       %s  下穿"%[s.binding("left"),s.binding("right"),s.binding("jump"),s.binding("use_port")]

func draw(ui,b,r:Rect2) -> void:
	var m=b.arena
	var settings:SettingsManager=ui.game.settings
	var touch:bool=mode=="touch" or (ui.touch() and not mode)
	var held:Array=b.held.values()
	layout(ui,r)
	var middle:=r.get_center()
	var w:=r.size.x
	if touch:
		var alpha:float=maxf(0.42,settings.option("alpha"))
		var side:=buttons[0].size.x
		var dir:=int(1 in held)-int(0 in held)
		Keys.slider(ui,buttons[0].get_center()+Vector2(side*0.5,0),side*0.89,dir,alpha,dir!=0)
		Keys.action(ui,buttons[2].get_center(),minf(58,side*0.54),true,"jump",Ink.GOLD,alpha,float(2 in held))
		Keys.action(ui,buttons[3].get_center(),minf(48,side*0.45),false,"fall",Ink.MINT,alpha,float(3 in held))
	else:
		Ink.text(ui,r.position+Vector2(5,39),hint(ui),20,Ink.PAPER,false,w*0.51)
		if not ui.keys_only() and mode!="pad" and not (mode=="" and ui.pad):
			Ink.text(ui,r.position+Vector2(5,64),"左键跳跃   ·   右键下穿",16,Ink.MUTED,false,w*0.51)
		middle.x=r.end.x-w*0.20
	var span:=maxf(90,w-(buttons[0].size.x*4+62)) if touch else w*0.38
	var score:=Ui.Lang.text("连踩 × %d    +%d")%[m.combo,m.style] if m.combo>1 else ("按住跳跃，高弹" if m.spring>0 else "踩中金边回弹")
	Ink.center(ui,middle-Vector2(0,11),score,20,Ink.GOLD,true,span)
	var total:int=2+int(m.has(10))+int(m.has(15) and not m.ground and m.combo>0)
	for k in total:
		var at:=middle+Vector2((k-(total-1)*0.5)*23,17)
		Ink.stamp(ui,"jump",at,19,Ink.MINT if k<m.jumps+int(m.ground) else Color(Ink.MUTED,0.27))