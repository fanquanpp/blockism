extends SceneTree

const SOURCE := "res://art_source/.cache/"
const OUTPUT := "res://assets/models/"
const ACTIVE := ["dash","spring","fall","phase","chalk","knot","shard"]
const PAINT := preload("res://shaders/enamel.gdshader")


func _initialize() -> void:
	var names := FileAccess.get_file_as_string(SOURCE + "manifest.txt").split("\n", false)
	if "--all-cast" in OS.get_cmdline_user_args():
		names = PackedStringArray(ACTIVE.slice(0,6))
		for id in names:
			if not FileAccess.file_exists(SOURCE+id+".bin"):
				push_error("Missing model source "+id)
				quit(1)
				return
	if names.is_empty():
		push_error("Run art_source/export.py in Blender first")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var count := 0
	for raw in names:
		var id := raw.strip_edges()
		if id not in ACTIVE:
			continue
		count += 1
		var arrays := _read(id)
		if id!="shard": solid_faces(arrays)
		if id == "shard":
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.vertex_color_use_as_albedo = true
			_save(id, arrays, mat)
		else:
			var mat := ShaderMaterial.new()
			mat.shader = PAINT
			_save(id, arrays, mat)
	print("BAKED ", count, " models")
	quit()


func _save(id: String, arrays: Array, material: Material) -> void:
	var mesh := ArrayMesh.new()
	mesh.resource_name = id
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var result := ResourceSaver.save(mesh, OUTPUT + id + ".res", ResourceSaver.FLAG_COMPRESS)
	if result != OK:
		push_error("Could not save " + id)


func _read(id: String) -> Array:
	var file := FileAccess.open(SOURCE + id + ".bin", FileAccess.READ)
	var count := file.get_32()
	var total := file.get_32()
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var features := PackedVector2Array()
	for i in count:
		positions.append(Vector3(file.get_float(), file.get_float(), file.get_float()))
		normals.append(Vector3(file.get_float(), file.get_float(), file.get_float()))
		var col := Color(file.get_float(), file.get_float(), file.get_float())
		colors.append(col.linear_to_srgb())
		features.append(Vector2(file.get_float(), file.get_float()))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = positions
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = features
	data[Mesh.ARRAY_INDEX] = file.get_buffer(total * 4).to_int32_array()
	return data

# The body and the front decals have independent vertices in the source.
# Mark entire faces once at bake time. UV.y distinguishes solid stock from ink.
func solid_faces(data: Array) -> void:
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		if normals[a].z>0.001 or minf(vertices[a].z,minf(vertices[b].z,vertices[c].z))>=0: continue
		for j in [a,b,c]:
			uv[j] = Vector2.ONE
	data[Mesh.ARRAY_TEX_UV] = uv
