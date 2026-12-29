@tool
extends RefCounted
## Keep the editor enum in sync via architecture_check.
const KINDS := ["floor","thin","wall","grey","memory","trace","mover","ice","timed","speed","keys","pad","gravity","door","eye","rope","swing","pigment","veil","catch","mark","water","lift","knot","negative","cinder","chime","scale","bellows","stamp","relay","ghost","fold"]
const INLAYS := ["pad","keys","water","ice","speed","stamp","scale","relay","bellows"]
const SOLID := ["floor","thin","memory","trace","mover","timed","wall","door","pigment","lift","cinder"]
const THIN := ["thin","trace","pigment","memory","lift","timed","cinder"]
const ZONES := ["grey","ice","veil"]
const GROUPED := ["chime","scale","bellows","stamp","relay","ghost"]
const ROLES := {"gravity":2,"water":2,"ghost":3,"wall":3,"trace":4,"rope":5,"swing":5,"knot":5}

static func layer(kind: String) -> int:
	return 2 if kind in INLAYS else (0 if kind in ["floor","mover"] else 1)
