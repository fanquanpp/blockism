"""Run from the project root before export."""
from pathlib import Path
import json
import production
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
album = data("data/resonance.json")
recipes = data("tests/resonance_routes.json")
require(len(album)==len(recipes)==24 and {entry["id"] for entry in album}==set(recipes),"Invalid resonance catalog")
for i, entry in enumerate(album):
    name = entry["id"]
    require(0<=entry["scenery"]<len(rooms),name)
    category = ["motion","duo","trio","fork","final"][sum(i>=n for n in (6,12,18,21))]
    require(entry["category"]==category and len(entry["title"])==len(entry["task"])==3,name)
    cast = entry["cast"]
    require(len(cast)==len(set(cast)) and set(cast)<=set(range(6)) and len(cast)>0,name)
    require(len(cast)=={"motion":1,"duo":2,"trio":3,"fork":2}.get(category,len(cast)),name)
    require(recipes[name].endswith(" end") and int(recipes[name].split()[0]) in cast,name)
    require(all(p[0] in kinds and p[3]>0 and p[4]>0 and (len(p)<7 or p[6] in cast) for p in entry["pieces"]),name)
    require(all(any(p[0]=="floor" and p[1]<=x<=p[1]+p[3] and p[2]<=0 for p in entry["pieces"]) for x in [1.45,entry["length"]-0.75]),name)
workshop = data("data/workshop.json")
keys = {item["id"] for item in workshop}
require(len(keys)==len(workshop) and not keys & {"classic","again","studio"}, "Invalid workshop id")
for item in workshop:
    key, cast = item["id"], item["cast"]
    require(item["revision"]>0 and len(item["hints"])==3, key)
    texts = [item[field] for field in ("title","task","success","result","recovery")] + item["hints"]
    if item["kind"]=="solo":
        require(item["street"] in graph and graph[item["street"]]["cast"]==cast, key)
        texts.append(item["bonus"])
    elif item["kind"]=="pair":
        require(cast=={"relay":[1,0],"ferry":[5,4]}.get(key), key)
    else:
        require(item["kind"]=="board" and cast in ([0],[2],[5]), key)
        faces = item["faces"]
        require(len(faces)==(2 if cast==[2] else 1) and faces[0][0][0]=="S", key)
        require(all(len(face)==5 and all(len(row)==5 for row in face) for face in faces), key)
        tiles = "".join(row for face in faces for row in face)
        require(set(tiles)<=set(".#SEO*") and all(tiles.count(c)==1 for c in "SE*"), key)
        require(tiles.count("O")== (2 if cast==[5] else 0), key)
    require(all(len(t)==3 and all(s.strip() for s in t) for t in texts), f"Missing translation in {key}")
creases = data("data/creases.json")
require(len(creases)==36 and len(keys | {r["id"] for r in creases})==len(keys)+36, "Crease IDs")
layouts=set()
for i,row in enumerate(creases):
    key=row["id"]
    cast=row["cast"]
    require(len(set(cast))==len(cast)==len(row["layers"])==1+i//12 and set(cast)<=set(range(6)),key)
    require(row["revision"]>0 and len(row["title"])==3 and row["gold_par"]>row["par"]>0,key)
    require(sum(layer["par"] for layer in row["layers"])==row["par"],key)
    require(sum(layer["gold"] for layer in row["layers"])==row["gold_par"],key)
    n=len(row["layers"][0]["faces"][0])
    require(n in (4,5,6),key)
    for j,layer in enumerate(row["layers"]):
        faces=layer["faces"]
        require(len(faces)==1+int(cast[j]==2) and all(len(f)==n and all(len(line)==n for line in f) for f in faces),key)
        front="".join(faces[0])
        require(front not in layouts and set(front)<=set(".#SEJL|+O*@") and (len(faces)==1 or set("".join(faces[1]))<=set(".#")),key)
        layouts.add(front)
        require(front.count("E")==front.count("S")==1 and front.count("*")==int(j==len(cast)-1),key)
        require(front.count("L")==int(j>0) and (j==0 or front.index("L")==prior),key)
        prior=front.index("E")
        require(front.count("@")==2*int(j==2),key)
        for symbol,role,count in (("J",1,2),("|",3,1),("+",4,1),("O",5,2)):
            require(front.count(symbol)==count*int(role==cast[j]),key)
pages = data("data/story_rooms.json")
lines = data("scripts/journey/chapter_one.json")
require(len({p["id"] for p in pages})==len(pages),"Duplicate page")
for p in pages:
    require(p["entry"] in seen and 0<=p["dialogue"]<len(lines),p["id"])
    require(all(k["kind"] in kinds for k in p["pieces"]),p["id"])
    require(all(k["width"]>0 and k["height"]>0 and k["role"] in range(-1,6) for k in p["pieces"]),p["id"])
try:
    production.load()
except ValueError as error:
    sys.exit(str(error))
duets = data("data/duet_rooms.json")
require(len({room["id"] for room in duets})==len(duets),"Duplicate duet")
require(len(duets)==18 and len({tuple(sorted(room["cast"])) for room in duets})>=10,"Duet album coverage")
for room in duets:
    require(room.get("revision", 0)>0, room["id"])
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
print(f"OK {len(rooms)} streets, {len(pages)} pages, {len(workshop)} workshop entries, {len(album)} resonance modules, LAN fingerprint and dependency limits")
