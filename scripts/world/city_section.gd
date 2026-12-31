@tool
class_name CitySection
extends Node3D

var runtime: Main
var definition := {}
var has_cinder := false

@export var upper_limit := 10.8
@export var length := 26.0
@export var cast := PackedInt32Array([0])
@export_multiline var hint := ""
## 首次到达的字幕与图鉴手记共用。留空时沿用章节文本。
@export_multiline var narration := ""
@export var landmark := ""
var pieces: Array[CityPiece] = []
var zones: Array[CityPiece] = []
var paint_layers := [[],[],[]]
var circuits := {}
var buses := {}
var anchors: Array[CityPiece] = []
var barriers: Array[CityPiece] = []
var by_kind := {}
var landings: Array[CityPiece] = []
var mistakes := 0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	index_pieces()

func unload() -> void:
	for item in pieces: item.free()
	pieces.clear()
	zones.clear()
	landings.clear()
	buses.clear()
	anchors.clear()
	barriers.clear()
	by_kind.clear()
	circuits.clear()
	paint_layers = [[],[],[]]
	has_cinder = false

func index_pieces() -> void:
	for child in get_children():
		if child is CityPiece:
			pieces.append(child)
			if child.kind in ["rope","knot","swing"]: anchors.append(child)
			if child.kind in ["wall","door"]: barriers.append(child)
			if child.kind in ["thin","floor"]: landings.append(child)
			if not by_kind.has(child.kind): by_kind[child.kind] = []
			by_kind[child.kind].append(child)
			if child.circuit:
				if not buses.has(child.circuit): buses[child.circuit] = []
				buses[child.circuit].append(child)
			if child.kind=="cinder": has_cinder = true
			if child.kind in CityPiece.Catalog.ZONES:
				zones.append(child)
			var layer := CityPiece.Catalog.layer(child.kind)
			paint_layers[layer].append(child)

	# Fixed decks share their lip. Moving and switchable edges need their own caps.
	for deck: CityPiece in paint_layers[0]:
		if deck.kind!="floor":
			continue
		for other: CityPiece in paint_layers[0]:
			if other==deck or other.kind!="floor" or absf(deck.position.y-other.position.y)>0.01:
				continue
			if absf(deck.position.x+deck.width-other.position.x)<0.02:
				deck.joined_right = true
				other.joined_left = true

	# A shared lock stays neutral. Its individual badges carry each required dye.
	var roles := {}
	for source in pieces:
		if not source.circuit or source.role()<0 or source.kind=="wall":
			continue
		var id := source.role()
		roles[source.circuit] = id if roles.get(source.circuit,id)==id else -1
	for target in pieces:
		if target.kind in ["door","lift","mover","fold"]:
			target.circuit_role = roles.get(target.circuit,-1)

func reset() -> void:
	circuits.clear()
	for piece in pieces:
		piece.timer = 0
		piece.exposure.clear()
		piece.lit = false
		piece.sparked = -1.0
		piece.occupants = 0
		piece.progress = 0
		piece.position = piece.base
		if piece.kind=="mover":
			piece.reset_physics_interpolation()
		piece.set_solid(piece.kind not in ["trace","lift","cinder"])

func open_return_path() -> void:
	# Arrival from the far side proves the route was cleared, including old saves.
	# Keep return bridges available even when their switch is on the far bank.
	for piece in pieces:
		if piece.kind in ["door","wall","lift","fold","trace","cinder"] and piece.circuit:
			circuits[piece.circuit] = true
			piece.lit = true
			if piece.kind!="fold":
				piece.set_solid(piece.kind in ["lift","trace","cinder"])

func opened(id: String) -> bool:
	return circuits.get(id,false)

func seal(id: String, silent := false) -> void:
	if id.is_empty() or opened(id):
		return
	circuits[id] = true
	if not silent:
		Sfx.play("bridge_on", -3)
	for piece: CityPiece in buses.get(id,[]):
		if piece.kind in ["door","wall"]:
			piece.set_solid(false)
		if piece.kind == "lift" or (silent and piece.kind in ["trace","cinder"]):
			piece.set_solid(true)
		piece.lit = true
		if silent:
			continue
		piece.sparked = runtime.city_time if runtime else 0.0
		if piece.kind in ["door","wall"]:
			if runtime: runtime.sound.play("latch",piece.midpoint().x,-12)

func resolve_circuits(power: Dictionary, pairs: Dictionary, returning: bool, pulses: Dictionary) -> void:
	for id in pulses: seal(id)
	if not returning:
		for id in power:
			if opened(id)==power[id]: continue
			if power[id]:
				seal(id)
				continue
			circuits.erase(id)
			for device: CityPiece in buses.get(id,[]):
				device.lit = false
				if device.kind=="lift": device.set_solid(false)
				if device.kind in ["door","wall"]: device.set_solid(true)
			Sfx.play("bridge_off",-5)
	for id in pairs:
		if pairs[id]: seal(id)

func next_instruction(x: float) -> String:
	if mistakes>0 and landmark=="擦除带" and x>position.x+14:
		return "等两块桥面一起亮起，先短跳，再二段跳上岸"
	for gate in pieces:
		if gate.kind not in ["door","fold"] or gate.lit or not gate.circuit or absf(x-gate.global_position.x)>3.2:
			continue
		for source in pieces:
			if source.circuit!=gate.circuit or source.lit or source.occupants:
				continue
			match source.kind:
				"chime": return "漏了一枚悬铃   ·   向左找" if source.global_position.x<x else "前方还有一枚悬铃"
				"relay": return "让同伴留在供电板上，再换人过门"
				"scale": return "秤台要同时站上 %d 名同伴"%maxi(2,source.order)
				"keys":
					if source.order==(runtime.devices.sequence.get(gate.circuit,0) if runtime else 0)+1:
						return "回头踩响第 %d 枚琴砖"%source.order
				"ghost": return "让紫隐没，经过菱形暗记"
				"pigment": return "门上的同伴要先落到同色纸片上"
				"stamp": return "让标出的同伴站在队友头顶，叠着过印台"
				"gravity": return "换蓝沿天花板碰亮顶面触点"
				"pad":
					if source.order>0:
						return "先留一人踩住踏板，再换同伴去下一块"
	for item in pieces:
		if item.instruction and (not item.circuit or not opened(item.circuit)) and x <= item.global_position.x + item.width + 0.2:
			return item.instruction
	return hint
