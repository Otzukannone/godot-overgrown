extends Camera2D

# Invisible box in the middle of the screen. The camera only moves
# when the player pushes against one of its edges.
@export var box_size := Vector2(480, 228)


var target: Node2D
var world := Rect2()

func setup(new_target: Node2D, new_world: Rect2):
	target = new_target
	world = new_world
	position = target.position
	_keep_inside_world()
	make_current()

func _physics_process(_delta):
	if target == null:
		return
	var half := box_size / 2.0
	var p := target.position
	position.x = clampf(position.x, p.x - half.x, p.x + half.x)
	position.y = clampf(position.y, p.y - half.y, p.y + half.y)
	_keep_inside_world()

func _keep_inside_world():
	var half_view := get_viewport_rect().size / 2.0
	position = position.clamp(world.position + half_view, world.end - half_view)
