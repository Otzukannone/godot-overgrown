extends Node2D

const PLOT_SCENE := preload("res://scenes/plot.tscn")
const CAMERA_SCRIPT := preload("res://scripts/camera.gd")
const COIN_PER_TOMATO := 10
const FIELD_TOP := 300.0     # where the field starts on screen
const SIDE_MARGIN := 300.0   # grass left and right of the field
const SOIL_COLOR := Color("5d3719")

@export var time_limit := 60.0
@export var target_coins := 80
@export var cols := 3
@export var rows := 3
@export var plot_spacing := 100.0

var coins := 0
var time_left := 0.0
var running := true
var world := Rect2()

func _ready():
	var data = Game.LEVELS[Game.current_level]
	time_limit = data.time
	target_coins = data.target
	cols = data.get("cols", cols)
	rows = data.get("rows", rows)
	_build_world()  # must run before the plots are added
	# Plots sit on a flat square grid; FieldPlane squashes and slants it.
	for row in rows:
		for col in cols:
			var plot = PLOT_SCENE.instantiate()
			plot.grow_time = data.grow
			plot.crop_parent = self
			plot.position = Vector2(col, row) * plot_spacing
			$FieldPlane/Plots.add_child(plot)

	_add_camera()

	$Player.delivered.connect(_on_delivered)
	time_left = time_limit
	$HUD/MessageLabel.visible = false
	_update_hud()

func _build_world():
	var screen := get_viewport_rect().size
	# the field on the flat grid, including half a plot around the edge
	var flat := Rect2(Vector2.ONE * -plot_spacing / 2.0, Vector2(cols, rows) * plot_spacing)
	# the same field after FieldPlane has squashed and slanted it
	var to_level: Transform2D = $FieldPlane.transform * $FieldPlane/Plots.transform
	var field: Rect2 = to_level * flat
	var spawn_y := FIELD_TOP + field.size.y + 110.0

	world.size.x = maxf(screen.x, field.size.x + SIDE_MARGIN * 2.0)
	world.size.y = maxf(screen.y, spawn_y + 120.0)

	# move the field: centred sideways, starting at FIELD_TOP
	var target := Vector2((world.size.x - field.size.x) / 2.0, FIELD_TOP)
	var shift := target - field.position
	$FieldPlane.position += shift

	# stretch the backgrounds to cover the whole map
	$Vista.size.x = world.size.x
	$DistantBG.size.x = world.size.x
	var ground := get_node_or_null("Ground") as ColorRect
	if ground == null:  # no Ground in the scene, so make one
		ground = ColorRect.new()
		ground.color = Color(0.02, 0.94, 0.02)
		ground.position.y = 180.0
		ground.z_index = -11
		add_child(ground)
	ground.size = Vector2(world.size.x, world.size.y - ground.position.y)

	# player and bin go just below the middle of the last row
	var bottom_middle: Vector2 = to_level * Vector2(flat.get_center().x, flat.end.y) + shift
	$Player.position = Vector2(bottom_middle.x, spawn_y)
	# the bin is a flat pad on the field plane, like a plot: walk over it, press E
	var bin_spot: Vector2 = $Player.position + Vector2(350, 0)
	var bin: Node2D = $Bin
	bin.reparent($FieldPlane, false)
	bin.position = $FieldPlane.to_local(bin_spot)

	# player can walk from the horizon to the edges of the map
	$Player.bounds = Rect2(14, 194, world.size.x - 28, world.size.y - 208)

# the lighter soil under the plots, sized from cols and rows
func _add_soil():
	# draw order: grass at the back, then soil, then plots
	var ground := get_node_or_null("Ground") as CanvasItem
	if ground:
		ground.z_index = -10
	$FieldPlane.z_index = 0

	var soil := Polygon2D.new()
	var start := Vector2.ONE * -plot_spacing * 0.6
	var end := start + Vector2(cols, rows) * plot_spacing + Vector2.ONE * plot_spacing * 0.2
	soil.polygon = PackedVector2Array([
		start, Vector2(end.x, start.y), end, Vector2(start.x, end.y)])
	soil.color = SOIL_COLOR
	soil.z_index = -1
	$FieldPlane/Plots.add_child(soil)
	print("soil added: ", cols, "x", rows)

func _add_camera():
	var cam := Camera2D.new()
	cam.set_script(CAMERA_SCRIPT)
	add_child(cam)
	cam.setup($Player, world)

func _process(delta):
	if not running:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	_update_hud()

func _on_delivered(count):
	coins += count * COIN_PER_TOMATO
	_update_hud()

func _finish():
	running = false
	$Player.set_physics_process(false)
	$Player.set_process_unhandled_input(false)
	if coins >= target_coins:
		$HUD/MessageLabel.text = "LEVEL CLEARED!  R = replay   Enter = levels"
	else:
		$HUD/MessageLabel.text = "TIME'S UP!  R = retry   Enter = levels"
	$HUD/MessageLabel.visible = true

	var earned = Game.stars_for(coins, target_coins)
	var key = str(Game.current_level)
	Game.stars[key] = max(earned, int(Game.stars.get(key, 0)))
	# cleared: keep every coin; missed: a third of them as consolation
	Game.money += coins if coins >= target_coins else int(coins / 3.0)
	Game.save_game()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/level_select.tscn")
	elif not running and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
	elif not running and event is InputEventKey and event.pressed \
			and event.keycode == KEY_ENTER:
		get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _update_hud():
	$HUD/CoinLabel.text = "Coins: %d / %d" % [coins, target_coins]
	$HUD/TimeLabel.text = "Time: %d" % int(ceil(time_left))
