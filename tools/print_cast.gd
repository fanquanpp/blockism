extends SceneTree
## Orthographic contact sheet. Reprint after editing character meshes.
func _initialize() -> void:
	print_cast.call_deferred()

func print_cast() -> void:
	var page := SubViewport.new()
	page.size = Vector2i(256, 256)
	page.transparent_bg = true
	page.own_world_3d = true
	page.msaa_3d = Viewport.MSAA_4X
	root.add_child(page)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.04
	camera.position.z = 4
	page.add_child(camera)
	var figure := MeshInstance3D.new()
	page.add_child(figure)
	# Paper fibres are applied to the assembled overview, once per sheet.
	figure.set_instance_shader_parameter("print_pass",1.0)
	for slug in ["dash","spring","fall","phase","chalk","knot"]:
		var geo: GeometryDef = load("res://data/characters/%s.tres" % slug)
		figure.mesh = geo.model
		var extent := geo.size / geo.size.y
		figure.scale = Vector3(extent.x, extent.y, extent.x)
		page.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var img := page.get_texture().get_image()
		if img.save_png("res://assets/ink/%s_print.png" % slug) != OK:
			quit(1)
			return
		print("Printed ", slug)
	quit()
