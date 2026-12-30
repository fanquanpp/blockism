"""Stamp gameplay and LAN compatibility separately. Paths and LF text are canonical."""
from pathlib import Path
from hashlib import sha256
import json
import sys
import re

ROOT = Path(__file__).resolve().parents[1]
# A relay edition includes course selection, physics, seating, bonuses and geometry.
RELAY = (
    "scenes/world/**/*.tscn", "scripts/entities/**/*.gd",
    "scripts/core/main.gd", "scripts/core/physics_pipeline.gd", "scripts/core/companions.gd",
    "scripts/core/seat_input.gd", "scripts/core/session_controller.gd",
    "scripts/core/roster_controller.gd", "scripts/core/character_manager.gd",
    "scripts/core/room_snapshot.gd", "scripts/core/game_time.gd",
    "scripts/world/*.gd", "scripts/data/*.gd",
    "scripts/journey/chapters.json", "scripts/journey/expedition.gd",
    "scripts/journey/resonance.gd", "data/resonance.json", "scripts/journey/run_effects.gd", "data/streets.json", "data/room_index.json",
    "data/devices.json", "data/environment.json", "data/characters/**/*.tres",
    "data/tuning/**/*.tres",
)
LAN = RELAY + (
    "data/duet_rooms.json", "data/story_rooms.json", "data/story_events.json",
    "scripts/journey/quest_log.gd", "scripts/journey/first_chapter.gd",
    "scripts/journey/duet.gd", "scripts/journey/lan_protocol.gd",
    "scripts/journey/team_link.gd", "scripts/journey/race_link.gd",
)
PRESENTATION = {"city_ink.gd", "player_cosmetics.gd", "presentation.gd", "palette.gd",
                "icon_library.gd", "sfx_spec.gd", "ambience_motif.gd"}


# Workshop geometry and problem statements have individual revisions. Include
# shared movement, collision and timing code, excluding unrelated route pools.
PHYSICS = (
    "scripts/entities/**/*.gd", "scripts/core/physics_pipeline.gd",
    "scripts/core/game_time.gd", "scripts/core/roster_controller.gd",
    "scripts/core/seat_input.gd", "scripts/world/*.gd", "scripts/data/*.gd",
    "data/characters/**/*.tres", "data/devices.json", "data/tuning/**/*.tres",
)
SKILL = PHYSICS + ("scripts/journey/workshop.gd", "scripts/core/main.gd")
BOARD = ("scripts/journey/puzzle_board.gd",)
DUET = SKILL + ("scripts/journey/duet.gd", "scripts/journey/team_link.gd")
METHODS = {
    "main.gd": {"_physics_process", "resolve_room", "on_player_died"},
    "workshop.gd": {"tick", "start", "enter_solo", "finish"},
    "duet.gd": {"_enter", "build", "build_advanced", "ready_pair", "step", "apply_authority"},
}


def workshop_source(path, source, patterns):
    if path.name == "puzzle_board.gd":
        # Omit the localized rules and hint cards.
        source = source[:source.index("const RULES")] + source[source.index("var layers"):]
    if path.name in METHODS:
        names = METHODS[path.name]
        if patterns == DUET and path.name == "workshop.gd":
            names = names | {"build_pair", "supported", "pair_step"}
        blocks = re.split(r"(?=^func )", source, flags=re.M)
        source = "".join(b for b in blocks if b.split("(", 1)[0].removeprefix("func ") in names)
        if not source:
            raise ValueError(f"Missing rule methods: {path}")
    return source


def character_rules(source):
    # Godot may inline a whole mesh on inspector save. Keep collision shape,
    # dimensions, ability and movement properties, independent of artwork.
    properties = {}
    active = False
    for line in source.splitlines():
        if line.startswith("["):
            active = line == "[resource]" or line.startswith('[sub_resource type="Resource"')
        elif active and " = " in line:
            key, value = line.split(" = ", 1)
            if key not in {"model", "color", "name", "full_name", "note", "role", "traits", "script"}:
                properties[key] = value
    return json.dumps(properties, sort_keys=True)


def fingerprint(patterns, root=ROOT):
    digest = sha256()
    for pattern in patterns:
        files = sorted(root.glob(pattern), key=lambda p: p.as_posix())
        if not files:
            raise ValueError(f"Missing rule source: {pattern}")
        for path in files:
            if path.name in PRESENTATION:
                continue
            digest.update(path.relative_to(root).as_posix().encode() + b"\0")
            source = path.read_text("utf-8")
            if path.parent.name == "characters" and path.suffix == ".tres":
                source = character_rules(source)
            if patterns in (SKILL, BOARD, DUET):
                source = workshop_source(path, source, patterns)
            digest.update(source.encode() + b"\0")
    return int(digest.hexdigest()[:8], 16)


if __name__ == "__main__":
    stamp = json.dumps({"id": fingerprint(LAN), "relay": fingerprint(RELAY),
                        "skill": fingerprint(SKILL), "board": fingerprint(BOARD), "duet": fingerprint(DUET)}) + "\n"
    target = ROOT / "data/rule_id.json"
    if "--check" in sys.argv:
        if target.read_text() != stamp:
            sys.exit("Stale rules fingerprint. Run python tools/rule_id.py")
    else:
        target.write_text(stamp, encoding="utf-8", newline="\n")
