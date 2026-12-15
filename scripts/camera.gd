extends Camera2D

const PAN_TIME := 0.7
const TOP_FENCE_PAN_PIXELS := 40.0
const TOP_FENCE_PAN_TIME := 0.6
const DEBUG_BOX_COLOR := Color(0.25, 1.0, 0.45, 0.95)
const DEBUG_BOX_FILL := Color(0.25, 1.0, 0.45, 0.055)
const DEBUG_BOX_LINE_WIDTH := 2.0
const DEBUG_BOX_CORNER_SIZE := 18.0
const DEBUG_BOX_OFFSET := Vector2(0.0, 40.0)
const FALLBACK_HEAD_OFFSET := Vector2(0.0, -28.0)

@export var box_size := Vector2(480, 228)

var target: Node2D
var world := Rect2()
var pan := 0.0
var pan_goal := 0.0
var top_fence_pan := 0.0
var shake_time := 0.0
var shake_total := 0.3
var shake_power := 0.0
var debug_box_visible := false

func _ready() -> void:
	z_index = 4096
	z_as_relative = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return
	if event.keycode != KEY_F2 and event.physical_keycode != KEY_F2:
		return
	debug_box_visible = not debug_box_visible
	queue_redraw()
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if not debug_box_visible:
		return
	var rect := Rect2(DEBUG_BOX_OFFSET - box_size / 2.0, box_size)
	draw_rect(rect, DEBUG_BOX_FILL, true)
	draw_rect(rect, DEBUG_BOX_COLOR, false, DEBUG_BOX_LINE_WIDTH, false)
	var left := rect.position.x
	var top := rect.position.y
	var right := rect.end.x
	var bottom := rect.end.y
	var corner := DEBUG_BOX_CORNER_SIZE
	draw_line(Vector2(left, top), Vector2(left + corner, top), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(left, top), Vector2(left, top + corner), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(right, top), Vector2(right - corner, top), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(right, top), Vector2(right, top + corner), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(left, bottom), Vector2(left + corner, bottom), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(left, bottom), Vector2(left, bottom - corner), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(right, bottom), Vector2(right - corner, bottom), DEBUG_BOX_COLOR, 3.0, false)
	draw_line(Vector2(right, bottom), Vector2(right, bottom - corner), DEBUG_BOX_COLOR, 3.0, false)

func _target_head_anchor() -> Vector2:
	var collision := target.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var anchor_global := target.to_global(FALLBACK_HEAD_OFFSET)
	if collision != null and collision.shape != null:
		var shape_rect := collision.shape.get_rect()
		var head_point := Vector2(shape_rect.get_center().x, shape_rect.position.y)
		anchor_global = collision.to_global(head_point)
	var camera_parent := get_parent() as Node2D
	if camera_parent != null:
		return camera_parent.to_local(anchor_global)
	return anchor_global

func _player_at_top_limit() -> bool:
	if target == null:
		return false
	var bounds_value: Variant = target.get("bounds")
	if typeof(bounds_value) != TYPE_RECT2:
		return false
	var player_bounds: Rect2 = bounds_value
	return target.position.y <= player_bounds.position.y + 15.0

func shake(power := 10.0, time := 0.3):
	if not Game.options.get("shake", true):
		return
	shake_power = power
	shake_time = time
	shake_total = time

func look_up(on: bool):
	pan_goal = 1.0 if on else 0.0

func setup(new_target: Node2D, new_world: Rect2):
	target = new_target
	world = new_world
	position = target.position
	_keep_inside_world()
	make_current()

func _physics_process(delta):
	if target == null or not is_instance_valid(target):
		return
	var half := box_size / 2.0
	var head_anchor := _target_head_anchor()
	var camera_box_origin := DEBUG_BOX_OFFSET
	position.x = clampf(position.x, head_anchor.x - camera_box_origin.x - half.x, head_anchor.x - camera_box_origin.x + half.x)
	position.y = clampf(position.y, head_anchor.y - camera_box_origin.y - half.y, head_anchor.y - camera_box_origin.y + half.y)
	_keep_inside_world()
	pan = move_toward(pan, pan_goal, delta / PAN_TIME)
	var top_fence_goal := -TOP_FENCE_PAN_PIXELS if _player_at_top_limit() else 0.0
	top_fence_pan = move_toward(top_fence_pan, top_fence_goal, TOP_FENCE_PAN_PIXELS / TOP_FENCE_PAN_TIME * delta)
	var top_y := world.position.y - Game.PAN_EXTRA + get_viewport_rect().size.y / 2.0
	offset.y = (top_y - position.y) * smoothstep(0.0, 1.0, pan)
	offset.y += top_fence_pan
	offset.x = 0.0
	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - delta)
		var k := shake_time / shake_total
		offset.x = roundf(randf_range(-1.0, 1.0) * shake_power * k / 3.0) * 3.0
		offset.y += roundf(randf_range(-1.0, 1.0) * shake_power * k / 3.0) * 3.0

func _keep_inside_world():
	var half_view := get_viewport_rect().size / 2.0
	position = position.clamp(world.position + half_view, world.end - half_view)
