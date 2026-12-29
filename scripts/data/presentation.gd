@tool
extends Resource

@export_group("Reading")
@export_range(1.0, 6.0, 0.05) var minimum_seconds := 2.45
@export_range(3.0, 18.0, 0.5) var letters_per_second := 7.5
@export_range(0.05, 0.5, 0.01) var fade := 0.32
@export_range(2.0, 8.0, 0.05) var tip_seconds := 3.65
@export var tips: Dictionary[String, String] = {}

@export_group("Transitions")
@export_range(0.05, 1.0, 0.01) var opening := 0.66
@export_range(0.05, 1.0, 0.01) var menu := 0.46
@export_range(0.05, 1.0, 0.01) var page := 0.37
@export_range(0.05, 1.0, 0.01) var swap := 0.48
@export_range(0.05, 1.0, 0.01) var travel := 0.72
@export_range(0.05, 1.0, 0.01) var seam := 0.44
@export_range(0.1, 2.0, 0.05) var skyline := 1.15
@export_range(0.08, 0.6, 0.01) var rebound := 0.32

func reading_time(line: String, factor: float) -> float:
	var letters := line.replace(" ","").length()
	var stops := line.count("，")+line.count("。")+line.count("、")
	return maxf(minimum_seconds,0.86+letters/(letters_per_second*(2.15 if Ui.Lang.language==1 else 1.0))+0.18*stops)*factor
