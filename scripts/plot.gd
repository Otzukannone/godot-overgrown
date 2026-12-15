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
var wet_left := 0.0       # seconds a splash from the bucket still keeps this plot wet
var dry_map := false      # desert levels: the soil starts dry until it is watered
var wet_art: Sprite2D     # the wet look, faded in over the dry soil
var destroyed := false    # blown up by a mortar: a crater, nothing can be planted here any more
var crater_seed := 0
const DRY_FADE := 8.0     # the soil dries out gradually over its last 8 seconds
const WET_RIM_DARKEN := 0.1                  # the sandy border barely darkens, so neighbours blend
const WET_BODY_MIX := 0.55                   # how far the soil goes from dry toward the green levels' dirt
const WILT_TINT := Color(1.0, 0.8, 0.42)     # a thirsty crop turns yellow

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
	dry_map = level != null and bool(level.get("watering"))
	if dry_map:
		# wet soil = halfway to the dark dirt of the green levels; the sand border only darkens a touch
		wet_art = Sprite2D.new()
		wet_art.texture = PIXEL_ART.plot(rim_color.darkened(WET_RIM_DARKEN),
			body_color.lerp(Game.THEMES["green"].soil, WET_BODY_MIX))
		wet_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wet_art.scale = Vector2.ONE * PIXEL_ART.PX
		wet_art.modulate.a = 0.0
		add_child(wet_art)
		move_child(wet_art, 1)
		_paint_soil()
	_refresh()

# Wet soil fades in over the dry soil, and out again as the water dries up.
func _paint_soil():
	var wet := clampf(wet_left / DRY_FADE, 0.0, 1.0)
	if wet_art:
		wet_art.modulate.a = wet
	crop_art.modulate = WILT_TINT.lerp(Color.WHITE, wet) if dry_map else Color.WHITE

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
	if wet_left > 0.0:
		wet_left -= delta
		_paint_soil()
	if state != State.GROWING:
		return
	var mul := 1.0
	if level and level.has_method("grow_mul"):
		mul = level.grow_mul(wet_left > 0.0)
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

# The bucket waters the ground: any plot that is not wet right now (empty ones too).
func can_water() -> bool:
	return wet_left <= 0.0

func water() -> bool:
	if not can_water():
		return false
	wet_left = Game.WATER_TIME
	_paint_soil()
	return true

func has_crop() -> bool:
	return state != State.EMPTY

# A mortar hit: the crop, the soil and the plot itself are gone. It leaves the "plots" group, so
# planting, harvesting and the birds all ignore it from now on.
func destroy():
	if destroyed:
		return
	destroyed = true
	state = State.EMPTY
	wet_left = 0.0
	remove_from_group("plots")
	if soil_art:
		soil_art.visible = false
	if wet_art:
		wet_art.visible = false
	_refresh()   # hides the crop
	crater_seed = randi()
	queue_redraw()
	GameLog.add("BOMB", "a plot was blown up")

# The crater, drawn flat on the field like the soil was: a ragged scorched hole with a rim of
# thrown-up dirt, in the same chunky blocks as the rest of the field.
func _draw():
	if not destroyed:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = crater_seed
	var b := float(PIXEL_ART.PX) * 2.0
	var half := 7   # 14 x 14 blocks of 8 px cover the 120 px plot
	for gy in range(-half, half):
		for gx in range(-half, half):
			var c := Vector2((gx + 0.5) * b, (gy + 0.5) * b)
			var d := c.length() / 56.0
			var edge := 0.74 + rng.randf() * 0.26   # ragged edge
			if d > edge:
				continue
			var col: Color
			if d < 0.42:
				col = Color("140b06")                                # the pit
			elif d < 0.68:
				col = Color("2a170a") if rng.randf() < 0.7 else Color("3a2110")   # scorched
			else:
				col = Color("4d2f16") if rng.randf() < 0.6 else Color("6a4524")   # thrown-up rim
			draw_rect(Rect2(c - Vector2.ONE * b / 2.0, Vector2.ONE * b), col)
	# a few bits of rock and shrapnel lying around the rim
	for i in 4:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.7, 1.05) * 52.0
		var spot := Vector2(cos(a), sin(a)) * r
		draw_rect(Rect2(spot, Vector2.ONE * float(PIXEL_ART.PX)),
			Color("6b6f75") if i % 2 == 0 else Color("2b2f33"))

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
	if dry_map and crop_art != null:
		_paint_soil()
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
