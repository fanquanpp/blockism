extends SceneTree
# Run with godot --headless --script tools/bake_icon.gd. Only the launcher
# layers use the Android mask inset. The desktop icon uses the full drawing.
const ROOT := "res://assets/brand/"
func _initialize() -> void:
	var svg := FileAccess.get_file_as_string(ROOT+"blockism.svg")
	var header := svg.get_slice("<!-- sky -->",0)
	var background := svg.get_slice("<!-- sky -->",1).get_slice("<!-- runner -->",0)
	var runner := svg.get_slice("<!-- runner -->",1).get_slice("<!-- end -->",0)
	var inset := '<g transform="translate(102.4 102.4) scale(0.60)">'
	var mono := '<g transform="translate(0 39) rotate(-22 256 256)"><path fill="white" fill-rule="evenodd" d="M156 69H383V302H156Z M187 98V212H225V98Z M36 326H476L426 364H80Z M62 177H135V204H88Z M31 229H135V249H50Z"/></g>'
	var jobs := {
		"res://icon.png":[svg,256],
		ROOT+"icon_192.png":[svg,192],
		ROOT+"icon_bg_432.png":[header+background+"</svg>",432],
		ROOT+"icon_fg_432.png":[header+inset+runner+"</g></svg>",432],
		ROOT+"icon_mono_432.png":[header+inset+mono+"</g></svg>",432]
	}
	for file in jobs:
		var image := Image.new()
		var size: int = jobs[file][1]
		if image.load_svg_from_string(jobs[file][0],3.0)!=OK:
			quit(1)
			return
		image.resize(size,size,Image.INTERPOLATE_LANCZOS)
		if image.save_png(file)!=OK:
			quit(1)
			return
	quit()
