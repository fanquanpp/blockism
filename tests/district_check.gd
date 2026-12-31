extends SceneTree
## Every street and well must have reproducible scenery, including in low quality.
const Districts = preload("res://scripts/art/districts.gd")
const MeshSheet = preload("res://scripts/art/skyline_mesh.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var view := preload("res://scripts/world/city_ink.gd").new()
	root.add_child(view)
	view.extent = Vector2(1980,720)
	view.quality = 0
	view.quiet = true
	SettingsManager.reduced_motion = true
	var seen := {}
	var records := Main.itinerary()
	assert(records.size()==Districts.STREETS.size())
	for index in records.size()+Districts.DISTRICTS.size():
		var well := index>=records.size()
		var id: int = records[(index-records.size())*6 if well else index]
		var sheet := MeshSheet.new()
		Districts.new().street(sheet,PrintArt.BLUE,PrintArt.DARK,id,well)
		assert(not sheet.indices.is_empty() and sheet.points.size()==sheet.inks.size())
		for pt in sheet.points: assert(pt.is_finite())
		var key := hash(sheet.points)
		assert(not seen.has(key),"Repeated street geometry at %s"%id)
		seen[key] = true
		view.build_sky(id,0,well)
		view.move_sky(0,0,0,false)
		var at: Vector2 = view.layers[1].position
		view.move_sky(0,0,3,false)
		assert(view.layers[1].visible and view.layers[1].position==at)
		await process_frame
		assert(PrintArt._planes[1].has(Vector3i(PrintArt.act(id),id,int(well))))
		for cache in PrintArt._planes: assert(cache.size()<=2)
	print("DISTRICT views=",seen.size())
	view.free()
	quit()
