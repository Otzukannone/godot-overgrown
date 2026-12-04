extends Node2D

enum State { EMPTY, GROWING, READY }

@export var grow_time := 8.0     # seconds a tomato needs at normal speed
var state := State.EMPTY
var crop_id := "tomato"
var age := 0.0
var need := 8.0

# level.gd sets these before adding the plot.
var crop_parent: Node            # holds the standing crops
var level: Node                  # asked for grow_mul() every frame

var rim_color := Color(0.51, 0.31, 0.16)   # path around the plot
var body_color := Color(0.23, 0.05, 0.0)    # the plow itself

var crop: Node2D
var crop_art: ColorRect

func _ready():
	add_to_group("plots")
	$Soil.color = rim_color
	$Body.color = body_color
	_make_crop()
	_refresh()

func _process(delta):
	if state != State.GROWING:
		return
	var mul := 1.0
	if level and level.has_method("grow_mul"):
		mul = level.grow_mul()
	age += delta * mul
	if age >= need:
		state = State.READY
		_refresh()

func plant(id: String) -> bool:
	if state != State.EMPTY:
		return false
	crop_id = id
	age = 0.0
	need = grow_time * float(Game.CROPS[id].grow)
	state = State.GROWING
	_refresh()
	return true

func is_ready() -> bool:
	return state == State.READY

# Returns the crop id, or "" if nothing is ripe.
func harvest() -> String:
	if state != State.READY:
		return ""
	state = State.EMPTY
	_refresh()
	return crop_id

# Pulls up an unripe crop to make room.
func chop() -> bool:
	if state != State.GROWING:
		return false
	state = State.EMPTY
	_refresh()
	return true

# The crop stands upright, so it lives outside the squashed field plane.
func _make_crop():
	if crop_parent == null:
		crop_parent = get_tree().current_scene
	crop = Node2D.new()
	crop_art = ColorRect.new()
	crop_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop.add_child(crop_art)
	crop.position = global_position
	crop_parent.add_child(crop)

func _refresh():
	match state:
		State.EMPTY:
			crop.visible = false
		State.GROWING:
			_show_crop(Vector2(16, 20), Color(0.55, 0.8, 0.2))
		State.READY:
			_show_crop(Game.CROPS[crop_id].art_size, Game.CROPS[crop_id].color)

# The crop's origin is its base; the art is drawn upward from it.
func _show_crop(crop_size: Vector2, crop_color: Color):
	crop.visible = true
	crop_art.size = crop_size
	crop_art.position = Vector2(-crop_size.x / 2.0, -crop_size.y)
	crop_art.color = crop_color
