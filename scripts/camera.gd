extends Camera2D

const PAN_TIME := 0.7   # seconds to look up at the sky, or back down

# Invisible box in the middle of the screen. The camera only moves
# when the player pushes against one of its edges.
@export var box_size := Vector2(480, 228)


var target: Node2D
var world := Rect2()
var pan := 0.0          # 0 = normal view, 1 = looking up at the sky
var pan_goal := 0.0

# Dialogues look up at the backdrop; level.gd calls this.
func look_up(on: bool):
	pan_goal = 1.0 if on else 0.0

func setup(new_target: Node2D, new_world: Rect2):
	target = new_target
	world = new_world
	position = target.position
	_keep_inside_world()
	make_current()

func _physics_process(delta):
	if target == null:
		return
	var half := box_size / 2.0
	var p := target.position
	position.x = clampf(position.x, p.x - half.x, p.x + half.x)
	position.y = clampf(position.y, p.y - half.y, p.y + half.y)
	_keep_inside_world()
	# the pan only moves the view (offset); the player box above keeps working underneath
	pan = move_toward(pan, pan_goal, delta / PAN_TIME)
	var top_y := world.position.y - Game.PAN_EXTRA + get_viewport_rect().size.y / 2.0
	offset.y = (top_y - position.y) * smoothstep(0.0, 1.0, pan)

func _keep_inside_world():
	var half_view := get_viewport_rect().size / 2.0
	position = position.clamp(world.position + half_view, world.end - half_view)
