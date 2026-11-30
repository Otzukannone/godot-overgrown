extends Area2D

enum State { EMPTY, GROWING, READY }

@export var grow_time := 8.0
var state := State.EMPTY

func _ready():
	add_to_group("plots")
	$Timer.one_shot = true
	$Timer.timeout.connect(_on_grown)
	_refresh()

func plant() -> bool:
	if state != State.EMPTY:
		return false
	state = State.GROWING
	$Timer.start(grow_time)
	_refresh()
	return true

func harvest() -> bool:
	if state != State.READY:
		return false
	state = State.EMPTY
	_refresh()
	return true

func _on_grown():
	state = State.READY
	_refresh()

func _refresh():
	match state:
		State.EMPTY:
			$Body.color = Color(0.45, 0.28, 0.12)
		State.GROWING:
			$Body.color = Color(0.55, 0.8, 0.2)
		State.READY:
			$Body.color = Color(0.9, 0.15, 0.15)
