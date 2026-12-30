extends RefCounted
## Short colophon. A full credits sequence can take over this route later.
const Fold = preload("res://scripts/ui/fold_print.gd")

static func draw(ui) -> void:
	ui.paper_header("制作与致谢","BLOCKISM    /    CREDITS")
	var k := 1.0 if SettingsManager.reduced_motion else smoothstep(0.0,0.85,ui.age)
	var box := Rect2(178,188,924,348)
	Fold.stock(ui,Rect2(192,203,924,348),Fold.RED,Fold.DARK,1.0)
	Fold.stock(ui,box,Fold.MILK,Fold.GOLD,1.0)
	Ink.text(ui,Vector2(232,248),"B L O C K I S M     /     01",19,Fold.RED,true,410)
	Ink.text(ui,Vector2(229,323),"方块主义",54,Fold.DARK,true,452)
	Ink.text(ui,Vector2(233,374),"2026    /    fanquanpp",23,Fold.DARK,true,425)
	Ink.text(ui,Vector2(233,466),"Godot Engine    /    Noto Sans SC · JP",17,Color("5f5144"),true,460)
	var pivot := Vector2(877,395)
	for i in 6:
		var a := Vector2.from_angle(-PI+k*PI*i/6)
		var b := a.rotated(k*PI/6)
		var tip := pivot+(a+b)*83
		if k>0.002:
			Fold.tri(ui,pivot,pivot+a*121,tip,ui.opening.tint(i))
			Fold.tri(ui,pivot,tip,pivot+b*121,ui.opening.tint(i).darkened(0.26))
	Ink.center(ui,Vector2(640,627),"谢谢你，给这张纸折出了一条路。",23,Ink.PAPER,true,980)
