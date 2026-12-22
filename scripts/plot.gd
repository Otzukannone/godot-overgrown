extends Node2D

enum State { EMPTY, GROWING, READY, ROTTEN }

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

# Snow (levels where it snows): a RIPE crop collects snow, one pile every SNOW_STEP seconds, up to
# SNOW_MAX. One or two piles are fine to grab; from SNOW_SHAKE piles on you have to shake the
# plant clean first (E, SHAKE_TIME seconds) before it can be picked.
const SNOW_STEP := 7.0
const SNOW_MAX := 3
const SNOW_SHAKE := 2
const SHAKE_TIME := 0.5
# Rot: a ripe crop left standing starts to rot (Game.CROPS[id].rot seconds). It turns brown
# towards the end, then must be cleared (E) for nothing.
const ROT_TINT := Color(0.5, 0.4, 0.22)
const ROT_FROM := 0.55   # share of the rot time after which the colour starts to turn

var snow := 0
var snow_t := 0.0
var shaking := 0.0
var rot_t := 0.0
var snow_cap: SnowCap     # the white piles drawn over the crop
var snow_flakes: Array = []

# White piles on top of the crop. Origin = the crop's base (bottom middle), like the art.
class SnowCap extends Node2D:
	var stage := 0
	var w := 24.0
	var h := 40.0
	var fall := -1.0          # >= 0 while the snow is being shaken off
	var flakes: Array = []

	func _draw():
		var b := float(PIXEL_ART.PX)
		if stage > 0:
			var rows: int = [0, 2, 4, 7][stage]
			var top := -h - b * 0.5
			for i in rows:
				var k := float(i + 1) / float(rows)
				var width := w * (0.34 + 0.5 * k + 0.1 * float(stage - 1))
				var n := maxi(2, int(round(width / b)))
				var shade := Color("f4f9ff") if i < rows - 1 else Color("bcd2e6")
				var y := top + float(i) * b
				for j in n:
					var x := -float(n) * b * 0.5 + float(j) * b
					var c := shade
					if (i + j) % 5 == 0 and i < rows - 1:
						c = Color("dbe9f6")   # a little texture
					draw_rect(Rect2(x, y, b, b), c)
		if fall >= 0.0:
			for f in flakes:
				var t := fall + float(f.d)
				var p: Vector2 = f.p + Vector2(float(f.vx) * t, 90.0 * t + 260.0 * t * t)
				draw_rect(Rect2(p, Vector2.ONE * b), Color(1, 1, 1, clampf(1.0 - fall / 0.6, 0.0, 1.0)))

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
	_tint_crop()

# The crop's colour: thirsty yellow on dry soil, times the brown of rot.
func _tint_crop():
	if crop_art == null:
		return
	var c := Color.WHITE
	if dry_map:
		c = WILT_TINT.lerp(Color.WHITE, clampf(wet_left / DRY_FADE, 0.0, 1.0))
	crop_art.modulate = c * _rot_tint()

func _rot_frac() -> float:
	if state == State.ROTTEN:
		return 1.0
	if state != State.READY or need <= 0.0:
		return 0.0
	return clampf(rot_t / _rot_time(), 0.0, 1.0)

func _rot_time() -> float:
	return float(Game.CROPS[crop_id].get("rot", 60.0))

func _rot_tint() -> Color:
	var f := _rot_frac()
	if f <= ROT_FROM:
		return Color.WHITE
	return Color.WHITE.lerp(ROT_TINT, (f - ROT_FROM) / (1.0 - ROT_FROM))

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
	if state == State.READY:
		_step_ready(delta)
	if state != State.GROWING:
		return
	var mul := 1.0
	if level and level.has_method("grow_mul"):
		mul = level.grow_mul(wet_left > 0.0)
	age += delta * mul
	if age >= need:
		state = State.READY
		rot_t = 0.0
		snow = 0
		snow_t = 0.0
		_refresh()
		GameLog.add("FARM", "%s is ripe" % crop_id)
		Sfx.play("crop_ready")

# A ripe crop: snow piles up on it, a shake clears it, and it rots if it waits too long.
func _step_ready(delta: float):
	rot_t += delta
	if rot_t >= _rot_time():
		state = State.ROTTEN
		snow = 0
		_refresh()
		GameLog.add("FARM", "%s rotted" % crop_id)
		return
	if rot_t > _rot_time() * ROT_FROM:
		_tint_crop()
	if shaking > 0.0:
		shaking -= delta
		var k := SHAKE_TIME - maxf(shaking, 0.0)
		crop.skew = sin(k * 60.0) * 0.14 * (shaking / SHAKE_TIME)
		snow_cap.fall = k
		snow_cap.queue_redraw()
		if shaking <= 0.0:
			shaking = 0.0
			crop.skew = 0.0
			snow = 0
			snow_t = 0.0
			snow_cap.fall = -1.0
			snow_cap.stage = 0
			snow_cap.queue_redraw()
		return
	if level != null and level.weather() == "snow" and snow < SNOW_MAX:
		snow_t += delta
		if snow_t >= SNOW_STEP:
			snow_t = 0.0
			snow += 1
			snow_cap.stage = snow
			snow_cap.queue_redraw()
			GameLog.add("FARM", "snow on the %s: pile %d" % [crop_id, snow])

# Too much snow to pick it: E shakes it off first.
func needs_shake() -> bool:
	return state == State.READY and snow >= SNOW_SHAKE

func shake() -> bool:
	if not needs_shake() and not (state == State.READY and snow > 0):
		return false
	if shaking > 0.0:
		return false
	shaking = SHAKE_TIME
	snow_flakes.clear()
	var w: float = snow_cap.w
	for i in 14:
		snow_flakes.append({"p": Vector2(randf_range(-w * 0.6, w * 0.6), -snow_cap.h + randf_range(0.0, 20.0)),
			"vx": randf_range(-60.0, 60.0), "d": randf_range(0.0, 0.15)})
	snow_cap.flakes = snow_flakes
	snow_cap.fall = 0.0
	GameLog.add("FARM", "shaking the snow off a %s" % crop_id)
	Sfx.play("snow_shake")
	return true

func is_rotten() -> bool:
	return state == State.ROTTEN

# Clears a rotten crop away (worth nothing).
func clear_rot() -> bool:
	if state != State.ROTTEN:
		return false
	state = State.EMPTY
	_refresh()
	GameLog.add("FARM", "cleared a rotten %s" % crop_id)
	Sfx.play("dig")
	return true

func plant(id: String) -> bool:
	if state != State.EMPTY:
		return false
	crop_id = id
	age = 0.0
	rot_t = 0.0
	snow = 0
	snow_t = 0.0
	shaking = 0.0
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
	snow = 0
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
	snow = 0
	_refresh()
	GameLog.add("BIRD", "a bird ate a %s" % crop_id)
	return true

func is_ready() -> bool:
	return state == State.READY

# Returns the crop id, or "" if nothing is ripe.
func harvest() -> String:
	if state != State.READY or needs_shake() or shaking > 0.0:
		return ""
	state = State.EMPTY
	snow = 0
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
	snow_cap = SnowCap.new()
	crop.add_child(snow_cap)
	crop.position = global_position
	crop_parent.add_child(crop)

func _refresh():
	crop.scale = Vector2(1.0, 0.86) if state == State.ROTTEN else Vector2.ONE   # a rotten crop sags
	if snow_cap:
		snow_cap.stage = snow
		snow_cap.fall = -1.0
		snow_cap.queue_redraw()
	_tint_crop()
	match state:
		State.EMPTY:
			crop.visible = false
		State.GROWING:
			_show_crop(PIXEL_ART.crop(crop_id, false))
		State.READY, State.ROTTEN:
			_show_crop(PIXEL_ART.crop(crop_id, true))

# The crop's origin is its base (bottom middle); the art is drawn upward from it.
func _show_crop(tex: Texture2D):
	crop.visible = true
	crop_art.texture = tex
	var px := float(PIXEL_ART.PX)
	snow_cap.w = tex.get_width() * px
	snow_cap.h = tex.get_height() * px
	crop_art.position = Vector2(-tex.get_width() * px / 2.0, -tex.get_height() * px)
