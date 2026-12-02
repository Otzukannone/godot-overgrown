extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_play_pressed():
	Game.current_level = 0
	get_tree().change_scene_to_file("res://scenes/level_test.tscn")

func _on_levels_pressed():
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_quit_pressed():
	get_tree().quit()
