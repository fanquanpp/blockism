"""Hand-authored movement score, from the silent well to the last light.

Run from any directory with Python 3.10+. Generated Godot scenes are editable.
All geometry is expressed as left edge, right edge and walking height, in metres.
The route strings are controller inputs for QA, never scripts run by the game.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'scenes/world/suites/last'
DEST.mkdir(parents=True, exist_ok=True)
entries = []


def quote(v):
    if isinstance(v, tuple):
        return 'Vector2(%g, %g)' % v
    return json.dumps(v, ensure_ascii=False)


def suite(after, title, caption, margin, cast, length, hint):
    global entry, parts, span
    span = length
    entry = dict(after=after, file='last/l%02d.tscn' % (len(entries)+1),
                 title=title, caption=caption, margin=margin)
    assert 60 <= span <= 100 and len(set(cast)) == len(cast) <= 3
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


# 01. Simultaneous counterweight below a high key, then a suspended keyboard.
suite(23,'第七根弦','井底多了一声脚步。','清点弦线时，它们把自己的影子也算了进去。',[1,0],72,
      '黄守住低音，红借力压住高音。两道台阶会接到断桥。')
land((0,14,0),(15,20,1.4),(29,34,1.1),(36,40,2.45),(42,47,1.45),
     (49,55,0),(57,60,.84),(62,65,1.95),(67,72,0))
pad(9,0,'duet',1,1)
ledge(8.2,13.6,4.1)
pad(11,4.1,'duet',0,1)
lock(14,'duet')
ledge(20.5,24,2.4,'lift','duet')
ledge(25,28.2,1.8,'lift','duet')
ledge(22.5,26,4.65)
mark(24.3,5.29)
music('roll',(31,1.1,'E4'),(38,2.45,'A4'),(44,1.45,'G4'),(52,0,'D4'))
lock(54.1,'roll')
part('ice',49.1,0,1.67,.14)
done('1 m9 0 m7 j9 d11 m13 j17.4 m19.3 d22.3 m23.45 d26.7 d31 m33.4 d38 m39.35 d44 m46.2 d52 m54.35 d58.6 m59.4 d63.5 m64.4 d68.7 end')

# 02. An inverted delivery. The ceiling carries both players to an island.
suite(23,'积水的信箱','封口的白线在水面上化开了。','退回的信没有名字，背后画着一片倒挂的屋檐。',[2,4],68,
      '蓝在水边带白倒转。白沿顶面过河后，让蓝放下它。')
land((0,8,0),(19,28,0),(36,40,0),(48,53,1.3),(54.5,58.5,.4),(60,63,1.45),(64.5,68,0))
ceiling(0,29,14.5)
part('water',4,0,2,.16,'tide')
lock(24,'sky')
pad(25.8,0,'wax',4)
lock(27.3,'wax')
sheet(28,36,0,'stamp','让白描出纸面。先踏实第一封信，再跳上高处的第二封。')
sheet(41,46.7,1.3,'letter')
lock(51.9,'letter')
ledge(44,48.9,3.38)
mark(46.6,4.04)
done('2 m5 a m20 4 m19.15 2 a wait72 4 d22.1 m25.8 m27.5 a m39.4 a d43.5 m46 d50.5 m52.4 d56 m57.9 d61.6 m62.45 d65.9 end')

# 03. A line through the mist. The far side is a downhill ribbon run.
suite(24,'雾港','最窄的一块先听到了汽笛。','它穿过仓库的墙，替岸上那根绳打了个结。',[5,3],74,
      '橙在第一道岸边拉起缆绳。紫走过缆绳后隐没，从仓库里打开滑轨。')
land((0,8,0),(14.7,32,0),(34,37.8,1.15),(39.4,44,2.4),
     (46,49.4,1.2),(51,56,0),(57.5,62,-.85),(64,68,.52),(69.5,74,0))
post('rope',14.7,0)
lock(19,'dock',kind='wall')
light(20.1,'dock',w=4.2)
pad(27.5,0,'dock',3)
lock(30.4,'dock')
ledge(38,42,4.5)
mark(40.4,5.2)
part('ice',46.2,1.2,2.9,.18)
ledge(52,55.5,2.65,'pigment','exit',3)
lock(60.7,'exit','在滑轨下方找紫色纸片，点亮后再出港。')
done('5 m7.6 a 3 m5.6 j9.1 m17.5 a m27.5 a m31.4 d35.9 m37.1 d41.3 m43.4 d47.8 d53.2 m55.2 d59.5 m61.45 d65.7 m67.4 d71.4 end')

# 04. Two hands on the same cable. White lays an approach, orange extends it.
suite(24,'补帆','他们在裂口上量了两次。','绷紧的帆一开始是透明的，只有风能认出它。',[4,5,0],78,
      '白补好第一段，橙过去架线。红从线上到达高处，放下整张帆。')
land((0,7,0),(13,18,0),(25,35,0),(37,41,.3),(43,47,1.4),
     (53,57,1.3),(59,63,2.8),(64,68,1.5),(70,78,0))
sheet(7,13,0,'seam')
lock(15,'seam')
post('rope',25,0)
ledge(27.5,33,3.65)
pad(30,3.65,'sail',0)
lock(34,'sail')
ledge(18,25,0,'lift','sail')
ledge(30.7,34.5,5.12)
mark(32.4,5.78)
roll(50,53,1,0,1.3)
part('veil',56,0,13,5.4)
ledge(48,51,4.1)
done('4 m6.6 a m8.3 5 m6.7 j10.3 m17.7 a 0 m6.6 j10.4 m15.8 j19.1 m28.6 d30 m32.7 d38.6 m40.5 d44.6 m46.45 d51 d54.6 m56.45 d61 m62.4 d66 m67.35 d72.1 end')

# 05. The left player is not just an anchor. The two lifts require exact order.
suite(25,'两道落闸','第一道门开了，第二道门还在等。','船票上原来有两个孔。它们各按住一个，水才肯退。',[5,4,1],67,
      '让橙留在岸边。白走上系线，黄随后跳过白，在上层与白同时压板。')
land((0,7,0),(14,26,0),(35,41,1.1),(43,48,0),(50,54,.75),(56,60,1.9),(62,67,0))
post('rope',14,0)
pad(17.2,0,'balance',4,1)
ledge(19,24,2.5)
pad(21.5,2.5,'balance',1,1)
lock(25,'balance')
ledge(26.6,30,1.55,'lift','balance')
ledge(31.2,34.5,2.5,'lift','balance')
ledge(36,39,4)
mark(37.8,4.7)
music('bells',(45,0,'C4'),(52,.75,'G4'),(58,1.9,'A4'))
lock(59.55,'bells')
done('5 m6.7 a 4 m5 j8.4 m17.2 1 m4.9 j8.3 m15.1 j18.7 d21.5 m23.5 d28 m29.4 d32.7 m33.8 d37.6 m40.4 d45 m47.4 d52 m53.4 d58 m59.4 d63.8 end')

# 06. Hide and reveal a chalk line, use it to locate the hanging bridge.
suite(25,'描摹室','那幅肖像只剩下轮廓。','墨点在玻璃背面。只要有一个人记得，空白也能站立。',[4,3],76,
      '紫隐没停进方框，白在框外描边。桥放下后让白续画。')
land((0,19,0),(26,31,0),(33,36,1.1),(43,48,1.1),(51,56,2),(58,63,.85),(70,76,0))
lock(9.5,'negative',kind='wall')
part('negative',11.1,0,1.85,.17,'negative',3)
light(10.4,'negative',w=4)
lock(16.3,'negative')
ledge(19,26,0,'lift','negative')
sheet(36,43,1.1,'portrait')
lock(46.5,'portrait')
part('veil',48,0,10,5)
ledge(50,53,4.25)
mark(51.5,4.86)
sheet(63,70,.35,'back')
lock(73,'back')
done('3 j3.8 m8.2 a m11.85 4 m9.1 a m9.55 j13.4 m30.4 d34.3 m35.4 a j39 m42.2 d45.6 m47.4 d52.8 m55.4 d59.8 m62.4 a j66.3 m69.1 d72.6 end')



# 07. An aerial courier, with the second pendulum hanging above the first.
suite(26,'双摆','有一阵风，往两个方向吹。','两次放手之间，它在塔顶学会了呼吸。',[5],69,
      '系住高桩向前荡，在上升时松手。第二根线在高台的右缘。')
land((0,8,0),(13.6,18,-.38),(19.5,23,.66),(25,33,1.7),(38.6,43,1.32),
     (45,49,2.64),(51,55,.7),(57,61,-.45),(63,69,0))
post('swing',10.2,4)
post('swing',35.2,5.7)
part('chime',15,-.38,2,2.7,'echo',5)
part('chime',40,1.32,2,2.7,'echo',5)
lock(47.9,'echo')
ledge(22,25,3.75)
mark(23.25,4.4)
part('ice',51,.7,2.7,.17)
done('5 m7.2 a swing m17.35 d21 m22.4 d27 m32.2 a swing m42.25 d46.6 m48.4 d53 m54.25 d59.5 m60.4 d65.3 end')

# 08. Unlock a return bridge from the far shore, return to the launcher as red.
suite(26,'回港的船','岸上还有一张没有用过的船票。','它在桥头多站了一会。那是替同伴留下的时间。',[5,0],64,
      '橙荡到对岸，站在绳端为红放下接力桥。让红从桥沿跃过橙。')
land((0,8,0),(13.6,23,-.38),(24.7,28,1),(29,35,2.4),(37,41,1.4),
     (43,47,0),(49,53,.85),(56,64,0))
post('swing',10.2,4)
part('relay',15,-.38,2.6,.17,'line',5)
ledge(8,13.6,0,'lift','line')
ledge(19,22.7,2.45,'pigment','red',0)
lock(22.8,'red')
part('chime',30,2.4,2,2,'redneck',0)
part('chime',43.35,0,2,2,'redneck',0)
lock(51.7,'redneck')
ledge(40,44,3.8)
mark(42,4.5)
part('speed',56.8,0,4,1)
done('5 m7.2 a swing m16.2 0 m14 j18.1 d20.8 m22 d26.4 m27.4 d31 m34.3 d39 m40.4 d44.5 m46.4 d50.6 m52.45 d58.3 end')

# 09. Pull a sluice, then pass a balance scaled to two distinct feet.
suite(27,'泄洪口','河床里露出最后一格台阶。','他们把这块石头留在了水线上。明天还有人经过。',[5,1,0],80,
      '橙牵引缺口中的车台。黄与红一起站稳秤台，再让红登上黄的头顶。')
land((0,8,0),(16,32,0),(35,40,1.5),(42,47,3),(48,54,1.1),
     (62,67,.35),(69,73,1.65),(75,80,0))
post('knot',9,2.65,'tow')
roll(14,18,0,-4,.25,'tow',2)
lock(18.5,'tow')
part('scale',21,0,5,.2,'mass',order=2)
lock(26.6,'mass')
ledge(22,26,4.26)
pad(24.5,4.26,'top',0)
lock(29.1,'top','红从黄头顶起跳，触碰秤台正上方的踏板。')
ledge(31,34.5,2,'lift','top')
ledge(36,39.3,4)
mark(37.35,4.7)
roll(55.2,59.8,.6,1.2,1.1)
part('ice',63,.35,3.6,.16)
done('5 m6 a wait135 1 j3.5 m4.4 j7.5 d11.8 m13.4 d17.7 m23 0 m4.4 j7.5 d11.8 m13.4 d17.7 m21.2 j23 d24.5 m25.7 d30.1 m31.7 d33 m34 d37.5 m39.4 d44 m46.4 d50 m53.4 d58.3 d63.2 m66.4 d71 m72.45 d76.8 end')

# 10. The invisible passenger traverses a visible lift, a scanner bank and the lower deck.
suite(27,'夜班列车','还有一班车，只给看不见的人。','它拿着那张透明的票，直到报站声从脚底传来。',[5,3],70,
      '橙拉回车台。紫上岸后隐没穿过巡查，在第二道灯后现身。')
land((0,7,0),(15.2,31,0),(33,36.7,1.15),(38,42,2.4),(42,52,-.65),
     (54,58,.65),(60,64,1.75),(65.5,70,0))
post('knot',8.6,3,'rail')
roll(14,17.7,1,-4.6,-.4,'rail',1.4)
lock(17.8,'rail')
lock(21,'wax',kind='wall')
light(21,'wax',w=4.7)
part('ghost',22.5,0,2,3,'wax',3)
lock(28,'wax')
ledge(42,51,2.4)
ledge(43,46,4.25)
mark(44.8,4.9)
pad(46,-.65,'base',3)
lock(50,'base','紫在站台上隐没，落到底层再现身。')
done('5 m5 a wait108 3 m3.3 j6.45 d11.1 m12.5 d17.1 m19 a m26.9 a m30.4 d34.9 m36.1 d40 m46 a wait36 a m46 m51.4 d55.7 m57.4 d62 m63.4 d67.2 end')

# 11. Keep the embers burning until orange catches up. Orange then releases the ferry.
suite(28,'灯芯','火星停在了它的掌心。','余烬里有很轻的纸灰。它们落下时，像一群迟到的雪。',[0,5],77,
      '红冲刺点火。橙踩稳火线去牵引下一座渡台，松线后再抓高桩。')
land((0,7,0),(11.5,22,0),(30,34,.85),(36,44,1.25),(49.6,54,.87),
     (55.7,59,2.15),(61,65,1),(67,71,1.95),(73,77,0))
ledge(8.25,10.6,.84,'cinder','fire',5)
lock(18,'fire')
post('knot',24,2.9,'ferry')
roll(28,31.9,.7,-3.8,0,'ferry',1.35)
lock(32.7,'ferry')
post('swing',46.2,5.25)
ledge(54,57,3.35)
mark(55.3,4.05)
part('veil',61,-.1,10,5.4)
done('0 m6.7 b13 5 m6.82 j9.45 d14.8 m21.4 a wait104 a d26.1 m27.4 d31.5 m33.4 d37.8 m43.2 a swing m53.4 d57.3 m58.45 d63 m64.4 d69 m70.4 d74.8 end')

# 12. Red runs the roof, the brass vents providing single-use altitude.
suite(28,'逆风口','风在折缝里存了许多年。','在屋脊上，它终于看清那张图纸有多薄。',[0],86,
      '风箱只弹一次。跟着悬铃起跳，失手可从侧面的薄纸台爬回上层。')
land((0,12,0),(14,18,3.8),(20,24,2.55),(28,33,.8),(35,40,0),
     (41,45,1.05),(47,53,-.3),(55,59,3.25),(63,68,1.7),(71,75,3.35),(78,86,0))
part('bellows',7.5,0,2.2,.1,'air',travel=(0,5.4))
ledge(7.2,12.25,4.5)
ledge(10,13,2.1)
part('chime',8,4.52,1.8,1.6,'song',0)
part('chime',21.2,2.55,1.7,2,'song',0)
part('chime',49.4,4.02,2.5,1.8,'song',0)
lock(31.5,'air')
part('speed',35.2,0,2.35,1)
part('bellows',49,-.3,2.3,.12,'wind',travel=(0,5.8))
ledge(48.3,53,4)
ledge(51.3,54,1.7)
lock(57.8,'song')
ledge(60,63.3,4.8)
mark(61.7,5.4)
part('ice',78,0,3.5,.2)
done('0 m8.45 wait74 m11.5 d15.4 m17.4 d22 m23.55 d29.7 m32.3 d36.5 m39.4 d43 m44.45 d47.6 m50.2 wait75 m52.45 d56.4 m58.3 d64.5 m67.35 d72.8 m74.4 d80.1 end')

(ROOT/"tests/last.json").write_text(json.dumps(entries,ensure_ascii=False,indent=2)+"\n", encoding="utf-8")
print("Built", len(entries), "late suites.")
