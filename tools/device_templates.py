"""Compile device traits to static arrays and keep the Godot inspector in sync."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FLAGS = ("inlays", "solid", "thin", "zones", "grouped")


def compile_devices(rows):
    roles = re.findall(r"characters/([a-z]+)\.tres", (ROOT/"scripts/data/geometries.gd").read_text())
    kinds, owners, back = [], {}, []
    groups = {flag: [] for flag in FLAGS}
    if not isinstance(rows, list) or not rows:
        raise ValueError("Expected nonempty device list")
    for row in rows:
        if not isinstance(row, dict) or set(row)-{"kind","role","flags","background"}:
            raise ValueError(f"Unknown device fields: {row}")
        kind, flags = row.get("kind"), row.get("flags")
        if not isinstance(kind, str) or not re.fullmatch("[a-z][a-z_0-9]*", kind) or kind in kinds:
            raise ValueError(f"Duplicate or invalid kind: {kind}")
        if not isinstance(flags,list) or any(f not in FLAGS for f in flags) or len(set(flags))!=len(flags):
            raise ValueError(f"Invalid traits for {kind}")
        if "thin" in flags and "solid" not in flags:
            raise ValueError(f"{kind} requires solid for one-way collision")
        if not isinstance(row.get("background",False),bool):
            raise ValueError(f"Expected boolean for {kind}.background")
        if "role" in row:
            if row["role"] not in roles:
                raise ValueError(f"Unknown role for {kind}")
            owners[kind] = roles.index(row["role"])
        kinds.append(kind)
        for flag in flags:
            groups[flag].append(kind)
        if row.get("background"):
            back.append(kind)
    values = {"KINDS":kinds, **{k.upper():v for k,v in groups.items()}, "ROLES":owners, "BACKGROUND":back}
    text = "@tool\nextends RefCounted\n## Generated from data/devices.json by tools/blockism.py sync.\n"
    for name, value in values.items():
        text += "const "+name+" := "+json.dumps(value,separators=(",",":"))+"\n"
    text += "\nstatic func layer(kind: String) -> int:\n\treturn 2 if kind in INLAYS else (0 if kind in BACKGROUND else 1)\n"
    return text, kinds


def sync(write=False):
    catalog = ROOT/"scripts/world/device_catalog.gd"
    inspector = ROOT/"scripts/world/city_piece.gd"
    source, kinds = compile_devices(json.loads((ROOT/"data/devices.json").read_text("utf8")))
    enum = "@export_enum("+",".join(map(json.dumps,kinds))+") var kind"
    body, n = re.subn(r"@export_enum\([^\n]+\) var kind",enum,inspector.read_text("utf8"))
    if n!=1:
        raise ValueError("Cannot locate CityPiece.kind")
    for file, expected in [(catalog,source),(inspector,body)]:
        if file.read_text("utf8")!=expected:
            if not write:
                raise ValueError(f"Stale {file.name}. Run python tools/blockism.py sync")
            file.write_text(expected,encoding="utf8",newline="\n")
    return set(kinds)
