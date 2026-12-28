extends RefCounted
## One recorder per physical actor. The read head never consults the current leader.
const LIMIT := 180
const LIFE := 3.0
var history := PackedVector3Array()
var echo := PackedVector3Array()
var color := Color.WHITE
var remaining := 0.0
var fire_x := -INF

func record(pos: Vector3) -> void:
	if history.size()>=LIMIT:
		history.remove_at(0)
	history.append(pos)

func freeze(tint: Color) -> void:
	echo = history
	history = PackedVector3Array()
	color = tint
	remaining = LIFE

func tick(dt: float) -> void:
	if remaining>0:
		remaining = maxf(0,remaining-dt)
		if remaining==0:
			echo.clear()

func reset(reviving: bool) -> void:
	fire_x = -INF
	history.clear()
	if not reviving:
		echo.clear()
		remaining = 0
