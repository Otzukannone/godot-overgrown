extends Node2D

enum State { EMPTY, GROWING, READY }

@export var grow_time := 8.0
var state := State.EMPTY

# level.gd sets this before adding the plot: the node that holds the standing crops.
var crop_parent: Node
var crop: Node2D
var crop_art: ColorRect

func _ready():
	add_to_group("plots")
	$Timer.one_shot = true
	$Timer.timeout.connect(_on_grown)
	_make_crop()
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
			_show_crop(Vector2(28, 36), Color(0.9, 0.15, 0.15))

# The crop's origin is its base; the art is drawn upward from it.
func _show_crop(crop_size: Vector2, crop_color: Color):
	crop.visible = true
	crop_art.size = crop_size
	crop_art.position = Vector2(-crop_size.x / 2.0, -crop_size.y)
	crop_art.color = crop_color
