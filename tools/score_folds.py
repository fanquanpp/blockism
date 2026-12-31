"""One-way pairs. Gold takes one character to the mint landing."""
from paper_score import (ROOT, json, entries, begin, suite, land, part, pad, lock, mark, ledge,
                         sheet, roll, music, light, post, ceiling, done)

begin("folds","p")


def fold(x,y,to,z,c='',who=-1):
    part('fold', x-.66,y,1.32,2.2,c,who,travel=(to-x,z-y))


suite(6,'斜邮路','邮差从纸的另一面走了出来。','在折角的背面，有人画了一扇同样的门。',[0],73,
      '踩进金门，顺着出口的双箭头继续跑。第二扇门要先点亮悬铃。')
land((0,10,0),(20,26,2),(28,33,1),(35,42,0),(53,58,3),(60,64,1),(66,73,0))
fold(8,0,22,2)
part('chime',29,1,2.6,1.5,'air')
fold(40,0,55,3,'air')
ledge(36,39,2.45)
mark(37,3.05)
part('ice',60,1,3,.4)
done('0 m22 m25 d30 m32 j37 m55 m57 d62 m63.4 d69 end')

suite(8,'留守人','秤只送走了最轻的那一个。','有一段路，黄留在了信封之外。',[1,0],84,
      '黄留在供电板上。让红经过门，落地后顺着三道铃音往前。')
land((0,13,0),(25,30,0),(32,37,1.2),(39,45,2.2),(47,54,1),(65,70,0),(72,76,1),(78,84,0))
part('relay',5,0,2,.2,'light',1)
fold(11,0,27,0,'light',0)
for x,y in [(34,1.2),(42,2.2),(49,1)]:
    part('chime',x-1.5,y,3,2,'notes',0)
fold(52,1,67,0,'notes')
ledge(66,70,2.3)
mark(68,2.9)
done('1 m6 0 m4.7 j8 m27 m29.4 d34 m36 d42 m44 d49 m67 m69 d74 m75.5 d80 end')

suite(12,'影子海关','阴影先一步递出了通行证。','探照灯没看见它，但纸背留下了一点余温。',[3],78,
      '隐没能穿过门却不会触发传送。穿过红光，记得在金门前现身。')
land((0,17,0),(28,39,1),(41,48,2),(50,56,0),(67,78,0))
light(6,'dark',0,5,.5)
part('ghost',10,0,2,2,'dark',3)
fold(15,0,30,1,'dark')
part('wall',34,7,.3,8)
ledge(36,39,3.1)
mark(37.5,3.8)
part('ghost',44,2,2,2,'ink',3)
fold(54,0,69,0,'ink')
light(71,'pass',0,3,.6)
done('3 m4 a m13 a m30 m32 a m37 a m38.5 d43 a m47 a d52 m69 a m76 a end')

suite(15,'倒挂的票根','天花板上也有一条邮路。','蓝曾以为，同行就是沿着相同的方向走。',[2,0],80,
      '蓝去顶面送电。红从下层跃进金门，落在远处上层。')
land((0,15,0),(27,34,3),(36,41,2),(43,50,0),(52,60,1),(62,67,2.3),(69,80,0))
ceiling(0,17,10)
fold(13,0,29,3,'sky',0)
part('chime',37,2,2.5,1.7,'air')
part('chime',54,1,2.4,1.7,'air')
lock(59,'air')
ledge(46,50,2.35)
mark(48,3)
part('speed',70,0,5,.3)
done('2 m5 flip m10 0 m29 m33 d38 m40 d45 m49 d55 m59.5 d64.6 m66 d71 end')

suite(20,'消失的墨迹','下一站先有了线，才有了纸。','白在缺口边写了一行字，折起纸来，字就成了桥。',[4],75,
      '用描边搭桥，踩实后开启金门。出口在第二面纸上。')
land((0,8,0),(14,20,0),(31,38,1),(44,52,1),(63,75,0))
sheet(8,14,0,'first')
fold(18,0,33,1,'first')
sheet(38,44,1,'second')
fold(50,1,65,0,'second')
part('veil',34,0,12,5)
ledge(46,50,3)
mark(48,3.65)
done('4 m6.5 a m15 m33 m36.5 a m46 m65 end')

suite(27,'系缆口','橙把桥留在了原来的岸上。','绳的一端系着橙，另一端拴住整条回家的路。',[5,0],87,
      '让橙在第一岸架桥。红过桥后点亮踏板，进入门，在远处冲过风轨。')
land((0,7,0),(14,25,0),(38,44,1),(46,53,2.4),(55,61,1.1),(63,67,0),(69,76,2),(78,87,0))
post('rope',14,0)
pad(19,0,'dock',0)
fold(23,0,40,1,'dock')
part('speed',41,1,2,.3)
ledge(54,57,4.2)
mark(55.5,4.85)
music('tide',(58,1.1,'A3'),(65,0,'C4'),(72,2,'E4'))
lock(75,'tide')
post('swing',8, 4.7)
post('swing',13, 5.5)
post('swing',18, 6.5)
post('swing',45, 4.4)
post('swing',50, 5.7)
post('swing',55, 7)
post('swing',60, 6.2)
post('swing',65, 5.3)
done('5 m6.7 a 0 m5 j8.4 m19 m40 m43 d49 m52 d58 m60.5 d65 m66.5 d72 m75.6 d81 end')

(ROOT/"tests/folds.json").write_text(json.dumps(entries,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
