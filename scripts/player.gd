extends CharacterBody2D

signal delivered(count)

@export var speed := 220.0
@export var reach := 70.0
var carrying := 0
var bounds := Rect2()  # set by level.gd

func _physics_process(_delta):
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector2(dir.x, dir.y * 0.6) * speed
	move_and_slide()
	if bounds.has_area():
		position = position.clamp(bounds.position, bounds.end)

func _unhandled_input(event):
	if event.is_action_pressed("plant"):
		var plot = _nearest("plots")
		if plot:
			plot.plant()
	elif event.is_action_pressed("interact"):
		if _nearest("bin") and carrying > 0:
			delivered.emit(carrying)
			carrying = 0
		else:
			var plot = _nearest("plots")
			if plot and plot.harvest():
				carrying += 1

# Nearest node of a group within `reach` pixels on screen, or null.
func _nearest(group_name: String):
	var best = null
	var best_dist: float = reach
	for node in get_tree().get_nodes_in_group(group_name):
		var d: float = global_position.distance_to(node.global_position)
		if d <= best_dist:
			best = node
			best_dist = d
	return best
