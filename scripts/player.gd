extends CharacterBody2D

signal delivered(count)

@export var speed := 220.0
var carrying := 0

func _physics_process(_delta):
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector2(dir.x, dir.y * 0.6) * speed
	move_and_slide()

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

func _nearest(group_name: String):
	var best = null
	var best_dist := INF
	for area in $Reach.get_overlapping_areas():
		if area.is_in_group(group_name):
			var d := global_position.distance_to(area.global_position)
			if d < best_dist:
				best = area
				best_dist = d
	return best
