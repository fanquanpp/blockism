"""Compile the hand-drawn spans, inscriptions and traversal notes of the sound grove.

Coordinates below are measured between left and right play edges in the editor,
not widths. Run python tools/score_grove.py to rebuild only the grove scenes.
"""
import json
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
DIR = BASE / "scenes/world/suites/grove"
DIR.mkdir(parents=True, exist_ok=True)
register = []


def literal(value):
    if isinstance(value, tuple):
        return "Vector2(%g, %g)" % value
    if isinstance(value, float):
        return "%g" % value
    return json.dumps(value, ensure_ascii=False)


class Grove:
    def __init__(self, after, width, actors, title, landmark, caption, margin, hint):
        self.width, self.actors, self.parts = width, actors, []
        self.record = dict(after=after, file=f"grove/g{len(register)+1:02d}.tscn",
                           title=title, caption=caption, margin=margin)
        self.head = [
            '[gd_scene format=3]', '',
            '[ext_resource type="Script" path="res://scripts/world/city_section.gd" id="root"]',
            '[ext_resource type="Script" path="res://scripts/world/city_piece.gd" id="piece"]', '',
            f'[node name="{landmark}" type="Node3D"]',
            'script = ExtResource("root")', f'length = {width}',
            'cast = PackedInt32Array(%s)' % ", ".join(map(str,actors)),
            'hint = ' + literal(hint), 'landmark = ' + literal(landmark),
        ]

    def piece(self, kind, x, y, width, depth=0.18, link="", actor=-1, **data):
        assert x >= 0 and x+width <= self.width+1e-5 and width > 0
        props = dict(kind=kind,width=width,height=depth)
        if link:
            props["circuit"] = link
        if actor != -1:
            assert actor in self.actors
            props["pigment"] = actor
        self.parts.append((x,y,{**props, **data}))

    def edges(self, *spans, kind="floor", link=""):
        for left, top, right in spans:
            self.piece(kind,left,top,right-left,0.56 if kind=="floor" else 0.17,link)

    def roof(self, a, b, h=5.7):
        self.piece("floor",a,h+0.53,b-a,0.53)

    def gate(self, x, link):
        self.piece("door",x,9,0.36,11.4,link)

    def plate(self, x, y, link, actor, both=False, tip=""):
        self.piece("pad",x-0.83,y,1.66,0.15,link,actor,order=int(both),instruction=tip)

    def up(self, x, link, h=5.7, both=False):
        self.piece("gravity",x-0.9,h-1,1.8,1.4,link,2,order=int(both))

    def ring(self, x, y, link, actor, note):
        self.piece("chime",x-0.66,y-0.50,1.32,1.08,link,actor,note=note)

    def score(self, link, *keys):
        for i,(x,y,note) in enumerate(keys,1):
            self.piece("keys",x-0.87,y,1.74,0.14,link,note=note,order=i)

    def valve(self, x, y, h, link):
        self.piece("bellows",x-0.8,y,1.6,0.2,link,travel=(0,h))

    def beat(self, x, y, w, delay=0):
        self.piece("timed",x,y,w,0.22,order=delay,period=4)

    def finish(self, seal_x, seal_y, inputs):
        self.piece("mark",seal_x-0.22,seal_y+0.2,0.44,0.6)
        assert inputs.endswith(" end")
        assert any(d["kind"]=="floor" and x==y==0 and d["width"]>=4 for x,y,d in self.parts)
        assert any(d["kind"]=="floor" and y==0 and abs(x+d["width"]-self.width)<0.01
                   for x,y,d in self.parts)
        body = self.head.copy()
        for n,(x,y,d) in enumerate(self.parts,1):
            body.extend(["",'[node name="%s_%02d" type="Node3D" parent="."]' % (d["kind"],n),
                         'position = Vector3(%g, %g, 0)' % (x,y),'script = ExtResource("piece")'])
            body.extend(f"{k} = {literal(v)}" for k,v in d.items() if v != "")
        path = DIR.parent / self.record["file"]
        path.write_text("\n".join(body)+"\n",encoding="utf-8",newline="\n")
        register.append(dict(**self.record,route=inputs))


# 01. The loaded pan feeds an elevated spillway. The two people on the pan can
# climb on one another. Blue takes the roof and operates the spill locks itself.
s = Grove(5, 78, [0,1,2], "水位线", "三孔堰",
          "河水退下去，石堰上留了三条线。", "最底下的一条，刚好是它们并肩站立的高度。",
          "三人一起登上秤台。让蓝从第一座堰顶翻过水门。")
s.edges((0,0,17),(22,0,32.3),(37.6,0,46),(54,0,60),(68,0,78))
s.piece("scale",5.7,0,5.1,0.18,"pan",order=3,instruction="秤台要同时接住三个人。")
s.gate(13,"pan")
s.roof(0,26)
s.roof(28.4,42,4.5)
s.roof(42,56.8,6.1)
s.roof(56.8,75)
s.up(19,"east")
s.gate(23.5,"east")
s.plate(27,0,"floor",2)
s.gate(31,"floor")
s.up(35,"west",4.5)
s.gate(38.8,"west")
s.plate(42.2,0,"river",2)
s.gate(45.5,"river")
s.up(50,"foam",6.1)
s.gate(53.5,"foam")
s.plate(57.7,0,"silk",2)
s.gate(59.5,"silk")
s.edges((17,0,22),(32.3,0,37.6),kind="lift",link="east")
s.edges((46,0,54),(60,0,68),kind="lift",link="foam")
s.finish(72.5,4.84,"0 m9.8 1 m8.1 2 m6.4 flip m25 flip "
         "m30 flip m40 flip m44 flip m55.5 flip m58.6 flip m70.6 flip end")

# 02. Two suspended red bells over a sunken channel, then a handover to yellow
# across the lower causeway. Not all the bells require jumping in the same spot.
s = Grove(5, 74, [0,1], "弯下腰听", "悬铃岸",
          "水声里藏着两枚铃。一枚近，一枚远。", "黄把耳朵贴在桥面上，听见了红的脚步。",
          "红触到两枚悬铃后，气流会托起栈道。黄去下层接应。")
s.edges((0,0,25),(33,0,44),(45.5,1.2,49),(50.6,0,56),(58.4,1.4,62.5),
        (64,2.45,68),(69,0,74))
s.edges((6.5,1.65,10.5),(12,3,16.1),(17,2.15,21),(19.2,4.5,22.7),kind="thin")
s.ring(8.6,2.3,"toll",0,"G4")
s.ring(14.1,3.7,"toll",0,"C5")
s.gate(23.6,"toll")
s.edges((25,0,33),kind="lift",link="toll")
s.piece("pigment",35.1,2.8,3.5,0.19,"answer",1)
s.gate(42.1,"answer")
s.piece("bellows",52.3,0,1.2,0.2,"air",travel=(0,5.1))
s.edges((51.7,4.35,55),(55.3,3.2,58.6),kind="thin")
s.finish(21,4.5,"0 m5.9 d8.6 m10 d14.1 m15.7 d18.6 m20.5 j22.8 1 m20.6 j24.6 m34 d36.8 "
         "m43.55 d47 m48.6 j52.9 m54.45 j57.3 d61 m62 d65.5 m67.6 j70.8 end")

# 03. A folded staff. Doubling back to the upper-left key, not jumping higher
# at the third note, opens a high passage with a separate collectible terrace.
s = Grove(6, 72, [0], "倒着读", "回车琴",
          "有一个音，落在了上一行。", "纸被折过。折线两边的字，念出来是同一句话。",
          "找到第一枚琴砖。第二枚在低处，第三枚在左上方。")
s.edges((0,0,7),(8.5,1,13),(14.35,0,26),(27,1.25,32),(33.7,0,38),
        (46.5,2,51),(52.3,0.65,57.5),(59.4,1.6,63.6),(65.2,0,72))
s.edges((13.6,3.05,17.1),(18.3,1.5,22.2),(21.5,3.85,25.5),(25.7,5,28.4),kind="thin")
s.score("fold",(10.5,1,"C4"),(19.7,1.5,"A3"),(15.35,3.05,"D4"),(23.6,3.85,"G4"))
s.gate(26,"fold")
s.piece("mover",38.8,0.95,3.8,0.35,travel=(1.6,0.7),period=4)
s.edges((42.9,1.5,45.7),(53,3.25,55.7),kind="thin")
s.plate(55,0.65,"latch",0)
s.gate(62.1,"latch")
s.finish(27.25,5,"0 m6.6 j10.5 m12.5 d15 m16.4 j19.7 m18.9 d15.3 m16.7 d20 m21 d23.5 "
         "m25 j29 m31.6 j35.45 m37.6 d41 d44.6 j48 m50.6 j55 m57 d61 m63.2 j66.7 end")

# 04. A low key powers a blower. Touch the two bells on separate levels,
# then descend through the hollow core to reach the last key.
s = Grove(6, 80, [0], "风的气口", "排管井",
          "风被关在管里，等一双脚把它放出来。", "琴管空着的时候，也有自己的声音。",
          "踩上风箱，顺着升力触碰高处的铃。低处的琴砖也要踩响。")
s.edges((0,0,16),(18,1.2,23),(24.2,0,38),(39.6,1.25,44.8),(46.1,2.45,50.6),
        (52.3,0,58),(61.1,0.8,65.7),(66.8,2.1,71),(73,0,80))
s.score("brass",(5,0,"D4"),(15,4.35,"F4"),(20.5,1.2,"E4"))
s.valve(11.5,0,5.65,"breath")
s.edges((10.5,4.35,16.3),(17.7,4.9,20.2),kind="thin")
s.gate(22.5,"brass")
s.gate(26.1,"breath")
s.ring(30,3.25,"harmonic",0,"A4")
s.ring(36.4,1.9,"harmonic",0,"C5")
s.edges((28.7,2.9,31.8),(34.35,1.5,38),(40,4.3,43.5),kind="thin")
s.gate(41,"harmonic")
s.piece("ice",52.4,0,5.2,0.16)
s.finish(18.9,4.9,"0 m10 m11.65 m15 m15.8 j19 m19.8 j21.35 m28 d30 m31.4 d36.4 m37.6 j40.5 "
         "m44.2 j48 m50.1 d54.8 m57 d63.2 m65.3 j68.9 m70.5 d74.9 end")

# 05. An antiphonal pair. The two players operate opposite ends of a powered
# lift. The high player lowers a return stair before the final two notes.
s = Grove(6, 78, [1,0], "两个人的拍子", "隔岸琴台",
          "对岸晚了一拍。黄听了一会儿，也慢了一拍。", "它们第一次听见了合在一起的声音。",
          "黄把左岸踩稳，红踩到右上方。两端相连，琴砖才会露出来。")
s.edges((0,0,19),(25,0,36),(37,1,40.8),(42.7,2.3,47.1),(48.4,1.1,52.4),
        (54,0,60.7),(62.8,1.1,66.8),(69.5,0,78))
s.plate(8.7,0,"two",1,True,"黄在左岸等着，红从它头顶借力。")
s.edges((8.1,4.25,14.4),(14.9,3.3,18.3),(20.25,4.8,23.1),kind="thin")
s.plate(11.3,4.25,"two",0,True)
s.gate(18.6,"two")
s.edges((19,0.7,24.9),kind="lift",link="two")
s.gate(25.6,"boost")
s.score("duet",(29.1,0,"D4"),(39,1,"G4"),(44.8,2.3,"C5"),(50.3,1.1,"G4"),(57.5,0,"F4"))
s.gate(59.8,"duet")
s.edges((61.5,3,65.2),(66.1,4.1,68.6),kind="thin")
s.finish(21.6,4.8,"1 m8.7 0 m6.8 j8.7 d11.3 m14 j16.9 m17.8 j21.3 m23.5 d27.5 m29.1 "
         "m35.6 j39 m40.45 d44.8 m46.7 j50.3 m52 j55.6 m57.5 m60.25 d64 m66.4 d71 end")

# 06. The first launch rings a bell overhead. An upper and lower route meet
# again at the landing of the second tower, where the return bell is hidden.
s = Grove(7, 79, [1,0], "一封信的高度", "鸽笼塔",
          "信上没有写地址，只画着一扇很高的窗。", "黄在地上，红在窗台。它们都碰到了信的边角。",
          "黄在第一扇窗下蓄力，红借强弹触铃。另一枚铃在第二座塔脚。")
s.edges((0,0,18.3),(20.2,0,29.5),(31,1.35,35.7),(37.8,0,49.6),
        (52.7,0.85,58.1),(60.2,2,64.7),(66.1,0.5,71.8),(74,0,79))
s.edges((8.1,5.1,13.7),(14.7,4.3,19.3),(20.7,3.4,25.8),(27.1,4.65,31.1),
        (32.4,5.35,35.7),(40.2,3.45,46.1),(47,2.5,49.9),kind="thin")
s.gate(16.5,"gift")
s.ring(9.5,5.8,"letter",0,"G4")
s.ring(39.8,0.75,"letter",0,"D4")
s.gate(44.8,"letter")
s.plate(54.8,0.85,"open",0)
s.piece("mover",68.3,1.7,2.4,0.37,"open",travel=(2.6,2.4),period=2.1)
s.gate(57.5,"open")
s.finish(34.1,5.35,"1 m9.5 h 0 m7.5 j9.5 m13.1 j16.9 m18.9 d23.1 m25.4 d29.15 "
         "m30.6 d33.6 m35.25 d39.8 m43.3 m49.15 d54.8 m57.7 d62.4 m64.25 j67.7 "
         "m71.4 d75.5 end")

# 07. Reversing who carries whom is the point of this scene. Yellow is first
# on top to print, then the lower spring as the two colors change elevation.
s = Grove(7, 76, [0,1], "把位置换过来", "套色间",
          "试印的第一张，两个颜色正好颠倒。", "红看了看黄，又看了看自己。它们决定把这张也留下。",
          "黄站在红头顶完成套印。随后让黄落地蓄力，托起红。")
s.edges((0,0,31.4),(33.2,1.1,38.3),(39.9,2.35,44.9),(46,1,51.4),(53.4,0,59),
        (61.9,-0.4,65.6),(67.7,0,76))
s.piece("stamp",6.25,0,3.4,0.15,"reverse",1,instruction="红留在框里，黄从后面跳上它的头顶。")
s.gate(11.6,"reverse")
s.edges((16.6,5.2,22),(22.7,4.25,25.7),(27.5,3.15,31),(32.3,4.1,35.8),
        (38.6,4.55,40.9),(48.1,3.85,51.2),kind="thin")
s.plate(19.5,5.2,"red",0)
s.gate(23.3,"gift")
s.gate(29.6,"red")
s.piece("speed",48,1,2,0.65)
s.piece("ice",53.7,0,4.8,0.17)
s.finish(39.5,4.55,"0 m8 1 m6 j8 d12 m18 h 0 m16 j18 m19.5 m21.5 j24.5 m25.3 j29 "
         "m30.8 j34.8 m35.5 j37.6 d42.4 m44.3 j48 m50.95 d55.3 m58.4 d63.5 m65.1 d69.8 end")

# 08. Overtone bridge. After the paired plates, a low arc of permanent paper
# shadows the vanishing beats and forms a safe but longer path to the mark.
s = Grove(8, 81, [1,0], "慢半拍", "低音栈桥",
          "每到第四拍，桥身就向下沉一次。", "最慢的那一拍，留给了还没站稳的人。",
          "黄守低键，红借力踩高键。上层桥在金线消失时断开，底下还有一条路。")
s.edges((0,0,15.4),(30.1,0.4,39),(41.5,1.5,46),(47.6,2.85,52.2),
        (54.3,1.05,60.4),(70.9,0,81))
s.plate(8.95,0,"chord",1,True)
s.edges((8.1,4.1,13.1),(15.4,-1.35,18.8),(20,-1.15,23.5),
        (24.7,-0.8,27.9),(28.5,-0.6,30.1),(34.5,3.25,37.4),kind="thin")
s.plate(10.95,4.1,"chord",0,True)
s.gate(14.1,"chord")
s.beat(16.1,1.75,4,0)
s.beat(21.6,1.9,3.4,5)
s.beat(26.4,1.2,3.1,3)
s.score("echo",(36.2,0.4,"F4"),(43.7,1.5,"E4"),(49.7,2.85,"G4"))
s.gate(58,"echo")
s.beat(61.8,1.1,3.75,7)
s.beat(66.7,0.75,3.25,2)
s.finish(22,-1.15,"1 m8.95 0 m7 j8.95 d10.95 m12.7 d14.6 m15 sync d18.45 d23.15 d28.1 d32.2 "
         "m36.2 m38.6 d43.7 m45.6 d49.7 m51.7 d56.2 m60 sync d63.7 d68.45 d73.3 end")

# 09. Blue is the metronome. A live pedal builds the causeway. The upper
# fork and its hidden mark are optional on the way to the second wind chamber.
s = Grove(8, 84, [2,0], "管风琴之腹", "风门总闸",
          "屋顶藏着一副比整座城还大的肺。", "蓝踩下去，红跟着起落。它们把喘息声叫作节拍。",
          "蓝翻到对岸，在供电踏板上等。红穿过临时桥，跟着金线跳。")
s.edges((0,0,9),(26,0,36),(47.2,1.45,52.8),(54.6,0,65.1),(67.1,1,72.6),
        (75,0,84))
s.roof(0,29.8)
s.up(12.5,"roof")
s.gate(22.6,"roof")
s.piece("relay",29.6,0,1.75,0.16,"pipe",2)
s.edges((9,0.9,13.3),(14.6,1.8,18.7),(20.4,1.15,24.5),kind="lift",link="pipe")
s.edges((12.3,3.9,16.4),(18,3.2,20.5),(24.4,1.95,26.5),kind="thin")
s.beat(37.5,1.35,3.45,7)
s.beat(42.4,1.85,3.8,2)
s.valve(59.3,0,5.6,"organ")
s.edges((57,4.65,62.2),(63.5,3.7,66.75),(68.2,3.9,71),kind="thin")
s.gate(64.3,"organ")
s.ring(59.35,4.65,"fifth",0,"G4")
s.gate(70.8,"fifth")
s.finish(14,3.9,"2 flip m28 flip m30.4 0 m8.4 j11.1 m12.7 j16.55 m18.2 j22 m24.1 d28.6 "
         "j32.5 m35.5 sync d39 d44 d49 m52.5 d56.1 m59.3 m61.75 j65.3 m66.4 j69.5 "
         "m70.7 j72.1 d77 end")

# 10. The organist changes floors at each musical entrance. Red climbs the
# outside of the pipes for the return answer while the roof switch stays lit.
s = Grove(9, 90, [2,0], "隔了一层纸", "双排音栓",
          "下面的声音向上走，上面的声音向下走。", "蓝从前只看脚下。现在它知道该往哪一面挥手。",
          "蓝翻上去压住顶面，红守住底键。先听高音，再把低声部接完。")
s.edges((0,0,13.3),(21,0,30),(31.5,1.4,36),(38.5,0,46),(49.1,1.25,53.4),
        (55,2.4,60.6),(61.8,1.3,66),(68.5,0,74),(82.3,0,90))
s.roof(0,23.8)
s.up(10,"interval",5.7,True)
s.plate(7.8,0,"interval",0,True)
s.gate(12.4,"interval")
s.edges((13.3,0,21),kind="lift",link="interval")
s.ring(18.3,5.07,"flute",2,"A4")
s.gate(24.7,"flute")
s.score("pipe",(28,0,"D4"),(33.9,1.4,"F4"),(41.8,0,"D4"))
s.gate(44.3,"pipe")
s.edges((46.8,3.25,50.8),(52.4,4.5,55.1),(56.4,5.2,59.3),
        (61.3,4.2,65.7),kind="thin")
s.piece("pigment",69.2,2.95,3.6,0.17,"endcap",0)
s.edges((74,2,77.2),(78.6,1.1,81.9),kind="lift",link="endcap")
s.gate(73.7,"endcap")
s.finish(57.8,5.2,"2 flip m10 0 m7.8 2 m20 0 m28 m29.5 d33.9 m35.5 d41.8 m45.55 d50.7 "
         "m53 d57 m60.15 j63.8 m65.6 d69.8 d71.3 m72.4 j75.7 m76.8 j80.35 m81.4 j84.3 end")

# 11. A live bridge must stay powered while the bottom body touches the riding
# stamp. Once the imprint is permanent, launch to the narrow descending keys.
s = Grove(9, 89, [2,1,0], "把桥背过去", "搬运长廊",
          "桥面上画着两双脚。红数了数，它们有三个人。", "留在岸边的那一双，原来是桥的脚。",
          "让蓝去供能踏板。红站到黄头上，黄带着它通过桥上的骑乘印。")
s.edges((0,0,12),(27,0,45),(46.5,1.2,52),(53.2,2.55,58.1),(60,1.25,65.2),
        (67.2,0,73.2),(76.5,1,81),(83.5,0,89))
s.roof(0,11.6)
s.up(6.35,"shutter")
s.gate(8.1,"shutter")
s.piece("relay",8.8,0,1.85,0.16,"load",2)
s.edges((12,0,27),kind="lift",link="load")
s.piece("stamp",17,0,4.1,0.18,"transit",0,instruction="让红站上黄头顶，换黄平稳走过印台。")
s.gate(24.2,"transit")
s.edges((30,4.18,35.9),(37.1,3.5,41.6),(43.5,2.6,46.8),(48.1,4.2,50.9),kind="thin")
s.plate(33.9,4.18,"top",0)
s.gate(38.4,"boost")
s.gate(44.3,"top")
s.score("bells",(56,2.55,"E4"),(63,1.25,"G4"),(70,0,"C4"))
s.gate(72.1,"bells")
s.finish(49.2,4.2,"2 flip m7.2 flip m9.7 1 j3.6 m7.9 d12.5 m14 0 m7.3 d12.1 j14 1 m32 "
         "0 d33.9 m35.4 j39 m41.2 j45 m46.4 j50.3 m50.6 d56 m57.7 d63 m64.7 d70 "
         "m72.8 d78 m80.5 d85.1 end")

# 12. Full ensemble. Three individually colored bells release a shared stage.
# The upper bypass offers a permanent alternative to the final timed duet.
s = Grove(9, 96, [2,1,0], "第四个座位", "无名乐池",
          "谢幕时，最后一排还有一张空椅子。", "椅背上有一道窄窄的紫痕。只有灯灭的时候才看得见。",
          "三色各触一铃。黄在塔下蓄力，红追上高处的声音。")
s.edges((0,0,21.5),(30,0,43),(46,1.35,51.7),(53.4,0.7,59.4),(61.1,0,68.1),
        (79.4,0.3,84.7),(87.6,0,96))
s.roof(0,13.8)
s.ring(10.8,5.07,"trio",2,"E4")
s.ring(8.1,0.8,"trio",1,"D4")
s.ring(15.55,2.95,"trio",0,"C4")
s.edges((13.8,2.4,17.3),(18.1,3.75,21.1),kind="thin")
s.gate(20.8,"trio")
s.edges((21.5,0,30),kind="lift",link="trio")
s.edges((33.4,5.2,38.5),(39.7,4.4,43.2),(44.7,3.05,47.3),kind="thin")
s.plate(36.25,5.2,"tower",0)
s.gate(39,"gift")
s.gate(42.9,"tower")
s.score("finale",(49.3,1.35,"F4"),(56.2,0.7,"C4"),(64.2,0,"A3"),(82,0.3,"D4"))
s.beat(69.5,1.2,3.65,7)
s.beat(74.6,1.4,3.5,2)
s.edges((63.4,3.5,66.6),(68.5,5.25,71.25),(73,4.35,75.4),(77.4,3.6,80.7),kind="thin")
s.gate(84,"finale")
s.finish(70,5.25,"2 flip m11 1 j3.5 m8.1 0 m6.3 d10.4 m13.2 d15.5 m16.9 j19.9 "
         "1 m17.8 j21.5 m35 h 0 m33 j35 m36.25 m38 j41.6 m42.8 j45.6 m47 j49.3 "
         "m51.2 d56.2 m58.9 d64.2 m67.6 sync d71 d76.3 d82 m84.3 d89.4 end")

(BASE / "tests/grove.json").write_text(json.dumps(register,ensure_ascii=False,indent=2)+"\n",encoding="utf-8",newline="\n")
print(len(register),"grove scenes written")
