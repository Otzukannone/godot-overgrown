extends Node2D

enum State { EMPTY, GROWING, READY }

const PIXEL_ART := preload("res://scripts/pixel_art.gd")

@export var grow_time := 8.0     # seconds a tomato needs at normal speed
var state := State.EMPTY
var crop_id := "tomato"
var age := 0.0
var need := 8.0

# level.gd sets these before adding the plot.
var crop_parent: Node            # holds the standing crops
var level: Node                  # asked for grow_mul() every frame

var rim_color := Color(0.51, 0.31, 0.16)   # path around the plot
var body_color := Color(0.23, 0.05, 0.0)    # the plow itself

var crop: Node2D
var crop_art: Sprite2D
var soil_art: Sprite2D
var sway_dir := 0.0       # which way a gun blast pushes the plant (-1 / 1)
var sway_power := 0.0
var sway_t := 99.0

func _ready():
	add_to_group("plots")
	# pixel-art soil replaces the two flat colour boxes
	$Soil.visible = false
	$Body.visible = false
	soil_art = Sprite2D.new()
	soil_art.texture = PIXEL_ART.plot(rim_color, body_color)
	soil_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	soil_art.scale = Vector2.ONE * PIXEL_ART.PX
	add_child(soil_art)
	move_child(soil_art, 0)
	_make_crop()
	_refresh()

# The plant bends away from a nearby gun blast, then wobbles back upright.
func sway(dir_x: float, power: float):
	sway_dir = signf(dir_x)
	sway_power = power
	sway_t = 0.0

func _process(delta):
	if sway_t < 2.0:
		sway_t += delta
		var k := exp(-2.4 * sway_t) * cos(sway_t * 7.0)
		crop.skew = sway_dir * sway_power * k * (1.0 - exp(-sway_t * 40.0))
		if sway_t >= 2.0:
			crop.skew = 0.0
	if state != State.GROWING:
		return
	var mul := 1.0
	if level and level.has_method("grow_mul"):
		mul = level.grow_mul()
	age += delta * mul
	if age >= need:
		state = State.READY
		_refresh()
		GameLog.add("FARM", "%s is ripe" % crop_id)
		Sfx.play("crop_ready")

func plant(id: String) -> bool:
	if state != State.EMPTY:
		return false
	crop_id = id
	age = 0.0
	need = grow_time * float(Game.CROPS[id].grow)
	state = State.GROWING
	_refresh()
	GameLog.add("FARM", "planted %s" % id)
	Sfx.play("dig")
	Sfx.play("plant_seed", 0.12)
	return true

func has_crop() -> bool:
	return state != State.EMPTY

# A gull ate it: the plot goes back to empty soil.
func eat() -> bool:
	if state == State.EMPTY:
		return false
	state = State.EMPTY
	_refresh()
	GameLog.add("BIRD", "a bird ate a %s" % crop_id)
	return true

func is_ready() -> bool:
	return state == State.READY

# Returns the crop id, or "" if nothing is ripe.
func harvest() -> String:
	if state != State.READY:
		return ""
	state = State.EMPTY
	_refresh()
	GameLog.add("FARM", "harvested %s" % crop_id)
	# tomatoes pop, everything else crunches
	Sfx.play("harvest_pop" if crop_id == "tomato" else "harvest_crunch")
	return crop_id

# Pulls up an unripe crop to make room.
func chop() -> bool:
	if state != State.GROWING:
		return false
	state = State.EMPTY
	_refresh()
	GameLog.add("FARM", "pulled up an unripe %s" % crop_id)
	Sfx.play("dig")
	return true

# The crop stands upright, so it lives outside the squashed field plane.
func _make_crop():
	if crop_parent == null:
		crop_parent = get_tree().current_scene
	crop = Node2D.new()
	crop_art = Sprite2D.new()
	crop_art.centered = false
	crop_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crop_art.scale = Vector2.ONE * PIXEL_ART.PX
	crop.add_child(crop_art)
	crop.position = global_position
	crop_parent.add_child(crop)

func _refresh():
	match state:
		State.EMPTY:
			crop.visible = false
		State.GROWING:
			_show_crop(PIXEL_ART.crop(crop_id, false))
		State.READY:
			_show_crop(PIXEL_ART.crop(crop_id, true))

# The crop's origin is its base (bottom middle); the art is drawn upward from it.
func _show_crop(tex: Texture2D):
	crop.visible = true
	crop_art.texture = tex
	var px := float(PIXEL_ART.PX)
	crop_art.position = Vector2(-tex.get_width() * px / 2.0, -tex.get_height() * px)
