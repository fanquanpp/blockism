"""Reindex authored sections without changing existing save keys."""
from pathlib import Path
import json, re

root = Path(__file__).resolve().parents[1]
world = root / "scenes/world"
book = root / "scripts/journey/chapters.json"
trial = root / "tests/traverse.gd"
read = lambda f: f.read_text(encoding="utf8")
def write(f, s):
    f.write_text(s.rstrip()+"\n", encoding="utf8", newline="\n")

chapters = json.loads(read(book))[:34]
a, b = read(trial).split("const ROUTES := ")
recipes, tail = b.split("\n]",1)
routes = json.loads(recipes+"\n]")[:34]
paths = [f"strips/s{i:02}.tscn" for i in range(1,35)]
for group in ["first","middle","last","grove","glass","star","folds"]:
    for entry in json.loads(read(root/f"tests/{group}.json")):
        paths.append("suites/"+entry.pop("file"))
        routes.append(entry.pop("route"))
        chapters.append(entry)
if len({entry["title"] for entry in chapters}) != len(chapters):
    raise ValueError("Each journal entry needs a unique title")
if len(routes) != len(paths) or len(set(paths)) != len(paths):
    raise ValueError("Expected one movement recipe per scene")
order = sorted(range(len(paths)),key=lambda n:chapters[n].get("after",n+1))
positions = {}
x = 0
for i in order:
    positions[i] = x
    x += float(re.search(r"^length = (.+)",read(world/paths[i]),re.M)[1])
    chapters[i]["rank"] = len(positions)-1
scene = world / "City.tscn"
header = read(scene).split('[ext_resource type="PackedScene"')[0]
nodes = '\n[node name="City" type="Node3D"]\nscript = ExtResource("assembler")\n'
for i,path in enumerate(paths):
    key = Path(path).stem
    name = re.search(r'^landmark = "(.+)"',read(world/path),re.M)[1]
    header += f'[ext_resource type="PackedScene" path="res://scenes/world/{path}" id="{key}"]\n'
    nodes += f'\n[node name="{key}_{name}" parent="." instance=ExtResource("{key}")]\nposition = Vector3({positions[i]:g}, 0, 0)\n'
write(scene,header+nodes)
write(book,json.dumps(chapters,indent=1,ensure_ascii=False))
write(trial,a+"const ROUTES := "+json.dumps(routes,indent="\t")+tail)
print(len(paths),x)
