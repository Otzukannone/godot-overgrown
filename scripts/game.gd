extends Node

const SLOT_COUNT := 3
const START_MONEY := 30
const OPTIONS_PATH := "user://options.json"

const LEVELS := [
	{"name": "Dry Land", "time": 45.0, "target": 60, "grow": 8.0, "cols": 3, "rows": 3},
	{"name": "First Clouds", "time": 60.0, "target": 100, "grow": 10.0, "cols": 4, "rows": 6},
	{"name": "Monsoon Madness", "time": 60.0, "target": 140, "grow": 12.0, "cols": 6, "rows": 12},
	{"name": "The Great Drought", "time": 75.0, "target": 180, "grow": 14.0, "cols": 12, "rows": 40},
]

var current_level := 0
var current_slot := -1   # -1 = no save slot (running a level directly with F6)
var money := 0
var stars := {}          # {"0": 3, "1": 1}  level index (as text) -> stars
var options := {"fullscreen": false, "flash": true}

func _ready():
	load_options()
	apply_options()

func stars_for(coins: int, target: int) -> int:
	if coins >= target * 1.5:
		return 3
	if coins >= target * 1.25:
		return 2
	if coins >= target:
		return 1
	return 0

# ---------- save slots ----------
func slot_path(n: int) -> String:
	return "user://save_slot_%d.json" % n

# Returns the saved data of a slot, or an empty Dictionary if the slot is empty.
func read_slot(n: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(n)):
		return {}
	var f := FileAccess.open(slot_path(n), FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		return data
	return {}

func has_slot(n: int) -> bool:
	return not read_slot(n).is_empty()

func any_save() -> bool:
	for n in SLOT_COUNT:
		if has_slot(n):
			return true
	return false

func new_game(n: int):
	current_slot = n
	money = START_MONEY
	stars = {}
	save_game()

func load_slot(n: int) -> bool:
	var d := read_slot(n)
	if d.is_empty():
		return false
	current_slot = n
	money = int(d.get("money", 0))
	var s = d.get("stars", {})
	stars = s if s is Dictionary else {}
	return true

func delete_slot(n: int):
	if FileAccess.file_exists(slot_path(n)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n)))
	if current_slot == n:
		current_slot = -1

func save_game():
	if current_slot < 0:
		return
	var f := FileAccess.open(slot_path(current_slot), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"money": money, "stars": stars}))

# helpers for the slot cards
func cleared_levels(d: Dictionary) -> int:
	var count := 0
	for v in d.get("stars", {}).values():
		if int(v) > 0:
			count += 1
	return count

func total_stars(d: Dictionary) -> int:
	var total := 0
	for v in d.get("stars", {}).values():
		total += int(v)
	return total

# ---------- levels ----------
func unlocked(i: int) -> bool:
	return i == 0 or int(stars.get(str(i - 1), 0)) > 0

func first_open_level() -> int:
	var s := 0
	while s < LEVELS.size() - 1 and int(stars.get(str(s), 0)) > 0:
		s += 1
	return s

# ---------- options ----------
func load_options():
	if not FileAccess.file_exists(OPTIONS_PATH):
		return
	var f := FileAccess.open(OPTIONS_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for k in data:
			options[k] = data[k]

func save_options():
	var f := FileAccess.open(OPTIONS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(options))

func apply_options():
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if options.get("fullscreen", false) \
		else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
