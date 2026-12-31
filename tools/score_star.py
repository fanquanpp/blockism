"""Hand-authored movement score, from rooftop bells to the last sleeve of ink.

Run from any directory with Python 3.10+. Generated Godot scenes are editable.
All geometry is expressed as left edge, right edge and walking height, in metres.
The route strings are controller inputs for QA, never scripts run by the game.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'scenes/world/suites/star'
DEST.mkdir(parents=True, exist_ok=True)
entries = []


def quote(v):
    if isinstance(v, tuple):
        return 'Vector2(%g, %g)' % v
    return json.dumps(v, ensure_ascii=False)


def suite(after, title, caption, margin, cast, length, hint):
    global entry, parts, span
    span = length
    entry = dict(after=after, file='star/t%02d.tscn' % (len(entries)+1),
                 title=title, caption=caption, margin=margin)
    assert 29 <= after <= 31 and 60 <= span <= 100 and len(set(cast)) == len(cast) <= 6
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



# 01. Ride a partner into the stamp, then take the short way up to the first chime.
suite(29,'双人邮戳','他们在一张票上盖了两次章。','这是最后一封寄出去的信。回地址留给未来的房客。',[1,0],83,
      '黄停在邮戳里，让红站上来，再起跳碰亮高处的信铃。')
land((0,18,0),(20,25,1.65),(27,31,.7),(34,39,0),(41,45,1.3),(46.5,51,2.45),
     (54,59,1.15),(62,68,0),(70,74,1.5),(76,83,0))
part('stamp',7.5,0,3,.18,'stamp',0)
ledge(9.2,15,4.15)
part('chime',10.5,4.15,2,1.8,'peal',0,note='A4')
lock(15.65,'stamp')
lock(17.25,'peal')
ledge(24,28,3.85)
mark(26,4.57)
part('speed',77,0,2.1,1)
part('chime',42,1.3,2,1.6,'bell',0,note='D4')
part('chime',55,1.15,2,1.65,'bell',0,note='F4')
lock(65.8,'bell','两枚信铃都亮起，桥边的门才会开。')
part('ice',70.3,1.5,2.37,.18)
done('1 m9 0 m7 j9 d11.5 m14 d16.8 m17.5 d22 m24.25 d29 m30.5 d35.5 m38.6 d43 m44.4 d48.5 m50.25 d56 m58.45 d63.55 m67.4 d72.5 m73.5 d78.2 end')

# 02. The same pair of hands also run a sequence on the ceiling.
suite(29,'星轨尺','升得最高的那一点突然停住了。','它原想在天花板上画一条线。线走到一半，变成了一行小字。',[2,0],74,
      '蓝贴着顶面压住开关，红停在下方。蓝穿过缺口后，在下一个顶棚再次翻身。')
land((0,13,0),(19,31,0),(42,53,0),(55,61,0),(69,74,0))
ceiling(0,23,9.65,'link',1)
pad(6.5,0,'link',0,1)
lock(11.9,'link')
ledge(13,19,0,'lift','link')
ceiling(26,49,38,'north')
part('chime',44,4.29,2,1.36,'night',2,note='D5')
lock(47.5,'north')
lock(50,'night')
ledge(53,55,0,'lift','night')
ceiling(56,73,65,'tail')
lock(69.6,'tail')
mark(41.9,5.04)
done('2 flip m9.65 0 m6.5 2 m21 flip m28 flip m46 flip m58 flip m71 flip end')

# 03. Single-pass recapitulation: play the low note first, reverse direction for the
# high note, then climb through a trapdoor to finish the line.
suite(29,'重奏','琴房里漏了一小节。','走过的路不会消失，脚步换一个方向，它就有了另一个声音。',[3],71,
      '上层是第二枚琴砖。先弹低音，再从右侧折返。穿过灯区时保持隐没。')
land((0,7,0),(8.5,19,.95),(20.7,26,2.25),(27,31,1.1),(33,49,0),
     (51,55,1.3),(57,60,2.55),(60,66,0),(67.5,71,0))
ledge(9.9,13.75,3.3)
music('reprise',(16,.95,'D4'),(11.7,3.3,'G4'),(23,2.25,'F4'))
lock(25.3,'reprise')
ledge(26.5,29.8,4.1)
mark(28,4.64)
light(37.5,'mask',w=5)
part('ghost',38,0,2.8,3.9,'mask',3)
lock(46,'mask')
ledge(60,65,2.55)
pad(63,0,'coda',3)
lock(65.1,'coda','在右边的薄板隐没，落到琴箱里面现身。')
done('3 m6.45 d10.5 m16 d11.7 d17.2 m18.4 d23 m25.3 d29 m30.45 d34.7 m36 a m44.5 a m48.5 d53 m54.3 d58.7 m63 a wait40 a m65.5 d68.9 end')

# 04. The ceiling walker holds the counterweight while the other two work together.
suite(30,'空中吊秤','秤盘上放着几张没有字的纸。','一张纸轻得可以飞起来。一叠纸足够为他们撑住一座桥。',[2,1,0],81,
      '蓝去顶面等候。黄与红同时压住地上的宽秤，红再借黄到达上层。')
land((0,20,0),(29,36,0),(38,43,1.2),(45,50,2.5),(52,57,3.5),
     (60,64,1.6),(68,72,.2),(74,81,0))
ceiling(0,19,5,'sky')
part('scale',6,0,5,.17,'pan',order=2)
lock(12.5,'pan')
lock(17.65,'sky')
ledge(20,29,0,'lift','sky')
ledge(8.25,12,4.15)
pad(10.65,4.15,'load',0)
lock(31,'load')
part('veil',42,0,16,6)
ledge(58,61.7,4.65)
mark(60,5.37)
roll(64.9,67.5,.68,0,1.4)
part('speed',74.1,0,3.2,.8)
done('2 flip m5 1 m9 0 m7 j9 d10.6 m11.6 d15 m35.4 d40 m42.3 d47 m49.45 d54 m56.4 d62 m63.5 d66.1 d70 m71.45 d76.6 end')

# 05. A reverse relay: first light the bridge, then take the upper shortcut to
# reach the bell before settling into a slalom of vanishing planks.
suite(30,'煤屑和星星','它们看见灰里有一点反光。','第一道火收了回去，脚底却还有余温。',[0,5,4],79,
      '红在裂缝上方点火。橙踩稳火线后压住继电台。白沿接力桥补上最后一段。')
land((0,7,0),(11.5,21,0),(29,34,0),(42,48,.9),(50,55,2),(57,62,.8),
     (68,72,.4),(73.6,79,0))
ledge(8.3,10.85,.8,'cinder','spark',5)
lock(16.6,'spark')
ledge(7,11.5,0,'lift','spark')
part('relay',17.4,0,2.6,.18,'ash',5)
ledge(21,29,0,'lift','ash')
sheet(34,41,0,'ink','白把最后一段描实，再去触碰高处的铃。')
lock(45,'ink')
ledge(50,54,4.08)
mark(51.9,4.7)
part('chime',58,.8,2.3,2,'light',4,note='E5')
ledge(63.3,67,.95,'timed',period=4)
lock(70.8,'light')
post('swing',20, 5)
post('swing',25, 5.7)
post('swing',30, 6.7)
post('swing',35, 5.6)
post('swing',40, 5)
post('swing',47.6, 6.7)
post('swing',52.4, 9)
post('swing',57.2, 7.3)
done('0 m6.7 b13 5 m6.65 j9.6 d15 m18.7 4 m11.4 d15.7 m16.8 d20.1 m33.5 a m40.3 d44.3 m47.5 d52 m54.35 d59 m61.4 sync d65.25 d69.4 m71.3 d75.7 end')



# 06. Work the axle from opposite ends, then return to orange for the swing.
suite(30,'放线轮','那根线越过城墙，弯向了地底。','橙松开第一只扣子，听见底下的齿轮还在转。',[5,4],83,
      '橙抓环放下浮桥，白去远岸描边。橙从高桩换钩，越过城墙。')
land((0,7,0),(15,23,0),(30,37,0),(42.6,48,-.38),(50,54,.8),
     (56,60,2.2),(62,66,3.2),(68,72,1.6),(74,83,0))
post('swing',8.5,4.35,'axle')
roll(13,17,.55,-3.85,0,'axle',1.6)
lock(16.4,'axle')
sheet(23,30,0,'sleeve')
lock(32,'sleeve')
post('swing',39.2,4)
ledge(44,47,2.25,'pigment','bolt',5)
lock(52.8,'bolt','橙在落脚的低台上二段跳，踩亮橙色搭扣。')
ledge(66.4,69.4,4.35)
mark(67.8,5.12)
part('ice',74.2,0,4.8,.2)
post('swing',13.1, 5.5)
post('swing',44, 5.4)
post('swing',49, 6)
post('swing',59, 4.8)
post('swing',63.6, 5.8)
post('swing',68, 7.3)
done('5 m5.4 a wait120 4 m3.7 j6.65 d11.4 m12.55 d16.5 m22.6 a m26.7 5 a m6.5 d11 m12.4 d16.5 m24.6 j28.5 m36.2 a swing m46.1 d45.5 m47.36 d51.7 m53.35 d58 m59.3 d63.5 m65.4 d70.3 m71.45 d76 end')

# 07. Red must land on the spring, then strike both the high and the low register.
suite(30,'无字歌谣','从高处听，那曲子很小。','它在风里叫了一声。很久之后才知道，那也是一枚音。',[1,0],90,
      '黄站稳蓄力，红落在它头顶。弹到高处以后，沿琴砖逐级落下。')
land((0,18,0),(20,24,3.15),(26,30,1.9),(32,37,.55),(39,46,0),
     (48,52,1.15),(54,58,2.45),(61,65,.7),(69,74,1.4),(76,80,2.6),(83,90,0))
ledge(7.8,15.5,5.15)
music('song',(10.7,5.15,'A4'),(22,3.15,'G4'),(28,1.9,'D4'),(35,.55,'C4'))
lock(16.5,'gift')
lock(36.5,'song')
ledge(29.5,32.5,3.75)
mark(31,4.46)
part('bellows',41.35,0,2.8,.1,'wind',travel=(0,5.5))
ledge(40.45,47,4.25)
ledge(44,47.5,1.95)
part('chime',41.9,4.27,2,2,'whistle',0,note='E4')
lock(51,'whistle')
roll(65.7,68.3,.2,0,1.15)
part('veil',70,0,10,5.8)
done('1 m9.5 h 0 m7.5 j9.5 m10.9 m14.7 m17.55 d22 m23.4 d28 m29.45 d35 m36.45 d40.3 m42.2 wait75 m46 d50.1 m51.4 d56 m57.55 d63 m64.4 d67.1 d71.55 m73.45 d78.5 m79.45 d84.5 end')

# 08. A ghost opens the first column from the other side. The tracing partner
# can solidify that outline, exposing a suspended lantern over the return beam.
suite(31,'过曝的相片','影子先到了，身体还在找路。','紫从底片上认出一道白线。有人替它画过一条回家的路。',[3,4],73,
      '紫穿过墙隐没站在方框里，白从墙外描边。等灯熄灭，白再向前。')
land((0,17,0),(24,30,.4),(32,37,1.65),(39,43,2.65),
     (45,51,.85),(58,62,0),(64,67,1.1),(68.6,73,0))
lock(8.5,'portrait',kind='wall')
light(9,'portrait',w=4.9,drift=.45)
part('negative',9.65,0,2,.18,'portrait',3)
lock(15.4,'portrait')
sheet(17,24,0,'film')
lock(26.9,'film')
part('chime',33.1,1.65,1.6,2,'dawn',4,note='G4')
part('chime',40.05,2.65,1.6,2,'dawn',4,note='D5')
ledge(42.75,46,4.22)
mark(44.3,4.96)
lock(48.6,'dawn')
sheet(51,58,.3,'wash','让白踩实最后一层底片，沿白线穿过遗忘幕。')
part('veil',54,-.2,11,5)
lock(70.4,'wash')
done('3 m6.5 a m10.6 4 m7.6 a m8.7 j12.7 m16.6 a m23.6 d27.8 m29.45 d34.1 m36.4 d41 m42.5 d47 m50.6 a j54 m57 d60.3 m61.4 d65.5 m66.4 d70.4 end')

# 09. A blacked-out floor and a touch of white in the roof. The lookout
# disables the first alarm but only the ghost can get past the second.
suite(31,'黑匣子','盒盖合上以前，蓝留了一道缝。','缝里透出的光比巡查灯柔和。它在等，没有追。',[2,3,0],84,
      '蓝触碰顶面的开关，紫先隐没穿墙，再恢复实体点亮门后的踏板。最后换红。')
land((0,10,0),(18,37,0),(39,44,1.1),(46,49.5,2.5),
     (51,56,1.6),(59,63,.45),(70,75,1.25),(77,84,0))
ceiling(0,24,13,'eye')
light(4,'eye',y=0,w=4.75,drift=.45)
ledge(10,18,0,'lift','eye')
lock(21.8,'eye')
lock(24,'visor',kind='wall')
part('ghost',25,0,3,2,'veil',3)
light(25.5,'visor',w=4)
pad(32,0,'visor',3)
lock(34.3,'veil')
lock(35.5,'visor')
ledge(51.8,55,4.55,'pigment','flash',0)
mark(53.4,5.2)
lock(61,'flash')
ledge(64.35,68.5,1.45,'timed',period=4)
part('speed',78,0,3,1.2)
done('2 flip m13 3 m22.5 a m32 a 0 m30 j34 m36.45 d41 m43.4 d47.5 m49.1 d53.3 m55.4 d60 m62.4 sync d66.15 d71.1 m74.5 d79.3 end')

# 10. A solo descent through the negative space between two pages.
suite(31,'背面的星图','纸一翻过来，那些小孔就亮了。','看不清星星的时候，它把自己放进了两颗星之间的空隙。',[3],88,
      '在薄纸上隐没下落，穿过空心墨点后现身。沿下层的踏板走。')
land((0,7,0),(9,13,1),(15,19,2.3),(19,32,-.5),(34,39,.8),(40.5,45,2),
     (47,54,3.1),(54,70,0),(72,76,1.25),(78,82,2.35),(83.8,88,0))
ledge(19,30,2.3)
part('ghost',21,0,3,1.7,'drop',3)
pad(26,-.5,'ink',3)
lock(28.5,'drop')
lock(30,'ink')
part('veil',35,0,14,5.5)
ledge(44,48,4.25)
mark(46.5,5.05)
ledge(54,61,3.1)
part('ghost',56,.25,3,2.3,'hole',3)
lock(60.8,'hole')
light(61.8,'safe',w=4.5,drift=.45)
pad(68,0,'safe',3)
lock(69.55,'safe','紫穿过光束，快到尽头时再现身踩板。')
done('3 m6.35 d11 m12.4 d17 m22.45 a wait40 a m26 m31.45 d36 m38.4 d42.8 m44.4 d49.1 m57.5 a wait42 m68 a m69.4 d73.8 m75.5 d79.6 m81.35 d85.65 end')



(ROOT/"tests/star.json").write_text(json.dumps(entries,ensure_ascii=False,indent=2)+"\n", encoding="utf-8")
print("Built", len(entries), "star suites.")
