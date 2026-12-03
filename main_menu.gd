extends Control

func _on_play_pressed():
	Game.current_level = 0
	get_tree().change_scene_to_file("res://scenes/level_test.tscn")

func _on_levels_pressed():
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_quit_pressed():
	get_tree().quit()
