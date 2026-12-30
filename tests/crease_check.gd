extends "res://tests/team_check.gd"
func run() -> void:
	g=load("res://scenes/Main.tscn").instantiate()
	g.save_path="user://.crease_%d.cfg"%OS.get_process_id()
	root.add_child(g)
	var ui=g.overlay
	ui.opening.finish()
	ui.pause_on_blur=false
	var w:=g.expedition.workshop
	var board:=w.board
	var config:=w.config(g)
	ui.trigger("workshop")
	ui.trigger("xp_puzzles")
	var count:=0
	var states:=0
	for volume in 6:
		ui.trigger("xp_next")
		for key in w.calendar.entries.keys():
			ui.trigger("xp_"+key)
			var row:=w.row
			check(row.id==key,"lookup "+key)
			for idx in board.layers.size():
				board.layer=idx
				states+=audit(board)
				var buttons:=w.options("board")
				for start in buttons.size():
					var reachable:=[start]
					for current in reachable:
						for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
							var dest:=w.View.adjacent(buttons,current,dir)
							if not reachable.has(dest): reachable.append(dest)
					check(reachable.size()==buttons.size(),"gamepad "+key+" "+buttons[start])
			board.layer=0
			for gold in [false,true]:
				var path:=board.solution(gold)
				var initial:=board.pawns.duplicate()
				check(not path.is_empty(),"solution "+key)
				if not gold:
					board.gold_target=true
					for cmd in path: board.move(cmd)
					check(board.failure and not board.won(board.state),"gold gate "+key)
					for j in board.history.size(): board.move("undo")
					board.gold_target=false
				var required:Dictionary={}
				for cmd in path:
					var before:=board.pawns.duplicate()
					var idx:=board.layer
					var prev:=board.state
					var steps:=board.steps
					board.move(cmd)
					check(not board.failure,"legal "+key+" "+cmd)
					if cmd=="fold" or (board.role==0 and cmd!="swap" and cmd!="seam" and prev.distance_to(board.state)>1.5 and prev.z==board.state.z): required[idx]=true
					board.move("undo")
					check(board.pawns==before and board.layer==idx and board.steps==steps,"reversible "+key)
					ui.trigger("xp_"+cmd)
				check(g.expedition.phase=="proof" and board.won(board.state) and w.gold==gold,"won "+key)
				check(w.value==int(row.gold_par if gold else row.par),"par "+key+" got "+str(w.value))
				check(required.size()==row.cast.size(),"all skills "+key)
				if row.cast.size()==3: check("seam" in path,"seam "+key)
				if not gold:
					ui.trigger("xp_again")
					check(board.pawns==initial and board.steps==0,"reset "+key)
					ui.trigger("xp_goal")
					for j in 3: ui.trigger("xp_hint")
					check(board.tip==board.solution(true).front(),"hint "+key)
			check(w.record(config,row,"best")==int(row.par) and w.record(config,row,"gold_best")==int(row.gold_par),"independent records "+key)
			ui.trigger("xp_bookmark")
			ui.trigger("xp_puzzle_list")
			count+=1
			await ticks(1)
	check(count==36,"count")
	ui.trigger("xp_pins")
	check(w.calendar.pins.size()==36,"pins")
	for j in 2:
		ui.trigger("xp_dates")
		var key:String=w.calendar.entries.keys()[0]
		ui.trigger("xp_"+key)
		for cmd in board.solution(): ui.trigger("xp_"+cmd)
		check(config.get_value("workshop",w.calendar.score_key(w.row,key),0)==w.value,"calendar")
		ui.back()
		check(g.expedition.phase=="puzzles","return")
	check(not config.has_section("chapter1"),"story unchanged")
	g.queue_free()
	await process_frame
	print("STATES ",states)
	print("CREASES ",count," errors=",errors)
	quit(errors)

# Find all reachable positions including cycles and reverse the legal edges.
# Paper layers only depend on earlier plates, so test every unlocked layer.
func audit(board)->int:
	var queue:=[board.state]
	var seen:={board.state:true}
	var reverse:={}
	var ends:=[]
	for pos:Vector3i in queue:
		if board.cell(Vector2i(pos.x,pos.y),pos.z)=="E":
			ends.append(pos)
			continue
		for action in board.ACTIONS:
			var next:Vector3i=board.after(pos,action,true)
			if next==pos: continue
			if not reverse.has(next): reverse[next]=[]
			reverse[next].append(pos)
			if not seen.has(next):
				seen[next]=true
				queue.append(next)
	var safe:={}
	for goal in ends: safe[goal]=true
	for pos in ends:
		for parent in reverse.get(pos,[]):
			if not safe.has(parent):
				safe[parent]=true
				ends.append(parent)
	check(safe.size()==seen.size(),"dead end")
	if board.layer>0:
		check(board.local_path(false).size()>0 and not board.unlocked(board.layer),"lock")
		for pos:Vector3i in queue:
			for action in board.ACTIONS:
				var next:Vector3i=board.after(pos,action)
				if next!=pos: check(board.cell(Vector2i(next.x,next.y),next.z) not in ["L","E"],"lock bypass")
	return seen.size()
