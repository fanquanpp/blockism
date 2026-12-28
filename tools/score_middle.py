"""Authoring score for the reverse side of the city, between 背光 and 无声的井.

Every station has an independent hand-set silhouette. Coordinates are in the
local space of CitySection; slabs use (left, right, surface height), and the
switch helpers use a centre so puzzles remain aligned when moving a platform.
Run python tools/score_middle.py to rebuild these native Godot scenes and
their separate input-only rehearsal. No Python dependency at runtime.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "scenes/world/suites/middle"
SCORES = []
SCRIPTS = """[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/world/city_section.gd" id="root"]
[ext_resource type="Script" path="res://scripts/world/city_piece.gd" id="piece"]
"""


def quote(t):
    return json.dumps(t, ensure_ascii=False)


def fmt(x):
    return f"{x:.4f}".rstrip("0").rstrip(".")


class Station:
    def __init__(self, after, title, caption, margin, landmark, length, cast, hint):
        self.after, self.title = after, title
        self.caption, self.margin = caption, margin
        self.landmark, self.length = landmark, length
        self.cast, self.hint = cast, hint
        self.pieces = []

    def add(self, kind, x, y, w, h, link="", pigment=-1, order=0, cue="", **opts):
        assert w > 0 and h > 0 and x >= 0 and x + w < self.length + 0.01, (self.title, x, w)
        assert 0 <= order <= 8
        assert pigment == -1 or pigment in self.cast
        if link:
            opts["circuit"] = link
        if pigment >= 0:
            opts["pigment"] = pigment
        if order:
            opts["order"] = order
        if cue:
            opts["instruction"] = cue
        self.pieces.append((kind, x, y, w, h, opts))

    def slabs(self, *places):
        for a, b, *height in places:
            self.add("floor", a, height[0] if height else 0, b-a, .52)

    def leaves(self, *places, kind="thin", link="", pigment=-1):
        for a, b, y in places:
            self.add(kind, a, y, b-a, .18, link, pigment)

    def ink(self, a, b, y, link, cue=""):
        self.add("trace", a, y, b-a, .19, link, cue=cue)

    def pad(self, x, y, link, role=-1, paired=False, cue=""):
        self.add("pad", x-.8, y, 1.6, .16, link, role, int(paired), cue)

    def negative(self, x, y, link, cue):
        self.add("negative", x-1.05, y, 2.1, .13, link, 3, cue=cue)

    def print(self, x, y, role, link, cue=""):
        self.add("pigment", x-1.4, y, 2.8, .2, link, role, cue=cue)

    def door(self, x, link, y=0, cue=""):
        self.add("door", x, 10, .39, 10-y, link, cue=cue)

    def film(self, x, link="", y=0, ceiling=8.5):
        self.add("wall", x, ceiling, .35, ceiling-y, link)

    def flash(self, a, b, y, travel, link, height=4.85):
        self.add("eye", a, y, b-a, height, link, travel=(travel,0))

    def rotor(self, x, y, link, pair=False, cue=""):
        self.add("gravity",x-.82,y-1.8,1.64,1.55,link,2,int(pair),cue)

    def chimes(self, link, *keys):
        for i, (x, y, note) in enumerate(keys, 1):
            self.add("keys", x-.8, y, 1.6, .13, link, order=i, note=note)

    def stamp(self, x, y):
        self.add("mark", x-.22, y, .44, .56)

    def serialize(self):
        preamble = f"""
[node name="{self.landmark}" type="Node3D"]
script = ExtResource("root")
length = {self.length}
cast = PackedInt32Array({', '.join(map(str, self.cast))})
hint = {quote(self.hint)}
landmark = {quote(self.landmark)}
"""
        output = [SCRIPTS, preamble]
        for i, (kind,x,y,w,h,opts) in enumerate(self.pieces, 1):
            out = f"""
[node name="{i:02}_{kind}" type="Node3D" parent="."]
position = Vector3({fmt(x)}, {fmt(y)}, 0)
script = ExtResource("piece")
kind = "{kind}"
width = {fmt(w)}
height = {fmt(h)}
"""
            for key, value in opts.items():
                if isinstance(value, tuple):
                    raw = f"Vector2({fmt(value[0])}, {fmt(value[1])})"
                else:
                    raw = quote(value)
                out += f"{key} = {raw}\n"
            output.append(out)
        return "".join(output)

    def finish(self, *route):
        assert 60 <= self.length <= 100 and 10 <= self.after <= 22
        assert len(self.cast) == len(set(self.cast)) <= 6
        assert max(self.cast) <= (4 if self.after >= 17 else 3)
        assert sum(p[0] == "mark" for p in self.pieces) == 1
        assert self.pieces[0][0:3] == ("floor",0,0) and self.pieces[0][3] >= 4
        assert any(p[0] == "floor" and p[2] == 0 and abs(p[1]+p[3]-self.length)<.001 for p in self.pieces)
        assert not SCORES or SCORES[-1][0].after <= self.after
        assert " end" not in " ".join(route)
        SCORES.append((self, " ".join(route)+" end"))


# 01. A customs corridor in three cuts. The high slit rewards staying solid.
s = Station(10, "检票口", "第二道墙把它的影子放了过去。",
            "检票口只剩四个小孔。第四个，恰好能看见月亮。", "旧票房", 64, [3],
            "斜纹墙要隐没穿过。回到实体，纸片和踏板才接得住你。")
s.slabs((0,14),(15.2,19.7,.95),(21,25,2.15),(26.6,35,1.2),
        (36.5,40,.15),(41.6,45,1.35),(46.2,57),(58.5,64))
s.film(6,"ticket")
s.pad(9.4,0,"ticket",3,cue="紫穿过薄墙后，再按一次能力压下踏板。")
s.door(12,"ticket")
s.leaves((19.5,22,3.8),(23.5,26,4.9))
s.stamp(24.8,5.5)
s.film(28.3,"fold",1.2)
s.film(30,"fold",1.2)
s.pad(32.4,1.2,"fold")
s.door(34.2,"fold",1.2)
s.print(51,2.65,3,"stub")
s.door(55.2,"stub")
s.finish("3 m5 a m9.4 a m13.5 j16.8 m19.3 j22.8 m24.4 j27.6 a m32.4 a",
         "m34.5 j38 m39.6 d43 m44.4 j47.5 m49 d51 m56.5 j60")

# 02. One hidden passenger, one runner. The lift is a separate return path.
s = Station(11, "共用雨伞", "那片雨声里，藏着两双脚步。",
            "有人在雨棚下画了两条平行线，出站时却只用了一个箭头。", "连廊雨棚", 69, [3,0],
            "紫穿过雨幕点亮高处，红站上底座。两块板同时发亮才会架桥。")
s.slabs((0,18),(25,30,.35),(31.6,36,1.65),(37.5,46,2.4),(48,53,.8),(54.4,61),(63,69))
s.add("grey",4,0,4,4.8)
s.film(6.1,"canopy")
s.leaves((9,12,1.15),(12.6,16.4,2.55))
s.pad(14.4,2.55,"canopy",3,True,"紫从灰幕出来，登上雨棚，停在自己的标记上。")
s.pad(10,0,"canopy",0,True,"红站在下方红色标记处。")
s.door(17,"canopy")
s.leaves((18,25,0),kind="lift",link="canopy")
s.print(42,4.9,0,"sky")
s.leaves((36,38,4.35),(38.8,40.9,5.55))
s.stamp(39.8,6.15)
s.door(45,"sky",2.4)
s.add("ice",55,0,5,.18)
s.finish("3 m8.7 j10.4 m11.5 j14.4 0 m10 m17.4 m24.4 j27 m29.6 d33 m35.6 j39 d42",
         "m45.5 j49 m52.4 j56 m60 d65")

# 03. The last two keys play in reverse spatial order. Return above the street.
s = Station(11, "回电", "电报码里有一格没有声音。",
            "第三声来自左边。发报员把纸条折起来，收件人一栏还是空着。", "倒写报房", 67, [3],
            "按琴砖的号码走。末端有一枚藏在上层，回头才能踩到。")
s.slabs((0,7),(8.4,13,.9),(14.6,25),(26.5,30,1.1),(31.5,36,2.45),
        (37.2,50,.85),(51.1,55.3,1.75),(56.7,60,.7),(61.7,67))
s.chimes("reply",(10.8,.9,"D4"),(21.4,0,"G4"),(17.1,2.3,"E4"),(28.4,1.1,"A3"))
s.leaves((15.1,19.25,2.3),(21,24,3.65))
s.stamp(22.35,4.28)
s.door(29.55,"reply",1.1,"第三枚在身后。向左跳上第二层，再往右奏完第四声。")
s.add("grey",39,.85,5.5,5.3)
s.film(41.5,"air",.85)
s.pad(47,.85,"air",3)
s.door(49.2,"air",.85)
s.finish("3 m6.5 j10.8 m12.5 j16 m21.4 d17.1 m18.8 j22 m24.5 d28.4",
         "m29.6 d33.6 m35.5 j39 m47 m49.6 d53 m54.6 j58 m59.5 j63")

# 04. Lamps separated by narrow safe pockets. Blinking shutters are optional.
s = Station(12, "盲点", "灯扫过屋脊，漏掉了它脚下的一小块。",
            "紫在灯背后看见了自己的轮廓。灯在纸背写着，今夜无人经过。", "盲窗长街", 74, [3],
            "两束红光之间有一处落脚点。穿过光柱后，先恢复实体再跳。")
s.slabs((0,16),(17.5,23,.95),(24.2,38,2.15),(39.8,44,1),(45.7,50,-.15),
        (51.6,64,1),(65.4,69,1.95),(70.3,74))
s.flash(5,10,0,1.4,"left")
s.pad(13.25,0,"left",3)
s.door(15,"left")
s.flash(27,29.3,2.15,1.0,"iris")
s.flash(31,33,2.15,-.72,"iris")
s.pad(35.5,2.15,"iris")
s.door(37,"iris",2.15)
s.leaves((38,41,3.5),(42,44.4,4.8))
s.stamp(43.3,5.35)
s.film(55,"lens",1)
s.flash(56,59,1,.65,"lens")
s.pad(61.5,1,"lens")
s.door(63,"lens",1)
s.finish("3 m3.1 a m13.3 a m15.5 j19 m22.6 j25.5 a m35.5 a m37.5 j41 m43.6 j47.15",
         "m49.6 d53.4 a m61.5 a m63.4 d67.1 m68.6 j71.6")

# 05. A disappearing source in a long exposure. Blue covers the first canal,
# then the phase character must fade *inside* a tall light to cross the film.
s = Station(12, "底片", "一盏灯照着天，一盏灯在找地上的人。",
            "玻璃上有两幅照片，第一幅缺了天空，第二幅缺了街。", "反转暗房", 71, [2,3],
            "蓝沿顶面关灯。紫在光柱里隐没，点亮虚线里的暗记。")
s.slabs((0,8),(0,21,6.35),(15.5,30),(31.5,35.6,1.1),(37.2,44,2.4),
        (45.4,49,.8),(50.2,56),(57.6,62,1.05),(63.5,71))
s.rotor(13,6.35,"dark",cue="蓝在上面碰一下圆环，下方的暗房就会开门。")
s.flash(4,7,0,.25,"dark",3.8)
s.leaves((8,15.5,0),kind="lift",link="dark")
s.door(18,"dark")
s.flash(22.2,27,0,.3,"photo")
s.add("ghost",24,0,1.9,2,"photo",3,cue="等紫完全隐没，再穿过墙里的空心印。")
s.film(24.8,"photo")
s.door(29,"photo")
s.leaves((39,42,4.1),(42.9,45.3,5.1))
s.stamp(44,5.65)
s.add("chime",46,.8,1.6,1.55,"roll",3,note="A3")
s.add("chime",51.7,1.25,1.45,1.65,"roll",3,note="G4")
s.add("chime",59.8,1.05,1.45,1.65,"roll",3,note="E4")
s.door(65.5,"roll")
s.finish("2 flip m13 3 m20.3 a m27.9 a m29.6 d33.4 m35.1 d39 m43.5 j46.9",
         "m48.6 j51 j53.7 m55.6 d60.5 m61.6 j64.8")

# 06. A paper carousel. The middle register is deliberately underneath the
# walking surface, so falling and becoming solid are both useful verbs.
s = Station(13, "错层", "寄错的信，一封封从脚下掉下来。",
            "转盘收走了最上面一层的名字。紫把手伸向第二层。", "分信转盘", 66, [3],
            "留意脚下的空白。隐没时会穿过纸片，落到梁上再现身。")
s.slabs((0,6.5),(7.6,11,1.22),(12.4,16,2.5),(16,26,0),
        (27.4,32,.85),(33.2,38.6,2.15),(39.9,44.4,3.48),(44.4,57,.9),(58.4,61.6,1.9),(62.8,66))
s.leaves((16,24,2.5),(17,20.4,3.95))
s.pad(20.5,0,"drop",3,cue="紫走到中间的踏板上方，隐没掉下去。")
s.door(24.8,"drop")
s.stamp(18.6,4.6)
s.add("chime",35.5,2.2,1.2,2,"sort",3,note="A3")
s.leaves((44.4,54.9,3.48),(44.4,48.4,2.15))
s.add("ghost",46.1,1,2,2.5,"seal",3,cue="在暗记上方隐没，落到底层再恢复。")
s.door(49.5,"seal",.9)
s.add("chime",51.2,.9,1.6,1.2,"sort",3,note="D4")
s.door(55.6,"sort",.9)
s.finish("3 m6.1 d9 m10.5 d14.2 m20.5 a wait38 a m25.4 d29.6 m31.55 d35.9 m38.2 d42",
         "m47 a wait39 a m56.5 d60 m61.2 j64.4")

# 07. Mounted passport, then a pressure-driven side exit through a mail chute.
s = Station(13, "骑缝章", "两张票叠起来，印章才完整。",
            "一半留在下面，另一半带着亮黄的边，越过了围墙。", "过磅亭", 70, [1,3],
            "黄停在骑乘印上，紫落在它头顶。两位同伴叠好以后再往高处走。")
s.slabs((0,18),(19.3,23.4,.68),(24.8,32,1.72),(33.3,46,0),
        (47.5,51.3,1.16),(52.6,56.7,2.35),(58,62,1.1),(63.4,70))
s.add("stamp",7.7,0,3.4,.16,"seal",3,cue="让黄站在章面上，再换紫跳到黄的头顶。")
s.print(11.35,3.98,3,"purple")
s.leaves((7.6,9.6,2.12),kind="lift",link="seal")
s.door(14,"seal")
s.door(16.7,"purple")
s.leaves((26.8,29.8,3.18),(30.5,33,4.5))
s.stamp(31.7,5.1)
s.film(36,"mail")
s.add("ghost",37.2,0,1.8,2,"mail",3)
s.film(41.4,"return")
s.pad(44,0,"return",3)
s.door(45.4,"return")
s.finish("1 m9.35 3 m7.3 j9.35 d11.35 m17.6 d21 m22.95 d27 m31.5 j34.5",
         "a m44 a m45.55 d49 m50.8 d54.6 m56.3 j59.4 m61.6 j65")

# 08. Two simultaneous silhouettes: the reader keeps the bridge visible
# while a second character actually runs it. A high side lane cuts the return.
s = Station(14, "描图纸", "纸背的路在紫闭上眼时亮了。",
            "红沿着紫看见的空白往前跑。红停下来的时候，紫才睁开眼。", "透写桥", 75, [3,0],
            "紫走进观测孔，保持隐没。红沿显现的隐桥前进，寻找自己的纸片。")
s.slabs((0,10),(21,27,1),(28.6,33,.1),(34.4,44,1.25),(45.4,49,2.6),
        (56.4,61.5,1.1),(63.5,68),(69.8,75))
s.add("ghost",6,0,2.2,1.8,"light",3,cue="让紫在观测孔内隐没。不要恢复实体，换红看桥。")
s.door(9,"light")
s.leaves((10,14,0),(15.2,19.9,.8),(49,52.3,2.6),(53.6,56.4,1.8),kind="memory")
s.leaves((12.8,15.4,2.25),(17,19.7,3.4))
s.stamp(18.4,3.98)
s.print(39.6,4.45,0,"red")
s.door(43,"red",1.25)
s.leaves((45.3,48.2,4.65),(49.4,52.6,5.45),(54,56,4.5))
s.add("speed",63.8,0,2,1)
s.finish("3 m7 a 0 m13.5 d17.5 m19.55 j23 m26.6 j30 m32.4 d36 m38.4 d39.5",
         "m43.5 d47 m51.9 j54.7 m55.9 j58 m61 d66 m67.6 d72")

# 09. A held relay swaps the usual roles: Purple supplies the ground path
# while Blue traverses two non-contiguous ceiling spans.
s = Station(14, "停电检修", "城南的桥一座接一座地熄灭了。",
            "检修单写着无人值守。紫从那张单子上站了起来。", "失电变电所", 78, [3,2],
            "紫守住地面电源。蓝从两道天桥之间落下，翻到下一段屋顶。")
s.slabs((0,9.5),(18.5,26),(19.5,39.5,6.3),(36,46),(43.5,59.8,5.6),(56,66),(64,75,6.5),(72,78))
s.add("relay",6.1,0,2.3,.18,"live",3,cue="把紫留在电源上。蓝要沿着刚接通的线到右岸。")
s.leaves((9.5,18.5,0),kind="lift",link="live")
s.rotor(31,6.3,"roof")
s.door(34.2,"roof")
s.rotor(51,5.6,"cable")
s.door(54.2,"cable")
s.rotor(69,6.5,"end")
s.door(71,"end")
s.stamp(38.3,2.25)
s.slabs((1,10,5.35))
s.finish("3 m7.25 2 m4 flip m8.8 flip m22 flip m38.3 flip m45 flip m58 flip m65 flip m73.8 flip")

# 10. Two floors share one chime chord. A short maintenance ceiling ends
# at the door, while the service track continues down and back up in a V.
s = Station(15, "门牌", "同一个门牌号，上下各写了一遍。",
            "蓝敲的是门楣，紫敲的是门把手。门里没有人，只有送回来的信。", "双面公寓", 76, [2,3],
            "蓝碰房梁上的铃，紫在下面补齐两声。穿墙后要现身才能敲响。")
s.slabs((0,23),(0,22,6.6),(24.4,28.6,1.15),(30,34.3,.2),(35.6,48,-1.2),
        (49.4,53.8,.05),(55.35,59.8,1.45),(61.4,65.2,2.6),(66.7,70,1.45),(71.2,76))
s.add("chime",8,4.68,1.65,1.35,"address",2,note="E4",cue="蓝倒挂走过两枚蓝铃。同一扇门，下面还有两枚紫铃。")
s.add("chime",17.3,4.68,1.6,1.35,"address",2,note="D4")
s.add("chime",8.1,0,1.5,1.2,"address",3,note="A3")
s.film(12,"address",0,4.45)
s.add("chime",17.1,0,1.65,1.2,"address",3,note="G4")
s.door(21,"address")
s.leaves((28.8,31.4,2.4),(32.8,35,3.7),(36.2,39,2.95))
s.stamp(34,4.35)
s.add("ghost",39.9,-1.19,2,1.65,"cellar",3)
s.flash(40,44,-1.2,.9,"cellar")
s.door(46.4,"cellar",-1.2)
s.add("ice",61.55,2.6,3.4,.12)
s.finish("2 m3 flip m19.7 3 m10.8 a m15 a m22.5 d26 m28.2 j31.7 m33.8 j37",
         "m38.4 a m44.9 a m47.55 d51 m53.4 d57.2 m59.3 d63 m64.6 j68 m69.6 j73")

# 11. Three passenger weigh-in. The blue square starts last, so its roof
# lets it cross the queue and come down in a free corner.
s = Station(15, "称重", "秤上的数字开始往回走。",
            "计数器一直亮着三。可装信的口袋里，怎么会有第四封？", "夜班邮秤", 72, [1,0,2],
            "黄和红在秤台上留出位置，蓝从上方落下。三人齐了再让黄往前走。")
s.slabs((0,15),(0,14,5.9),(16.4,20.7,.9),(22.1,27,2.3),(28.4,35,3.35),
        (36.6,41.8,2),(43.4,56,.2),(57.5,62.3,1.6),(64,72))
s.add("scale",6.65,0,5.6,.18,"post",order=3,cue="秤需要三位同伴。让黄靠右，红靠左，蓝从顶棚的空处落下。")
s.door(13.5,"post")
s.leaves((20.2,22.2,2.8),(23,25,4.4))
s.stamp(24,5)
s.chimes("sign",(30.1,3.35,"D4"),(39.2,2,"G4"),(49.1,.2,"D4"))
s.door(54,"sign",.2)
s.leaves((49,51.8,2.7),(53.5,56,4.35),(58,61,4.3))
s.finish("1 m11.3 0 m7.55 2 flip m9.45 flip 1 m14.5 d18 m20.2 d24 m26.5 d30.1",
         "m34.5 d39.2 m41.3 d45 m49.1 m55.4 d59.8 m61.7 d65.7")

# 12. The colour sentry takes one last look before the city forgets.
# The lower route switches floor in the middle of a leap, with a wide
# recovery beam below the wind chest. Its ramp remains if a jump is missed.
s = Station(16, "换班", "守灯人交班了，灯却一直亮着。",
            "有人把签到簿上最后一行擦得很薄。薄到对着灯，就能读见背面的字。", "夜岗天井", 82, [3,0],
            "紫替红穿过灯阵。红点亮高台，越过天井，从风箱上借力。")
s.slabs((0,19),(20.6,25.4,1.35),(27,34,2.85),(35.2,39,1.2),(40.4,54,0),
        (55.5,59,1.35),(60.8,64,2.65),(65.7,70,1.3),(71.5,75),(76.8,82))
s.flash(4.6,7.4,0,1.0,"a")
s.film(8.3,"a")
s.flash(10.1,12.8,0,-.9,"a")
s.pad(15.25,0,"a",3,cue="紫穿过两束光，在它们背后恢复，熄灯。")
s.door(18,"a")
s.print(31,5,0,"lamp")
s.door(33.2,"lamp",2.85)
s.add("bellows",44.7,0,2.4,.18,"bellows",travel=(0,5.8),cue="踏上风箱飞起后，往右触碰空中的铃。错过可从右侧爬回。")
s.leaves((47.1,50.5,4.2),(49,51.8,2.1))
s.add("chime",47.8,4.3,1.75,1.5,"high",0,note="C4")
s.door(53.25,"high")
s.stamp(46,5.75)
s.leaves((58.5,60.4,3.4),(62.3,65,4.9))
s.finish("3 m2.7 a m15.25 a 0 m13 j16.5 m18.55 d22.8 m24.9 d28 m29.4 d31",
         "m33.5 j37 m38.4 j42.5 m48.8 m53.55 d57 m58.6 d62 m63.6 d67 m69.4 j73 m74.5 d79")

# 13. The bridge across the arch is optional for the scout, essential to
# the runner. At the far bank a lit elevator becomes the runner's shortcut.
s = Station(16, "退件", "那封没有地址的信，绕了一圈又回来了。",
            "信封沿着城墙裂开。里面什么也没写，纸边却有一行细细的白粉。", "回流总闸", 86, [1,3,0],
            "黄给桥供电。紫去对岸找暗记，红从架起的回程梯上走。")
s.slabs((0,11),(18,37),(38.4,43,.9),(44.9,53,2.4),(54.5,59,1),
        (61,65,2.3),(66.5,71,3.45),(72.4,77,1.7),(78.3,86))
s.add("relay",5.4,0,2.1,.2,"arc",1,cue="黄停在电源上，紫跳过它，去对岸的墙后找暗记。")
s.leaves((11,18,0),kind="lift",link="arc")
s.film(21,"return")
s.flash(23.1,26.6,0,1,"return")
s.add("ghost",27.1,0,2,2,"return",3)
s.leaves((18.1,22,1.5),(23,26.6,2.95),(27.7,31.5,4.3),kind="lift",link="return")
s.print(32,3.7,0,"express","红沿浮出的纸阶攀登，跳到红色纸片上。")
s.door(35.6,"express")
s.stamp(29.5,5.5)
for x,y,note in [(47.2,2.4,"C4"),(63.4,2.3,"E4"),(74,1.7,"A3")]:
    s.add("chime",x-1,y,2,2.5,"stamp",note=note)
s.door(80,"stamp")
s.leaves((50.8,53.5,4.4),(55,58,4.1),(60.5,64,4.75))
s.finish("1 m6.5 3 m5.5 j8.1 m19.8 a m28.2 0 m5.5 j8.1 m17.6 d20 m21.6 d24.7 m26.2 d29.7 j32",
         "m36.55 d41 m42.6 d47.2 m52.5 d56.4 m58.5 d63.4 m64.55 d68.4 m70.6 j74 m76.5 d81")


def build():
    TARGET.mkdir(parents=True, exist_ok=True)
    entries = []
    for i, (station, route) in enumerate(SCORES, 1):
        name = f"m{i:02}.tscn"
        (TARGET / name).write_text(station.serialize(), encoding="utf-8", newline="\n")
        entries.append(dict(after=station.after, file=f"middle/{name}", title=station.title,
                            caption=station.caption, margin=station.margin, route=route))
    out = ROOT / "tests/middle.json"
    out.write_text(json.dumps(entries, ensure_ascii=False, indent=2)+"\n",encoding="utf-8",newline="\n")
    print(f"middle: {len(entries)} stations / {sum(s.length for s,_ in SCORES)} units")


if __name__ == "__main__":
    build()
