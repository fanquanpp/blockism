extends SceneTree
const Portrait = preload("res://scripts/ui/portrait_press.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var press := Portrait.new()
	root.add_child(press)
	var errors := 0
	var poses := 0
	for i in 6:
		press.pose(i,Vector3.ZERO,false)
		var model := press.figure.mesh
		var source := Geometries.get_def(i).model
		if model.get_aabb()!=source.get_aabb(): errors+=1
		var surface := model.surface_get_arrays(0)
		var points: PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
		var ink: PackedVector2Array=surface[Mesh.ARRAY_TEX_UV]
		var colors: PackedColorArray=surface[Mesh.ARRAY_COLOR]
		var suppressed := 0
		for color in colors:
			if color.a<0.99: suppressed+=1
		if suppressed==0: errors+=1
		for split in [false,true]:
			for pitch in [-1.35,0.0,1.35]:
				for j in 36:
					press.pose(i,Vector3(pitch,j*TAU/36,-0.09),split)
					poses+=1
					if press.figure.mesh!=model: errors+=1
					var transform := press.figure.transform
					for k in points.size():
						var p := points[k]
						if split and ink[k].y<0.5: p.z+=0.17*smoothstep(0.43,0.52,p.z)
						var view := transform*p
						if maxf(absf(view.x),absf(view.y))>=press.lens.size*0.5: errors+=1
	print("ORBIT poses=",poses," errors=",errors)
	press.free()
	quit(errors)
