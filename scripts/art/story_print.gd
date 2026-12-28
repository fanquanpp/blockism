extends RefCounted
## Small two-ink illustrations. Only story UI uses this plate, never the level renderer.
const PAPER := Color("f6edda")
const BLACK := Color("1e222c")
const OCHRE := Color("e4ae43")
const VERMILION := Color("ce3927")
const COBALT := Color("275d78")
const STOCK = preload("res://assets/ink/stock.png")
enum { ROOF, LETTER, SEED, SHOOT, BLOOM, SEA, MILL, FOLD, TICKET, TRACE, FIBRES, CITY, RING, LAYERS }
const STAGES := [ROOF,LETTER,BLOOM,SEA,MILL,FOLD,TICKET,TRACE,FIBRES,RING]
const STORY := {"A1":SEED,"A2":SEED,"A3":SHOOT,"A4":BLOOM,"B1":SEA,"B2":SEA,"B3":SEA,"B4":SEA,"C1":MILL,"C2":FOLD,"C3":TICKET,"U1":TRACE,"U2":LETTER,"U3":TRACE}

static func motif(stage: int, text: String) -> int:
	if STORY.has(text.left(2)):
		return STORY[text.left(2)]
	if "屋顶" in text or "旗" in text: return ROOF
	if "花" in text: return BLOOM
	if "种" in text or "埋" in text: return SEED
	if "水痕" in text or "船" in text or "海" in text: return SEA
	if "票" in text or "章" in text or "运单" in text: return TICKET
	if "印痕" in text or "印记" in text or "没有字" in text: return TRACE
	if "水印" in text or "厂" in text or "运纸线" in text: return MILL
	if "反面" in text or "折回" in text or "方向" in text: return FOLD
	if "纤维" in text or "记忆" in text or "思念" in text: return FIBRES
	if "街道" in text or "城市" in text or "房屋" in text: return CITY
	if "原纸" in text or "深层" in text: return LAYERS
	if "纸" in text or "页" in text: return LETTER
	return STAGES[stage]

static func grain(g, r: Rect2, weight := 0.14) -> void:
	# Keep the fibre scale constant across the small strip and the enlarged book.
	var y := 0.0
	while y<r.size.y:
		var x := 0.0
		while x<r.size.x:
			var span := Vector2(minf(256,r.size.x-x),minf(256,r.size.y-y))
			g.draw_texture_rect_region(STOCK,Rect2(r.position+Vector2(x,y),span),Rect2(Vector2.ZERO,span),Color(Color.WHITE,weight))
			x+=256
		y+=256

static func sheet(g, r: Rect2, ink: Color, corner: float) -> void:
	var w := r.size.x
	var h := r.size.y
	var c := corner
	g.draw_set_transform(r.position,0)
	PrintArt.face(g,[3,7,w+6,7,w+6,h-c+6,w-c+6,h+6,3,h+6],Color("080a1080"))
	PrintArt.face(g,[-3,6,w-7,-3,w-3,h-c,w-c,h+4,0,h+3],ink.darkened(0.18))
	PrintArt.face(g,[0,0,w,0,w,h-c,w-c,h,0,h],PAPER)
	PrintArt.face(g,[0,0,w*0.31,0,w*0.15,h,0,h],Color("d5c6a942"))
	PrintArt.face(g,[w*0.68,0,w*0.7,0,w*0.55,h,w*0.45,h],Color("ffffff33"))
	grain(g,Rect2(0,0,w,h-c),0.115)
	grain(g,Rect2(0,h-c,w-c,c),0.115)
	PrintArt.face(g,[w-c-4,h-c-3,w,h-c,w-c,h],Color("938775"))
	PrintArt.face(g,[w-c,h-c,w,h-c,w-c,h],Color("cfbea2"))
	g.draw_line(Vector2(0,0),Vector2(w,0),Color("fff7e5"),1)
	g.draw_set_transform(Vector2.ZERO,0)

static func line(g, a: Vector2, b: Vector2, color := BLACK, width := 1.5) -> void:
	g.draw_line(a,b,color,width,true)

static func plate(g, r: Rect2, kind: int, variation := 0) -> void:
	# Master engraving coordinates are 160 by 100. Reserve a narrow paper margin.
	g.draw_set_transform(r.position,0,r.size/Vector2(160,100))
	var cold := kind in [SEA,TRACE,FIBRES,LAYERS,FOLD]
	var accent := COBALT if cold else VERMILION
	g.draw_rect(Rect2(0,0,160,100),Color("d9ddcf") if cold else Color("ebdcb9"))
	for i in 6:
		line(g,Vector2(12+i*24,0),Vector2(12+i*24,100),Color(BLACK,0.1),0.65)
	for i in 4:
		line(g,Vector2(0,12+i*24),Vector2(160,12+i*24),Color(BLACK,0.1),0.65)
	match kind:
		ROOF,CITY,MILL:
			g.draw_circle(Vector2(108,39),31,accent,true,-1,true)
			for i in 5:
				line(g,Vector2(78,42+i*4),Vector2(138,42+i*4),PAPER,1)
			for j in 8:
				var x := j*19
				var y := 49+posmod(j*23+variation,28)
				g.draw_rect(Rect2(x,y,15,100-y),BLACK)
				g.draw_rect(Rect2(x+11,y,4,100-y),COBALT)
				for i in 3: g.draw_rect(Rect2(x+2,y+4+i*5,6,1.5),PAPER)
			if kind==MILL:
				g.draw_rect(Rect2(33,16,11,54),BLACK)
				g.draw_rect(Rect2(50,29,7,50),BLACK)
				for i in 3:
					var x := 24+i*36
					PrintArt.face(g,[x,66,x+36,46,x+36,85,x,85],PAPER)
					line(g,Vector2(x,66),Vector2(x+36,46))
				for i in 4:
					g.draw_circle(Vector2(40+24*i,78),9,BLACK)
					g.draw_circle(Vector2(40+24*i,78),5,OCHRE)
			else:
				PrintArt.face(g,[0,82,160,39,160,52,0,98],PAPER)
				PrintArt.face(g,[0,88,160,45,160,52,0,98],accent)
				line(g,Vector2(0,82),Vector2(160,39),BLACK,2)
				if kind==ROOF:
					line(g,Vector2(57,14),Vector2(57,66),BLACK,2.6)
					PrintArt.face(g,[58,14,88,19,58,32],VERMILION)
					PrintArt.face(g,[58,14,68,23,58,32],VERMILION.darkened(0.25))
					g.draw_rect(Rect2(26,58,13,13),VERMILION)
					g.draw_rect(Rect2(29,60,2,6),PAPER)
			line(g,Vector2(0,53),Vector2(160,12),BLACK,1)
		SEED,SHOOT,BLOOM:
			g.draw_circle(Vector2(94,41),35,OCHRE,true,-1,true)
			PrintArt.face(g,[0,75,160,62,160,100,0,100],BLACK)
			PrintArt.face(g,[0,83,102,68,52,100,0,100],Color("784736"))
			for i in 7:
				line(g,Vector2(88+i*8,83),Vector2(102+i*8,76),Color(PAPER,0.58),1)
			g.draw_circle(Vector2(71,80),5,PAPER)
			if kind==SEED:
				for i in 5:
					var x := 35+i*16
					line(g,Vector2(x,17+i%2*18),Vector2(x-10,40+i%2*18),COBALT,2.1)
				g.draw_circle(Vector2(72,54),4,COBALT)
			else:
				line(g,Vector2(71,78),Vector2(81,30),BLACK,2.5)
				PrintArt.face(g,[75,60,35,36,61,39],COBALT)
				PrintArt.face(g,[75,60,35,36,55,56],BLACK)
				PrintArt.face(g,[76,55,125,32,98,57],COBALT)
				PrintArt.face(g,[76,55,125,32,93,41],BLACK)
				if kind==BLOOM:
					var hub := Vector2(81,28)
					for i in 6:
						var d := Vector2.from_angle(i*TAU/6)
						var edge := hub+d*22
						var b := hub+d*13+d.orthogonal()*7
						g.draw_colored_polygon(PackedVector2Array([hub,edge,b]),VERMILION)
						g.draw_colored_polygon(PackedVector2Array([hub,edge,hub+d*13-d.orthogonal()*7]),Color("942b24"))
					g.draw_circle(hub,5,PAPER)
		SEA:
			g.draw_circle(Vector2(116,42),25,VERMILION,true,-1,true)
			g.draw_rect(Rect2(0,55,160,45),COBALT)
			for i in 8:
				var x := posmod(i*41+variation*9,95)
				line(g,Vector2(x,59+5*i),Vector2(x+52,59+5*i),PAPER,1.25)
			line(g,Vector2(0,54),Vector2(160,54),BLACK,2)
			PrintArt.face(g,[21,53,50,69,85,69,102,53],BLACK)
			PrintArt.face(g,[21,53,50,69,64,53],PAPER)
			PrintArt.face(g,[64,53,85,69,102,53],OCHRE)
			PrintArt.face(g,[39,52,66,14,66,52],PAPER)
			PrintArt.face(g,[68,22,87,49,68,49],BLACK)
			line(g,Vector2(66,10),Vector2(66,53),BLACK,2)
			line(g,Vector2(15,20),Vector2(47,20))
		LETTER,TICKET,TRACE:
			g.draw_circle(Vector2(43,37),29,accent,true,-1,true)
			for i in 5:
				line(g,Vector2(6,60+6*i),Vector2(147,16+6*i),BLACK,1)
			PrintArt.face(g,[26,34,125,14,138,71,39,91],BLACK)
			PrintArt.face(g,[23,30,122,10,135,67,36,87],PAPER)
			if kind==LETTER:
				PrintArt.face(g,[23,30,122,10,82,61],Color("c7b895"))
				PrintArt.face(g,[23,30,122,10,80,53],Color("fff9eb"))
				line(g,Vector2(36,87),Vector2(69,49))
				line(g,Vector2(135,67),Vector2(94,44))
				g.draw_circle(Vector2(81,53),8,VERMILION)
			else:
				for i in 4: line(g,Vector2(40+i*1.5,43+i*7),Vector2(76+i*1.5,36+i*7),BLACK,1.6)
				for i in 6: line(g,Vector2(84+i*2,19+i*10),Vector2(85+i*2,24+i*10),accent,1.5)
				g.draw_arc(Vector2(106,44),17,0.7,TAU+(0.7 if kind==TICKET else -0.2),44,accent,3,true)
				g.draw_arc(Vector2(106,44),12,0.7,5.2,36,accent,1,true)
				if kind==TRACE: line(g,Vector2(74,12),Vector2(117,83),BLACK,2)
		FOLD,LAYERS:
			g.draw_circle(Vector2(112,31),24,VERMILION,true,-1,true)
			if kind==FOLD:
				PrintArt.face(g,[6,78,43,21,76,46,113,36,154,74,100,58,68,88,37,46],BLACK)
				PrintArt.face(g,[43,21,76,46,68,88],PAPER)
				PrintArt.face(g,[76,46,113,36,68,88],COBALT)
				PrintArt.face(g,[68,88,113,36,100,58],OCHRE)
				line(g,Vector2(26,88),Vector2(145,24),VERMILION,2)
			else:
				for i in 4:
					var y := 71-i*13
					PrintArt.face(g,[13,y,84,y-20,147,y,75,y+19],[BLACK,COBALT,OCHRE,PAPER][i])
					line(g,Vector2(13,y),Vector2(75,y+19))
		FIBRES,RING:
			for i in 13:
				var a := Vector2(8,10+6*i)
				var b := Vector2(150,88-i*6)
				line(g,a,b,[VERMILION,COBALT,BLACK][i%3],1.4)
			g.draw_circle(Vector2(80,50),36,PAPER)
			g.draw_arc(Vector2(80,50),29,0,TAU,64,BLACK,10,true)
			if kind==FIBRES:
				for i in 6: g.draw_arc(Vector2(80,50),29,i*TAU/6,(i+1)*TAU/6,18,Geometries.get_def(i).color,8,true)
			else:
				g.draw_circle(Vector2(80,50),12,Color("797c83"))
	# The angled translucent face stays on paper, never on world geometry.
	PrintArt.face(g,[0,0,88,0,33,100,0,100],Color(PAPER,0.105))
	grain(g,Rect2(0,0,160,100),0.15)
	g.draw_set_transform(Vector2.ZERO)
