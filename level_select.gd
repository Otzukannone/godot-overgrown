extends Control

func _ready():
	for i in Game.LEVELS.size():
		var b = Button.new()
		var s = int(Game.stars.get(str(i), 0))
		b.text = "Level %d   %s" % [i + 1, "*".repeat(s)]
		b.disabled = i > 0 and int(Game.stars.get(str(i - 1), 0)) == 0
		b.pressed.connect(func():
			Game.current_level = i
			get_tree().change_scene_to_file("res://scenes/level_test.tscn"))
		$Grid.add_child(b)
