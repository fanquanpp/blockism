"""The glassworks arc, authored in local Godot world units.

Run python tools/score_glass.py. Importing score_middle only reads the shared
CityPiece writer, never changes existing scenes. The generated scenes remain
editable in Godot; the JSON supplies narrative and input-only rehearsals.
"""
import json

from score_middle import ROOT, Station

STATIONS = []


class Glass(Station):
    def finish(self, *route):
        assert 60 <= self.length <= 100 and 17 <= self.after <= 22
        assert len(self.cast) == len(set(self.cast)) <= 3
        assert max(self.cast) <= 4
        assert sum(p[0] == "mark" for p in self.pieces) == 1
        assert self.pieces[0][0:3] == ("floor",0,0) and self.pieces[0][3] >= 4
        assert any(p[0] == "floor" and p[2] == 0 and abs(p[1]+p[3]-self.length)<.001 for p in self.pieces)
        assert not STATIONS or STATIONS[-1][0].after <= self.after
        STATIONS.append((self, " ".join(route)+" end"))

    def bell(self, x, y, role, link, note="G4", cue=""):
        self.add("chime",x-.92,y,1.84,1.35,link,role,note=note,cue=cue)


# 01. The first stroke is straight. The second is above the horizon, and
# the final one is underneath it. A maintenance stair allows free recovery.
s = Glass(17, "蘸水", "白在第一滴水里，看见一座倒过来的城。",
          "笔尖落进水里，一座桥把两岸缝合。倒影里，桥却只通向一边。", "磨边作坊", 73, [4],
          "白在断口前描边，再亲自踩稳。下一道线可能在头顶或脚下。")
s.slabs((0,7),(13,18),(23.7,28,1.35),(29.3,35,2.35),(40.7,45,1.1),
        (46.6,51,-.45),(56.6,61,.55),(62.6,67,1.55),(68.5,73))
s.ink(7,13,0,"shore","让白在岸边描出第一道桥，走上去。")
s.door(15.4,"shore")
s.ink(18.6,23.7,1.35,"lip","在岸沿描边，向斜上方跳。")
s.door(26.4,"lip",1.35)
s.leaves((25.8,28.5,3.45),(30.8,34,4.65),(35.1,38,5.65))
s.stamp(36.3,6.25)
s.ink(35.4,40.7,1.1,"wane")
s.door(43.6,"wane",1.1)
s.ink(51.65,56.6,.55,"rise")
s.door(59.2,"rise",.55)
s.finish("4 m6.7 a m17.55 a d21.1 m27.6 d31 m34.5 a j37.7 m44.5 j48.4",
         "m50.5 a d54 m60.55 d64.5 m66.6 j70.1")

# 02. A white staircase latches a trolley that carries the chime. All
# three bells are vertically offset. White must double back for the last.
s = Glass(17, "玻璃风铃", "有人在屋檐下挂起三片薄薄的玻璃。",
          "第三片玻璃上有个缺口。风从这里吹进来，带着一点粉笔的味道。", "高窗风井", 76, [4],
          "白把笔画变成阶梯。最高的一枚铃在身后，踩上风箱送自己上去。")
s.slabs((0,8),(17.6,30,2.35),(31.55,36,1.25),(37.5,53),(54.4,60,1.2),
        (66.7,71,1.2),(72.4,76))
s.ink(8.1,12.4,.9,"low")
s.ink(13.1,17.6,2.35,"high")
s.door(19.1,"low",2.35)
s.door(21,"high",2.35)
s.bell(25,2.45,4,"wind","C4")
s.bell(33.8,1.35,4,"wind","A3")
s.add("bellows",42.9,0,2.5,.16,"blower",travel=(0,6),cue="踩风箱升起，再向左收下最后一枚铃。")
s.leaves((39,45.5,4.3),(46.4,49.5,2.25))
s.bell(40.25,4.3,4,"wind","D4")
s.door(51,"wind")
s.stamp(48.55,4.25)
s.add("mover",59.9,-3.15,6.9,.36,"wind",travel=(0,4.35),period=2.3)
s.finish("4 m7.6 a d10.5 m11.8 a d15.45 m25 m29.5 j33.8 m35.65 j39 m44 m40.25",
         "m45 j48.35 m52.55 d56.6 m69.4 m70.5 j74")

# 03. An adjustable exposure. The contact print is on the *opposite*
# side of a glass barrier. White can trace through it, if close enough.
s = Glass(18, "隔窗", "玻璃挡住了身体，却没有挡住那一笔。",
          "紫把脸贴在玻璃上。白照着它画，最后一笔恰好穿过了窗框。", "隔窗照相馆", 71, [3,4],
          "让紫隐没在方框里。换白隔着玻璃给它描边，然后一起走出去。")
s.slabs((0,16),(22.2,28),(29.6,34,1.05),(35.4,45,2.25),(46.6,52,1.15),
        (53.5,58,.15),(63.4,71))
s.film(8.4,"contact")
s.negative(10.1,0,"contact","紫隐没穿墙，留在框里。白贴近玻璃，从左侧给紫描边。")
s.door(14,"contact")
s.ink(16,22.2,0,"span")
s.door(25.6,"span")
s.print(40,4.8,4,"white")
s.leaves((33.1,36,3.35),(36.5,38.9,4.8))
s.stamp(34.55,4.05)
s.door(43,"white",2.25)
s.leaves((58,63.4,0),kind="lift",link="white")
s.finish("3 m7 a m10.1 4 m7.35 a m15.65 a m27.6 d31.65 m33.5 d37.7 d40 m44.6",
         "j48.45 m51.55 j55.5 m57.5 j60 m64.8")

# 04. A deliberately split route. One of the bells is reserved for the
# climber. His return stroke supplies a diagonal approach for the painter.
s = Glass(18, "两行小字", "白落在第一行，红把第二行读了出来。",
          "两行字合起来，只够写一个地址。后来它们才知道，那是回信的地方。", "叠印信箱", 80, [4,0],
          "白先踩稳长桥，红从上方送回一声铃。剩下的一枚在纸背下方。")
s.slabs((0,9),(15.2,31),(36,42),(43.5,49,1.1),(50.4,56.5,2.25),
        (58,63.2,1.2),(64.6,72),(73.6,80))
s.ink(9,15.2,0,"base")
s.door(17,"base")
s.print(21.4,3.55,0,"red","红用二段跳够到红纸片，跳到右侧敲铃。")
s.leaves((23.5,27,4.45))
s.bell(25,4.5,0,"post","C4")
s.bell(28.25,0,4,"post","G4")
s.door(30.1,"post")
s.leaves((31,36,0),kind="lift",link="red")
s.leaves((39.2,42.6,1.95),(43.5,46.1,3.28),(47.2,49.6,4.4))
s.stamp(48.6,5.12)
s.add("veil",51,0,11,5)
s.bell(61.35,1.22,4,"last",cue="白跟着纸边走，最后一道铃只认白色。")
s.door(68.5,"last")
s.finish("4 m8.6 a m18 0 m16.5 j19.8 d21.4 d25 4 m28.25 m41.5 d45.8 m48.5",
         "d52.6 m55.9 j59.4 m61.4 m62.75 j66 m71.5 d76")

# 05. An over-under negative laid on a roof. Hidden Purple drops through a
# transparent inspection panel. White can be on a different level entirely.
s = Glass(19, "显影液", "白描出一把钥匙，紫把自己折了进去。",
          "贴着窗户看，钥匙齿都朝上。退后几步，才看出那是城里的房子。", "屋顶暗室", 78, [4,3],
          "把紫留在楼下的留白框，白在上层描边。屋顶可以避开灯光。")
s.slabs((0,21),(22.4,28,1.12),(29.5,34.4,2.25),(35.8,45,.66),
        (51.5,57.3,.65),(58.9,65,1.85),(66.45,71,.8),(72.4,78))
s.leaves((4.6,7.9,1.25),(8.55,16.7,2.95))
s.flash(9,14,0,.5,"lower",2.05)
s.negative(12.3,0,"lower","让白站在楼顶。紫从楼下隐没进框，换白描边。")
s.door(18.5,"lower")
s.leaves((28.2,31.45,3.35),(32.7,35.8,4.55))
s.stamp(34,5.18)
s.ink(45,51.5,.65,"latch")
s.door(54,"latch",.65)
s.bell(61,1.9,4,"pulse","E4")
s.bell(69,.85,4,"pulse","G4")
s.door(75,"pulse")
s.finish("4 m4 d6.45 d10.15 m12.3 3 m7.2 a m12.3 4 a m17.5 m20.55 d24.6 m27.5",
         "d31.7 m33.9 j37.8 m44.6 a m56.7 d61 m64.6 j68.25 m70.5 j74")

# 06. One brushstroke, two plates, and a third traveller. The ceiling lane
# stays low enough that everyone can read their partner's position.
s = Glass(19, "双联单", "蓝按住单据的角，免得它再被风吹走。",
          "最下面那联是给送信人的。第一次有人在那一格写下了它们的名字。", "翻板印台", 79, [2,4,3],
          "蓝倒挂在圆环，白压住下方踏板。紫走过纸桥，去找暗处的铃。")
s.slabs((0,12),(0,16,6.7),(20,41),(42.5,48,1.1),(49.4,54,2.55),
        (55.6,61,.95),(62.3,69),(70.7,74,.95),(75.4,79))
s.rotor(9.6,6.7,"together",True,"蓝留在顶面触点，白在下面压住踏板。")
s.pad(9.6,0,"together",4,True)
s.leaves((12,20,0),kind="lift",link="together")
s.door(23,"together")
s.film(26.4,"lens")
s.flash(27.4,32,0,.9,"lens")
s.add("ghost",30,0,1.8,2,"lens",3,cue="紫在照射中保持隐没，碰一下暗记。")
s.bell(36.8,0,3,"voice","A3","现身后，去触碰三枚紫铃。")
s.bell(46.25,1.2,3,"voice","D4")
s.bell(52.2,2.65,3,"voice","G4")
s.door(59,"voice",.95)
s.leaves((57,60,3.75),(61.4,64.8,4.8))
s.stamp(62.9,5.42)
s.add("ice",64,0,4.2,.2)
s.finish("2 flip m9.6 4 m9.6 3 m8.1 j11.6 m24.55 a m34.1 a m40.5 d44.35 m47.5 d52.2",
         "m53.65 j57 m60.5 j64 m68.6 d72.5 m73.6 j77")

# 07. Passage through the veil. A branch along the top avoids the lowered
# paper pan. Small pools of solid colour at either end are recovery points.
s = Glass(20, "失焦", "屋顶消失了，挂在屋檐下的风铃却还在响。",
          "紫想起第一间暗房。原来照片上少的那一截影子，刚好能补上这条窄路。", "白雾天街", 84, [4],
          "薄雾里，空线和实线交替出现。跳之前先看清下一段是否需要描边。")
s.slabs((0,7.5),(9,13,1.2),(14.7,19.5,2.35),(25.6,31,2.35),
        (32.55,38,1.2),(39.4,45,-.15),(51.65,58,-.15),(66.25,71,.95),(72.6,77,2.05),(78.2,84))
s.add("veil",10,0,20.2,6)
s.ink(19.5,25.6,2.35,"blur","沿虚线的轮廓找到第一道断口，白踩上去固定纸面。")
s.door(28,"blur",2.35)
s.leaves((29,32,4.05),(33.3,36.6,4.85),(38,41.6,4.65),(43,46.4,3.5),(48,51,2.6))
s.stamp(39.8,5.22)
s.ink(45,51.65,-.15,"return")
s.door(55,"return",-.15)
s.add("veil",56,-1,18,6)
s.leaves((58,61.5,-.15),(62.8,66.25,.95),kind="memory")
s.bell(64.5,1,4,"end")
s.door(69,"end",.95)
s.finish("4 m7 d10.8 m12.6 d17 m18.95 a m30.5 j34.5 m37.5 j41.25 m44.5 a",
         "m56 m61.05 d64.5 m70.55 d74.45 m76.5 j80.7")

# 08. A deliberately unbalanced relay. A passenger must stand on the
# yellow base before moving up to the powered switch. Purple runs below.
s = Glass(20, "风声在下面", "黄托住白。雾里多出了一条小小的地平线。",
          "紫从桥下听见两声笑。它从来不知道，纸在风里也能发出这个声音。", "浮尘吊桥", 77, [1,4,3],
          "黄站在骑乘印上，白借力抵达高位开关。紫要从下方穿过雾桥。")
s.slabs((0,16),(23,40),(41.4,47,1.2),(48.55,53.5,2.4),(55,63,.95),
        (64.5,69,2.1),(70.6,77))
s.add("stamp",7,0,4.25,.2,"mount",4,cue="黄先站稳，白跳到黄头上再次起跳。")
s.leaves((8.85,14.5,3.6))
s.add("relay",11.4,3.6,2,.18,"hold",4,cue="白留在高位电源上，紫从下方走过。")
s.door(15,"mount")
s.leaves((16,23,0),kind="lift",link="hold")
s.add("veil",16,0,15,5)
s.film(26.5,"mist")
s.add("ghost",29,0,2,1.5,"mist",3)
s.flash(32.2,35.5,0,.45,"tail")
s.pad(37.2,0,"tail",3)
s.door(39,"tail")
s.leaves((51,54,4.25),(55.2,57.7,4.8))
s.stamp(56.3,5.35)
s.add("grey",56,.95,5,3.1)
s.film(58.35,"grid",.95)
s.pad(61.85,.95,"grid",3)
s.finish("1 m9.25 4 m7.5 j9.25 d10.85 m12.4 3 m7.4 j11.6 m24.65 a m37.2 a",
         "m39.5 d43.3 m46.5 d51 m53 j56.4 m62.5 d66.35 m68.6 j72")

# 09. Both partners fit on the pan. Red takes the upper sluice; his
# weighted carriage comes down to make a staircase for White below.
s = Glass(21, "砝码", "两个人站上天平，旧账本上多出一行字。",
          "账本记着纸的重量、墨的重量。最后那一行写的是想念的重量。", "校准台", 81, [0,4],
          "红和白一起压秤。红去触碰高处的铃，白沿着降下来的台面前进。")
s.slabs((0,16),(17.5,28,1.2),(34.7,42.5,1.2),(44,49,2.4),(50.5,55,1.1),
        (60.8,66,1.1),(67.5,72,2.3),(73.6,81))
s.add("scale",6,0,4.8,.2,"balance",order=2,cue="让红站在秤右侧，再把白移到秤左侧。")
s.door(13,"balance")
s.print(21.45,4.5,0,"weight")
s.bell(24.7,4.25,0,"pulley","C4","红跳过悬铃，移动台会降到白的脚边。")
s.add("mover",27.9,6.55,6.9,.42,"pulley",travel=(0,-5.35),period=1.9)
s.door(37,"weight",1.2)
s.door(40,"pulley",1.2)
s.leaves((44.2,46.8,4.1),(48.1,50.4,5.0))
s.stamp(49.2,5.65)
s.ink(55,60.8,1.1,"pan")
s.door(64,"pan",1.1)
s.finish("0 m9.65 4 m7.25 0 m15.5 d19.6 d21.45 j24.65 m26.2",
         "4 m15.45 d19.3 m24.2 j27.9 m42 d46.5 m48.6 j52.45 m54.6 a m65.5 d69.6 m71.6 j75.5")

# 10. A long strip of shade has to be repaired from both faces. Purple
# enters first. Do not vanish on the tensioned bridges.
s = Glass(21, "装订孔", "针穿过缺掉的那一页，带出了一根白线。",
          "紫把手指按在针孔上。原来整本书，只靠这一根线连在一起。", "穿线车间", 88, [3,4],
          "紫从第一排针孔穿过去，白在背面把断线接上。找到第二个框，两人再会合。")
s.slabs((0,17),(22.8,39),(40.55,46,1.15),(47.4,56.5,2.5),(58,63.5,.95),
        (64.85,69.25,0),(75,81),(82.5,88))
s.film(6,"seam")
s.add("ghost",8.15,0,1.7,1.5,"hole",3)
s.film(11.45,"seam")
s.pad(14,0,"seam",3,cue="紫穿过两面薄墙，在踏板上恢复。换白去描出第一段桥。")
s.door(16,"hole")
s.ink(17,22.8,0,"thread")
s.door(26,"thread")
s.film(32,"press")
s.negative(33.95,0,"press","紫走过桥再隐没，站进墙后的框里。白留在墙前描边。")
s.door(37.6,"press")
s.leaves((43.2,46,3.45),(47.2,50,4.95))
s.stamp(48.3,5.58)
s.add("veil",50,0,16,6)
s.ink(69.25,75,0,"bobbin")
s.door(79.1,"bobbin")
s.finish("3 m5 a m14 a 4 m12 d15.75 a m30.7 3 m28.35 a m33.9 4 a j34.65",
         "m38.55 d42.4 m45.55 d50 m56.05 j59.65 m63 j66.4 m68.6 a m80.55 d84.65")

# 11. Where the ceiling becomes a ferry. Blue and White separate in the
# air. An inverted chime at the end of the roof belongs to White.
s = Glass(22, "渡船", "蓝把整条水渠翻了过来。船底原来还有一位乘客。",
          "白坐在倒着的船上，看见水面下有一条笔直的路。那条路，绕过了最后一道闸。", "反照船坞", 79, [2,4],
          "蓝站在静水旁带白倒转。先让蓝开顶闸，再让白沿天花板去敲自己的铃。")
s.slabs((0,9),(0,33.5,6.4),(26,41),(47,52),(53.45,58,1.25),
        (59.6,66,2.45),(67.6,72,1.05),(73.5,79))
s.add("water",4.1,0,2.75,.16,"water",cue="蓝在水波上按能力。两个人都倒转后，把蓝停到天桥的右侧。")
s.rotor(19,6.4,"bow")
s.door(24,"bow")
s.bell(28.4,4.65,4,"stern","G4","白在上面敲铃，蓝再按能力，带着白落回地面。")
s.door(36,"stern")
s.leaves((9,26,0),kind="lift",link="stern")
s.ink(41,47,0,"repair")
s.door(50,"repair")
s.leaves((56,58.4,3.15),(59.5,62.5,4.6),(64,67,5.55))
s.stamp(65.6,6.2)
s.finish("2 m5.6 a m32.4 4 m20 m28.4 2 a wait65 4 m30.3 j34.5 m40.5 a m51.55 d55.6",
         "m57.5 d62.1 m65.6 j69.55 m71.5 j75.45")

# 12. The final impression. Purple and White release a rising reading
# platform; Red crosses its spine and carries the folded page to the well.
s = Glass(22, "写给井底", "写到最后一行，白把笔交给了红。",
          "纸上只留了一句话。下次你往下掉的时候，我们都在。", "寄往井底的印局", 93, [3,4,0],
          "紫保持隐没，白从框外描边。红沿天桥去取印，把信送到井口。")
s.slabs((0,15),(21.6,30),(31.6,38,1.45),(39.4,50,2.6),(51.6,57,1.1),
        (58.55,64),(71,77,.55),(78.5,84,1.85),(85.75,93))
s.flash(7.2,10.4,0,.42,"hold")
s.negative(8.9,0,"hold","紫在灯下隐没，白从左侧靠近，按能力显影。")
s.door(12.5,"hold")
s.ink(15,21.6,0,"print")
s.door(23,"print")
s.add("relay",24.5,0,2.75,.14,"light",4,cue="白留在桥头电源上。红从高处越过它，取回第三枚铃。")
s.leaves((21.5,24,1.25),(24.8,28.3,2.7),(29.5,32.75,4.05),kind="lift",link="light")
s.bell(26.4,2.8,0,"seal","C4")
s.bell(31.25,4.2,0,"seal","D4")
s.print(44,5.95,0,"red")
s.bell(47.4,5.5,0,"seal","G4")
s.door(49,"seal",2.6)
s.door(55.6,"red",1.1)
s.stamp(45.5,6.75)
s.leaves((64,67,0),(68.5,71,.55),kind="memory")
s.add("speed",72,.55,3.25,1)
s.add("ice",79.2,1.85,3.4,.18)
s.finish("3 m5.7 a m8.9 4 m6 a m8.9 j12 m14.55 a m25.75 0 m20.1 d22.75 d26.45 m27.75",
         "d31.25 m33.85 m37.6 d41.6 d44 j47.55 m49.55 d54 m56.5 d61 m66.5 d70",
         "m76.45 d81.5 m83.5 d88")

def build():
    target = ROOT / "scenes/world/suites/glass"
    target.mkdir(parents=True, exist_ok=True)
    entries = []
    for i, (station, route) in enumerate(STATIONS, 1):
        name = f"v{i:02}.tscn"
        (target / name).write_text(station.serialize(), encoding="utf-8", newline="\n")
        entries.append(dict(after=station.after, file=f"glass/{name}", title=station.title,
                            caption=station.caption, margin=station.margin, route=route))
    (ROOT / "tests/glass.json").write_text(json.dumps(entries, ensure_ascii=False, indent=2)+"\n",
                                           encoding="utf-8", newline="\n")
    print(f"glass: {len(entries)} stations / {sum(s.length for s,_ in STATIONS)} units")


if __name__ == "__main__":
    build()
