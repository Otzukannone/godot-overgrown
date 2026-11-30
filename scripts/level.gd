extends Node2D

const PLOT_SCENE := preload("res://scenes/plot.tscn")
const COIN_PER_TOMATO := 10

@export var time_limit := 60.0
@export var target_coins := 80

var coins := 0
var time_left := 0.0
var running := true

func _ready():
	for row in 3:
		for col in 3:
			var plot = PLOT_SCENE.instantiate()
			plot.position = Vector2(540 + col * 100, 260 + row * 100)
			$Plots.add_child(plot)
	$Player.delivered.connect(_on_delivered)
	time_left = time_limit
	$HUD/MessageLabel.visible = false
	_update_hud()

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
		$HUD/MessageLabel.text = "LEVEL CLEARED!  R = replay"
	else:
		$HUD/MessageLabel.text = "TIME'S UP!  R = retry"
	$HUD/MessageLabel.visible = true

func _unhandled_input(event):
	if not running and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()

func _update_hud():
	$HUD/CoinLabel.text = "Coins: %d / %d" % [coins, target_coins]
	$HUD/TimeLabel.text = "Time: %d" % int(ceil(time_left))
