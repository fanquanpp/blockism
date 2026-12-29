extends SceneTree
func _initialize() -> void:
	var root_city = load("res://scenes/world/City.tscn").instantiate()
	var table := {}
	var ids: Array = load("res://data/streets.json").data
	var chapters: Array = load("res://scripts/journey/chapters.json").data
	var order := {}
	for i in ids.size():
		var room: CitySection = root_city.get_node(NodePath(ids[i]))
		var key := "ch01."+room.scene_file_path.get_file().get_basename()
		var rank := int(chapters[i].rank)
		assert(not order.has(rank) and not order.values().has(key))
		order[rank] = key
		var kinds := {}
		var devices := []
		for item in room.get_children():
			if item is CityPiece:
				assert(item.kind in CityPiece.Catalog.KINDS and item.width>0 and item.height>0)
				kinds[item.kind] = true
				if item.circuit: devices.append(item.kind)
		assert("floor" in kinds and room.cast.size()>0)
		table[ids[i]] = {"id":key,"path":room.scene_file_path,"x":room.position.x,"length":room.length,"upper":room.upper_limit,"cast":Array(room.cast),"landmark":room.landmark,"narration":room.narration,"kinds":kinds.keys(),"devices":devices}
	for i in ids.size():
		var rank := int(chapters[i].rank)
		table[ids[i]].east = order.get(rank+1,"")
		table[ids[i]].west = order.get(rank-1,"")
	var out := FileAccess.open("res://data/room_index.json",FileAccess.WRITE)
	out.store_line(JSON.stringify(table))
	out.close()
	root_city.free()
	quit()
