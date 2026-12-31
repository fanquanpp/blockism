extends SceneTree
## Cross-check every authored contact plane, sensor clearance and collider.
var errors := 0
var checks := 0
var kinds := {}
var game: Main

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, message: String) -> void:
	checks += 1
	if not valid:
		errors += 1
		print("FAIL ",message)

func supported(s: CitySection, x: float, y: float) -> bool:
	for deck in s.pieces:
		if deck.collider and deck.kind not in ["door","wall"] and absf(deck.base.y-y)<0.055 and x>=deck.base.x-0.001 and x<=deck.base.x+deck.width+0.001:
			return true
	return false

func inspect(s: CitySection, k: CityPiece) -> void:
	var key := str(s.name,"/",k.name)
	kinds[k.kind] = 1+kinds.get(k.kind,0)
	check(k.width>0 and k.height>0,key+" area")
	check((k.collider!=null)==(k.kind in CityPiece.SOLID),key+" collision mode")
	if k.collider:
		var shape: CollisionShape3D = k.collider.get_child(0)
		var box: BoxShape3D = shape.shape
		check(shape.position.is_equal_approx(Vector3(k.width/2,-k.height/2,0.5)),key+" origin")
		check(box.size.is_equal_approx(Vector3(k.width,k.height,1.6)),key+" volume")
	if k.kind in CityPiece.INLAYS or k.kind in ["negative","fold","catch"]:
		for u in [0.001,0.25,0.5,0.75,0.999]:
			check(supported(s,k.base.x+u*k.width,k.base.y),key+" floor at "+str(u))
		if k.kind=="fold":
			check(supported(s,k.base.x+k.width/2+k.travel.x,k.base.y+k.travel.y),key+" destination")
	if k.kind in ["mark","chime","ghost"]:
		for part in s.pieces:
			if part.kind not in ["door","floor","wall"]:
				continue
			# A ghost seal inside a phase wall intentionally requires phasing.
			if k.kind=="ghost" and part.kind=="wall":
				continue
			var d := k.base-part.base
			var x := maxf(0,absf(d.x+k.width/2-part.width/2)-part.width/2)
			var y := maxf(0,absf(d.y+k.height/2+part.height/2)-part.height/2)
			check(x/(k.width/2)+y/(k.height/2)>=0.999,key+" clipped by "+str(part.name))

func run() -> void:
	game = load("res://scenes/Main.tscn").instantiate()
	var save := "user://.geometry_%d.cfg"%OS.get_process_id()
	game.save_path = save
	root.add_child(game)
	game.play()
	for i in Main.itinerary():
		game.enter(i,false)
		var strip: CitySection = game.street(i)
		for item in strip.pieces:
			inspect(strip,item)
	for id in Geometries.PATHS.size():
		var def := Geometries.get_def(id)
		var model := def.model.get_aabb()
		var mesh := def.model.surface_get_arrays(0)
		var verts:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
		var idx:PackedInt32Array=mesh[Mesh.ARRAY_INDEX]
		var expected:=def.vertices() if id>=3 else PackedVector3Array()
		var used:={}
		for j in verts.size():
			var v:=verts[j]
			var normal:Vector3=mesh[Mesh.ARRAY_NORMAL][j]
			var fill:Vector2=mesh[Mesh.ARRAY_TEX_UV][j]
			check(normal.dot(v)>0 and is_equal_approx(fill.y,2.0+id if normal.z>0.01 else 1.0),def.slug+" outward and ink")
			if id>=3: check(v in expected,def.slug+" support vertex")
			used[v]=true
		check(used.size()==(expected.size() if id>=3 else 8),def.slug+" vertex count")
		check(is_equal_approx(model.size.z,sqrt(0.5) if id==5 else sqrt(0.75) if id==3 else 1.0),def.slug+" depth")
		for j in range(0,idx.size(),3):
			for k in 3:
				var length:=verts[idx[j+k]].distance_to(verts[idx[j+(k+1)%3]])
				check(is_equal_approx(length,1.0 if id==5 else sqrt(0.5)) if def.pointed() else (is_equal_approx(length,1.0) or is_equal_approx(length,sqrt(2.0))),def.slug+" edge")
		check(Vector2(model.size.x,model.size.y).is_equal_approx(Vector2.ONE),def.slug+" model dimensions")
		check(Vector2(model.position.x,model.position.y).is_equal_approx(Vector2(-0.5,-0.5)),def.slug+" pivot")
	game.enter(0,false)
	game.roster.assemble(PackedInt32Array([0,1,2,3,4,5]),game.section.position,false)
	for frame in 10:
		await physics_frame
	var query := PhysicsPointQueryParameters3D.new()
	query.collision_mask = 2
	for p in game.players:
		for i in range(-4,5):
			for j in range(-4,5):
				var x := i*0.105
				var y := j*0.105
				var solid := true
				if p.index==3: solid=absf(x)<0.25
				if p.index==4: solid=absf(x)+absf(y)<0.5
				if p.index==5: solid=maxf(absf(x),absf(y))<0.25
				query.position = p.global_position+p.extent*Vector3(x,y,0)
				var hit := false
				for result in p.get_world_3d().direct_space_state.intersect_point(query):
					if result.collider==p:
						hit = true
				check(hit==solid,"%s hull %.3f %.3f"%[p.def.slug,x,y])
	game.enter(23,false)
	var owner := game.roster.leader()
	owner.recall_to(game.section.position+Vector3(7.1,owner.def.height_units()/2+0.01,Player.PLANE_Z))
	for i in 10:
		await physics_frame
	game.abilities.activate(owner)
	for i in 4:
		await physics_frame
	var line := game.abilities.line
	check(line!=null and line.enabled,"connected")
	if line:
		var end := game.abilities.anchor.midpoint().x
		for shift in [0.15,-0.1]:
			owner.position.x += shift
			game.abilities.tick(0.016)
			var hit: CollisionShape3D = line.collider.get_child(0)
			check(is_equal_approx(line.position.x,minf(owner.position.x,end)) and is_equal_approx(hit.shape.size.x,absf(end-owner.position.x)) and is_equal_approx(hit.position.x,line.width/2),"moving tether endpoints")
		game.controls.press("test","jump")
		for i in 4:
			await physics_frame
		check(not line.enabled and line.collider.collision_layer==0,"airborne tether releases support")
	game.queue_free()
	await process_frame
	for suffix in ["",".tmp",".bak",".profile"]:
		if FileAccess.file_exists(save+suffix):
			DirAccess.remove_absolute(save+suffix)
	print("GEOMETRY ",kinds.size()," kinds ",checks," checks ",errors," failed")
	quit(1 if errors else 0)
