@tool
extends RefCounted
## Generated from data/devices.json by tools/blockism.py sync.
const KINDS := ["floor","thin","wall","grey","memory","trace","mover","ice","timed","speed","keys","pad","gravity","door","eye","rope","swing","pigment","veil","catch","mark","water","lift","knot","negative","cinder","chime","scale","bellows","stamp","relay","ghost","fold"]
const INLAYS := ["ice","speed","keys","pad","water","scale","bellows","stamp","relay"]
const SOLID := ["floor","thin","wall","memory","trace","mover","timed","door","pigment","lift","cinder"]
const THIN := ["thin","memory","trace","timed","pigment","lift","cinder"]
const ZONES := ["grey","ice","veil"]
const GROUPED := ["chime","scale","bellows","stamp","relay","ghost"]
const ROLES := {"wall":3,"trace":4,"gravity":2,"rope":5,"swing":5,"water":2,"knot":5,"ghost":3}
const BACKGROUND := ["floor","mover"]

static func layer(kind: String) -> int:
	return 2 if kind in INLAYS else (0 if kind in BACKGROUND else 1)
