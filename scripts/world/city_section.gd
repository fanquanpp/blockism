@tool
class_name CitySection
extends Node3D

@export var length := 26.0
@export var cast := PackedInt32Array([0])
@export var hint := ""
@export var landmark := ""
var pieces: Array[CityPiece] = []
var circuits := {}
var mistakes := 0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for child in get_children():
		if child is CityPiece:
			pieces.append(child)

func reset() -> void:
	circuits.clear()
	for piece in pieces:
		piece.timer = 0
		piece.lit = false
		piece.sparked = -1.0
		piece.occupants = 0
		piece.progress = 0
		piece.position = piece.base
		piece.set_solid(piece.kind not in ["trace","lift","cinder"])

func opened(id: String) -> bool:
	return circuits.get(id,false)

func seal(id: String) -> void:
	if id.is_empty() or opened(id):
		return
	circuits[id] = true
	Sfx.play("bridge_on", -3)
	for piece in pieces:
		if piece.circuit == id:
			if piece.kind in ["door","wall"]:
				piece.set_solid(false)
			if piece.kind == "lift":
				piece.set_solid(true)
			piece.lit = true
			piece.sparked = Main.I.city_time
			if piece.kind in ["door","wall"]:
				Main.I.sound.play("latch",piece.midpoint().x,-12)

func next_instruction(x: float) -> String:
	for gate in pieces:
		if gate.kind!="door" or gate.lit or absf(x-gate.global_position.x)>3.2:
			continue
		for source in pieces:
			if source.circuit==gate.circuit and not source.lit and source.kind=="chime":
				return "漏了一枚悬铃   ·   向左找" if source.global_position.x<x else "前方还有一枚悬铃"
	for item in pieces:
		if item.instruction and (not item.circuit or not opened(item.circuit)) and x <= item.global_position.x + item.width + 0.2:
			return item.instruction
	return hint
