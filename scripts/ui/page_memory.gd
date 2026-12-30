extends Sprite2D
## One copy of the last composited frame, only on a discontinuous page change.
## Includes the previous blend when interrupted. Never read pixels back to the CPU.
var capture: Texture2DRD
var elapsed := 0.0
var duration := 0.0
var viewport_size := Vector2.ZERO

func _ready() -> void:
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = preload("res://shaders/page_memory.gdshader")
	hide()
	set_process(false)

func remember(seconds: float) -> void:
	var rd := RenderingServer.get_rendering_device()
	# Compatibility rendering and dedicated render threads use the opaque pleats alone.
	if not rd or not RenderingServer.is_on_render_thread() or Engine.get_frames_drawn()==0:
		return
	var source := RenderingServer.texture_get_rd_texture(get_viewport().get_texture().get_rid())
	if not source.is_valid(): return
	var fmt := rd.texture_get_format(source)
	if not (fmt.usage_bits & RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT): return
	if fmt.format!=RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM: return
	var size := Vector2(fmt.width,fmt.height)
	if texture and size!=texture.get_size(): release()
	if not texture:
		fmt.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
		var buffer := rd.texture_create(fmt,RDTextureView.new())
		if not buffer.is_valid(): return
		capture = Texture2DRD.new()
		capture.texture_rd_rid = buffer
		texture = capture
	if rd.texture_copy(source,capture.texture_rd_rid,Vector3.ZERO,Vector3.ZERO,Vector3(size.x,size.y,1),0,0,0,0)!=OK:
		release()
		return
	viewport_size = get_viewport_rect().size
	scale = viewport_size/size
	elapsed = 0
	duration = seconds
	modulate.a = 1
	show()
	set_process(true)

func _process(dt: float) -> void:
	elapsed += minf(dt,0.05)
	if SettingsManager.reduced_motion or viewport_size!=get_viewport_rect().size or elapsed>=duration:
		release()
	else:
		modulate.a = 1.0-smoothstep(0,duration,elapsed)

func release() -> void:
	hide()
	set_process(false)
	if not capture: return
	texture = null
	var buffer := capture.texture_rd_rid
	capture = null
	if buffer.is_valid():
		RenderingServer.get_rendering_device().free_rid(buffer)

func _exit_tree() -> void:
	release()
