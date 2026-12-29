extends SceneTree

func _initialize() -> void:
	var expected := ["dash","spring","fall","phase","chalk","knot"]
	var errors := 0
	if Geometries.ALL.size()!=expected.size(): errors+=1
	for i in Geometries.ALL.size():
		var body := Geometries.ALL[i]
		if body.slug!=expected[i] or not body.model or not body.size.is_finite() or body.size.x<=0 or body.size.y<=0:
			push_error("Invalid geometry "+str(i))
			errors+=1
		for value in [body.jump_units,body.base_speed,body.sprint_speed,body.buff_sprint_speed,body.bounce,body.weight,body.carry]:
			if not is_finite(value) or value<0:
				push_error("Invalid physical parameter for "+body.slug)
				errors+=1
		if body.base_speed<=0 or body.gravity_dir not in [-1,1] or (body.can_jump and body.jump_units<=0):
			push_error("Invalid movement for "+body.slug)
			errors+=1
		if not body.ability or body.ability.kind!=i:
			push_error("Unexpected skill for "+body.slug)
			errors+=1
			continue
		for prop in body.ability.get_property_list():
			if prop.type!=TYPE_FLOAT or prop.hint!=PROPERTY_HINT_RANGE: continue
			var bounds := String(prop.hint_string).split(",")
			var value: float = body.ability.get(prop.name)
			if not is_finite(value) or value<float(bounds[0]) or value>float(bounds[1]):
				push_error(body.slug+"."+prop.name+" outside Inspector range")
				errors+=1
		print("SKILL ",body.slug," ",GeometryDef.Ability.Kind.keys()[body.ability.kind])
	var kinds := CityPiece.Catalog.KINDS
	for kind in kinds:
		var piece := CityPiece.new()
		piece.kind = kind
		if piece.role()>=expected.size() or CityPiece.Catalog.layer(kind) not in [0,1,2]: errors+=1
		piece.free()
	print("TEMPLATES roles=",expected.size()," devices=",kinds.size()," errors=",errors)
	quit(int(errors>0))
