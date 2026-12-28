"""Hand-authored world coordinates and editorial captions for the printworks.

Run `python tools/score_first.py` to write only the first act's scene files and
its route sheet. Each score names the playable edges as (left, top, right).
There are no production-time Python dependencies or random platform templates.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "scenes/world/suites/first"
MANIFEST = ROOT / "tests/first.json"
OUT.mkdir(parents=True, exist_ok=True)
sheets = []


def encode(v):
    if isinstance(v, tuple):
        return "Vector2(%g, %g)" % v
    if isinstance(v, float):
        return "%g" % v
    return json.dumps(v, ensure_ascii=False)


class Score:
    def __init__(self, after, length, cast, title, place, caption, margin, hint):
        self.length = length
        self.cast = cast
        self.hint = hint
        self.place = place
        self.parts = []
        self.info = dict(after=after, file="first/f%02d.tscn" % (len(sheets)+1),
                         title=title, caption=caption, margin=margin)

    def put(self, kind, x, y, w, h, **options):
        assert 0 <= x < self.length and w > 0 and x+w <= self.length+0.001
        self.parts.append((x, y, dict(kind=kind, width=w, height=h, **options)))

    def ground(self, *spans):
        for left, y, right, *depth in spans:
            self.put("floor", left, y, right-left, depth[0] if depth else 0.58)

    def slips(self, *spans):
        for left, y, right in spans:
            self.put("thin", left, y, right-left, 0.16)

    def gate(self, x, link):
        self.put("door", x, 9, 0.36, 11.4, circuit=link)

    def pad(self, x, y, link, actor=-1, pair=False, tip=""):
        self.put("pad", x-0.81, y, 1.62, 0.17, circuit=link, pigment=actor,
                 order=int(pair), instruction=tip)

    def tiles(self, link, *spans):
        for left, y, right in spans:
            self.put("lift", left, y, right-left, 0.21, circuit=link)

    def ceiling(self, left, right, underside=5.7):
        self.ground((left, underside+0.53, right, 0.53))

    def ring(self, x, link, underside=5.7, pair=False, tip=""):
        self.put("gravity", x-0.9, underside-1, 1.8, 1.35,
                 circuit=link, pigment=2, order=int(pair), instruction=tip)

    def leaf(self, x, y, w, actor, link):
        self.put("pigment", x, y, w, 0.2, pigment=actor, circuit=link)

    def keys(self, link, *bricks):
        for order, (x, y, note, *actor) in enumerate(bricks, 1):
            self.put("keys", x-0.82, y, 1.64, 0.15, circuit=link, order=order,
                     note=note, pigment=actor[0] if actor else -1)

    def pulse(self, x, y, w, offset=0, period=4):
        self.put("timed", x, y, w, 0.19, period=period, order=offset)

    def ferry(self, x, y, w, dx, dy, period=4, link=""):
        self.put("mover", x, y, w, 0.38, travel=(dx,dy), period=period, circuit=link)

    def mark(self, x, y):
        self.put("mark", x-0.22, y+0.2, 0.44, 0.62)

    def write(self, route):
        assert route.endswith(" end")
        assert sum(node["kind"] == "mark" for x,y,node in self.parts) == 1
        assert any(x == y == 0 and d["kind"] == "floor" and d["width"] >= 4
                   for x,y,d in self.parts)
        assert any(abs(x+d["width"]-self.length) < 0.01 and y == 0 and d["kind"] == "floor"
                   for x,y,d in self.parts)
        assert all(d.get("pigment",-1) in [-1,*self.cast] for x,y,d in self.parts)
        text = [
            '[gd_scene format=3]', '',
            '[ext_resource type="Script" path="res://scripts/world/city_section.gd" id="root"]',
            '[ext_resource type="Script" path="res://scripts/world/city_piece.gd" id="piece"]', '',
            f'[node name="{self.place}" type="Node3D"]', 'script = ExtResource("root")',
            'length = %g' % self.length,
            'cast = PackedInt32Array(%s)' % ", ".join(map(str,self.cast)),
            'hint = ' + encode(self.hint), 'landmark = ' + encode(self.place),
        ]
        for n,(x,y,data) in enumerate(self.parts, 1):
            name = "%02d_%s" % (n,data["kind"])
            text.extend(["",f'[node name="{name}" type="Node3D" parent="."]',
                         "position = Vector3(%g, %g, 0)" % (x,y),'script = ExtResource("piece")'])
            text.extend(k+" = "+encode(v) for k,v in data.items() if v != "")
        filename = OUT.parent / self.info["file"]
        filename.write_text("\n".join(text)+"\n",encoding="utf-8",newline="\n")
        self.info["route"] = route
        sheets.append(self.info)


# I. Wrong-side-up. Let the player learn where a second jump belongs before the
# first consequential pit. The upper shelf spans the lower route to the seal.
s = Score(1, 64, [0], "漏印", "晒纸台",
          "滚筒过去了，纸上剩下一个红点。", "它跑了两步。原来句号也可以往前走。",
          "从梁的边沿起跳。在空中再跳一次，就能跨过宽缝。")
s.ground((0,0,7), (8,0.7,12), (13.1,1.5,17.5), (18.7,0.5,25), (26,0,31),
         (32.2,-0.6,36.4), (38.1,0,43), (45.6,0,50.8), (51.7,1,55), (57,0,64))
s.slips((14,3.25,17.5), (18.4,4.3,22), (23,3.4,26), (30,2,33), (34.4,1.6,37.6))
s.mark(20.3,4.3)
s.write("0 m6.4 j9.8 m11.5 j15 m17 j20.4 m24.4 j27.7 m30.4 j33.8 m36 j39.6 "
        "m42.5 d47.1 m50.35 j53 m54.6 j58.6 end")

# Climb above a long paper trough, either from the left or by doubling back
# through its right-hand steps. The release pad winds out a stair to the exit.
s = Score(1, 67, [0], "向光那面", "天窗厂房",
          "高处有一小片纸比别处亮。", "天窗开过一次，落下的灰尘还在慢慢排队。",
          "踩亮天窗下的踏板，右侧的纸梯就会展开。")
s.ground((0,0,9.5), (11,1.25,16), (17.5,0,36.5), (45.5,2,50),
         (51.5,1,54.6), (56.4,-0.4,60), (61,0,67))
s.slips((17.5,2.9,21.4), (22.5,4.15,27.3), (28.6,3,32.6), (30.3,1.5,34))
s.pad(25,4.15,"window",0)
s.gate(35.5,"window")
s.tiles("window",(36.5,0.75,40),(41.4,1.5,44.4))
s.slips((50.5,3.8,53.5), (54.6,4.7,57.9))
s.mark(56,4.7)
s.write("0 m9 j12.7 m15.5 j19.1 m21 j24.8 m27 j30.2 m32.2 j35 m36.1 j38.7 "
        "m39.6 j42.8 m44 j47.1 m49.5 j53 m54.1 j57.8 m59.5 j62.5 end")

# II. A vertical sawtooth cut into the fold, then a low ledge turning back over
# the top. The optional strip on the left rewards climbing before moving on.
s = Score(2, 71, [0], "锯齿", "切边机",
          "刀口每过一次，屋顶就矮一截。", "红贴上断口，才发现每一道切痕都能借力。",
          "靠着竖墙按住跳跃和前进。到达墙顶后再腾空。")
s.ground((0,0,7), (7,3.42,11.3,4.2), (13,1.9,16.5), (18.2,0,23),
         (23,3.6,26.7,4.7), (28.5,2.25,32), (34,-0.3,39), (40.5,-1,44.9),
         (44.9,2.5,49.2,4), (51.6,0.74,56), (58.9,1.5,63), (64.5,0,71))
s.slips((3.2,4.95,6), (11.5,4.8,14.2), (27.4,5.4,31.6), (33,4.4,36.3), (36,1.7,40))
s.mark(4.5,4.95)
s.write("0 m6.4 d9 m10.7 j14.6 m16.1 j20 m22.5 d25 m26.25 j30 m31.6 d35.6 "
        "m38.6 j42.1 m44.4 d46.5 m48.8 d53.5 m55.5 d60.7 m62.6 j66 end")

# An uninterrupted dash from press to press with lower catch shelves beneath
# the first jump. The mid-height color leaf visibly builds a way across.
s = Score(2, 72, [0], "把风借来", "送风管",
          "有人把一张旧纸条塞进了风口。", "纸条上只有一条红线，从左边一直画到了右边。",
          "朝断口起跳，空中再跳一次。横过宽沟时按能力冲刺。")
s.ground((0,0,8), (11.8,0,18.8), (24,0,33), (34.1,1.4,37.1), (38.2,0.5,43),
         (52,1.65,56.5), (60.7,0,72))
s.slips((8.2,-1.3,11.2), (18.9,-1.25,21.6), (22,-0.75,22.9),
        (28.4,3.4,31.7), (32.7,5,35.1))
s.mark(33.9,5)
s.leaf(38.5,3.55,3.2,0,"foil")
s.tiles("foil",(43,0.5,46),(47.8,1.25,50.8))
s.gate(42.5,"foil")
s.put("speed",52.3,1.65,2.8,1)
s.write("0 m7.5 d13.3 m18.15 b27.2 m32.6 d35.5 m36.7 j39.6 d40.6 m42 m45.4 "
        "j49.2 m50.4 j53.5 m56 d62.2 end")

# III. An apprentice's scales. The two bodies can crowd onto the same pan, or
# stand one above the other. After weighing, the carrier and the runner trade jobs.
s = Score(3, 69, [1,0], "多出来的重量", "校纸秤",
          "秤盘等了很久，指针总是差一点。", "黄让出一半位置。指针终于抵到了墨线。",
          "两人一起站上秤盘。先让红踩上红纸片，再让黄去接另一端。")
s.ground((0,0,13),(19,0,39),(41,1.4,45),(46.5,2.4,50.4),(52.6,0,57.5),
         (59,1.25,62.4),(64,0,69))
s.put("scale",6.1,0,4.9,0.2,circuit="weight",order=2,instruction="让两位同伴一起站上秤盘。")
s.tiles("weight",(13,0,19))
s.gate(12.4,"weight")
s.leaf(21,2.75,3.45,0,"cut")
s.gate(26.7,"cut")
s.slips((24.9,4.3,28),(28.6,3.5,31))
s.mark(26.1,4.3)
s.leaf(31.1,2.4,4.2,1,"gold")
s.gate(37,"gold")
s.write("1 m9.45 0 m7.35 j11.55 m20 d22.6 m25 1 m20 j23.4 j26.7 m29.6 d33 m38.5 "
        "d42.5 m44.45 d48.1 m50 j54.35 m57 d60.6 m62 j65.9 end")

# Active transport. The press checks the order of the two bodies while moving.
# Carry the rider all the way to the landing pad, then launch from that stack.
s = Score(3, 65, [1,0], "叠在一起", "骑缝印刷所",
          "纸上的空格只够写一个名字。", "它们把两个名字叠在一起，印章落下，谁也没被盖住。",
          "让红站到黄头上，换黄走过压印处。到高台前再换红起跳。")
s.ground((0,0,25),(26,2.25,30.2),(31.7,0,36),(37.8,-0.8,42),(43,0,47),
         (48.8,0.95,52.6),(55.1,2.5,59),(60.4,0,65))
s.put("stamp",10,0,3.35,0.18,circuit="seal",pigment=0,instruction="红在上，黄在下。换黄带着红穿过印台。")
s.gate(14.6,"seal")
s.slips((17,4.34,22),(22.4,5.45,25.5),(38,2.2,41.8),(42.6,3.6,45))
s.mark(23.7,5.45)
s.pad(19.2,4.34,"type",0)
s.gate(24.9,"type")
s.write("1 m6.5 0 m4.5 j6.5 1 m17.4 0 d19.2 m21 j24.2 m25.3 j28.5 m29.7 j33.2 "
        "m35.6 j39 m41.6 j44.6 m46.5 j50 m52.25 d56.9 m58.55 j62 end")

# The bridge fed by a live pedal reaches the low side of the tower only.
# Returning the power via a high pad permanently raises the lower catwalk.
s = Score(3, 74, [0,1], "先别松手", "临时栈道",
          "黄刚一抬脚，桥就缩了回去。", "红在对面踩下另一个开关。这次黄可以走了。",
          "黄留在踏板上供能。红越过临时桥，从上面放下回程梯。")
s.ground((0,0,10.5),(21.5,0,34),(35.8,1.1,40),(41.6,2.6,45.8),
         (47.3,1.6,51.3),(54.45,0,59),(61,1.3,65.2),(67,0,74))
s.put("relay",5,0,2.2,0.18,circuit="current",pigment=1,instruction="黄踩着踏板，红从它头上跳过去。")
s.tiles("current",(10.5,1,14.6),(16,2.1,20.2))
s.slips((20.75,3,25.1),(15.1,4.5,17.3))
s.mark(16.25,4.5)
s.pad(23,3,"stay",0)
s.tiles("stay",(10.5,0,21.5))
s.gate(26.4,"stay")
s.pad(30.1,0,"brake",1)
s.gate(32.9,"brake")
s.slips((51.3,3.35,54.3),(56,2.55,58.6))
s.write("1 j3.6 m6 0 m4.1 j8 m10 j12.45 m14.1 j17.45 m19.75 j23 1 m30.1 "
        "m33.55 d37.2 m39.55 d43 m45.35 j49 m50.9 d56 m58.5 d62.6 m64.8 j68.8 end")

# IV. Gravity takes the lead. Alternating roof islands keep the blue square
# above the troughs, below the valves, and on its own feet for the last stretch.
s = Score(4, 68, [2], "明暗相间", "倒影廊",
          "对岸有一串脚印，倒挂在水面上。", "每经过一扇窗，蓝都能看见另一个自己从头顶经过。",
          "让蓝在顶面与地面之间往返。金色圆环和蓝色踏板要分别触碰。")
s.ground((0,0,8.5),(14.4,0,24),(32,0,42),(49.6,0,55.8),(61,0,68))
s.ceiling(2,18)
s.ceiling(19.8,35.8,4.8)
s.ceiling(37.9,53.8,6.1)
s.ceiling(53.8,65.8,5.15)
s.ring(11.6,"sky")
s.gate(15.3,"sky")
s.pad(19,0,"land",2)
s.gate(23.6,"land")
s.ring(28.5,"shaft",4.8)
s.gate(34.4,"shaft")
s.put("speed",36.1,0,1.7,0.75)
s.pad(39,0,"field",2)
s.gate(41.4,"field")
s.ring(47.5,"long",6.1)
s.gate(51.3,"long")
s.mark(63.4,4.26)
s.write("2 m5 flip m16.5 flip m22 flip m33.8 flip m40 flip m52.1 flip m54.9 flip m64 flip end")

# The first ring opens a horizontal switchback. Red's low task is visible
# through the boards as the blue companion travels along the rafters.
s = Score(4, 70, [2,0], "鸟的高度", "高架信道",
          "蓝在天上找路，红在地上追着它的影子。", "地上的字要倒过来看。那是一张写给河对面的请柬。",
          "蓝接通屋顶两只铃。让红沿下层走到缺口，向上跳出井口。")
s.ground((0,0,7),(23.5,0,30),(31,1.5,35),(36.5,2.3,40),(42,0,53.5),
         (55,2.8,59.7),(62.7,0,70))
s.ceiling(0,26.6)
for x in [8.7,18.1]:
    s.put("chime",x,4.8,1.4,0.85,pigment=2,circuit="wire")
s.tiles("wire",(7,0,12),(13.5,0.65,17.7),(19.4,0.9,23.5))
s.gate(25.6,"wire")
s.slips((12,2.5,15.6),(16.1,3.3,18.1),(39.1,4.1,41.5))
s.mark(17.45,3.3)
s.leaf(45.5,3.55,4.2,0,"source")
s.gate(51.2,"source")
s.write("2 flip m21 0 m11.45 j15 m17.3 j21 m23.1 j26.5 m29.5 d32.75 m34.6 j38 "
        "m39.5 j43.5 m45 d47.9 m52.9 d56.9 m59.2 d64.3 end")

MANIFEST.write_text(json.dumps(sheets,ensure_ascii=False,indent=2)+"\n",encoding="utf-8",newline="\n")
print(len(sheets),"first-act scenes written")
