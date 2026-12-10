extends CharacterBody2D

signal delivered(value)       # coins for everything in the bag
signal message(text)          # short hint for the HUD
signal bag_changed
signal grocer_requested

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const RIFLE_RELOAD := 5.0      # seconds between shots
const AIM_CONE_DEG := 40.0     # a bird must be this close to straight ahead
const AIM_RANGE := 620.0

@export var speed := 170.0
@export var reach := 70.0
var bag: Array[String] = []   # crop ids, e.g. ["tomato", "corn"]
var max_bag := 4
var speed_mul := 1.0
var seed_id := "tomato"
var frozen := false           # true while a shop is open
var bounds := Rect2()         # set by level.gd
var art: Sprite2D
var walk_time := 0.0
var has_rifle := false
var reload_left := 0.0
var facing := Vector2.RIGHT    # the way we last walked
var side := 1.0                # which way the sprite looks (1 right, -1 left)
var rifle_art: Sprite2D
var flash_t := 0.0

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
	rifle_art = Sprite2D.new()
	rifle_art.texture = PIXEL_ART.rifle()
	rifle_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rifle_art.scale = Vector2.ONE * PIXEL_ART.PX_BIG
	rifle_art.visible = false
	add_child(rifle_art)

# level.gd calls this with the level's theme: farmer, island keeper, cowboy, ...
func set_character(theme_id: String):
	art.texture = PIXEL_ART.player(theme_id)

func set_rifle(on: bool):
	has_rifle = on
	rifle_art.visible = on

func _physics_process(delta):
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
		queue_redraw()
	if frozen:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector2(dir.x, dir.y * 0.6) * speed * speed_mul
	move_and_slide()
	# face the way we walk, and hop one art pixel with each step
	if dir.length() > 0.1:
		facing = dir.normalized()
	if absf(dir.x) > 0.1:
		art.flip_h = dir.x < 0.0
		side = signf(dir.x)
	var base_y: float = -art.texture.get_height() * PIXEL_ART.PX_BIG
	if dir.length() > 0.1:
		walk_time += delta * 10.0
		art.position.y = base_y - (PIXEL_ART.PX_BIG if int(walk_time) % 2 == 0 else 0)
	else:
		walk_time = 0.0
		art.position.y = base_y
	# the rifle is held out in front, on the side we face
	rifle_art.flip_h = side < 0.0
	rifle_art.position = Vector2(side * 30.0, -26.0 + (art.position.y - base_y))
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
		elif event.keycode == KEY_F:
			_fire()
	if event.is_action_pressed("plant"):
		var plot = _nearest("plots")
		if plot:
			plot.plant(seed_id)
	elif event.is_action_pressed("interact"):
		_interact()

# Fire the blank rifle: it only works with a bird in front of us, and then takes 5s to reload.
func _fire():
	if not has_rifle:
		return
	if reload_left > 0.0:
		message.emit("Reloading... %ds" % ceili(reload_left))
		return
	var muzzle := global_position + Vector2(0, -26)
	var best = null
	var best_dist := AIM_RANGE
	for g in get_tree().get_nodes_in_group("hostile"):
		if not g.is_shootable():
			continue
		var to: Vector2 = g.global_position + Vector2(0, -20) - muzzle
		var d := to.length()
		if d > best_dist:
			continue
		if absf(rad_to_deg(facing.angle_to(to))) > AIM_CONE_DEG:
			continue
		best = g
		best_dist = d
	if best == null:
		message.emit("Face a bird to shoot!")
		return
	reload_left = RIFLE_RELOAD
	flash_t = 0.12
	best.shoo(global_position)
	message.emit("BANG! Blank round - shooed it off!")

func _draw():
	if flash_t <= 0.0:
		return
	var px := float(PIXEL_ART.PX_BIG)
	var x := side * 62.0
	var rects := [Rect2(0, -2, 3, 1), Rect2(1, -3, 2, 3), Rect2(3, -1, 3, 1), Rect2(0, 0, 2, 1)]
	for r in rects:
		var rr := Rect2(x + (r.position.x * px if side > 0 else -r.position.x * px - r.size.x * px),
			-26.0 + r.position.y * px, r.size.x * px, r.size.y * px)
		draw_rect(rr, Color("fff2a0") if r.position.x < 2.0 else Color("ff9a2a"))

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
