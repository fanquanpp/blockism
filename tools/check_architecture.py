"""Run from the project root before export."""
from pathlib import Path
import json
import re
import subprocess
import sys
from device_templates import sync

try:
    kinds = sync()
except ValueError as error:
    sys.exit(str(error))

def data(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))

def require(ok, message):
    if not ok:
        sys.exit(message)

for pattern, limits in data("tests/dependency_limits.json").items():
    for path in Path("scripts").rglob("*.gd"):
        count = len(re.findall(pattern,path.read_text(encoding="utf-8")))
        require(count<=limits.get(path.as_posix(),0), f"New direct access to {pattern} in {path}")

rooms = data("data/room_index.json")
ids = data("data/streets.json")
require(set(rooms)==set(ids) and len(ids)==len(rooms),"Street registry mismatch")
graph = {row["id"]:row for row in rooms.values()}
require(len(graph)==len(ids),"Duplicate content id")
seen = set()
last, current = "", rooms[ids[0]]["id"]
while current:
    require(current in graph and current not in seen, f"Invalid exit to {current}")
    row = graph[current]
    require(row["west"]==last and Path(row["path"][6:]).is_file(), f"Broken reverse link or room {current}")
    require(row["cast"] and len(row["cast"])==len(set(row["cast"])) and set(row["cast"])<=set(range(6)),current)
    require(set(row["kinds"])<=kinds, f"Unknown device in {current}")
    seen.add(current)
    last, current = current, row["east"]
require(seen==set(graph),"Unreachable street")
pages = data("data/story_rooms.json")
lines = data("scripts/journey/chapter_one.json")
require(len({p["id"] for p in pages})==len(pages),"Duplicate page")
for p in pages:
    require(p["entry"] in seen and 0<=p["dialogue"]<len(lines),p["id"])
    require(0<=p["opening"]<=len(lines[p["dialogue"]]["lines"]),p["id"])
    require(all(k["kind"] in kinds for k in p["pieces"]),p["id"])
    require(all(k["width"]>0 and k["height"]>0 and k["role"] in range(-1,6) for k in p["pieces"]),p["id"])
events = data("data/story_events.json")
require(set(events)=={page["id"] for page in pages},"Missing or orphan story event")
for page in pages:
    event = events[page["id"]]
    require(event["handler"]==page["event"] and 0<event["exit_x"]<=20,page["id"])
    require(all(0<=line<=len(lines[page["dialogue"]]["lines"]) for line in event.get("lines",[])),page["id"])
duets = data("data/duet_rooms.json")
require(len({room["id"] for room in duets})==len(duets),"Duplicate duet")
for room in duets:
    require(len(set(room["cast"]))==len(room["cast"])==2 and set(room["cast"])<=set(range(6)),room["id"])
    require(room["width"]>=room["length"]>0 and room["height"]>0,room["id"])
for path in Path("scripts").rglob("*.gd"):
    if path.name!="session_controller.gd":
        require(not re.search(r"\bsession\.(location|lifecycle|session_type|changing|epoch|pause_reason|hub)\s*=(?!=)",path.read_text(encoding="utf-8")),f"Session write outside owner: {path}")
presets = Path("export_presets.cfg").read_text(encoding="utf8")
filters = re.findall(r'^exclude_filter="(.*)"$',presets,re.M)
require(filters and all({"tools/*","tests/*"}<=set(f.split(",")) for f in filters),"Developer tools must not ship")
for path in Path("scripts").rglob("*.gd"):
    require("res://tools/workbench" not in path.read_text(encoding="utf8"),f"Unexpected developer entry in {path}")
if subprocess.run([sys.executable, "tools/rule_id.py", "--check"]).returncode:
    sys.exit(1)
print(f"OK {len(rooms)} streets, {len(pages)} pages, LAN fingerprint and dependency limits")
