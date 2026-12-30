extends RefCounted
## Preview-only topology. A shared diagonal on a flat sheet is never an ink edge.
static var cache := {}

static func get_print(source: Mesh) -> ArrayMesh:
	if cache.has(source): return cache[source]
	var src := source.surface_get_arrays(0)
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var pos: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var normal: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var edges := {}
	var masks := PackedInt32Array()
	masks.resize(idx.size()/3)
	for start in range(0,idx.size(),3):
		var face := start/3
		masks[face]=7
		for i in 3:
			var a := pos[idx[start+(i+1)%3]]
			var b := pos[idx[start+(i+2)%3]]
			var key := [a,b] if a<b else [b,a]
			var n := normal[idx[start]]
			if edges.has(key):
				var other: Array = edges[key]
				if n.dot(other[2])>0.999:
					masks[face] &= ~(1<<i)
					masks[other[0]] &= ~(1<<other[1])
			else:
				edges[key]=[face,i,n]
	var dst := []
	dst.resize(Mesh.ARRAY_MAX)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
		var stream = src[channel].slice(0,0)
		for i in idx: stream.append(src[channel][i])
		dst[channel]=stream
	var coords := PackedVector2Array()
	var colors: PackedColorArray = dst[Mesh.ARRAY_COLOR]
	for i in idx.size():
		coords.append([Vector2.RIGHT,Vector2.DOWN,Vector2.ZERO][i%3])
		colors[i].a=float(masks[i/3])/7.0
	dst[Mesh.ARRAY_COLOR]=colors
	dst[Mesh.ARRAY_TEX_UV2]=coords
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,dst)
	cache[source]=mesh
	return mesh
