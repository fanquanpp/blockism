extends RefCounted
## A finger owns one seat until release, even when dragged across the centre.
const ACTIONS := ["left","right","jump","skill","sprint"]
const ICONS := ["","","jump","knot","speed"]
var fingers := {}
var flashes := {}
var boxes: Array[Rect2] = []
var safe := Rect2()

func clear() -> void:
	fingers.clear()
	flashes.clear()

func swaps(ui, seat: int) -> Rect2:
	var left: float = ui.bounds.position.x+24 if seat==0 else ui.bounds.end.x-232
	return Rect2(left,ui.bounds.position.y+20,108,64)

func layout(bounds: Rect2) -> void:
	if bounds==safe: return
	safe = bounds
	boxes.clear()
	var step := minf(bounds.size.x/11.4,bounds.size.y*0.156)
	for seat in 2:
		var base := bounds.position.x+step*0.28 if seat==0 else bounds.end.x-step*5.38
		for i in 5:
			boxes.append(Rect2(base+step*(i+(0.18 if i>=2 else 0.0)),bounds.end.y-step*1.1,step*0.92,step*0.92))

func input(ui,e: InputEvent) -> bool:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag): return false
	layout(ui.bounds)
	var id: int = e.index
	var at: Vector2 = e.position
	var old: int = fingers.get(id,-1)
	if old<0 and not (e is InputEventScreenTouch and e.pressed): return false
	var idx := -1
	for i in boxes.size():
		if boxes[i].has_point(at):
			idx = i
			break
	if old<0 and idx<0:
		if e is InputEventScreenTouch and e.pressed and not ui.game.duet.active and ui.game.players.size()>2:
			for n in 2:
				if swaps(ui,n).has_point(at):
					if n==1: ui.game.helpers.cycle()
					else: ui.game.roster.rotate(1)
					return true
		return false
	var seat := int((old if old>=0 else idx)/5.0)
	var c: PlayerInput = ui.game.controls if seat==0 else ui.game.helpers.second
	var src := "pair."+str(id)
	if e is InputEventScreenTouch and not e.pressed:
		c.release(src)
		fingers.erase(id)
	elif old<0 or (idx>=0 and idx!=old and floori(idx/5.0)==seat and idx%5<2 and old%5<2):
		c.release(src)
		fingers[id] = idx
		flashes[idx] = true
		c.press(src,ACTIONS[idx%5])
		ui.detected = true
		ui.pad = false
	return true

func draw(ui) -> void:
	layout(ui.bounds)
	for i in boxes.size():
		var r := boxes[i]
		var ink := Ink.MINT if i<5 else Ink.GOLD
		var down := flashes.erase(i) or fingers.find_key(i)!=null
		ui.facet(r,ink if down else Color("202531dd"),false)
		var center := r.get_center()
		var dye := Ink.NIGHT if down else ink
		var radius := r.size.x*0.21
		if i%5<2:
			var forward := Vector2.RIGHT*radius*(-1 if i%5==0 else 1)
			ui.draw_colored_polygon(PackedVector2Array([center+forward,center-forward+forward.orthogonal(),center-forward-forward.orthogonal()]),dye)
		else:
			var icon: String = ICONS[i%5]
			var actor: Player = ui.game.roster.leader() if i<5 else ui.game.helpers.partner
			if i%5==3: icon = "tide" if actor.index==2 else actor.def.slug
			Ink.stamp(ui,icon,center,radius*2.5,dye)
		if i%5==0:
			Ink.center(ui,Vector2(center.x,r.position.y-17),"P1" if i==0 else "P2",18,ink,true,64)
	if not ui.game.duet.active and ui.game.players.size()>2:
		for seat in 2:
			var actor: Player = ui.game.roster.leader() if seat==0 else ui.game.helpers.partner
			var box := swaps(ui,seat)
			ui.facet(box,Color("202531ee"))
			Ink.actor(ui,actor.index,box.position+Vector2(30,32),38)
			Ink.center(ui,box.position+Vector2(77,32),"P1 ›" if seat==0 else "P2 ›",19,Ink.MINT if seat==0 else Ink.GOLD,true,50)
	var pause := Rect2(ui.bounds.end.x-92,ui.bounds.position.y+18,66,66)
	ui.deck.Keys.utility(ui,pause.get_center(),30,"pause",0.96,false)
	ui.register(pause,"pause")
