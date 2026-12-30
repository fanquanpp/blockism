extends RefCounted
## One rail. Tick positions snap to real stops, while a scrubber stays continuous.
static func draw(g:CanvasItem,at:Vector2,width:float,fraction:float,dye:Color,ink:Color,scale:=1.0,stops:=0,dragging:=false) -> void:
	var tip := at+Vector2(width*clampf(fraction,0,1),0)
	var end := at+Vector2(width,0)
	g.draw_line(at,end,Color(ink,0.27),3*scale,true)
	if tip.x>at.x: g.draw_line(at,tip,dye,4*scale,true)
	if scale>=0.9:
		var steps := maxi(1,stops-1) if stops>0 else 4
		var divisions := mini(4,steps)
		for i in range(divisions+1):
			var tick := at.lerp(end,roundf(float(i)*steps/divisions)/steps)
			if absf(tick.x-tip.x)<12*scale: continue
			var half := Vector2(0,(5 if i in [0,divisions] else 3.5)*scale)
			g.draw_line(tick-half,tick+half,Color(ink,0.65),1.6*scale,true)
	var size := scale*(1.22 if dragging else 1.0)
	var w := Vector2(8*size,0)
	var h := Vector2(0,11*size)
	g.draw_colored_polygon([tip-w,tip-h,tip+w,tip+h],ink)
	g.draw_colored_polygon([tip-h*0.76,tip+w*0.76,tip+h*0.76],dye)
