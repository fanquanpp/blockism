extends RefCounted
const Save = preload("res://scripts/journey/progress.gd")
var file: String
var snapshot: String
var ok := false
var elapsed_us := 0

func write() -> void:
	var started := Time.get_ticks_usec()
	var copy := ConfigFile.new()
	ok = copy.parse(snapshot)==OK and Save.new().commit(copy,file)
	elapsed_us = Time.get_ticks_usec()-started
