extends RefCounted
## Screen-printed record sleeves. Only the vinyl and label follow playback.
const Fold=preload("res://scripts/ui/fold_print.gd")
const Stock=preload("res://scripts/art/story_print.gd")
const COLORS:=["ea4937", "e9b642", "4289ba", "a18aca", "53a69e", "e67739", "ae3855", "e5a339", "426598"]
const TRACKS:=["title", "prologue", "act1", "act2", "act3", "act4", "act5", "act6", "relay"]
const NAMES:=["风在装订之前", "一毫米的黎明", "空拍里有人", "倒悬的渡口", "雪落在错字上", "把河缝进衣袖", "朱红迟到一拍", "页码止于海边", "八次折返，一次飞行"]
const NOTES:=["那时，整座城还摊在桌上。", "光先从尺子的缺口漏进来。", "我停了一拍，听见另一双鞋。", "船在头顶，水在我衣袋里。", "擦去一个名字，用了整个冬天。", "你牵住线头，我就有了岸。", "最后一种颜色，跑着赶来。", "潮水翻过去的那一页，没有背面。", "第九次松手，纸没有落地。"]
const LABELS:=["TITLE", "PROLOGUE", "ACT I", "ACT II", "ACT III", "ACT IV", "FINALE", "EPILOGUE", "RELAY"]
const PETALS:=[3, 4, 7, 5, 9, 6, 12, 10, 8]

static func disc(g,hub:Vector2,r:float,index:int,phase:float,dye:Color) -> void:
	g.draw_circle(hub+Vector2(0,r*0.052),r*1.02,Color("0e111a84"),true,-1,true)
	g.draw_circle(hub,r,Fold.DARK,true,-1,true)
	g.draw_arc(hub,r*0.984,0,TAU,96,Color("675d54"),1.4,true)
	for j in (22 if r>90 else 6):
		var groove:=r*(0.41+j*(0.025 if r>90 else 0.087))
		g.draw_arc(hub,groove,0,TAU,92,Color(Fold.MILK,0.14 if j%5 else 0.34),1,true)
	for j in 2:
		var dir:=Vector2.from_angle(-1.16+j*PI+0.06*cos(phase))
		g.draw_polygon([hub,hub+dir.rotated(-0.26)*r*0.97,hub+dir*r*0.97,hub+dir.rotated(0.19)*r*0.97],[Color(Fold.MILK,0.08),Color(Fold.MILK,0),Color(Fold.MILK,0.24),Color(Fold.MILK,0)])
	var count:int=PETALS[index]
	g.draw_circle(hub,r*0.39,dye,true,-1,true)
	for i in count:
		var angle:=i*TAU/count+phase
		var a:=Vector2.from_angle(angle)
		var b:=a.rotated(PI/count)
		var peak:=hub+a*r*(0.89 if i%2==0 else 0.67)
		var base:=hub+b*r*0.34
		Fold.tri(g,hub,peak,base,Color(dye,0.88 if i%2 else 0.55))
		Fold.tri(g,hub,base,hub+a*r*0.38,Fold.MILK if i%2==0 else dye.darkened(0.47))
	g.draw_circle(hub,r*0.105,Fold.MILK,true,-1,true)
	g.draw_circle(hub,r*0.041,Fold.DARK,true,-1,true)

static func sleeve(g,index:int,phase:float,active:bool,progress:float) -> void:
	var c:=Color(COLORS[index])
	var box:=Rect2(446,144,761,411)
	Stock.sheet(g,box,c,31)
	var hub:=Vector2(626,318)
	var edge:=Vector2(460,158)
	g.draw_rect(Rect2(edge,Vector2(322,321)),c)
	for i in 9:
		var a:=edge+Vector2(322,18+i*33)
		Fold.tri(g,edge+Vector2(0,321),a,a+Vector2(0,14),c.darkened(0.24))
	Fold.tri(g,edge,edge+Vector2(243,0),edge+Vector2(0,134),Fold.MILK)
	Fold.tri(g,edge+Vector2(322,321),edge+Vector2(143,321),edge+Vector2(322,177),Fold.DARK)
	Stock.grain(g,Rect2(edge,Vector2(322,321)),0.21)
	disc(g,hub,142,index,phase,c)
	var pin:=Vector2(753,186)
	var arm:=Vector2.from_angle(1.96+0.29*progress if active else 1.57)
	var elbow:=pin+arm*107
	var end:=elbow+arm.rotated(0.55)*26
	for shift in [Vector2(4,4),Vector2.ZERO]:
		var col:=Fold.SHADE if shift!=Vector2.ZERO else Fold.MILK
		g.draw_polyline([pin+shift,elbow+shift,end+shift],col,5,true)
		g.draw_circle(pin+shift,14,col,true,-1,true)
	g.draw_circle(pin,8,Fold.DARK,true,-1,true)
	g.draw_circle(end,7,c,true,-1,true)
	g.draw_rect(Rect2(803,177,47,7),c)
	Ink.text(g,Vector2(862,186),"PC–%02d    /    %s"%[index+1,LABELS[index]],16,Fold.DARK,true,308)
	Ink.text(g,Vector2(803,230),"折页留声",19,Stock.VERMILION,true,320)
	Ink.text(g,Vector2(803,458),NOTES[index],17,Fold.DARK,true,366)
