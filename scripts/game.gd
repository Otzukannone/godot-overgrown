extends Node

const LEVELS := [
	{"time": 45.0, "target": 60, "grow": 8.0, "cols": 3, "rows": 3},
	{"time": 60.0, "target": 100, "grow": 10.0, "cols": 4, "rows": 6},
	{"time": 60.0, "target": 140, "grow": 12.0, "cols": 6, "rows": 12},
	{"time": 75.0, "target": 180, "grow": 14.0, "cols": 12, "rows": 40},
]

var current_level := 0
var stars := {}

func _ready():
	load_game()

func stars_for(coins: int, target: int) -> int:
	if coins >= target * 1.5:
		return 3
	if coins >= target * 1.25:
		return 2
	if coins >= target:
		return 1
	return 0

func save_game():
	var f = FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(stars))

func load_game():
	if not FileAccess.file_exists("user://save.json"):
		return
	var text = FileAccess.open("user://save.json", FileAccess.READ).get_as_text()
	var data = JSON.parse_string(text)
	if data is Dictionary:
		stars = data
