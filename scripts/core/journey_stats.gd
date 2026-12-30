extends RefCounted
## Slot-local counters. Never attribute a saved action to a different active slot.
var cfg: ConfigFile
var active := false

func value(key: String) -> int:
	return maxi(0,int(cfg.get_value("together",key,0)))

func note(key: String, count := 1) -> void:
	if active:
		cfg.set_value("together",key,value(key)+count)

func sample(game: Main, dt: float) -> void:
	cfg = game.settings.cfg
	active = game.helpers.available() and not game.expedition.workshop.live
	if not active:
		return
	var p := game.roster.leader()
	var ms := roundi(1000*dt)
	note("time%d"%p.index,ms)
	if game.controls.taps.has("skill"):
		note("skill%d"%p.index)
	var partner := game.helpers.partner
	if partner:
		note("duo",ms)
		note("second%d"%partner.index,ms)
		if game.helpers.second.taps.has("skill"):
			note("skill%d"%partner.index)

func duration(ms: int) -> String:
	return "%02d:%02d"%[floori(ms/60000.0),floori(ms/1000.0)%60]

func draw(ui) -> void:
	cfg = ui.game.settings.cfg
	var total := 0
	var peak := 1
	var pairs := 0
	for i in 6:
		total += value("time%d"%i)
		peak = maxi(peak,value("time%d"%i)+value("second%d"%i))
		for j in range(i+1,6):
			pairs += value("pair%d%d"%[i,j])
	var heads := ["同伴","操作时间","能力按键","协助","失足"]
	var col := [146,563,780,947,1100]
	for i in heads.size():
		Ink.center(ui,Vector2(col[i],172),heads[i],18,Ink.MUTED,true,144)
	for i in 6:
		var y := 219+i*47
		var time := value("time%d"%i)+value("second%d"%i)
		var color := Geometries.get_def(i).color.lightened(0.27)
		ui.draw_rect(Rect2(76,y-20,1128,40),Color(color,0.075))
		Ink.actor(ui,i,Vector2(144,y),34)
		ui.draw_rect(Rect2(206,y-4,254,8),Color(Ink.PAPER,0.1))
		ui.draw_rect(Rect2(206,y-4,254.0*time/peak,8),color)
		var row := [duration(time),str(value("skill%d"%i)),str(value("help%d"%i)),str(value("fall%d"%i))]
		for j in row.size():
			Ink.center(ui,Vector2(col[j+1],y),row[j],19,Ink.PAPER)
	Ink.center(ui,Vector2(640,521),"旅程  %s      双人  %s      配合  %d      换人  %d      撤销  %d"%[duration(total),duration(value("duo")),pairs,value("swap"),value("undo")],21,Ink.GOLD,true,1080)
