extends RefCounted
## Street-level views. Each parcel continues below the viaduct or into the next block.
enum { PRESS, SHAFT, ORGAN, STATION, CANAL, BRIDGE, SPIRE, ARCADE, MILL, GROVE, PORT, DOME, FOLIO }
# Stable street IDs in data/streets.json, independent of route order.
const STREETS := [
	PRESS,SHAFT,SHAFT,STATION,CANAL,ORGAN,ARCADE,SHAFT,ORGAN,SPIRE,
	ARCADE,ARCADE,PRESS,CANAL,STATION,SPIRE,FOLIO,FOLIO,SPIRE,GROVE,
	FOLIO,CANAL,SHAFT,BRIDGE,BRIDGE,BRIDGE,STATION,MILL,DOME,DOME,
	FOLIO,CANAL,SPIRE,FOLIO,
	PRESS,PRESS,MILL,ORGAN,MILL,PRESS,BRIDGE,ARCADE,BRIDGE,STATION,
	ARCADE,STATION,ARCADE,SPIRE,MILL,STATION,BRIDGE,SPIRE,ARCADE,STATION,
	SHAFT,CANAL,ORGAN,CANAL,PORT,PORT,CANAL,FOLIO,BRIDGE,PORT,CANAL,
	STATION,MILL,ORGAN,CANAL,CANAL,ORGAN,SHAFT,ORGAN,SPIRE,PRESS,BRIDGE,
	ORGAN,ORGAN,ARCADE,DOME,MILL,SHAFT,ARCADE,STATION,SPIRE,PRESS,
	ARCADE,BRIDGE,MILL,PRESS,PORT,PRESS,STATION,DOME,ORGAN,BRIDGE,
	MILL,MILL,ORGAN,ARCADE,SPIRE,DOME,STATION,SPIRE,STATION,STATION,FOLIO,PORT
]
# Neighbourhood seen beyond each lot, in Wells.NAMES order.
const DISTRICTS := [PRESS,STATION,ORGAN,STATION,ORGAN,DOME,SPIRE,ARCADE,CANAL,
	FOLIO,SPIRE,GROVE,CANAL,PORT,BRIDGE,MILL,DOME,FOLIO]

var mesh: RefCounted
var wall: Color
var lit: Color
var shade: Color
var edge: Color
var rng := RandomNumberGenerator.new()

# A small crop of the local building for the district index.
func thumbnail(district: int, tint: Color) -> RefCounted:
	var sheet := preload("res://scripts/art/skyline_mesh.gd").new()
	mesh = sheet
	rng.seed = district+97
	wall = tint.darkened(0.34)
	lit = tint
	shade = tint.lerp(PrintArt.DARK,0.67)
	edge = tint.lerp(PrintArt.PAPER,0.6)
	lot(DISTRICTS[district],0,126)
	for i in sheet.points.size():
		var p := sheet.points[i]
		sheet.points[i] = Vector2(p.x*0.15,clampf((p.y-72)*0.14,0,45))
	return sheet

func street(g, ink: Color, sky: Color, record: int, well: bool) -> void:
	mesh = g
	var district := floori(float(Main.Chapters.data[record].rank)/6.0)
	var site: int = SHAFT if well else STREETS[record]
	var neighbour: int = DISTRICTS[district]
	if neighbour==site or neighbour in [PORT,CANAL]:
		neighbour = [ARCADE,BRIDGE,DOME,ARCADE,STATION,ORGAN,ARCADE,SPIRE,SPIRE,
			GROVE,FOLIO,FOLIO,BRIDGE,BRIDGE,MILL,PRESS,SPIRE,DOME][district]
	rng.seed = 541+record*97+int(well)*71
	wall = sky.lerp(ink,0.16)
	lit = sky.lerp(ink,0.32).lerp(Color("f7e8cb"),0.07)
	shade = sky.lerp(ink,0.046)
	edge = ink.lerp(Color("ffedcf"),0.3).lerp(sky,0.51)
	# Two street fronts frame the gap to the far ridge. Leave the clock visible.
	var west := rng.randi_range(162,310)
	var east := rng.randi_range(1010,1160)
	var right := record%3==2
	if site==SHAFT:
		lot(neighbour,east-110,287)
		for x in [west-90,east+64]:
			var side := 1 if x<640 else -1
			mesh.draw_rect(Rect2(x-27,-88,54,340),shade)
			PrintArt.face(mesh,[x,-70,x+side*302,-70,x,201],wall)
			PrintArt.face(mesh,[x,201,x+side*302,-70,x+side*108,136],lit)
			for k in 2:
				mesh.draw_rect(Rect2(x+side*(74+16*k),-88,4,944),wall)
			pier(x,rng.randi_range(66,150),90)
			for i in 6:
				var y := i*85+110
				mesh.draw_line(Vector2(x-60,y),Vector2(x+60,y+51),wall,9)
				mesh.draw_rect(Rect2(x-62,y+51,124,9),shade)
	else:
		lot(neighbour,west if right else east,rng.randi_range(242,302))
		lot(site,east if right else west,rng.randi_range(133,207))
	if site in [CANAL,PORT]:
		mesh.draw_rect(Rect2(-152,382,1584,458),shade)
		for i in 42:
			var x := rng.randi_range(-150,1310)
			var y := rng.randi_range(384,538)
			PrintArt.face(mesh,[x,y,x+116,y,x+23,y+3],wall if i%4 else lit)
	else:
		for i in 18:
			var x := -152+i*88
			var y := rng.randi_range(354,453)
			var width := rng.randi_range(50,86)
			pier(x+44,y,width)
			if i%4==district%4:
				mesh.draw_rect(Rect2(x+33,y-69,4,60),shade)
				PrintArt.face(mesh,[x+37,y-69,x+68,y-60,x+37,y-53],lit)

func pier(x: float,y: float,w: float) -> void:
	var a := x-w*0.5
	var b := x+w*0.5
	var fold := x+w*0.18
	mesh.draw_rect(Rect2(a,y,w,849-y),wall)
	mesh.draw_rect(Rect2(fold,y,b-fold,849-y),shade)
	PrintArt.face(mesh,[a,y,fold,y,fold,y+115],lit)
	PrintArt.face(mesh,[a,y,fold,y-w*0.35,b,y],shade)
	PrintArt.face(mesh,[a,y,fold,y-w*0.35,fold,y],lit)
	for j in 3:
		mesh.draw_rect(Rect2(a+6,y+14+j*16,w*0.36,4),shade if j!=1 else lit)

func lot(kind: int,x: float,y: float) -> void:
	match kind:
		PRESS:
			for j in 3:
				var a := x-115+j*63
				var h := y+(2-j)*44
				PrintArt.face(mesh,[a-32,474,a-15,h,a+15,h,a+31,474],wall)
				PrintArt.face(mesh,[a-15,h,a+4,h,a-17,460],lit)
				for k in 2:
					mesh.draw_rect(Rect2(a-16,h+14+k*22,33,8),edge)
			for j in 5:
				var a := x-201+j*80
				mesh.draw_rect(Rect2(a,y+157,80,390),shade)
				PrintArt.face(mesh,[a,y+157,a+80,y+91,a+80,y+157],wall)
				PrintArt.face(mesh,[a,y+157,a+80,y+91,a+62,y+129],lit)
				for k in 3:
					mesh.draw_rect(Rect2(a+9+k*22,y+165,14,43),wall)
					mesh.draw_rect(Rect2(a+9+k*22,y+165,14,9),lit)
		ORGAN, DOME:
			for j in 11:
				var u := (j-5)/5.0
				var foot := x+u*106
				var a := x+u*(194 if kind==ORGAN else 158)
				var h := y+u*u*113 if kind==ORGAN else y+123-sqrt(1-u*u)*123
				PrintArt.face(mesh,[foot-16,497,a-20,h+13,a,h,foot,497],lit)
				PrintArt.face(mesh,[foot,497,a,h,a+20,h+13,foot+16,497],wall)
				mesh.draw_line(Vector2(a,h+20),Vector2(foot,497),shade,5)
			if kind==DOME:
				for j in 3:
					mesh.draw_rect(Rect2(x-211,y+128+j*13,422,8),shade)
				pier(x,y+139,117)
		SPIRE:
			for j in 3:
				var a := x-125+j*125
				var h := y+absi(j-1)*113
				PrintArt.face(mesh,[a-86,520,a+22,h,a+81,520],wall)
				PrintArt.face(mesh,[a-86,520,a+22,h,a-18,520],lit)
				PrintArt.face(mesh,[a-18,520,a+22,h,a+24,520],shade)
				mesh.draw_line(Vector2(a+22,h),Vector2(a+22,h-41),lit,3)
			mesh.draw_rect(Rect2(x-162,y+159,337,13),shade)
		STATION, BRIDGE:
			for side in [-1,1]:
				var a: float = x+side*138
				pier(a,y+19,42)
				for j in 6:
					var end := Vector2(a-side*(j+1)*23,y+164)
					mesh.draw_line(Vector2(a,y+j*12),end,lit,2)
				if kind==STATION:
					PrintArt.face(mesh,[a,y+30,x,y+108,x,y+126,a,y+58],wall)
					for j in 4:
						mesh.draw_rect(Rect2(a-side*(j+1)*29,y+139,19,25),shade)
			mesh.draw_rect(Rect2(x-228,y+164,456,17),wall)
			mesh.draw_rect(Rect2(x-228,y+164,456,4),lit)
		ARCADE:
			for j in 5:
				var a := x-176+j*88
				var h := y+absf(j-2)*24
				pier(a,h,74)
				mesh.draw_rect(Rect2(a-25,h+37,31,251),shade)
				for k in 5:
					mesh.draw_rect(Rect2(a-25,h+49+k*35,31,4),lit)
				PrintArt.face(mesh,[a-44,h+36,a+44,h+36,a+8,h+67],wall)
		CANAL, PORT:
			for j in 3:
				var a := x-182+j*104
				var mast := 85.0+27*j+0.24*(192-y)
				var h := 353.0
				PrintArt.face(mesh,[a,h,a+107,h,a+76,h+31,a+24,h+31],shade)
				mesh.draw_line(Vector2(a+58,h),Vector2(a+58,h-mast),lit,3)
				PrintArt.face(mesh,[a,h-7,a+55,h-mast+2,a+51,h-19],lit)
				PrintArt.face(mesh,[a+61,h-81,a+96,h-9,a+61,h-9],wall)
			if kind==PORT:
				pier(x+162,y+36,51)
				PrintArt.face(mesh,[x+117,y+36,x+162,y-19,x+206,y+36],wall)
				mesh.draw_rect(Rect2(x+140,y+44,44,17),edge)
				for j in 3:
					mesh.draw_rect(Rect2(x+137,y+76+j*38,50,10),shade)
			else:
				for j in 4: pier(x+115+j*29,y+63+j*17,23)
		MILL:
			for side in [-1,1]: pier(x+side*113,y+86,76)
			var center := Vector2(x,y+110)
			mesh.draw_rect(Rect2(x-98,y+110,196,442),shade)
			mesh.draw_circle(center,126,shade)
			mesh.draw_circle(center,116,lit)
			mesh.draw_circle(center,108,shade)
			for j in 12:
				var arm := Vector2.from_angle(j*TAU/12)
				mesh.draw_colored_polygon([center,center+arm*106,center+arm.rotated(0.37)*88],wall)
			mesh.draw_circle(center,29,lit)
			pier(x,y+151,62)
		GROVE, FOLIO:
			for j in 7:
				var a := x-183+j*60
				var h := y+rng.randi_range(0,113)
				if kind==GROVE:
					mesh.draw_rect(Rect2(a,h,8,527),shade)
					for k in 4:
						var b := h+42*k
						var w := 64 if k%2 else -64
						PrintArt.face(mesh,[a,b+62,a+w,b-32,a+w*0.71,b+36],lit)
						PrintArt.face(mesh,[a,b+62,a+w*0.71,b+36,a+w*0.38,b+64],wall)
				else:
					PrintArt.face(mesh,[a-48,550,a+52,h,a+90,h+54,a+18,550],wall)
					PrintArt.face(mesh,[a-48,550,a+52,h,a-12,550],lit)
					mesh.draw_line(Vector2(a+52,h),Vector2(a+90,h+54),edge,2)

# Lower the near bank so the water stays visible through the railway trestles.
static func wharf(g, ink: Color, port: bool) -> void:
	var dark := PrintArt.DARK.darkened(0.36)
	var rim := PrintArt.DARK.lerp(ink,0.21)
	for i in 8:
		var x := i*246-332
		var y := 535+38*(i%3)
		g.draw_rect(Rect2(x,y,246,320),dark)
		g.draw_rect(Rect2(x,y,246,5),rim)
		for j in 3:
			var a := x+18+j*78
			g.draw_rect(Rect2(a,y-32,17,184),dark)
			g.draw_rect(Rect2(a,y-32,5,112),rim)
			g.draw_line(Vector2(a,y+87),Vector2(a+66,y+8),rim,4)
		if port and i%2==0:
			var mast := Vector2(x+73,y-207)
			g.draw_line(Vector2(x+73,y),mast,dark,17)
			g.draw_line(mast,Vector2(x+198,y-136),rim,5)
			g.draw_line(Vector2(x+18,y-136),Vector2(x+211,y-136),dark,12)
			g.draw_rect(Rect2(x+193,y-136,3,82),dark)
			g.draw_rect(Rect2(x+174,y-58,43,34),dark)
			PrintArt.face(g,[x+174,y-58,x+217,y-58,x+174,y-26],rim)

static func cut_banks(g, ink: Color, site: int) -> void:
	var dark := PrintArt.DARK.darkened(0.34)
	var face := PrintArt.DARK.lerp(ink,0.13)
	for i in 12:
		var x := i*164-332
		var y := 481+posmod(i*73,134)
		if site==SHAFT and i%3==0:
			g.draw_rect(Rect2(x,217,28,690),dark)
			g.draw_rect(Rect2(x,217,6,690),face)
			for j in 5:
				g.draw_rect(Rect2(x-7,217+j*102,42,13),dark)
		elif site==GROVE:
			g.draw_rect(Rect2(x,y-140,9,536),dark)
			for j in 4:
				var w := -72 if j%2 else 72
				var h := y-164+j*41
				PrintArt.face(g,[x,h+63,x+w,h,x+w*0.61,h+62],face)
				PrintArt.face(g,[x,h+63,x+w*0.61,h+62,x+w*0.23,h+80],dark)
		PrintArt.face(g,[x-71,924,x+31,y,x+164,y+79,x+164,924],dark)
		PrintArt.face(g,[x-71,924,x+31,y,x+43,924],face)
		g.draw_line(Vector2(x+31,y),Vector2(x+164,y+79),face,3)
