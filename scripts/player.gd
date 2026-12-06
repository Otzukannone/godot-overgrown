extends CharacterBody2D

signal delivered(value)       # coins for everything in the bag
signal message(text)          # short hint for the HUD
signal bag_changed
signal grocer_requested

const PIXEL_ART := preload("res://scripts/pixel_art.gd")

@export var speed := 220.0
@export var reach := 70.0
var bag: Array[String] = []   # crop ids, e.g. ["tomato", "corn"]
var max_bag := 4
var speed_mul := 1.0
var seed_id := "tomato"
var frozen := false           # true while a shop is open
var bounds := Rect2()         # set by level.gd
var art: Sprite2D
var walk_time := 0.0

func _ready():
	$Body.visible = false   # the old flat box
	art = Sprite2D.new()
	art.texture = PIXEL_ART.player()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * PIXEL_ART.PX_BIG
	art.centered = false
	var tex: Texture2D = art.texture
	var s := PIXEL_ART.PX_BIG
	art.position = Vector2(-tex.get_width() * s / 2.0, -tex.get_height() * s)
	add_child(art)

# level.gd calls this with the level's theme: farmer, island keeper, cowboy, ...
func set_character(theme_id: String):
	art.texture = PIXEL_ART.player(theme_id)

func _physics_process(delta):
	if frozen:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector2(dir.x, dir.y * 0.6) * speed * speed_mul
	move_and_slide()
	# face the way we walk, and hop one art pixel with each step
	if absf(dir.x) > 0.1:
		art.flip_h = dir.x < 0.0
	var base_y: float = -art.texture.get_height() * PIXEL_ART.PX_BIG
	if dir.length() > 0.1:
		walk_time += delta * 10.0
		art.position.y = base_y - (PIXEL_ART.PX_BIG if int(walk_time) % 2 == 0 else 0)
	else:
		walk_time = 0.0
		art.position.y = base_y
	if bounds.has_area():
		position = position.clamp(bounds.position, bounds.end)

func _unhandled_input(event):
	if frozen:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_pick_seed("tomato")
		elif event.keycode == KEY_2:
			_pick_seed("corn")
		elif event.keycode == KEY_3:
			_pick_seed("melon")
	if event.is_action_pressed("plant"):
		var plot = _nearest("plots")
		if plot:
			plot.plant(seed_id)
	elif event.is_action_pressed("interact"):
		_interact()

func _pick_seed(id: String):
	if id != "tomato" and int(Game.upgrades.get(id, 0)) < 1:
		message.emit("%s locked - buy seeds at the merchant" % Game.CROPS[id].name)
		return
	seed_id = id
	Game.seed_id = id
	bag_changed.emit()

func _interact():
	if _nearest("bin"):
		if bag.is_empty():
			message.emit("Bag is empty")
			return
		var value := 0
		for id in bag:
			value += int(Game.CROPS[id].value)
		bag.clear()
		delivered.emit(value)
		bag_changed.emit()
		message.emit("+%d delivered!" % value)
		return
	if _nearest("grocer"):
		grocer_requested.emit()
		return
	var plot = _nearest("plots")
	if plot == null:
		return
	if plot.is_ready():
		if bag.size() >= max_bag:
			message.emit("Bag full! Deliver to the bin")
			return
		bag.append(plot.harvest())
		bag_changed.emit()
	elif plot.chop():
		message.emit("Chopped")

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
