extends SubViewport
## One orthographic pass, active only for an open portrait or a live boss.
const PLATES=preload("res://assets/models/expedition.glb")
const CONTOUR=preload("res://scripts/art/contour_mesh.gd")
const NAMES=["Gale","Dawn","Tide","Curtain","Page","Moor","Cutter","Pendulum","Binder"]
const STOCK=preload("res://assets/ink/rag_stock.png")
var stage:=Node3D.new()
var fold:=MeshInstance3D.new()
var actor:=MeshInstance3D.new()
var ink:=ShaderMaterial.new()
var paper:=ShaderMaterial.new()
var shapes:Array[Mesh]=[]
var small:=false
var compact:=false
static var shared_shapes:Array[Mesh]=[]
var role:=-1
var last:=Vector3.INF
var camera:=Camera3D.new()

func _ready() -> void:
	own_world_3d=true
	transparent_bg=true
	render_target_update_mode=UPDATE_DISABLED
	msaa_3d=Viewport.MSAA_DISABLED if compact else Viewport.MSAA_2X
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.12
	camera.position.z=5
	add_child(camera)
	stage.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(stage)
	stage.add_child(fold)
	stage.add_child(actor)
	if shared_shapes.is_empty():
		var src:=PLATES.instantiate()
		for id in NAMES:
			var part:=src.find_child(id,true,false) as MeshInstance3D
			shared_shapes.append(part.mesh)
		src.free()
	shapes=shared_shapes
	ink.shader=preload("res://shaders/portrait_stock.gdshader")
	paper.shader=preload("res://shaders/expedition_paper.gdshader")
	for material in [ink,paper]:material.set_shader_parameter("fibres",STOCK)
	actor.material_override=ink
	fold.material_override=paper

func pose(index:int,t:float,turn:float) -> void:
	var boss:=index>=6
	var angle:=Vector3(-0.16+0.06*sin(t),turn+0.36*sin(t*0.67+0.8),0)
	if boss:angle=Vector3(0.08,0.18*sin(2*t),t*0.9 if index==6 else sin(t*1.4)*0.11)
	if role==index and last.is_equal_approx(angle):return
	if role!=index:
		role=index
		size=(Vector2i(128,128) if compact else Vector2i(192,192)) if boss or small else (Vector2i(320,320) if compact else Vector2i(512,512))
		actor.visible=not boss
		fold.mesh=shapes[index]
		var color:=Color("d13b25")
		if not boss:
			var def:=Geometries.get_def(index)
			color=def.color
			actor.mesh=CONTOUR.get_print(def.model)
			var aspect:=def.size.x/def.size.y
			actor.scale=Vector3(aspect,1,aspect)*minf(1.2,1.26/aspect)
			actor.position.z=0.29
			if small:actor.scale*=1.17
			ink.set_shader_parameter("dye",color)
		paper.set_shader_parameter("pigment",color)
	last=angle
	stage.rotation=angle
	fold.rotation.z=0.0 if boss else sin(t*0.75)*0.055
	render_target_update_mode=UPDATE_ONCE