extends SceneTree
var g: Main
var ui
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		push_error(label)

func touch(id: int, at: Vector2, down := true, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index=id
	e.position=ui.to_global(at)
	e.pressed=down
	e.canceled=canceled
	ui._input(e)

func run() -> void:
	g=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.touch_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	ui=g.overlay
	ui.pause_on_blur=false
	ui.opening.finish()
	await process_frame
	ui.opening.points=PackedVector2Array([Vector2(940,300),Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
	var note:=Vector2(940,300)
	touch(0,note)
	check(ui.opening.impulses[0]==1,"note attack")
	ui.opening.impulses[0]=0.3
	touch(0,note)
	check(ui.opening.impulses[0]<0.4,"held note cannot retrigger")
	touch(0,note,false)
	touch(0,note)
	check(ui.opening.impulses[0]==1,"fresh tap allowed immediately")
	touch(0,note,false)
	g.play()
	g.enter(0,false)
	for i in 15: await physics_frame
	var p:=g.roster.leader()
	var deck: TouchDeck=ui.deck
	var c:=g.controls
	var jump: Vector2=deck.positions.jump
	var skill: Vector2=deck.positions.skill
	var arrow: Vector2=deck.positions.stick+Vector2.RIGHT*deck.radii.stick*0.48
	check(p.is_on_floor(),"test starts grounded")
	touch(0,arrow)
	touch(1,jump)
	check(c.move_axis()>0.5 and c.held("jump") and c.taps.has("jump"),"down reaches controls immediately")
	touch(1,jump,false)
	check(not c.held("jump") and deck.flashes.has("jump"),"same-tick tap retains feedback only")
	var y:=p.position.y
	await physics_frame
	check(p.position.y>y and not c.taps.has("jump"),"launch on first physics tick")
	touch(0,arrow,false)
	touch(1,jump)
	touch(2,jump)
	touch(1,jump,false)
	check(c.held("jump") and c.take("jump") and not c.take("jump"),"shared jump produces one edge")
	var long_event:=InputEventScreenTouch.new()
	long_event.index=2
	long_event.position=ui.to_global(jump)
	long_event.pressed=true
	long_event.long_press=true
	ui._input(long_event)
	touch(2,jump+Vector2(2,0))
	check(c.held("jump") and not c.take("jump"),"long press and duplicate down are not new edges")
	for i in 12: await physics_frame
	check(c.held("jump") and not c.take("jump"),"hold does not retrigger")
	var drag:=InputEventScreenDrag.new()
	drag.index=2
	drag.position=ui.to_global(skill)
	ui._input(drag)
	check(c.held("skill") and not c.held("jump") and c.take("skill"),"slide transfers immediately")
	long_event.position=ui.to_global(skill)
	long_event.pressed=false
	ui._input(long_event)
	check(c.holds.is_empty() and deck.contacts.is_empty(),"long press releases once even when UP carries long flag")
	touch(2,skill)
	touch(2,skill,false,true)
	check(c.holds.is_empty() and deck.contacts.is_empty(),"canceled fingers release")
	touch(3,jump)
	touch(3,skill)
	check(c.held("skill") and not c.held("jump"),"reused finger releases stale hold")
	ui.open("pause")
	check(c.holds.is_empty() and c.taps.is_empty() and deck.flashes.is_empty(),"pause resets all edges")
	print("TOUCH errors=",errors)
	g.free()
	quit(errors)
