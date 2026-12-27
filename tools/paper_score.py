import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
entries = []

def begin(folder, key):
    global DEST, prefix
    prefix = key
    DEST = ROOT / 'scenes/world/suites' / folder
    DEST.mkdir(parents=True, exist_ok=True)
    entries.clear()


def quote(v):
    if isinstance(v, tuple):
        return 'Vector2(%g, %g)' % v
    return json.dumps(v, ensure_ascii=False)


def suite(after, title, caption, margin, cast, length, hint):
    global entry, parts, span
    span = length
    entry = dict(after=after, file=f'{DEST.name}/{prefix}{len(entries)+1:02}.tscn',
                 title=title, caption=caption, margin=margin)
    assert 60 <= span <= 100 and len(set(cast)) == len(cast) <= 6
    parts = [f'''[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/world/city_section.gd" id="root"]
[ext_resource type="Script" path="res://scripts/world/city_piece.gd" id="piece"]

[node name="{title}" type="Node3D"]
script = ExtResource("root")
length = {float(length)}
cast = PackedInt32Array({", ".join(map(str,cast))})
hint = {quote(hint)}
landmark = {quote(title)}
''']


def part(kind, x, y, width, height, circuit='', pigment=-1, order=0, instruction='', **fields):
    assert 0.05 <= width <= 80 and height > 0 and 0 <= x <= span
    attrs = dict(kind=kind, width=round(width, 3), height=height)
    if circuit:
        attrs['circuit'] = circuit
    if pigment != -1:
        attrs['pigment'] = pigment
    if order:
        attrs['order'] = order
    if instruction:
        attrs['instruction'] = instruction
    attrs.update(fields)
    lines = [f'[node name="{len(parts):02}_{kind}" type="Node3D" parent="."]',
             f'position = Vector3({x:g}, {y:g}, 0)', 'script = ExtResource("piece")']
    parts.append(''.join(a+'\n' for a in lines) + ''.join(
        f'{k} = {quote(v)}\n' for k,v in attrs.items()))


def land(*ledges):
    for start,end,y in ledges:
        part("floor",start,y,end-start,0.55)


def ledge(x,end,y,kind="thin",c='',pigment=-1,**opts):
    part(kind,x,y,end-x,.18,c,pigment,**opts)


def pad(x,y,c,actor=-1,pair=0,msg=''):
    part("pad",x-.83,y,1.66,.18,c,actor,pair,msg)


def lock(x,c,msg='',kind="door"):
    part(kind,x,9,.39,10,c,instruction=msg)


def ceiling(x,stop,ring,c='sky',pair=0,msg=''):
    land((x,stop,6.23))
    part('gravity',ring-.96,4.72,1.92,1.25,c,2,pair,msg)


def music(c,*notes):
    for i,(x,y,tone) in enumerate(notes,1):
        part('keys',x-.85,y,1.7,.16,c,order=i,note=tone)


def mark(x,y):
    part('mark',x-.22,y,.44,.60)


def light(x,c,y=0,w=3.1,drift=.95):
    part('eye',x,y,w,5.2,c,travel=(drift,0))


def post(kind,x,y,c='',msg=''):
    part(kind,x,y,.55,.5,c,instruction=msg)


def sheet(x,end,y,c,msg=''):
    ledge(x,end,y,'trace',c,instruction=msg)


def roll(x,stop,y,dx,dy,c='',period=4):
    part('mover',x,y,stop-x,.4,c,travel=(dx,dy),period=period)


def done(actions):
    assert actions.endswith(' end') and sum('kind = "mark"' in p for p in parts)==1
    entry['route'] = ' '.join(actions.split())
    entries.append(entry)
    (DEST / Path(entry['file']).name).write_text('\n'.join(parts), encoding='utf-8')
