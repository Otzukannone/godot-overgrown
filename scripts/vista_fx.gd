extends Control
# Placeholder animated backdrop, drawn with shapes (no sprites yet).
# layer "back" sits behind the distant scenery, "front" in front of it.
# theme_id: green, island, desert, battle.

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const BATTLE_NAPALM_CLOUD_ART := preload("res://art/napalm_cloud.png")
const BATTLE_NAPALM_BLOOM_ART := preload("res://art/napalm_bloom.png")
const BATTLE_NAPALM_CLOUD_SIZE := 0.70 # 30% smaller than the v19 cloud
const BASE_H := 190.0   # the scenery below is drawn for a 190px-tall band
const BATTLE_GROUND_Y := 188.0
const BATTLE_VEHICLE_VERTICAL_OFFSET := 15.0
const BATTLE_TRAFFIC_CYCLE := 36.0
const BATTLE_TRAFFIC_SEQUENCE := [
	# Regular traffic enters in sequence. Faster jeeps can overtake the slower trucks.
	{"kind": "jeep", "spawn": 1.0, "speed": 100.0, "scale": 2.0},
	{"kind": "truck", "spawn": 4.0, "speed": 44.0, "scale": 2.0},
	{"kind": "jeep", "spawn": 7.0, "speed": 138.0, "scale": 1.9},
	{"kind": "tank", "spawn": 11.5, "speed": 34.0, "scale": 2.0},
]
const BATTLE_SCRIPTED_LOSSES := [
	"jeep", "truck", "tank", "jeep", "truck", "jeep", "tank", "truck", "jeep",
]
const BATTLE_LOSS_INITIAL_DELAY := 8.0
const BATTLE_LOSS_INTERVAL := Vector2(30.0, 35.0)
const BATTLE_MORTAR_FLIGHT_TIME := 1.45
const BATTLE_VEHICLE_BLAST_SCALE := 0.72
const BATTLE_VEHICLE_BLAST_LIFETIME := 6.2
const BATTLE_JET_SPEED := 310.0
const BATTLE_BOMB_FALL := 1.15
const BATTLE_NAPALM_EVENT_COUNT := 2
const BATTLE_NAPALM_JET_SPEED := 480.0
const BATTLE_NAPALM_JET_Y := 43.0
const BATTLE_NAPALM_BOMB_FALL := 1.35
const BATTLE_NAPALM_BURN_MIN := 30.0
const BATTLE_NAPALM_BURN_MAX := 45.0
const BATTLE_NAPALM_CLOUD_LIFETIME := 11.0
const BATTLE_STRIKE_COUNT := 5
const BATTLE_STRIKE_FIRST := 6.0
const BATTLE_STRIKE_SPACING := 44.0
const BATTLE_REDRAW_INTERVAL := 1.0 / 30.0
const BATTLE_AA_ROUNDS_PER_BURST := 64
const BATTLE_AA_VISIBLE_TRACERS_PER_BURST := 20
const BATTLE_AA_SHOT_SPACING := 0.021
const BATTLE_AA_SOURCE_FIRST_STARTS := [0.45, 1.10, 0.75]
const BATTLE_AA_SOURCE_CYCLES := [5.1, 6.3, 4.6]
const BATTLE_AA_TRAVEL_WINDOW := 1.45
const BATTLE_AA_PROJECTILE_SPEED := 520.0
const BATTLE_AA_TRAIL_LENGTH := 20.0
const BATTLE_SHOTDOWN_FIRST := 26.0
const BATTLE_SHOTDOWN_JET_SPEED := 284.0
const BATTLE_SHOTDOWN_JET_Y := 53.0
const BATTLE_SHOTDOWN_JET_WIDTH := 75.0     # the F-16 sprite: 25 art pixels x 3
const BATTLE_SHOTDOWN_JET_HEIGHT := 30.0    # 10 art pixels x 3
const BATTLE_SHOTDOWN_FALL_DURATION := 2.60

const SKY_TOP := {
	"green": Color("3d9bff"), "island": Color("49b4ff"),
	"desert": Color("f0b868"), "battle": Color("2b0d0a"), "winter": Color("8fb8e0"),
}

var theme_id := "green"
var layer := "back"
var train := false   # a distant train on a track, with riders (level data "vista_train")
var crows := false   # a murder of crows circling in the sky (level data "vista_crows")
var t := 0.0
var _redraw_accum := 0.0
var _battle_cache_width := -1.0
var _battle_layout_cache: Array = []
var _battle_strike_indices_cache: Array = []
var _battle_strikes_cache: Array = []
var _battle_hit_times_cache: Dictionary = {}
var _battle_aa_sites_cache: Array = []
var _battle_ground_aa_x_cache := 0.0
var _battle_mortar_events_cache: Array = []
var _battle_loss_queue_index := 0
var _battle_active_loss_index := -1
var _battle_loss_cooldown := BATTLE_LOSS_INITIAL_DELAY
var _battle_loss_rng := RandomNumberGenerator.new()
var _battle_elapsed := 0.0
var _battle_shotdown_seed := 91271
var _battle_shotdown_state_cache: Dictionary = {}
var _battle_napalm_events_cache: Array = []

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shotdown_rng := RandomNumberGenerator.new()
	shotdown_rng.randomize()
	_battle_shotdown_seed = shotdown_rng.randi()
	_battle_loss_rng.randomize()

func _process(delta):
	var previous_t := t
	t += delta
	if theme_id == "battle":
		_ensure_battle_cache()
		if layer == "back":
			_update_battle_napalm_audio(previous_t, t)
		if layer == "front":
			var previous_elapsed := _battle_elapsed
			_battle_elapsed = _read_battle_elapsed(delta)
			var active_delta := maxf(0.0, _battle_elapsed - previous_elapsed)
			if active_delta > 0.0:
				_age_battle_vehicle_blasts(active_delta)
			_update_battle_mortar_events(active_delta)
		_redraw_accum += delta
		if _redraw_accum < BATTLE_REDRAW_INTERVAL:
			return
		_redraw_accum = fposmod(_redraw_accum, BATTLE_REDRAW_INTERVAL)
	queue_redraw()

func _read_battle_elapsed(delta: float) -> float:
	var level_node := get_parent()
	if level_node != null:
		var played_value = level_node.get("played")
		if played_value != null:
			return maxf(0.0, float(played_value))
	return _battle_elapsed + delta

func _draw():
	# A taller backdrop gets more plain sky on top; the scenery sits at the bottom.
	var dy := maxf(0.0, size.y - BASE_H)
	if layer == "back" and dy > 0.0:
		draw_rect(Rect2(0, 0, size.x, dy + 1.0), SKY_TOP[theme_id])
	draw_set_transform(Vector2(0, dy), 0.0, Vector2.ONE)
	var method := "_%s_%s" % [layer, theme_id]
	if has_method(method):
		call(method)

# ---------- helpers ----------
func _grad(y0: float, y1: float, top: Color, bottom: Color):
	var w := size.x
	draw_polygon(
		PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
		PackedColorArray([top, top, bottom, bottom]))

# Hills built from 6-pixel columns, so the skyline climbs in square steps. They creep
# (they stay put; the sky and trees carry the motion).
func _ridge(base: float, amp: float, freq: float, phase: float, color: Color, bottom: float):
	var step := 6.0
	var x := 0.0
	var ph := phase
	while x <= size.x + step:
		var y := base + sin(x * freq + ph) * amp + sin(x * freq * 2.3 + ph * 1.7) * amp * 0.4
		y = roundf(y / step) * step
		draw_rect(Rect2(x, y, step, bottom - y), color)
		x += step

func _cloud(p: Vector2, s: float, color := Color(1, 1, 1, 0.95)):
	var tex: Texture2D = PIXEL_ART.cloud()
	var px := 3.0 if s < 1.0 else 4.0
	draw_texture_rect(tex, Rect2(roundf(p.x / px) * px, roundf(p.y / px) * px,
		tex.get_width() * px, tex.get_height() * px), false, color)

# a pixel-art tree standing with its feet at (x, ground_y). The wind bends it in whole
# art pixels: each row shifts a little, more the higher it is, so it moves in clean steps.
func _tree(x: float, ground_y: float, phase := 0):
	var tex: Texture2D = PIXEL_ART.tree(theme_id)
	var s: float = PIXEL_ART.PX_BIG
	var tw := tex.get_width()
	var th := tex.get_height()
	var amp := 0.0
	match theme_id:
		"green":
			amp = 2.4
		"island":
			amp = 3.2
		"winter":
			amp = 1.2
	var left := roundf((x - tw * s / 2.0) / s) * s
	var gust := sin(t * 1.4 + phase * 1.7)
	for row in th:
		var up := 1.0 - float(row) / float(th)
		var off := roundf(gust * amp * up * up) * s
		draw_texture_rect_region(tex, Rect2(left + off, ground_y - (th - row) * s, tw * s, s),
			Rect2(0, row, tw, 1))

func _drift(i: int, speed: float, spacing: float) -> float:
	return fposmod(i * spacing + t * speed, size.x + 400.0) - 200.0

# ---------- overgrown lands ----------
func _back_green():
	_grad(0, BASE_H, Color("3d9bff"), Color("bde6ff"))
	for i in 7:
		_cloud(Vector2(_drift(i, 6.0 + i * 2.0, 230.0), 26.0 + (i * 37) % 70), 0.8 + (i % 3) * 0.25)
	_ridge(120, 14, 0.004, 0.0, Color("7cc48a"), BASE_H)
	_ridge(150, 10, 0.006, 2.0, Color("4fa05a"), BASE_H)
	_farm()

# Level 1's farmyard: a red barn and silo in a clearing, with cows wandering and grazing.
func _clearings() -> Array:
	return [[size.x * 0.30, 215.0], [size.x * 0.72, 170.0]]   # [centre x, half width]

func _in_clearing(x: float) -> bool:
	for c in _clearings():
		if absf(x - float(c[0])) < float(c[1]):
			return true
	return false

func _farm():
	var s: float = PIXEL_ART.PX_BIG
	var barn: Texture2D = PIXEL_ART.barn()
	var bx: float = _clearings()[0][0]
	var bw := barn.get_width() * s
	var bh := barn.get_height() * s
	draw_texture_rect(barn, Rect2(roundf((bx - bw / 2.0) / s) * s, 181.0 - bh, bw, bh), false)
	# cows: home spots, each one drifts left and right and stops to graze at the turns
	var homes := [bx + 140.0, bx - 150.0, bx + 20.0, size.x * 0.72 - 50.0, size.x * 0.72 + 70.0]
	for i in homes.size():
		var ph := t * 0.16 + i * 2.1
		var vel := cos(ph)
		var x: float = float(homes[i]) + sin(ph) * 60.0
		var frame := 2 if absf(vel) < 0.3 else int(t * 2.2 + i) % 2
		var tex: Texture2D = PIXEL_ART.cow(frame)
		var w := tex.get_width() * s
		var h := tex.get_height() * s
		var gy := 183.0 + (i % 3) * 2.0
		var left := roundf((x - w / 2.0) / s) * s
		if vel >= 0.0:
			draw_texture_rect(tex, Rect2(left, gy - h, w, h), false)
		else:
			draw_texture_rect(tex, Rect2(left + w, gy - h, -w, h), false)   # flipped: walking left

func _front_green():
	var i := 0
	var x := 60.0
	while x < size.x + 100.0:
		if not _in_clearing(x):
			_tree(x, 188.0, i)
		x += 150.0 + (i * 37) % 60
		i += 1
	_traffic()

# A tractor and a milk truck drive along the edge of the field now and then, each one on
# its own schedule (they wait between passes), in opposite directions.
func _traffic():
	_vehicle("tractor", 50.0, 34.0, 1, 4.0)
	_vehicle("truck", 100.0, 52.0, -1, 21.0)

func _vehicle(kind: String, speed: float, gap: float, dir: int, offset: float):
	var s: float = PIXEL_ART.PX_BIG
	var first: Texture2D = PIXEL_ART.vehicle(kind, 0)
	var w := first.get_width() * s
	var run := size.x + w * 2.0
	var cycle := run / speed + gap
	var travelled := fposmod(t + offset, cycle) * speed
	if travelled > run:
		return
	var left := (-w + travelled) if dir > 0 else (size.x + w - travelled - w)
	left = roundf(left / s) * s
	var frame := int(t * speed / 7.0) % 2
	var tex: Texture2D = PIXEL_ART.vehicle(kind, frame)
	var h := tex.get_height() * s
	var rumble := s if kind == "tractor" and int(t * 9.0) % 2 == 0 else 0.0
	var top := 179.0 - h + rumble
	if dir > 0:
		draw_texture_rect(tex, Rect2(left, top, w, h), false)
	else:
		draw_texture_rect(tex, Rect2(left + w, top, -w, h), false)   # flipped: driving left
	# a trail of dust behind the wheels, and exhaust puffs from the tractor's pipe
	for k in 4:
		var age := fposmod(t * 1.3 + k * 0.25, 1.0)
		var behind := -dir * (age * 44.0 + 8.0)
		var dx := left + (w if dir < 0 else 0.0) + behind
		draw_rect(Rect2(roundf(dx / s) * s, roundf((176.0 - age * 10.0) / s) * s, s * 2.0, s * 2.0),
			Color(0.82, 0.7, 0.5, 0.55 * (1.0 - age)))
	if kind == "tractor":
		for k in 4:
			var age := fposmod(t * 1.1 + k * 0.25, 1.0)
			var pipe := left + (26.0 * s if dir > 0 else w - 27.0 * s)
			var px := pipe - dir * age * 26.0
			draw_rect(Rect2(roundf(px / s) * s, roundf((top + 3.0 * s - age * 30.0) / s) * s,
				s * (1.0 + age), s * (1.0 + age)), Color(0.35, 0.35, 0.38, 0.7 * (1.0 - age)))

# ---------- island ----------
func _back_island():
	_grad(0, 110, Color("49b4ff"), Color("cdf0ff"))
	_grad(110, BASE_H, Color("1fa0e0"), Color("0b6fb8"))
	for i in 3:
		_cloud(Vector2(_drift(i, 7.0, 520.0), 30.0 + i * 22.0), 0.8)
	# far island with two tiny palms
	var ix := size.x * 0.22
	draw_colored_polygon(PackedVector2Array([
		Vector2(ix - 60, 112), Vector2(ix - 30, 96), Vector2(ix + 30, 96), Vector2(ix + 60, 112)]),
		Color("3f9b4a"))
	for dx in [-14.0, 12.0]:
		draw_line(Vector2(ix + dx, 96), Vector2(ix + dx, 78), Color("6b4423"), 3.0)
		draw_circle(Vector2(ix + dx, 76), 9, Color("2f7d36"))
	for i in 60:
		var x := fposmod(i * 97.0 + t * 8.0, size.x)
		var y := 118.0 + (i * 29) % 60
		draw_rect(Rect2(x, y, 6, 2), Color(1, 1, 1, 0.3 + 0.4 * sin(t * 3.0 + i)))
	var bx := fposmod(t * 14.0, size.x + 240.0) - 120.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx - 18, 130), Vector2(bx + 18, 130), Vector2(bx + 12, 138), Vector2(bx - 12, 138)]),
		Color("5a3a1a"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx, 96), Vector2(bx, 128), Vector2(bx + 18, 128)]), Color.WHITE)
	for i in 4:
		var gx := fposmod(t * (30.0 + i * 7.0) + i * 300.0, size.x + 100.0) - 50.0
		var gy := 40.0 + i * 18.0 + sin(t * 2.0 + i) * 4.0
		var flap := sin(t * 8.0 + i) * 4.0
		draw_polyline(PackedVector2Array([
			Vector2(gx - 8, gy - flap), Vector2(gx, gy), Vector2(gx + 8, gy - flap)]),
			Color.WHITE, 2.0)

func _front_island():
	draw_rect(Rect2(0, 172, size.x, 20), Color("e8cf8a"))
	var i := 0
	var x := 90.0
	while x < size.x + 100.0:
		_tree(x, 186.0, i)
		x += 380.0 + (i * 53) % 90
		i += 1

# ---------- dry lands ----------
func _back_desert():
	_grad(0, BASE_H, Color("f0b868"), Color("ffe9be"))
	var sun := Vector2(size.x * 0.72, 62)
	draw_circle(sun, 90, Color(1, 0.95, 0.7, 0.10))
	draw_circle(sun, 62, Color(1, 0.95, 0.7, 0.18))
	draw_circle(sun, 36, Color("fff3c4"))
	for f in [0.1, 0.45, 0.85]:
		var x: float = size.x * f
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 90, 190), Vector2(x - 70, 112), Vector2(x + 70, 112), Vector2(x + 90, 190)]),
			Color("c88a4e"))
	_ridge(140, 8, 0.005, 1.0, Color("e0a35a"), BASE_H)
	if crows:
		_crow_circle()
	if train:
		_train_scene()

# Wing poses for the circling crows (7 x 3 art pixels): up, level, down, level.
const CROW_FRAMES := [
	["x.....x", ".x...x.", "..xxx.."],
	["xx...xx", "..xxx..", "...x..."],
	["..xxx..", ".x.x.x.", "x..x..x"],
	["xx...xx", "..xxx..", "...x..."],
]

# Who is in the circle, as shares of the level: [joins at, leaves at] (leave > 1 = stays).
# One or two crows at the start, the circle fills up to ~10 at about 3/4 of the level, and a few
# drift away again before the end.
const CROW_PLAN := [
	[0.00, 9.0], [0.04, 0.50], [0.10, 9.0], [0.18, 0.62], [0.28, 9.0], [0.36, 9.0],
	[0.44, 0.88], [0.52, 9.0], [0.58, 0.92], [0.64, 9.0], [0.70, 0.96], [0.74, 9.0],
]
const CROW_FLY := 6.0        # seconds a crow takes to fly in to the circle / away from it

# Seconds into the level (the backdrop sits inside the level scene) and its length.
func _level_clock() -> Vector2:
	var lvl := get_parent()
	var played = lvl.get("played") if lvl != null else null
	var limit = lvl.get("time_limit") if lvl != null else null
	if played == null or limit == null or float(limit) <= 0.0:
		return Vector2(t, 240.0)
	return Vector2(float(played), float(limit))

# One crow, 7x3 art pixels, flapping. `near` only picks the shade.
func _crow(p: Vector2, s: float, near: bool, phase: float):
	var frame: Array = CROW_FRAMES[int(t * 5.0 + phase) % CROW_FRAMES.size()]
	var col := Color("2b1f1a") if near else Color("45342c")
	for row in frame.size():
		var line: String = frame[row]
		for c in line.length():
			if line[c] == "x":
				draw_rect(Rect2(roundf((p.x + (c - 3) * s) / s) * s, roundf((p.y + row * s) / s) * s,
					s, s), col)

# Crows over the desert: a circle that grows during the level (crows fly in, a few leave), plus
# the odd crow or pair just passing through.
func _crow_circle():
	var clock := _level_clock()
	var now := clock.x
	var total := clock.y
	var centre := Vector2(size.x * 0.5 + sin(t * 0.05) * 30.0, 84.0)
	# ---- the circle ----
	for i in CROW_PLAN.size():
		var join: float = float(CROW_PLAN[i][0]) * total
		var leave: float = float(CROW_PLAN[i][1]) * total
		if now < join or now > leave + CROW_FLY:
			continue
		var a := t * 0.42 + float(i) * TAU / float(CROW_PLAN.size()) + sin(float(i) * 2.3) * 0.25
		var rx := 170.0 + float((i * 37) % 50)
		var ry := 22.0 + float((i * 17) % 10)
		var near := sin(a)                                   # +1 front of the loop, -1 back
		var ring := centre + Vector2(cos(a) * rx, near * ry - float((i * 13) % 14))
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := ring
		var flying := false
		var k_in := clampf((now - join) / CROW_FLY, 0.0, 1.0)
		if k_in < 1.0:
			var e := k_in * k_in * (3.0 - 2.0 * k_in)
			pos = Vector2(centre.x + side * 720.0, 24.0).lerp(ring, e)
			flying = true
		if now > leave:
			var k_out := clampf((now - leave) / CROW_FLY, 0.0, 1.0)
			var e2 := k_out * k_out * (3.0 - 2.0 * k_out)
			pos = ring.lerp(Vector2(centre.x - side * 720.0, 8.0), e2)
			flying = true
		_crow(pos, 3.0 if (flying or near < -0.2) else 4.0, near > 0.0 or flying, float(i) * 1.7)
	# ---- passers-by: every ~26 s one to three crows cross the sky ----
	var cycle := 26.0
	var n := int(floorf((now + 5.0) / cycle))
	var local := fposmod(now + 5.0, cycle) - 4.0         # starts 4 s into each cycle
	var duration := 16.0
	if local >= 0.0 and local <= duration:
		var dir := 1.0 if n % 2 == 0 else -1.0
		var count := 1 + n % 3
		var y0 := 34.0 + float((n * 29) % 50)
		for k in count:
			var x := centre.x + dir * (-650.0 + 1300.0 * local / duration) - dir * float(k) * 34.0
			var y := y0 + float(k) * 9.0 + sin(t * 1.3 + float(k) * 2.0) * 3.0
			_crow(Vector2(x, y), 3.0, true, float(k) * 2.3 + float(n))

# ---------- wild west: a distant train, and riders ----------
const TRAIN_Y := 152.0      # the rails (in the 190px band the backdrop is drawn in)
const TRAIN_CARS := 4
const TRAIN_SPEED := 100.0
const TRAIN_PAUSE := 22.0   # quiet seconds between two trains
const TRAIN_FIRST := 6.0    # the first one shows up this many seconds in
const LONE_CYCLE := 53.0
const LONE_FIRST := 30.0

func _train_scene():
	var centre := size.x * 0.5
	var half := 900.0                       # trains and riders travel over this much of the world
	# the track: two rails on sleepers across the whole backdrop
	var x := 0.0
	while x < size.x:
		draw_rect(Rect2(x, TRAIN_Y, 3, 3), Color("a8703c"))
		x += 9.0
	draw_rect(Rect2(0, TRAIN_Y - 2, size.x, 1.5), Color("6b4326"))
	draw_rect(Rect2(0, TRAIN_Y + 1, size.x, 1.0), Color("8a5a34"))
	# ---- the train, left to right, with a posse galloping after it ----
	var length := 56.0 + float(TRAIN_CARS) * 47.0
	var travel := (half * 2.0 + length) / TRAIN_SPEED
	var cycle := travel + TRAIN_PAUSE
	if t >= TRAIN_FIRST:
		var tc := fposmod(t - TRAIN_FIRST, cycle)
		if tc <= travel:
			var head := centre - half + tc * TRAIN_SPEED
			_draw_train(head)
			var u := tc / travel
			for k in 3:   # they start well behind and close in on the last car
				var gap := (170.0 + float(k) * 60.0) * (1.0 - 0.6 * u)
				_rider(head - length - gap, 160.0 + float(k % 2) * 4.0, 1.0, float(k) * 1.3,
					[Color("a83a2a"), Color("2f3b5a"), Color("4a3a2a")][k], 2.0)
	# ---- now and then a lone cowboy rides through, alternating direction ----
	if t >= LONE_FIRST:
		var n := int(floorf((t - LONE_FIRST) / LONE_CYCLE))
		var lc := fposmod(t - LONE_FIRST, LONE_CYCLE)
		var dur := half * 2.0 / 135.0
		if lc <= dur:
			var dir := 1.0 if n % 2 == 0 else -1.0
			var lx := centre - dir * half + dir * lc * 135.0
			_rider(lx, 166.0, dir, 0.0, Color("c0a040"), 2.5)

# The loco leads (right), cars follow. `head` = x of the front of the loco.
func _draw_train(head: float):
	var y := TRAIN_Y
	var dark := Color("2e2622")
	# steam from the stack, drifting back
	for j in 6:
		var age := fposmod(t * 0.9 + float(j) / 6.0, 1.0)
		draw_circle(Vector2(head - 12.0 - age * 46.0, y - 32.0 - age * 22.0), 3.0 + age * 6.0,
			Color(1, 1, 1, (1.0 - age) * 0.6))
	# loco: boiler, cab, stack, cow-catcher
	draw_rect(Rect2(head - 52, y - 20, 42, 13), dark)
	draw_rect(Rect2(head - 10, y - 18, 10, 9), Color("3a2f28"))
	draw_rect(Rect2(head - 58, y - 28, 17, 21), Color("5a3a28"))
	draw_rect(Rect2(head - 60, y - 30, 21, 3), dark)
	draw_rect(Rect2(head - 14, y - 29, 6, 10), dark)
	draw_rect(Rect2(head - 17, y - 31, 12, 3), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(head, y - 8), Vector2(head + 7, y - 1),
		Vector2(head, y - 1)]), Color("3a2f28"))
	for wx in [-46.0, -33.0, -20.0]:
		_wheel(Vector2(head + wx, y - 4.0), 4.5)
	# cars
	for c in TRAIN_CARS:
		var r := head - 59.0 - float(c) * 47.0       # the car's right edge
		var body := Color("8a4b2b") if c % 2 == 0 else Color("6e4a34")
		draw_rect(Rect2(r - 44, y - 19, 44, 15), body)
		draw_rect(Rect2(r - 45, y - 21, 46, 3), dark)
		var px := r - 40.0
		while px < r - 3.0:                              # plank lines
			draw_rect(Rect2(px, y - 18, 1, 13), body.darkened(0.25))
			px += 7.0
		draw_rect(Rect2(r - 27, y - 17, 10, 12), body.darkened(0.35))    # sliding door
		draw_rect(Rect2(r + 1, y - 9, 3, 2), dark)                       # coupling
		_wheel(Vector2(r - 35.0, y - 3.0), 3.5)
		_wheel(Vector2(r - 9.0, y - 3.0), 3.5)

func _wheel(c: Vector2, r: float):
	draw_circle(c, r, Color("1f1a17"))
	var a := t * 7.0 + c.x * 0.3
	draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.55, 1.0, Color("a07a52"))

# A horse and rider galloping; (x, y) = under the hooves, dir = +1 right / -1 left.
func _rider(x: float, y: float, dir: float, phase: float, shirt: Color, s: float):
	if x < -80.0 or x > size.x + 80.0:
		return
	var f := int(t * 9.0 + phase * 3.0) % 2
	var bob := -float(f) * s * 0.5
	var coat := Color("5a3a24")
	var dark := Color("3a2416")
	# dust kicked up behind
	for j in 3:
		draw_rect(Rect2(x - dir * (12.0 + float(j) * 8.0) * s * 0.5 - s, y - (2.0 + float(j)) * s * 0.7,
			(3.0 - float(j)) * s * 0.7, (3.0 - float(j)) * s * 0.7),
			Color(0.88, 0.72, 0.48, 0.5 - 0.13 * float(j)))
	# helper: a rect in horse-space (art pixels, mirrored by dir)
	var parts := [
		[-6, -9, 10, 4, coat], [3, -12, 3, 4, coat], [5, -12, 4, 2, coat], [-8, -9, 2, 4, dark],  # body, neck, head, tail
		[-2, -14, 3, 5, shirt], [-1, -17, 2, 2, Color("e0a878")], [-3, -18, 5, 1, dark], [-2, -19, 3, 1, dark],  # rider
	]
	var legs := [[-6, 2], [-4, 1], [2, 2], [4, 1]] if f == 0 else [[-6, 1], [-4, 2], [2, 1], [4, 2]]
	for l in legs:
		var lx: int = l[0]
		var spread := 1 if lx > 0 else -1
		var h := 4 if f == 0 else 3
		parts.append([lx + (spread * l[1] if f == 0 else -spread * 1), -5, 1, h, dark])
	for p in parts:
		var ox := float(p[0])
		var w := float(p[2])
		var x0 := x + (ox if dir > 0.0 else -ox - w) * s
		draw_rect(Rect2(roundf(x0 / s) * s, roundf((y + float(p[1]) * s) / s) * s + bob, w * s, float(p[3]) * s), p[4])

func _front_desert():
	_ridge(165, 10, 0.004, 0.5, Color("d99a4e"), 190.0)
	var i := 0
	var x := 220.0
	while x < size.x:
		_tree(x, 186.0, i)
		x += 460.0 + (i * 41) % 80
		i += 1
	_tumbleweed()
	_breeze()

# An occasional tumbleweed: it rolls across, bouncing, then the desert is quiet for a while.
func _tumbleweed():
	var cycle := 22.0
	var speed := 85.0
	var tc := fposmod(t, cycle)
	var x := -40.0 + tc * speed
	if x > size.x + 40.0:
		return
	var bounce := absf(sin(tc * 3.6)) * 14.0
	var tex: Texture2D = PIXEL_ART.tumbleweed(int(tc * 7.0))
	var s: float = PIXEL_ART.PX_BIG
	draw_texture_rect(tex, Rect2(roundf(x / s) * s, roundf((172.0 - bounce) / s) * s - tex.get_height() * s,
		tex.get_width() * s, tex.get_height() * s), false)

# A faint wind: sandy streaks that blow across in gusts and fade between them.
func _breeze():
	var s: float = PIXEL_ART.PX_BIG
	for i in 16:
		var gust := clampf(0.55 + 0.7 * sin(t * 0.35 + i * 0.5), 0.0, 1.0)
		if gust <= 0.02:
			continue
		var x := fposmod(t * (70.0 + (i % 5) * 18.0) + i * 211.0, size.x + 260.0) - 130.0
		var y := 110.0 + float((i * 37) % 70) + roundf(sin(t * 1.3 + i) * 2.0) * s
		var w := (4 + (i % 4) * 3) * s
		draw_rect(Rect2(roundf(x / s) * s, roundf(y / s) * s, w, s),
			Color(1.0, 0.9, 0.7, 0.5 * gust))
		draw_rect(Rect2(roundf(x / s) * s + s * 2.0, roundf(y / s) * s + s, w * 0.5, s),
			Color(1.0, 0.9, 0.7, 0.3 * gust))

# ---------- battleground ----------
func _back_battle():
	_grad(0, BASE_H, Color("2b0d0a"), Color("e8742a"))
	_ridge(36, 16, 0.006, 0.7, Color(0.1, 0.04, 0.03, 0.7), 0.0)
	var sun := Vector2(size.x * 0.55, 176)
	draw_circle(sun, 110, Color(1, 0.6, 0.2, 0.12))
	draw_circle(sun, 78, Color(1, 0.65, 0.25, 0.25))
	draw_circle(sun, 52, Color(1, 0.75, 0.35, 0.8))
	for i in 4:
		var cx := size.x * (0.10 + 0.25 * i)
		for k in 5:
			var age := fposmod(t * 0.25 + k * 0.2 + i * 0.17, 1.0)
			var p := Vector2(cx + sin(age * 4.0 + i) * 10.0 + age * 24.0, 178.0 - age * 145.0)
			draw_circle(p, 11.0 + age * 25.0, Color(0.11, 0.07, 0.06, (1.0 - age) * 0.48))
	_anti_air_tracers()
	_draw_napalm_cloud_layer(false)
	_battle_skyline()
	_draw_napalm_cloud_layer(true)
	_draw_napalm_burning_zones()
	_distant_explosions()
	_air_raid()

func _build_battle_building_layout() -> Array:
	var templates: Array = [
		{"kind": "residence", "width": 64.0, "height": 55.0, "gap": 17.0, "aa": false},
		{"kind": "tower", "width": 49.0, "height": 137.0, "gap": 17.0, "aa": false},
		{"kind": "bulkhead", "width": 132.0, "height": 82.0, "gap": 18.0, "aa": true},
		{"kind": "residence", "width": 73.0, "height": 63.0, "gap": 18.0, "aa": false},
		{"kind": "tower", "width": 54.0, "height": 158.0, "gap": 16.0, "aa": false},
		{"kind": "bulkhead", "width": 120.0, "height": 73.0, "gap": 18.0, "aa": true},
		{"kind": "midrise", "width": 86.0, "height": 91.0, "gap": 17.0, "aa": false},
		{"kind": "bulkhead", "width": 128.0, "height": 78.0, "gap": 18.0, "aa": true},
		{"kind": "residence", "width": 59.0, "height": 48.0, "gap": 19.0, "aa": false},
		{"kind": "tower", "width": 51.0, "height": 121.0, "gap": 17.0, "aa": false},
	]
	var result: Array = []
	var x := -34.0
	var i := 0
	while x < size.x + 90.0:
		var spec: Dictionary = templates[i % templates.size()]
		var height := float(spec["height"]) + float((i * 7) % 11 - 5)
		result.append({
			"index": i,
			"x": x,
			"width": float(spec["width"]),
			"height": height,
			"kind": str(spec["kind"]),
			"aa": bool(spec["aa"]),
		})
		x += float(spec["width"]) + float(spec["gap"])
		i += 1

	# Remove the building closest to the centre to make a clear ground-level
	# firing gap between the two rooftop AA positions.
	var remove_position := -1
	var closest_to_centre := 1.0e20
	for position in result.size():
		var building: Dictionary = result[position]
		var centre := float(building["x"]) + float(building["width"]) * 0.5
		var distance := absf(centre - size.x * 0.5)
		if distance < closest_to_centre:
			closest_to_centre = distance
			remove_position = position
	if remove_position >= 0:
		var removed_building: Dictionary = result[remove_position]
		_battle_ground_aa_x_cache = float(removed_building["x"]) + float(removed_building["width"]) * 0.5
		result.remove_at(remove_position)
	else:
		_battle_ground_aa_x_cache = size.x * 0.5
	return result

func _build_battle_aa_sites(layout: Array) -> Array:
	var eligible: Array = []
	for building in layout:
		if not bool(building["aa"]):
			continue
		var x := float(building["x"])
		var centre := x + float(building["width"]) * 0.5
		if centre < -30.0 or centre > size.x + 30.0:
			continue
		eligible.append({
			"index": int(building["index"]),
			"x": centre,
			"roof_y": BATTLE_GROUND_Y - float(building["height"]),
			"ground": false,
		})

	# Put rooftop sources near opposite ends of the vista, not clustered around the middle.
	var selected: Array = []
	var selected_indices: Array = []
	for target_x in [size.x * 0.18, size.x * 0.82]:
		var best: Dictionary = {}
		var best_distance := 1.0e20
		for candidate in eligible:
			var candidate_index := int(candidate["index"])
			if selected_indices.has(candidate_index):
				continue
			var distance := absf(float(candidate["x"]) - target_x)
			if distance < best_distance:
				best_distance = distance
				best = candidate
		if not best.is_empty():
			best["source_id"] = selected.size()
			selected.append(best)
			selected_indices.append(int(best["index"]))

	# The third source fires from the central gap left by the removed building.
	selected.append({
		"index": -1,
		"x": _battle_ground_aa_x_cache,
		"roof_y": BATTLE_GROUND_Y - 4.0,
		"ground": true,
		"source_id": 2,
	})
	return selected

func _ensure_battle_cache():
	if _battle_cache_width >= 0.0 and absf(_battle_cache_width - size.x) < 0.5:
		return
	_battle_cache_width = size.x
	_battle_layout_cache = _build_battle_building_layout()
	_battle_aa_sites_cache = _build_battle_aa_sites(_battle_layout_cache)
	if _battle_mortar_events_cache.is_empty():
		for event_order in BATTLE_SCRIPTED_LOSSES.size():
			var kind := str(BATTLE_SCRIPTED_LOSSES[event_order])
			_battle_mortar_events_cache.append({
				"kind": kind,
				"speed": 0.0,
				"scale": 2.0 if kind != "jeep" else 1.9,
				"order": event_order,
				"phase": "pending",
			})
		_battle_loss_queue_index = 0
		_battle_active_loss_index = -1
		_battle_loss_cooldown = BATTLE_LOSS_INITIAL_DELAY
	_battle_strike_indices_cache.clear()
	_battle_strikes_cache.clear()
	_battle_hit_times_cache.clear()
	_battle_shotdown_state_cache.clear()

	var bombable_indices: Array = []
	for index in _battle_layout_cache.size():
		var candidate: Dictionary = _battle_layout_cache[index]
		if not bool(candidate["aa"]):
			bombable_indices.append(index)
	var strike_count := mini(BATTLE_STRIKE_COUNT, bombable_indices.size())
	for order in range(strike_count):
		var candidate_position := roundi(float(order + 1) * float(bombable_indices.size()) / float(strike_count + 1))
		candidate_position = clampi(candidate_position, 0, bombable_indices.size() - 1)
		var index := int(bombable_indices[candidate_position])
		if _battle_strike_indices_cache.has(index):
			continue
		_battle_strike_indices_cache.append(index)
		var building: Dictionary = _battle_layout_cache[index]
		var building_index := int(building["index"])
		var target_x := float(building["x"]) + float(building["width"]) * 0.5
		var release_elapsed := maxf(0.0, (size.x + 200.0 - (target_x + 68.0)) / BATTLE_JET_SPEED)
		var launch_time := BATTLE_STRIKE_FIRST + float(_battle_strikes_cache.size()) * BATTLE_STRIKE_SPACING
		var hit_time := launch_time + release_elapsed + BATTLE_BOMB_FALL
		_battle_strikes_cache.append({
			"index": building_index,
			"target_x": target_x,
			"launch": launch_time,
			"release": release_elapsed,
			"hit": hit_time,
		})
		_battle_hit_times_cache[building_index] = hit_time

	_battle_napalm_events_cache = _build_battle_napalm_events()

func _build_napalm_cloud_layers(rng: RandomNumberGenerator, target_x: float, burn_indices: Array) -> Dictionary:
	# Split one low-resolution pixel-art cloud into rear and front depth slices.
	# A couple of randomly selected burning buildings sit behind the front slices;
	# the rest of the skyline is drawn over the rear slice and occludes it.
	var front_bands: Array = []
	var front_candidates: Array = []
	for building in _battle_layout_cache:
		if not burn_indices.has(int(building["index"])):
			continue
		var bx := float(building["x"])
		var bw := float(building["width"])
		var centre := bx + bw * 0.5
		if absf(centre - target_x) <= 158.0:
			front_candidates.append(building)
	while front_bands.size() < mini(2, front_candidates.size()):
		var pick := rng.randi_range(0, front_candidates.size() - 1)
		var selected_building: Dictionary = front_candidates.pop_at(pick)
		front_bands.append(Vector2(float(selected_building["x"]) - target_x - 3.0,
			float(selected_building["x"]) + float(selected_building["width"]) - target_x + 3.0))

	var source_image: Image = BATTLE_NAPALM_CLOUD_ART.get_image()
	var back_image: Image = source_image.duplicate()
	var front_image := Image.create(source_image.get_width(), source_image.get_height(),
		false, Image.FORMAT_RGBA8)
	front_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var pixel_scale := float(PIXEL_ART.PX_BIG)
	var image_width := source_image.get_width()
	var image_height := source_image.get_height()
	for py in image_height:
		for px in image_width:
			var local_x := (float(px) + 0.5) * pixel_scale - float(image_width) * pixel_scale * 0.5
			var is_front := false
			for band in front_bands:
				if local_x >= band.x and local_x <= band.y:
					is_front = true
					break
			if is_front:
				front_image.set_pixel(px, py, source_image.get_pixel(px, py))
				back_image.set_pixel(px, py, Color(0.0, 0.0, 0.0, 0.0))
	return {
		"back": ImageTexture.create_from_image(back_image),
		"front": ImageTexture.create_from_image(front_image),
		"front_bands": front_bands,
	}

func _build_battle_napalm_events() -> Array:
	var candidates: Array = []
	for building in _battle_layout_cache:
		if not bool(building["aa"]):
			candidates.append(building)
	if candidates.is_empty():
		return []

	var rng := RandomNumberGenerator.new()
	rng.seed = int(_battle_shotdown_seed + 1296127041)
	var launch_windows := [Vector2(62.0, 118.0), Vector2(208.0, 278.0)]
	var events: Array = []
	var used_targets: Array = []
	for event_id in BATTLE_NAPALM_EVENT_COUNT:
		var target_pool: Array = []
		for candidate in candidates:
			var centre := float(candidate["x"]) + float(candidate["width"]) * 0.5
			if centre >= size.x * 0.18 and centre <= size.x * 0.82 and not used_targets.has(int(candidate["index"])):
				target_pool.append(candidate)
		if target_pool.is_empty():
			target_pool = candidates.duplicate()
		var target_building: Dictionary = target_pool[rng.randi_range(0, target_pool.size() - 1)]
		var target_index := int(target_building["index"])
		used_targets.append(target_index)
		var target_x := float(target_building["x"]) + float(target_building["width"]) * 0.5
		var direction := -1.0
		var start_x := size.x + 170.0
		var release_x := target_x - direction * 86.0
		var release_elapsed := absf(release_x - start_x) / BATTLE_NAPALM_JET_SPEED
		var launch_time := rng.randf_range(float(launch_windows[event_id].x), float(launch_windows[event_id].y))
		var release_time := launch_time + release_elapsed
		var hit_time := release_time + BATTLE_NAPALM_BOMB_FALL
		var burn_indices: Array = []
		for candidate in _battle_layout_cache:
			if bool(candidate["aa"]):
				continue
			var centre := float(candidate["x"]) + float(candidate["width"]) * 0.5
			if absf(centre - target_x) <= 145.0:
				burn_indices.append(int(candidate["index"]))
		if burn_indices.is_empty():
			burn_indices.append(target_index)
		var cloud_layers := _build_napalm_cloud_layers(rng, target_x, burn_indices)
		events.append({
			"id": event_id,
			"target_index": target_index,
			"target_x": target_x,
			"direction": direction,
			"start_x": start_x,
			"release_x": release_x,
			"launch": launch_time,
			"release": release_time,
			"hit": hit_time,
			"burn_duration": rng.randf_range(BATTLE_NAPALM_BURN_MIN, BATTLE_NAPALM_BURN_MAX),
			"burn_indices": burn_indices,
			"cloud_back_texture": cloud_layers["back"],
			"cloud_front_texture": cloud_layers["front"],
			"whistle_played": false,
			"impact_played": false,
		})
	return events

func _update_battle_napalm_audio(previous_time: float, current_time: float):
	for event_index in _battle_napalm_events_cache.size():
		var event: Dictionary = _battle_napalm_events_cache[event_index]
		if not bool(event["whistle_played"]) and previous_time < float(event["release"]) and current_time >= float(event["release"]):
			Sfx.play("mortar_whistle_far")
			event["whistle_played"] = true
		if not bool(event["impact_played"]) and previous_time < float(event["hit"]) and current_time >= float(event["hit"]):
			Sfx.play("mortar_far")
			if is_instance_valid(GameLog):
				GameLog.add("AIR RAID", "Phantom napalm strike ignited the skyline")
			event["impact_played"] = true
		_battle_napalm_events_cache[event_index] = event

func _battle_building_layout() -> Array:
	_ensure_battle_cache()
	return _battle_layout_cache

func _battle_building_count() -> int:
	return _battle_building_layout().size()

func _battle_strike_indices() -> Array:
	_ensure_battle_cache()
	return _battle_strike_indices_cache

func _battle_strike_data(order: int) -> Dictionary:
	_ensure_battle_cache()
	if order < 0 or order >= _battle_strikes_cache.size():
		return {}
	return _battle_strikes_cache[order]

func _battle_building_hit_time(index: int) -> float:
	_ensure_battle_cache()
	return float(_battle_hit_times_cache.get(index, -1.0))

func _distant_explosions():
	var events := [
		{"x": 0.07, "period": 12.4, "offset": 1.1, "scale": 0.68},
		{"x": 0.21, "period": 16.2, "offset": 7.0, "scale": 0.92},
		{"x": 0.38, "period": 13.5, "offset": 4.0, "scale": 0.78},
		{"x": 0.55, "period": 18.4, "offset": 10.5, "scale": 1.08},
		{"x": 0.74, "period": 14.8, "offset": 2.5, "scale": 0.88},
		{"x": 0.91, "period": 20.0, "offset": 13.0, "scale": 0.74},
	]
	for i in events.size():
		var event: Dictionary = events[i]
		var age := fposmod(t + float(event["offset"]), float(event["period"]))
		if age < 4.2:
			_draw_distant_blast(size.x * float(event["x"]), BATTLE_GROUND_Y - 10.0, age,
				float(event["scale"]), float(i) * 1.7)

func _draw_distant_blast(cx: float, ground_y: float, age: float, scale: float, seed: float):
	if age < 0.62:
		var k := age / 0.62
		var radius := (8.0 + k * 27.0) * scale
		draw_circle(Vector2(cx, ground_y - radius * 0.45), radius,
			Color(1.0, 0.3, 0.06, 0.78 * (1.0 - k * 0.55)))
		draw_circle(Vector2(cx, ground_y - radius * 0.55), radius * 0.58,
			Color(1.0, 0.78, 0.24, 0.92 * (1.0 - k)))
		for i in 5:
			var angle := float(i) * TAU / 5.0 + seed
			var reach := radius * (1.15 + 0.35 * sin(seed + float(i)))
			var origin := Vector2(cx, ground_y - radius * 0.5)
			draw_line(origin, origin + Vector2(cos(angle), sin(angle)) * reach,
				Color(1.0, 0.63, 0.18, 0.85 * (1.0 - k)), 2.0, true)
	for i in 5:
		var puff_age := age - float(i) * 0.2 - 0.1
		if puff_age < 0.0 or puff_age > 3.6:
			continue
		var drift := sin(seed + float(i) * 1.9 + puff_age * 1.5) * (8.0 + puff_age * 5.0)
		var px := cx + drift + float(i - 4) * 2.5
		var py := ground_y - 9.0 - puff_age * (20.0 + float(i % 3) * 2.0) - float(i % 3) * 3.0
		var puff_size := (7.0 + puff_age * 3.2 + float(i % 3) * 2.0) * scale
		var alpha := clampf(0.6 - puff_age * 0.15, 0.0, 0.6)
		draw_circle(Vector2(px, py), puff_size, Color(0.14, 0.095, 0.085, alpha))
	if age > 0.3 and int(age * 7.0 + seed) % 3 == 0:
		var ember_x := cx + sin(age * 7.0 + seed) * 18.0 * scale
		var ember_y := ground_y - 15.0 - fposmod(age * 34.0, 38.0)
		draw_rect(Rect2(ember_x, ember_y, 3.0 * scale, 3.0 * scale), Color(1.0, 0.55, 0.12, 0.75))

func _air_raid():
	var s: float = PIXEL_ART.PX_BIG
	var indices := _battle_strike_indices()
	for order in indices.size():
		var strike := _battle_strike_data(order)
		var elapsed := t - float(strike["launch"])
		var target_x := float(strike["target_x"])
		var release_elapsed := float(strike["release"])
		var jet_run := (size.x + 400.0) / BATTLE_JET_SPEED
		if elapsed >= 0.0 and elapsed <= jet_run:
			var x := size.x + 200.0 - elapsed * BATTLE_JET_SPEED
			var px := roundf(x / s) * s
			var py := roundf(38.0 / s) * s
			var jet_center := Vector2(px, py + 12.0)
			_draw_jet_sprite("f16", jet_center)
			_draw_jet_exhaust("f16", jet_center)
		var bomb_age := elapsed - release_elapsed
		if bomb_age >= 0.0 and bomb_age < BATTLE_BOMB_FALL:
			var progress := clampf(bomb_age / BATTLE_BOMB_FALL, 0.0, 1.0)
			var bx := lerpf(target_x + 68.0, target_x, progress)
			var by := lerpf(58.0, BATTLE_GROUND_Y - 18.0, progress)
			var drop_angle := Vector2(-68.0, BATTLE_GROUND_Y - 75.0).angle() - PI * 0.5
			_draw_f16_bomb(Vector2(bx, by), drop_angle, 1.0)
		var blast_age := t - float(strike["hit"])
		if blast_age >= 0.0 and blast_age < 4.5:
			_draw_distant_blast(target_x, BATTLE_GROUND_Y - 10.0, blast_age, 0.92, 30.0 + float(order))
	_draw_shotdown_jet()
	_draw_phantom_napalm_passes()

func _jet_art_point(center: Vector2, local_point: Vector2, rotation: float, scale: float,
		barrel_roll: float = 0.0) -> Vector2:
	# A barrel roll is rotation around the aircraft's nose-to-tail axis. It
	# foreshortens the wings in this plan view; it does NOT spin the whole sprite.
	var projected_point := local_point
	if absf(local_point.y) > 5.0:
		projected_point.y *= maxf(0.16, absf(cos(barrel_roll)))
	var point := center + projected_point.rotated(rotation) * scale
	var pixel := float(PIXEL_ART.PX_BIG)
	return Vector2(roundf(point.x / pixel) * pixel, roundf(point.y / pixel) * pixel)

func _draw_jet_art_polygon(center: Vector2, points: Array, color: Color, rotation: float,
		scale: float, barrel_roll: float = 0.0):
	var polygon := PackedVector2Array()
	for point in points:
		var local_point: Vector2 = point
		polygon.append(_jet_art_point(center, local_point, rotation, scale, barrel_roll))
	draw_colored_polygon(polygon, color)

func _draw_jet_art_line(center: Vector2, from_point: Vector2, to_point: Vector2, color: Color,
		rotation: float, scale: float, barrel_roll: float = 0.0):
	draw_line(_jet_art_point(center, from_point, rotation, scale, barrel_roll),
		_jet_art_point(center, to_point, rotation, scale, barrel_roll), color, 3.0, false)

# ---------- jets ----------
# The jets are real pixel-art sprites (PIXEL_ART.jet), drawn on the same 3 px art grid as the
# skyline, the fence and the player. They always fly right to left (nose left).
# kind: "f16" or "f4" (the Phantom). pitch_deg tips the nose down (a falling jet).
func _snap_px(p: Vector2) -> Vector2:
	var pixel := float(PIXEL_ART.PX_BIG)
	return Vector2(roundf(p.x / pixel) * pixel, roundf(p.y / pixel) * pixel)

# the middle of the jet's sprite, snapped to the pixel grid (so flames line up with it)
func _jet_anchor(kind: String, center: Vector2, pitch_deg: float) -> Vector2:
	var tex: Texture2D = PIXEL_ART.jet(kind, pitch_deg)
	var half := Vector2(tex.get_width(), tex.get_height()) * float(PIXEL_ART.PX_BIG) * 0.5
	return _snap_px(center - half) + half

func _draw_jet_sprite(kind: String, center: Vector2, pitch_deg: float = 0.0):
	var tex: Texture2D = PIXEL_ART.jet(kind, pitch_deg)
	var jet_size := Vector2(tex.get_width(), tex.get_height()) * float(PIXEL_ART.PX_BIG)
	draw_texture_rect(tex, Rect2(_jet_anchor(kind, center, pitch_deg) - jet_size * 0.5, jet_size), false)

# where the engine nozzle is on screen, and which way "straight back" points
func _jet_tail(kind: String, center: Vector2, pitch_deg: float) -> Dictionary:
	var pixel := float(PIXEL_ART.PX_BIG)
	var a := deg_to_rad(PIXEL_ART.jet_pitch_deg(pitch_deg))
	var rel: Vector2 = PIXEL_ART.JET_TAIL[kind]
	var anchor := _jet_anchor(kind, center, pitch_deg)
	# the sprite is mirrored (it flies right to left), so the tail is on the right
	var turned := Vector2(rel.x * cos(a) - rel.y * sin(a), rel.x * sin(a) + rel.y * cos(a))
	return {
		"pos": anchor + Vector2(-turned.x, turned.y) * pixel,
		"back": Vector2(cos(a), -sin(a)),
	}

func _flame_block(p: Vector2, color: Color):
	var pixel := float(PIXEL_ART.PX_BIG)
	draw_rect(Rect2(_snap_px(p - Vector2(pixel, pixel) * 0.5), Vector2(pixel, pixel)), color)

# The afterburner: a short flickering flame out of the nozzle. `damaged` = a ragged fire, plus
# flames licking over the back of the fuselage.
func _draw_jet_exhaust(kind: String, center: Vector2, pitch_deg: float = 0.0, damaged := false):
	var pixel := float(PIXEL_ART.PX_BIG)
	var tail := _jet_tail(kind, center, pitch_deg)
	var pos: Vector2 = tail["pos"]
	var back: Vector2 = tail["back"]
	var side := Vector2(-back.y, back.x)
	var flick := int(t * 18.0) % 3
	if not damaged:
		var count := 4 + flick + (1 if kind == "f4" else 0)
		for i in count:
			var color := Color("ffe9a0")
			if i >= count - 1:
				color = Color(0.93, 0.35, 0.4, 0.75)
			elif i >= 3:
				color = Color("e8561f")
			elif i >= 1:
				color = Color("ffb02e")
			_flame_block(pos + back * pixel * (float(i) + 0.5), color)
		return
	var count := 6 + flick * 2
	for i in count:
		var wobble := roundf(sin(t * 31.0 + float(i) * 2.3) * (0.4 + float(i) * 0.18))
		var color := Color("ffd35a")
		if i >= 5:
			color = Color("c93a18")
		elif i >= 2:
			color = Color("ff7a1f")
		_flame_block(pos + back * pixel * (float(i) + 0.5) + side * pixel * wobble, color)
	for j in 2:
		var lick := roundf(sin(t * 23.0 + float(j) * 3.1)) * 0.5 + 1.0
		_flame_block(pos - back * pixel * (4.0 + float(j) * 4.0) + side * pixel * lick,
			Color("ff8a2a") if int(t * 14.0 + float(j)) % 2 == 0 else Color("ffd35a"))

func _draw_f16_bomb(center: Vector2, rotation: float, scale: float):
	_draw_jet_art_polygon(center, [Vector2(-3, -7), Vector2(3, -7), Vector2(3, 4), Vector2(0, 9), Vector2(-3, 4)], Color("1a1b18"), rotation, scale)
	_draw_jet_art_polygon(center, [Vector2(-1, -4), Vector2(1, -4), Vector2(1, 3), Vector2(-1, 3)], Color("9a8b53"), rotation, scale)

func _draw_napalm_canister(center: Vector2, rotation: float):
	_draw_jet_art_polygon(center, [Vector2(-5, -10), Vector2(5, -10), Vector2(6, 5), Vector2(0, 12), Vector2(-6, 5)], Color("201a16"), rotation, 1.0)
	_draw_jet_art_polygon(center, [Vector2(-3, -7), Vector2(3, -7), Vector2(4, 4), Vector2(-4, 4)], Color("b45a24"), rotation, 1.0)
	_draw_jet_art_polygon(center, [Vector2(-3, -10), Vector2(3, -10), Vector2(2, -7), Vector2(-2, -7)], Color("d4b56b"), rotation, 1.0)

func _draw_phantom_napalm_passes():
	for event in _battle_napalm_events_cache:
		var launch_time := float(event["launch"])
		var elapsed := t - launch_time
		var start_x := float(event["start_x"])
		var speed := BATTLE_NAPALM_JET_SPEED
		var run_time := (size.x + 340.0) / speed
		if elapsed >= 0.0 and elapsed <= run_time:
			var jet_x := start_x + float(event["direction"]) * speed * elapsed
			var phantom_center := Vector2(roundf(jet_x / 3.0) * 3.0, BATTLE_NAPALM_JET_Y)
			_draw_jet_sprite("f4", phantom_center)
			_draw_jet_exhaust("f4", phantom_center)
		var bomb_age := t - float(event["release"])
		if bomb_age >= 0.0 and bomb_age <= BATTLE_NAPALM_BOMB_FALL:
			var progress := clampf(bomb_age / BATTLE_NAPALM_BOMB_FALL, 0.0, 1.0)
			var target_x := float(event["target_x"])
			var release_x := float(event["release_x"])
			var bx := lerpf(release_x, target_x, progress)
			var by := lerpf(BATTLE_NAPALM_JET_Y + 20.0, BATTLE_GROUND_Y - 20.0, progress)
			var bomb_angle := Vector2(target_x - release_x,
				BATTLE_GROUND_Y - BATTLE_NAPALM_JET_Y - 38.0).angle() - PI * 0.5
			_draw_napalm_canister(Vector2(bx, by), bomb_angle)
		var impact_age := t - float(event["hit"])
		if impact_age >= 0.0 and impact_age < 0.34:
			var flash := 1.0 - impact_age / 0.34
			var cx := float(event["target_x"])
			draw_rect(Rect2(cx - 39.0 * (1.0 - flash * 0.35), BATTLE_GROUND_Y - 15.0,
				78.0 * (1.0 - flash * 0.35), 9.0), Color(1.0, 0.43, 0.08, 0.72 * flash))
			draw_rect(Rect2(cx - 21.0 * (1.0 - flash * 0.3), BATTLE_GROUND_Y - 19.0,
				42.0 * (1.0 - flash * 0.3), 5.0), Color(1.0, 0.82, 0.34, 0.88 * flash))

func _draw_napalm_cloud_layer(foreground: bool):
	# Rear texture is drawn before the skyline; randomly selected building-width
	# slices are drawn after it. This interleaving makes the cloud feel volumetric.
	var pixel := float(PIXEL_ART.PX_BIG)
	for event in _battle_napalm_events_cache:
		var age := t - float(event["hit"])
		if age < 0.0 or age > BATTLE_NAPALM_CLOUD_LIFETIME:
			continue
		var cloud_texture: Texture2D = event["cloud_front_texture"] if foreground else event["cloud_back_texture"]
		if cloud_texture == null:
			continue
		var cx := float(event["target_x"])
		var growth := clampf(age / 0.9, 0.0, 1.0)
		growth = growth * growth * (3.0 - 2.0 * growth)
		var scale_x := (0.70 + growth * 0.30) * BATTLE_NAPALM_CLOUD_SIZE
		var scale_y := (0.72 + growth * 0.28) * BATTLE_NAPALM_CLOUD_SIZE
		var cloud_width := float(cloud_texture.get_width()) * pixel * scale_x
		var cloud_height := float(cloud_texture.get_height()) * pixel * scale_y
		var rise := minf(age, 1.8) * 3.0
		var drift := sin(t * 0.48 + float(event["id"]) * 2.0) * (1.0 + minf(age, 3.0) * 0.35)
		var draw_x := roundf((cx - cloud_width * 0.5 + drift) / pixel) * pixel
		var draw_y := roundf((BATTLE_GROUND_Y - 5.0 - cloud_height - rise) / pixel) * pixel
		var cloud_rect := Rect2(draw_x, draw_y, cloud_width, cloud_height)
		if not foreground:
			_draw_napalm_bloom(cx, draw_y + cloud_height * 0.53, cloud_width, cloud_height, age)
		var fade := 1.0 - clampf((age - 7.0) / 4.0, 0.0, 1.0)
		var smoke_mix := clampf((age - 4.0) / 6.5, 0.0, 0.52)
		var tint := Color(1.0 - smoke_mix * 0.26, 1.0 - smoke_mix * 0.42,
			1.0 - smoke_mix * 0.52, fade * (0.93 if foreground else 0.86))
		if not foreground:
			# A dark, offset underside gives the fire mass depth against the skyline.
			var shadow_rect := Rect2(draw_x, draw_y + pixel * 2.0, cloud_width, cloud_height)
			draw_texture_rect(cloud_texture, shadow_rect, false, Color(0.30, 0.095, 0.045, fade * 0.34))
		draw_texture_rect(cloud_texture, cloud_rect, false, tint)

		# The ground shock front is deliberately blocky and quickly fades beneath the cloud.
		if age < 0.64 and not foreground:
			var wave := clampf(age / 0.64, 0.0, 1.0)
			var wave_width := 54.0 + wave * 236.0
			var wave_alpha := (1.0 - wave) * 0.42
			draw_rect(Rect2(roundf((cx - wave_width * 0.5) / pixel) * pixel,
				BATTLE_GROUND_Y - 15.0, roundf(wave_width / pixel) * pixel, 6.0),
				Color(0.72, 0.19, 0.055, wave_alpha))

		# Smoke rolls out of the upper fire cloud in chunky pixel blocks.
		if age > 1.35 and not foreground:
			var smoke_age := minf(age - 1.35, 7.0)
			for puff in 7:
				var phase := fposmod(smoke_age * 0.22 + float(puff) * 0.137, 1.0)
				var puff_x := cx + sin(t * 0.62 + float(puff) * 1.71) * (14.0 + smoke_age * 3.2)
				puff_x += float(puff - 3) * 12.0
				var puff_y := BATTLE_GROUND_Y - 120.0 - phase * 42.0 - float(puff % 3) * 8.0
				var puff_w := 12.0 + float(puff % 3) * 6.0
				var puff_h := 6.0 + float(puff % 2) * 3.0
				var puff_alpha := fade * 0.34 * (1.0 - phase * 0.45)
				var smoke_color := Color("382820") if puff % 2 == 0 else Color("503025")
				draw_rect(Rect2(roundf((puff_x - puff_w * 0.5) / pixel) * pixel,
					roundf(puff_y / pixel) * pixel, puff_w, puff_h),
					Color(smoke_color.r, smoke_color.g, smoke_color.b, puff_alpha))

		# A few detached incandescent flecks give the cloud a turbulent edge.
		if age < 2.6 and foreground:
			for ember in 9:
				var ember_phase := fposmod(age * (1.05 + float(ember % 3) * 0.18) + float(ember) * 0.113, 1.0)
				var ember_x := cx + sin(float(ember) * 2.17 + age * 1.4) * (38.0 + ember_phase * 92.0)
				var ember_y := BATTLE_GROUND_Y - 40.0 - ember_phase * (82.0 + float(ember % 4) * 11.0)
				var ember_size := 3.0 if ember % 3 == 0 else 6.0
				draw_rect(Rect2(roundf(ember_x / pixel) * pixel, roundf(ember_y / pixel) * pixel,
					ember_size, 3.0), Color("ff9a2c", fade * 0.82))

func _draw_napalm_bloom(cx: float, cy: float, cloud_width: float, cloud_height: float, age: float):
	# A brief pixelated flash followed by a warmer, wider glow. The glow is drawn
	# in the rear pass so distant buildings naturally occlude part of the light.
	if age < 0.0 or age > 3.0:
		return
	var pixel := float(PIXEL_ART.PX_BIG)
	var glow_fade := 1.0 - clampf(age / 3.0, 0.0, 1.0)
	var pulse := 1.0 + sin(minf(age, 1.5) * 4.0) * 0.045
	var glow_w := cloud_width * 1.22 * pulse
	var glow_h := cloud_height * 1.28 * pulse
	var glow_rect := Rect2(
		roundf((cx - glow_w * 0.5) / pixel) * pixel,
		roundf((cy - glow_h * 0.5) / pixel) * pixel,
		roundf(glow_w / pixel) * pixel,
		roundf(glow_h / pixel) * pixel)
	draw_texture_rect(BATTLE_NAPALM_BLOOM_ART, glow_rect, false,
		Color(1.0, 0.76, 0.46, 0.62 * glow_fade))
	# The impact flash expands quickly and fades before the longer fire-cloud phase.
	if age < 0.42:
		var flash := 1.0 - clampf(age / 0.42, 0.0, 1.0)
		var flash_w := cloud_width * (1.08 + (1.0 - flash) * 0.24)
		var flash_h := cloud_height * (0.92 + (1.0 - flash) * 0.18)
		var flash_rect := Rect2(
			roundf((cx - flash_w * 0.5) / pixel) * pixel,
			roundf((cy - flash_h * 0.5) / pixel) * pixel,
			roundf(flash_w / pixel) * pixel,
			roundf(flash_h / pixel) * pixel)
		draw_texture_rect(BATTLE_NAPALM_BLOOM_ART, flash_rect, false,
			Color(1.0, 0.96, 0.79, 0.88 * flash))
		var core_w := roundf((cloud_width * 0.18) / pixel) * pixel
		var core_h := roundf((cloud_height * 0.14) / pixel) * pixel
		draw_rect(Rect2(roundf((cx - core_w * 0.5) / pixel) * pixel,
			roundf((cy - core_h * 0.5) / pixel) * pixel, core_w, core_h),
			Color(1.0, 0.94, 0.72, 0.58 * flash))


func _draw_napalm_burning_zones():
	for event in _battle_napalm_events_cache:
		var age := t - float(event["hit"])
		var duration := float(event["burn_duration"])
		if age < 0.0 or age > duration:
			continue
		var fade := clampf(minf(1.0, (duration - age) / 5.0), 0.0, 1.0)
		for building_index in event["burn_indices"]:
			for building in _battle_layout_cache:
				if int(building["index"]) != int(building_index):
					continue
				var bx := float(building["x"])
				var bw := float(building["width"])
				var top_y := BATTLE_GROUND_Y - float(building["height"])
				var base_y := BATTLE_GROUND_Y - 2.0
				var glow_alpha := fade * (0.18 + 0.04 * sin(t * 2.0 + float(building_index)))
				draw_rect(Rect2(bx + 3.0, base_y - 13.0, bw - 6.0, 13.0),
					Color(0.94, 0.22, 0.035, glow_alpha))
				var flame_count := maxi(2, int(bw / 30.0))
				for patch in flame_count:
					var phase := t * 6.2 + float(patch) * 1.83 + float(building_index) * 0.71
					var flame_x := bx + 7.0 + float(patch) * (bw - 14.0) / float(maxi(1, flame_count - 1))
					var flame_h := 8.0 + (0.5 + 0.5 * sin(phase)) * 18.0
					var flame_w := 5.0 + float(patch % 2) * 2.0
					var flame_y := base_y - 3.0
					draw_rect(Rect2(flame_x - 1.0, flame_y - flame_h, flame_w + 2.0, flame_h),
						Color("8c341a") * Color(1, 1, 1, fade * 0.85))
					draw_rect(Rect2(flame_x, flame_y - flame_h + 3.0, flame_w, flame_h - 3.0),
						Color("ef6b20") * Color(1, 1, 1, fade * 0.94))
					if patch % 2 == 0:
						draw_rect(Rect2(flame_x + 1.0, flame_y - flame_h + 7.0, 2.0, maxf(3.0, flame_h * 0.35)),
							Color("ffb13b") * Color(1, 1, 1, fade * 0.82))
				# Some flame tongues reach the roofline; the cloud itself has already
				# been layered behind and in front of different buildings above.
				if int(age * 2.2 + float(building_index)) % 3 != 0:
					var roof_phase := t * 4.8 + float(building_index) * 1.3
					var roof_h := 8.0 + (0.5 + 0.5 * sin(roof_phase)) * 12.0
					draw_rect(Rect2(bx + bw * 0.34, top_y - roof_h, bw * 0.32, roof_h),
						Color("d95a1d") * Color(1, 1, 1, fade * 0.76))
				# A pair of blocky soot puffs keeps the fire readable from a distance.
				for smoke_index in 2:
					var phase := fposmod(t * 0.42 + float(smoke_index) * 0.53 + float(building_index) * 0.17, 1.0)
					var smoke_x := bx + bw * (0.38 + float(smoke_index) * 0.29) + sin(t * 0.8 + float(building_index)) * 3.0
					var smoke_y := top_y - 10.0 - phase * 23.0
					var smoke_size := 4.0 + phase * 4.0
					draw_rect(Rect2(smoke_x - smoke_size, smoke_y - smoke_size,
						smoke_size * 2.0, smoke_size * 1.5),
						Color(0.13, 0.08, 0.065, fade * 0.42 * (1.0 - phase * 0.25)))

func _shotdown_jet_center(state: Dictionary, at_time: float) -> Vector2:
	var elapsed := at_time - float(state["launch"])
	return Vector2(float(state["start_center_x"]) - BATTLE_SHOTDOWN_JET_SPEED * elapsed,
		float(state["center_y"]))

func _shotdown_lead_solution(state: Dictionary, shot_time: float) -> Dictionary:
	# Solve the interception equation for a straight projectile against the
	# jet's horizontal movement. The round aims ahead; it never curves in flight.
	var muzzle: Vector2 = state["muzzle"]
	var plane_now := _shotdown_jet_center(state, shot_time)
	var target_velocity := Vector2(-BATTLE_SHOTDOWN_JET_SPEED, 0.0)
	var relative := plane_now - muzzle
	var projectile_speed := BATTLE_AA_PROJECTILE_SPEED
	var a := target_velocity.length_squared() - projectile_speed * projectile_speed
	var b := 2.0 * relative.dot(target_velocity)
	var c := relative.length_squared()
	var discriminant := maxf(0.0, b * b - 4.0 * a * c)
	var flight_time := (-b - sqrt(discriminant)) / (2.0 * a)
	flight_time = maxf(0.0, flight_time)
	var intercept := plane_now + target_velocity * flight_time
	return {
		"direction": (intercept - muzzle).normalized(),
		"flight_time": flight_time,
		"intercept": intercept,
		"impact_time": shot_time + flight_time,
	}

func _shotdown_state() -> Dictionary:
	if not _battle_shotdown_state_cache.is_empty():
		return _battle_shotdown_state_cache
	var sites := _battle_aa_sites()
	if sites.is_empty():
		return {}

	# One randomly selected AA position commits a complete normal-sized burst.
	# The chosen jet crosses the visible middle of the vista during that burst.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_battle_shotdown_seed + roundi(size.x) * 31)
	var source_id := rng.randi_range(0, sites.size() - 1)
	var site: Dictionary = sites[source_id]
	var muzzle := Vector2(float(site["x"]), float(site["roof_y"]) - 2.0)
	var jet_launch_time := BATTLE_SHOTDOWN_FIRST
	var center_y := BATTLE_SHOTDOWN_JET_Y + BATTLE_SHOTDOWN_JET_HEIGHT * 0.5
	var start_center_x := size.x + 200.0 - BATTLE_SHOTDOWN_JET_WIDTH * 0.5
	var target_center_x := clampf(float(site["x"]) + rng.randf_range(-size.x * 0.08, size.x * 0.08),
		size.x * 0.47, size.x * 0.78)
	var first_impact_time := jet_launch_time + (start_center_x - target_center_x) / BATTLE_SHOTDOWN_JET_SPEED
	var first_impact_point := Vector2(target_center_x, center_y)
	var first_flight_time := muzzle.distance_to(first_impact_point) / BATTLE_AA_PROJECTILE_SPEED
	var fire_time := first_impact_time - first_flight_time
	var burst_duration := float(BATTLE_AA_ROUNDS_PER_BURST - 1) * BATTLE_AA_SHOT_SPACING

	var state := {
		"event": 0,
		"source_id": source_id,
		"muzzle": muzzle,
		"launch": jet_launch_time,
		"start_center_x": start_center_x,
		"center_y": center_y,
		"fire": fire_time,
		"burst_duration": burst_duration,
	}
	var first_solution := _shotdown_lead_solution(state, fire_time)
	var last_shot_time := fire_time + burst_duration
	var last_solution := _shotdown_lead_solution(state, last_shot_time)
	state["first_hit"] = float(first_solution["impact_time"])
	state["hit"] = float(last_solution["impact_time"])
	# From the first hit to the crash the jet only goes DOWN (see _shotdown_pose).
	state["fall_total"] = float(state["hit"]) - float(state["first_hit"]) + BATTLE_SHOTDOWN_FALL_DURATION
	state["crash_y"] = BATTLE_GROUND_Y - 14.0
	_battle_shotdown_state_cache = state
	return _battle_shotdown_state_cache

func _append_shotdown_aa_burst(state: Dictionary, outer_points: PackedVector2Array,
		core_points: PackedVector2Array, pixel: float):
	var fire_time := float(state["fire"])
	var burst_duration := float(state["burst_duration"])
	var elapsed := t - fire_time
	var first_shot := maxi(0, ceili((elapsed - BATTLE_AA_TRAVEL_WINDOW) / BATTLE_AA_SHOT_SPACING))
	var last_shot := mini(BATTLE_AA_ROUNDS_PER_BURST - 1, floori(elapsed / BATTLE_AA_SHOT_SPACING))
	for shot in range(first_shot, last_shot + 1):
		if not _is_aa_tracer_round_visible(shot):
			continue
		var shot_time := fire_time + float(shot) * BATTLE_AA_SHOT_SPACING
		var age := t - shot_time
		var solution := _shotdown_lead_solution(state, shot_time)
		if age < 0.0 or age > float(solution["flight_time"]):
			continue
		var direction: Vector2 = solution["direction"]
		var muzzle: Vector2 = state["muzzle"]
		var head := muzzle + direction * BATTLE_AA_PROJECTILE_SPEED * age
		var tail := head - direction * BATTLE_AA_TRAIL_LENGTH
		head = Vector2(roundf(head.x / pixel) * pixel, roundf(head.y / pixel) * pixel)
		tail = Vector2(roundf(tail.x / pixel) * pixel, roundf(tail.y / pixel) * pixel)
		outer_points.append(tail)
		outer_points.append(head)
		core_points.append(tail)
		core_points.append(head)

func _draw_shotdown_hit_sparks(state: Dictionary):
	var fire_time := float(state["fire"])
	for shot in range(BATTLE_AA_ROUNDS_PER_BURST):
		if not _is_aa_tracer_round_visible(shot):
			continue
		var shot_time := fire_time + float(shot) * BATTLE_AA_SHOT_SPACING
		var solution := _shotdown_lead_solution(state, shot_time)
		var impact_age := t - float(solution["impact_time"])
		if impact_age < 0.0 or impact_age > 0.105:
			continue
		var fade := 1.0 - impact_age / 0.105
		var impact: Vector2 = solution["intercept"]
		draw_circle(impact, 5.0 * fade + 2.0, Color(1.0, 0.82, 0.42, 0.88 * fade))
		draw_circle(impact, 2.0 * fade + 1.0, Color(1.0, 1.0, 0.83, fade))
		for spark in 4:
			var angle := float(spark) * TAU / 4.0 + float(shot % 3) * 0.28
			var ray := Vector2(cos(angle), sin(angle)) * (5.0 + 7.0 * fade)
			draw_line(impact, impact + ray, Color(1.0, 0.55, 0.16, fade), 2.0, false)

# Where the shot-down jet is, and how far its nose points down (degrees).
# Before the first hit it flies straight. After it, it only goes DOWN: a little slower, sinking
# faster and faster, and the nose tips further and further down until it reaches the ground.
# No spinning and no rolling.
func _shotdown_pose(state: Dictionary, at_time: float) -> Dictionary:
	var first_hit := float(state["first_hit"])
	if at_time <= first_hit:
		return {"pos": _shotdown_jet_center(state, at_time), "pitch": 0.0}
	var total := float(state["fall_total"])
	var da := minf(at_time - first_hit, total)
	var k := da / total
	var start := _shotdown_jet_center(state, first_hit)
	var vx0 := BATTLE_SHOTDOWN_JET_SPEED
	var drop := float(state["crash_y"]) - start.y
	var x := start.x - vx0 * (da - 0.85 * da * da / (2.0 * total))
	var y := start.y + drop * pow(k, 2.4)
	var vx := vx0 * (1.0 - 0.85 * k)
	var vy := drop * 2.4 * pow(k, 1.4) / total
	return {"pos": Vector2(x, y), "pitch": clampf(rad_to_deg(atan2(vy, vx)), 0.0, 70.0)}

# The trail it leaves from the first hit on: dark smoke that spreads and drifts up, with a
# bright fire right behind the engine (bigger after the final hit) and falling embers.
# Each puff is worked out from the jet's path at the moment it was emitted, so nothing is stored.
func _draw_shotdown_trail(state: Dictionary):
	var pixel := float(PIXEL_ART.PX_BIG)
	var first_hit := float(state["first_hit"])
	var hit := float(state["hit"])
	var crash_time := hit + BATTLE_SHOTDOWN_FALL_DURATION
	if t - crash_time > 6.6:
		return
	var step := 0.05
	var count := int((minf(t, crash_time) - first_hit) / step)
	for i in range(0, count + 1):
		var emit_time := first_hit + float(i) * step
		var age := t - emit_time
		if age > 6.5:
			continue
		var pose := _shotdown_pose(state, emit_time)
		var tail := _jet_tail("f16", pose["pos"], pose["pitch"])
		var tail_pos: Vector2 = tail["pos"]
		var after_hit := emit_time >= hit
		var rnd := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		# smoke: spreads, rises and drifts back, fading out
		var smoke_blocks := clampf(1.6 + age * 1.1, 1.6, 7.0) * (1.0 if after_hit else 0.7)
		var smoke_side := maxf(pixel, roundf(smoke_blocks) * pixel)
		var smoke_pos := tail_pos + Vector2(age * 7.0 + (rnd - 0.5) * 6.0, -age * 10.0)
		var grey := 0.09 + 0.05 * rnd + age * 0.02
		draw_rect(Rect2(_snap_px(smoke_pos - Vector2(smoke_side, smoke_side) * 0.5),
			Vector2(smoke_side, smoke_side)),
			Color(grey, grey * 0.85, grey * 0.8, clampf(0.72 - age * 0.105, 0.0, 0.72)))
		# fire right behind the engine
		if age < 0.8:
			var f := age / 0.8
			var fire_side := pixel * (2.0 if (f < 0.35 and after_hit) else 1.0)
			var color := Color("ff8a2a")
			if f < 0.2:
				color = Color("ffe08a")
			elif f >= 0.5:
				color = Color("d8421c")
			color.a = 0.95 * (1.0 - f)
			var fire_pos := tail_pos + Vector2((rnd - 0.5) * pixel * 2.0, -age * 8.0)
			draw_rect(Rect2(_snap_px(fire_pos - Vector2(fire_side, fire_side) * 0.5),
				Vector2(fire_side, fire_side)), color)
		# burning bits falling away
		if after_hit and i % 3 == 0 and age < 1.6:
			var ember := tail_pos + Vector2((rnd - 0.5) * 12.0 + age * 6.0, age * age * 28.0)
			draw_rect(Rect2(_snap_px(ember), Vector2(pixel, pixel)),
				Color(1.0, 0.55 + 0.3 * rnd, 0.14, clampf(1.0 - age / 1.6, 0.0, 1.0)))

func _draw_shotdown_jet():
	var state := _shotdown_state()
	if state.is_empty():
		return
	var launch_time := float(state["launch"])
	var first_hit_time := float(state["first_hit"])
	var final_hit_time := float(state["hit"])
	var crash_time := final_hit_time + BATTLE_SHOTDOWN_FALL_DURATION
	if t < launch_time:
		return
	if t > first_hit_time:
		_draw_shotdown_trail(state)
	if t < crash_time:
		var pose := _shotdown_pose(state, t)
		var center: Vector2 = pose["pos"]
		var pitch: float = pose["pitch"]
		_draw_jet_sprite("f16", center, pitch)
		_draw_jet_exhaust("f16", center, pitch, t >= first_hit_time)
		_draw_shotdown_hit_sparks(state)
		var since_hit := t - final_hit_time
		if since_hit >= 0.0 and since_hit < 0.14:
			var flash := 1.0 - since_hit / 0.14
			draw_circle(center, 10.0 + 7.0 * (1.0 - flash), Color(1.0, 0.72, 0.28, flash * 0.82))
			draw_circle(center, 4.0 + 3.0 * (1.0 - flash), Color(1.0, 0.98, 0.78, flash))
		return
	var crash_pose := _shotdown_pose(state, crash_time)
	var crash_center: Vector2 = crash_pose["pos"]
	var crash_age := t - crash_time
	if crash_age < 4.5:
		_draw_distant_blast(crash_center.x, BATTLE_GROUND_Y - 8.0, crash_age,
			0.52, 8.0 + float(state["event"]))

func _battle_aa_sites() -> Array:
	_ensure_battle_cache()
	return _battle_aa_sites_cache

func _aa_tracking_angle(site_index: int, at_time: float) -> float:
	# The mount sweeps slowly across the sky. Every round keeps the angle it
	# had when fired, so each tracer travels in a perfectly straight line.
	var source_bias := [-0.10, 0.11, 0.0]
	var sweep := sin(at_time * 0.72 + float(site_index) * 1.37) * 0.22
	return -PI * 0.5 + source_bias[site_index] + sweep

func _is_aa_tracer_round_visible(shot: int) -> bool:
	if BATTLE_AA_VISIBLE_TRACERS_PER_BURST >= BATTLE_AA_ROUNDS_PER_BURST:
		return true
	var slot := roundi(float(shot) * float(BATTLE_AA_VISIBLE_TRACERS_PER_BURST - 1) / float(BATTLE_AA_ROUNDS_PER_BURST - 1))
	var selected_shot := roundi(float(slot) * float(BATTLE_AA_ROUNDS_PER_BURST - 1) / float(BATTLE_AA_VISIBLE_TRACERS_PER_BURST - 1))
	return selected_shot == shot

func _anti_air_tracers():
	var sites := _battle_aa_sites()
	if sites.size() < 3:
		return

	var draw_offset := maxf(0.0, size.y - BASE_H)
	var outer_points := PackedVector2Array()
	var core_points := PackedVector2Array()
	var pixel := float(PIXEL_ART.PX_BIG)
	var shotdown := _shotdown_state()
	var shotdown_source := int(shotdown.get("source_id", -1))
	var special_fire := float(shotdown.get("fire", -100000.0))
	var special_end := special_fire + float(shotdown.get("burst_duration", 0.0)) + BATTLE_AA_TRAVEL_WINDOW

	for site in sites:
		var source_id := int(site["source_id"])
		var muzzle := Vector2(float(site["x"]), float(site["roof_y"]) - 2.0)

		# For the chosen interceptor, this is a real 64-round AA burst. Each
		# selected tracer uses its own lead solution against the moving jet.
		if source_id == shotdown_source and t >= special_fire and t <= special_end:
			_append_shotdown_aa_burst(shotdown, outer_points, core_points, pixel)
			continue

		var first_start := float(BATTLE_AA_SOURCE_FIRST_STARTS[source_id])
		var source_cycle := float(BATTLE_AA_SOURCE_CYCLES[source_id])
		if t < first_start:
			continue

		# Each position owns its own repeating burst schedule. The different cycles
		# allow bursts to overlap naturally instead of forcing the guns to take turns.
		var burst_number := int(floor((t - first_start) / source_cycle))
		var burst_start := first_start + float(burst_number) * source_cycle
		var elapsed_since_burst := t - burst_start
		var burst_duration := float(BATTLE_AA_ROUNDS_PER_BURST - 1) * BATTLE_AA_SHOT_SPACING
		if elapsed_since_burst > burst_duration + BATTLE_AA_TRAVEL_WINDOW:
			continue

		var first_shot := maxi(0, ceili((elapsed_since_burst - BATTLE_AA_TRAVEL_WINDOW) / BATTLE_AA_SHOT_SPACING))
		var last_shot := mini(BATTLE_AA_ROUNDS_PER_BURST - 1, floori(elapsed_since_burst / BATTLE_AA_SHOT_SPACING))
		if last_shot < first_shot:
			continue

		for shot in range(first_shot, last_shot + 1):
			if not _is_aa_tracer_round_visible(shot):
				continue
			var shot_time := burst_start + float(shot) * BATTLE_AA_SHOT_SPACING
			var age := t - shot_time
			var angle := _aa_tracking_angle(source_id, shot_time)
			var direction := Vector2(cos(angle), sin(angle))
			var head := muzzle + direction * BATTLE_AA_PROJECTILE_SPEED * age
			# Let rounds travel until they physically leave the full background
			# canvas; there is no short sky-band lifetime or fade-out cutoff.
			if head.y + draw_offset < -BATTLE_AA_TRAIL_LENGTH:
				continue
			var tail := head - direction * BATTLE_AA_TRAIL_LENGTH
			head = Vector2(roundf(head.x / pixel) * pixel, roundf(head.y / pixel) * pixel)
			tail = Vector2(roundf(tail.x / pixel) * pixel, roundf(tail.y / pixel) * pixel)
			outer_points.append(tail)
			outer_points.append(head)
			core_points.append(tail)
			core_points.append(head)

	if outer_points.size() >= 2:
		draw_multiline(outer_points, Color(1.0, 0.36, 0.11, 0.88), 3.0, false)
		draw_multiline(core_points, Color(1.0, 0.91, 0.69, 1.0), 1.0, false)

func _battle_skyline():
	var layout := _battle_building_layout()
	for building in layout:
		var index := int(building["index"])
		_battle_building(index, float(building["x"]), float(building["width"]),
			float(building["height"]), str(building["kind"]), _battle_building_hit_time(index))

func _distant_battlefield():
	# Keep the road, wrecks and convoy in the same vista lane as the earlier versions.
	_ensure_battle_cache()
	var ground_y := 174.0
	var vehicle_ground_y := ground_y + BATTLE_VEHICLE_VERTICAL_OFFSET
	draw_rect(Rect2(0.0, ground_y, size.x, 16.0), Color(0.12, 0.075, 0.065, 0.72))
	draw_rect(Rect2(0.0, ground_y, size.x, 2.0), Color(0.48, 0.22, 0.12, 0.42))
	for i in range(0, int(size.x / 54.0) + 1):
		var lx := float(i) * 54.0 + 18.0
		draw_rect(Rect2(lx, ground_y + 9.0, 18.0, 1.0), Color(0.72, 0.48, 0.28, 0.28))
	_draw_persistent_battle_wrecks(vehicle_ground_y)
	_draw_battle_traffic(vehicle_ground_y)
	_draw_battle_scripted_vehicles(vehicle_ground_y)
	_draw_battle_vehicle_blasts()

func _battle_vehicle_width(kind: String, scale: float) -> float:
	var base_width := 48.0
	if kind == "truck":
		base_width = 64.0
	elif kind == "tank":
		base_width = 62.0
	return base_width * scale

func _draw_battle_traffic(ground_y: float):
	var current_wave := maxi(0, floori(_battle_elapsed / BATTLE_TRAFFIC_CYCLE))
	var first_wave := maxi(0, current_wave - 2)
	var view_bounds := _battle_visible_x_bounds()

	for wave_index in range(first_wave, current_wave + 1):
		var wave_start := float(wave_index) * BATTLE_TRAFFIC_CYCLE
		for entry_index in BATTLE_TRAFFIC_SEQUENCE.size():
			var entry: Dictionary = BATTLE_TRAFFIC_SEQUENCE[entry_index]
			var kind := str(entry["kind"])
			var speed := float(entry["speed"])
			var scale := float(entry["scale"])
			var width := _battle_vehicle_width(kind, scale)
			var spawn_time := wave_start + float(entry["spawn"])
			if _battle_elapsed < spawn_time:
				continue

			var elapsed := _battle_elapsed - spawn_time
			var vehicle_x := -width + elapsed * speed
			var vehicle_visible := vehicle_x + width >= view_bounds.x and vehicle_x <= view_bounds.y
			var travel_distance := size.x + width * 2.0
			if elapsed * speed <= travel_distance and vehicle_visible:
				_military_vehicle_at(kind, vehicle_x, ground_y, scale, speed, elapsed)

func _draw_battle_scripted_vehicles(ground_y: float):
	for event in _battle_mortar_events_cache:
		if str(event.get("phase", "pending")) != "flight":
			continue
		if not _battle_event_target_is_visible(event):
			continue
		var vehicle_x := float(event["vehicle_x"])
		var width := float(event["width"])
		var kind := str(event["kind"])
		var scale := float(event["scale"])
		var speed := float(event["speed"])
		var flight_elapsed := float(event["flight_elapsed"])
		_military_vehicle_at(kind, vehicle_x, ground_y, scale, speed, flight_elapsed)
		var time_to_impact := maxf(0.0, BATTLE_MORTAR_FLIGHT_TIME - flight_elapsed)
		_draw_mortar_vehicle_shell(float(event["target_x"]) + width * 0.52,
			ground_y, time_to_impact, int(event["order"]))

func _draw_persistent_battle_wrecks(ground_y: float):
	var view_bounds := _battle_visible_x_bounds()
	for event in _battle_mortar_events_cache:
		if str(event.get("phase", "pending")) != "wreck":
			continue
		var target_x := float(event["target_x"])
		var width := float(event["width"])
		if target_x + width < view_bounds.x or target_x > view_bounds.y:
			continue
		var age := _battle_elapsed - float(event["impact_time"])
		_draw_mortar_vehicle_aftermath(str(event["kind"]), target_x, ground_y,
			age, int(event["order"]), float(event["scale"]))

func _battle_visible_x_bounds() -> Vector2:
	var level_node := get_parent()
	if level_node != null:
		var camera := level_node.get("cam") as Camera2D
		if camera != null:
			var zoom_x := maxf(0.001, camera.zoom.x)
			var half_width := get_viewport_rect().size.x / (2.0 * zoom_x)
			var center_x := camera.get_screen_center_position().x
			return Vector2(maxf(0.0, center_x - half_width), minf(size.x, center_x + half_width))
	return Vector2(0.0, size.x)

func _battle_event_target_is_visible(event: Dictionary) -> bool:
	var view_bounds := _battle_visible_x_bounds()
	var vehicle_x := float(event.get("vehicle_x", event.get("target_x", 0.0)))
	var width := float(event.get("width", 0.0))
	return vehicle_x + width >= view_bounds.x and vehicle_x <= view_bounds.y

func _update_battle_mortar_events(delta: float):
	if _battle_active_loss_index >= 0:
		var active_event: Dictionary = _battle_mortar_events_cache[_battle_active_loss_index]
		if not _battle_event_target_is_visible(active_event):
			return

		var previous_flight_elapsed := float(active_event["flight_elapsed"])
		var previous_vehicle_x := float(active_event["vehicle_x"])
		var flight_elapsed := minf(BATTLE_MORTAR_FLIGHT_TIME, previous_flight_elapsed + delta)
		active_event["flight_elapsed"] = flight_elapsed
		active_event["vehicle_x"] = minf(float(active_event["target_x"]),
			float(active_event["spawn_x"]) + float(active_event["speed"]) * flight_elapsed)
		if not _battle_event_target_is_visible(active_event):
			active_event["flight_elapsed"] = previous_flight_elapsed
			active_event["vehicle_x"] = previous_vehicle_x
			return

		if not bool(active_event.get("whistle_played", false)) and flight_elapsed >= BATTLE_MORTAR_FLIGHT_TIME * 0.48:
			Sfx.play("mortar_whistle_far")
			active_event["whistle_played"] = true

		if flight_elapsed >= BATTLE_MORTAR_FLIGHT_TIME:
			_detonate_battle_vehicle(active_event)
			_battle_mortar_events_cache[_battle_active_loss_index] = active_event
			_battle_active_loss_index = -1
			_battle_loss_cooldown = _battle_loss_rng.randf_range(
				BATTLE_LOSS_INTERVAL.x, BATTLE_LOSS_INTERVAL.y)
		else:
			_battle_mortar_events_cache[_battle_active_loss_index] = active_event
		return

	if _battle_loss_queue_index >= _battle_mortar_events_cache.size():
		return

	_battle_loss_cooldown = maxf(0.0, _battle_loss_cooldown - delta)
	if _battle_loss_cooldown > 0.0:
		return

	var event: Dictionary = _battle_mortar_events_cache[_battle_loss_queue_index]
	if _start_battle_vehicle_mortar(event):
		_battle_mortar_events_cache[_battle_loss_queue_index] = event
		_battle_active_loss_index = _battle_loss_queue_index
		_battle_loss_queue_index += 1

func _start_battle_vehicle_mortar(event: Dictionary) -> bool:
	var view_bounds := _battle_visible_x_bounds()
	var view_width := view_bounds.y - view_bounds.x
	if view_width < 300.0:
		return false

	var kind := str(event["kind"])
	var scale := float(event["scale"])
	var width := _battle_vehicle_width(kind, scale)
	var target_min := view_bounds.x + 28.0
	var target_max := view_bounds.y - width - 24.0
	if target_max <= target_min:
		return false

	# Each casualty is positioned from the live camera bounds, not a fixed map X.
	# The vehicle enters and is struck entirely inside the current view.
	var target_fraction := _battle_loss_rng.randf_range(0.44, 0.72)
	var target_x := lerpf(target_min, target_max, target_fraction)
	var speed := 132.0
	match kind:
		"truck":
			speed = _battle_loss_rng.randf_range(72.0, 88.0)
		"tank":
			speed = _battle_loss_rng.randf_range(48.0, 62.0)
		_:
			speed = _battle_loss_rng.randf_range(132.0, 158.0)

	var spawn_x := target_x - speed * BATTLE_MORTAR_FLIGHT_TIME
	if spawn_x < view_bounds.x + 12.0:
		spawn_x = view_bounds.x + 12.0
		speed = maxf(24.0, (target_x - spawn_x) / BATTLE_MORTAR_FLIGHT_TIME)

	event["width"] = width
	event["speed"] = speed
	event["spawn_x"] = spawn_x
	event["vehicle_x"] = spawn_x
	event["target_x"] = target_x
	event["flight_elapsed"] = 0.0
	event["whistle_played"] = false
	event["phase"] = "flight"
	return true

func _detonate_battle_vehicle(event: Dictionary):
	var kind := str(event["kind"])
	var target_x := float(event["target_x"])
	var width := float(event["width"])
	var ground_y := 174.0 + BATTLE_VEHICLE_VERTICAL_OFFSET
	var blast_pos := Vector2(target_x + width * 0.52, ground_y - 5.0)
	event["phase"] = "wreck"
	event["impact_time"] = _battle_elapsed
	event["blast"] = _make_battle_vehicle_blast(blast_pos, kind, width)

	var level_node := get_parent()
	if level_node != null:
		var camera := level_node.get("cam") as Camera2D
		if camera != null:
			camera.shake(4.5, 0.30)
		var current_flash := float(level_node.get("flash"))
		level_node.set("flash", maxf(current_flash, 0.18))
	Sfx.play("mortar_far")
	if is_instance_valid(GameLog):
		GameLog.add("BOMB", "mortar destroyed a %s in the visible distant convoy" % kind)

func _make_battle_vehicle_blast(pos: Vector2, kind: String, vehicle_width: float) -> Dictionary:
	var blast := {"pos": pos, "age": 0.0, "kind": kind, "puffs": [], "debris": [], "parts": [], "seed": _battle_loss_rng.randi()}
	for i in 22:
		var plume_band := i % 3
		var puff_x := randf_range(-24.0, 24.0) if plume_band != 1 else randf_range(-10.0, 10.0)
		var puff_y := randf_range(-82.0, -35.0) if plume_band == 0 else randf_range(-44.0, -8.0)
		blast["puffs"].append({
			"p": Vector2(puff_x, puff_y) * BATTLE_VEHICLE_BLAST_SCALE,
			"v": Vector2(randf_range(-15.0, 15.0), -randf_range(18.0, 48.0)) * BATTLE_VEHICLE_BLAST_SCALE,
			"age": 0.0,
			"life": randf_range(2.8, 5.8),
			"sz": randf_range(7.0, 12.0),
		})

	for i in 14:
		var angle := randf() * TAU
		var speed := randf_range(90.0, 260.0) * BATTLE_VEHICLE_BLAST_SCALE
		blast["debris"].append({
			"p": pos,
			"v": Vector2(cos(angle), sin(angle) * 0.6) * speed,
			"h": 0.0,
			"vz": randf_range(220.0, 460.0) * BATTLE_VEHICLE_BLAST_SCALE,
			"sz": randi_range(1, 3),
			"col": Color("4d2f16") if randf() < 0.6 else Color("2a170a"),
		})

	var width := vehicle_width
	match kind:
		"jeep":
			_add_battle_vehicle_part(blast, "tire", Vector2(-width * 0.28, -5.0), Vector2(-86.0, -138.0), Vector2(10.0, 10.0), Color("171916"), -8.0)
			_add_battle_vehicle_part(blast, "tire", Vector2(width * 0.27, -5.0), Vector2(104.0, -156.0), Vector2(10.0, 10.0), Color("171916"), 9.0)
			_add_battle_vehicle_part(blast, "hood", Vector2(width * 0.23, -17.0), Vector2(-118.0, -184.0), Vector2(22.0, 8.0), Color("46513a"), -4.5)
			_add_battle_vehicle_part(blast, "panel", Vector2(-width * 0.08, -18.0), Vector2(52.0, -205.0), Vector2(15.0, 8.0), Color("313d2b"), 5.0)
		"truck":
			for wheel_index in range(4):
				var wheel_side := -1.0 if wheel_index < 2 else 1.0
				var axle_offset := -0.31 if wheel_index % 2 == 0 else -0.12
				_add_battle_vehicle_part(blast, "tire",
					Vector2(width * axle_offset, -5.0),
					Vector2(wheel_side * randf_range(76.0, 112.0), -randf_range(125.0, 170.0)),
					Vector2(11.0, 11.0), Color("151713"), wheel_side * 8.0)
			_add_battle_vehicle_part(blast, "hood", Vector2(width * 0.28, -16.0), Vector2(126.0, -186.0), Vector2(24.0, 9.0), Color("51503a"), 5.0)
			_add_battle_vehicle_part(blast, "cargo", Vector2(-width * 0.12, -21.0), Vector2(-92.0, -220.0), Vector2(30.0, 16.0), Color("424936"), -3.5)
			_add_battle_vehicle_part(blast, "panel", Vector2(width * 0.04, -13.0), Vector2(28.0, -246.0), Vector2(18.0, 7.0), Color("66533c"), 6.0)
		"tank":
			_add_battle_vehicle_part(blast, "turret", Vector2(0.0, -24.0), Vector2(46.0, -240.0), Vector2(27.0, 13.0), Color("4b5837"), 4.0)
			_add_battle_vehicle_part(blast, "barrel", Vector2(width * 0.18, -28.0), Vector2(122.0, -205.0), Vector2(27.0, 5.0), Color("343e2b"), 5.5)
			_add_battle_vehicle_part(blast, "track", Vector2(-width * 0.12, -6.0), Vector2(-116.0, -162.0), Vector2(29.0, 7.0), Color("1b2119"), -4.0)
			_add_battle_vehicle_part(blast, "panel", Vector2(-width * 0.25, -20.0), Vector2(-48.0, -224.0), Vector2(17.0, 8.0), Color("596246"), -7.0)
	return blast

func _add_battle_vehicle_part(blast: Dictionary, part_kind: String, offset: Vector2,
		velocity: Vector2, fragment_size: Vector2, color: Color, spin: float):
	blast["parts"].append({
		"kind": part_kind,
		"offset": offset * BATTLE_VEHICLE_BLAST_SCALE,
		"velocity": velocity * BATTLE_VEHICLE_BLAST_SCALE,
		"size": fragment_size * BATTLE_VEHICLE_BLAST_SCALE,
		"color": color,
		"spin": spin,
	})

func _age_battle_vehicle_blasts(delta: float):
	for event_index in _battle_mortar_events_cache.size():
		var event: Dictionary = _battle_mortar_events_cache[event_index]
		if not event.has("blast"):
			continue
		var blast: Dictionary = event["blast"]
		blast["age"] = float(blast["age"]) + delta
		for puff in blast["puffs"]:
			puff["age"] = float(puff["age"]) + delta
			var puff_velocity: Vector2 = puff["v"]
			puff_velocity *= pow(0.3, delta)
			puff_velocity.y -= 20.0 * BATTLE_VEHICLE_BLAST_SCALE * delta
			puff["v"] = puff_velocity
			var puff_position: Vector2 = puff["p"]
			puff["p"] = puff_position + puff_velocity * delta
		for debris in blast["debris"]:
			var debris_velocity: Vector2 = debris["v"]
			var debris_position: Vector2 = debris["p"]
			debris["p"] = debris_position + debris_velocity * delta
			debris["h"] = float(debris["h"]) + float(debris["vz"]) * delta
			debris["vz"] = float(debris["vz"]) - 1150.0 * BATTLE_VEHICLE_BLAST_SCALE * delta
			if float(debris["h"]) <= 0.0:
				debris["h"] = 0.0
				debris["vz"] = 0.0
				debris["v"] = Vector2.ZERO
		event["blast"] = blast
		_battle_mortar_events_cache[event_index] = event

func _draw_battle_vehicle_blasts():
	var view_bounds := _battle_visible_x_bounds()
	for event in _battle_mortar_events_cache:
		if not event.has("blast"):
			continue
		var blast: Dictionary = event["blast"]
		if float(blast["age"]) > BATTLE_VEHICLE_BLAST_LIFETIME:
			continue
		var pos: Vector2 = blast["pos"]
		if pos.x < view_bounds.x - 210.0 or pos.x > view_bounds.y + 210.0:
			continue
		_draw_battle_vehicle_blast(blast)

func _draw_battle_vehicle_blast(blast: Dictionary):
	var age := float(blast["age"])
	var pos: Vector2 = blast["pos"]
	var scale := BATTLE_VEHICLE_BLAST_SCALE
	var block := 5.0

	# Distant version of the field mortar's expanding ground shock ring.
	if age < 0.62:
		var k := age / 0.62
		var radius := (16.0 + 104.0 * k) * scale
		var ring := PackedVector2Array()
		for i in 33:
			var angle := TAU * float(i) / 32.0
			ring.append(pos + Vector2(cos(angle) * radius, sin(angle) * radius * 0.58))
		draw_polyline(ring, Color(1.0, 0.82, 0.52, 0.58 * (1.0 - k)), 2.0, false)

	# A broad fireball with a bright core, lifted slightly by the blast.
	if age < 0.78:
		var k := age / 0.78
		var radius := 104.0 * scale * (1.0 - pow(1.0 - k, 2.0)) * (1.0 - 0.24 * k)
		var center := pos + Vector2(0.0, -18.0 * scale * k)
		var n := int(radius / block) + 1
		for gy in range(-n, n + 1):
			for gx in range(-n, n + 1):
				var off := Vector2(gx, gy) * block
				var distance := Vector2(off.x, off.y / 0.76).length() / maxf(radius, 1.0)
				if distance > 1.0:
					continue
				var col := Color("d74718")
				if distance < 0.32:
					col = Color("fff2be")
				elif distance < 0.68:
					col = Color("ffad2d")
				col.a = 1.0 - k * k
				draw_rect(Rect2(center + off - Vector2.ONE * block * 0.5, Vector2.ONE * block), col)

	_draw_battle_mushroom_cloud(pos, age, scale, int(blast["seed"]))

	# Extra independent smoke billows use the same rising-puff motion as mortar blasts.
	for puff in blast["puffs"]:
		var life := float(puff["life"])
		var f := float(puff["age"]) / life
		if f >= 1.0 or age < 0.08:
			continue
		var puff_pos: Vector2 = pos + puff["p"]
		var puff_width := roundf((float(puff["sz"]) + f * 4.0) * 4.0 * scale)
		var grey := 0.12 + f * 0.18
		var col := Color(grey, grey, grey, 0.82 * (1.0 - f * f))
		var cx := roundf(puff_pos.x / 3.0) * 3.0
		var cy := roundf(puff_pos.y / 3.0) * 3.0
		draw_rect(Rect2(cx - puff_width / 2.0, cy - puff_width / 2.0 + 3.0,
			puff_width, puff_width - 6.0), col)
		draw_rect(Rect2(cx - puff_width / 2.0 + 3.0, cy - puff_width / 2.0,
			puff_width - 6.0, puff_width), col)

	var fade := clampf(2.9 - age, 0.0, 1.0)
	for debris in blast["debris"]:
		var debris_pos: Vector2 = debris["p"]
		var height := float(debris["h"])
		var debris_size := maxf(2.0, float(debris["sz"]) * 3.0 * scale)
		draw_rect(Rect2(debris_pos.x - debris_size / 2.0, debris_pos.y - debris_size / 4.0,
			debris_size, debris_size / 2.0), Color(0.0, 0.0, 0.0, 0.25 * fade))
		var debris_color: Color = debris["col"]
		debris_color.a = fade
		draw_rect(Rect2(debris_pos.x - debris_size / 2.0,
			debris_pos.y - height - debris_size / 2.0, debris_size, debris_size), debris_color)

	_draw_battle_vehicle_parts(blast, age)

func _draw_battle_mushroom_cloud(pos: Vector2, age: float, scale: float, seed: int):
	if age < 0.12:
		return
	var progress := clampf((age - 0.12) / 1.25, 0.0, 1.0)
	var fade := clampf(1.0 - maxf(0.0, age - 1.0) / 5.2, 0.0, 1.0)
	var stem_height := 92.0 * scale * progress
	var stem_width := (13.0 + 5.0 * progress) * scale
	var block := 6.0

	# Rising stem: thick, chunky, and narrow enough to read as a small mushroom plume.
	var segment_count := int(stem_height / block)
	for segment in range(segment_count):
		var rise := float(segment) * block
		var sway := sin(rise * 0.055 + age * 0.9 + float(seed % 17)) * (2.0 + progress * 3.0)
		var alpha := fade * (0.68 - 0.12 * float(segment % 3))
		var grey := 0.105 + 0.035 * float(segment % 3)
		var segment_width := stem_width + float((segment + seed) % 3) * 2.0
		draw_rect(Rect2(pos.x + sway - segment_width * 0.5,
			pos.y - 12.0 - rise, segment_width, block + 2.0), Color(grey, grey * 0.92, grey * 0.88, alpha))

	# Mushroom cap: layered blocky billows that widen as the plume rises.
	var cap_center := pos + Vector2(sin(age * 0.8 + float(seed)) * 3.0,
		-stem_height - 12.0 * scale)
	var cap_width := (48.0 + 36.0 * progress) * scale
	var cap_height := (18.0 + 8.0 * progress) * scale
	for row in range(4):
		var row_fraction := float(row) / 3.0
		var row_width := cap_width * (1.0 - row_fraction * 0.18)
		var row_height := maxf(5.0, cap_height * 0.30)
		var row_y := cap_center.y - cap_height * 0.36 + float(row) * row_height * 0.58
		var row_x := cap_center.x + sin(age * 1.1 + float(row) + float(seed)) * 2.0
		var shade := 0.11 + row_fraction * 0.055
		draw_rect(Rect2(row_x - row_width * 0.5, row_y, row_width, row_height),
			Color(shade, shade * 0.94, shade * 0.90, fade * (0.78 - row_fraction * 0.12)))
		draw_rect(Rect2(row_x - row_width * 0.34, row_y - 4.0, row_width * 0.68, 5.0),
			Color(shade + 0.035, shade + 0.025, shade + 0.02, fade * 0.58))

	# A dark underside gives the cap a rounded, mushroom-like silhouette.
	draw_rect(Rect2(cap_center.x - cap_width * 0.28, cap_center.y + cap_height * 0.20,
		cap_width * 0.56, 5.0), Color(0.075, 0.065, 0.06, fade * 0.80))

func _battle_rotated_rect(center: Vector2, fragment_size: Vector2, angle: float) -> PackedVector2Array:
	var half := fragment_size * 0.5
	var points := PackedVector2Array()
	points.append(center + Vector2(-half.x, -half.y).rotated(angle))
	points.append(center + Vector2(half.x, -half.y).rotated(angle))
	points.append(center + Vector2(half.x, half.y).rotated(angle))
	points.append(center + Vector2(-half.x, half.y).rotated(angle))
	return points

func _draw_battle_vehicle_parts(blast: Dictionary, age: float):
	if age > 2.8:
		return
	var pos: Vector2 = blast["pos"]
	var fade := clampf(1.0 - age / 2.8, 0.0, 1.0)
	for part in blast["parts"]:
		var center: Vector2 = pos + part["offset"] + part["velocity"] * age
		center.y += 0.5 * 360.0 * age * age
		var part_size: Vector2 = part["size"]
		var angle := float(part["spin"]) * age
		var color: Color = part["color"]
		color.a = fade
		match str(part["kind"]):
			"tire":
				var radius := maxf(3.0, part_size.x * 0.5)
				draw_circle(center, radius, Color(0.035, 0.04, 0.035, fade))
				draw_circle(center, radius * 0.42, Color(0.34, 0.32, 0.27, fade))
			"turret":
				draw_colored_polygon(_battle_rotated_rect(center, part_size, angle), color)
				var barrel_start := center + Vector2(part_size.x * 0.12, -part_size.y * 0.10).rotated(angle)
				var barrel_end := center + Vector2(part_size.x * 0.88, -part_size.y * 0.22).rotated(angle)
				draw_line(barrel_start, barrel_end, Color(0.13, 0.16, 0.12, fade), 4.0, false)
			"barrel":
				draw_colored_polygon(_battle_rotated_rect(center, part_size, angle), color)
			"track":
				draw_colored_polygon(_battle_rotated_rect(center, part_size, angle), color)
				draw_line(center + Vector2(-part_size.x * 0.35, 0.0).rotated(angle),
					center + Vector2(part_size.x * 0.35, 0.0).rotated(angle),
					Color(0.48, 0.48, 0.40, fade), 2.0, false)
			_:
				draw_colored_polygon(_battle_rotated_rect(center, part_size, angle), color)

func _military_vehicle_at(kind: String, x: float, ground_y: float, scale: float, speed: float, elapsed: float):
	# Faster, larger jeeps are deliberately placed behind slower convoy vehicles;
	# their higher speed lets them overtake naturally instead of spawning together.
	x = roundf(x / 2.0) * 2.0
	ground_y = roundf(ground_y / 2.0) * 2.0
	match kind:
		"jeep":
			_draw_military_jeep(x, ground_y, scale)
		"truck":
			_draw_military_truck(x, ground_y, scale)
		"tank":
			_draw_military_tank(x, ground_y, scale)

	var puff_phase := elapsed * (0.9 + speed * 0.004)
	for i in 2:
		var puff_age := fposmod(puff_phase + float(i) * 0.43, 1.0)
		var puff_x := x - 4.0 - puff_age * 13.0
		var puff_y := ground_y - 3.0 - puff_age * 5.0
		draw_circle(Vector2(puff_x, puff_y), 2.0 + puff_age * 2.2,
			Color(0.18, 0.13, 0.11, 0.22 * (1.0 - puff_age)))

func _draw_mortar_vehicle_shell(target_x: float, ground_y: float, time_to_impact: float, seed: int):
	if time_to_impact < 0.0 or time_to_impact > BATTLE_MORTAR_FLIGHT_TIME:
		return
	var progress := 1.0 - time_to_impact / BATTLE_MORTAR_FLIGHT_TIME
	var start := Vector2(target_x + 190.0, -150.0)
	var control := Vector2(target_x + 92.0, -22.0)
	var finish := Vector2(target_x, ground_y - 5.0)
	var inv := 1.0 - progress
	var pos := start * (inv * inv) + control * (2.0 * inv * progress) + finish * (progress * progress)
	var tangent := (control - start) * (2.0 * inv) + (finish - control) * (2.0 * progress)
	var direction := tangent.normalized()
	var tail := pos - direction * 19.0
	draw_line(tail - direction * 12.0, tail, Color(0.86, 0.80, 0.67, 0.22), 4.0, false)
	draw_line(tail, pos, Color("29221b"), 4.0, false)
	draw_line(tail, pos, Color("c7a36e"), 1.5, false)
	draw_circle(pos, 3.0, Color("f4d19a"))
	if progress > 0.82:
		draw_circle(pos + Vector2(0.0, 4.0), 5.0 + float(seed % 2), Color(0.16, 0.12, 0.09, 0.38))

func _draw_mortar_vehicle_aftermath(kind: String, target_x: float, ground_y: float, age: float, seed: int, scale: float):
	# Charred wrecks stay fixed in place for the rest of the level. The mortar
	# fireball is a separate effect; this method draws the permanent wreck/fire.
	var x := roundf(target_x / 2.0) * 2.0
	var gy := roundf(ground_y / 2.0) * 2.0
	var width := _battle_vehicle_width(kind, scale)
	var wreck_color := Color("211d18")
	var metal_color := Color("55483a")
	var hot_color := Color("9a3b1b")

	draw_rect(Rect2(x + 1.0, gy - 3.0, width - 2.0, 4.0), Color(0.025, 0.02, 0.018, 0.98))
	if kind == "tank":
		draw_rect(Rect2(x + 4.0, gy - 12.0, width - 9.0, 10.0), wreck_color)
		draw_rect(Rect2(x + width * 0.26, gy - 18.0, width * 0.36, 7.0), metal_color)
		draw_rect(Rect2(x + width * 0.30, gy - 21.0, width * 0.17, 4.0), hot_color)
		draw_rect(Rect2(x + 2.0, gy - 3.0, width - 5.0, 3.0), Color("090b08"))
		draw_line(Vector2(x + width * 0.58, gy - 16.0),
			Vector2(x + width * 0.90, gy - 27.0), wreck_color, 5.0)
		draw_rect(Rect2(x + width * 0.12, gy - 14.0, 9.0, 4.0), metal_color)
	elif kind == "truck":
		draw_rect(Rect2(x + 3.0, gy - 18.0, width - 7.0, 14.0), wreck_color)
		draw_rect(Rect2(x + 5.0, gy - 22.0, width - 14.0, 5.0), metal_color)
		draw_rect(Rect2(x + width * 0.70, gy - 14.0, width * 0.16, 8.0), Color("090b08"))
		draw_rect(Rect2(x + width * 0.14, gy - 16.0, width * 0.22, 4.0), hot_color)
		draw_line(Vector2(x + width * 0.38, gy - 18.0),
			Vector2(x + width * 0.52, gy - 25.0), metal_color, 4.0)
	else:
		draw_rect(Rect2(x + 6.0, gy - 13.0, width - 13.0, 9.0), wreck_color)
		draw_rect(Rect2(x + width * 0.25, gy - 20.0, width * 0.40, 8.0), metal_color)
		draw_rect(Rect2(x + width * 0.55, gy - 17.0, width * 0.19, 5.0), wreck_color)
		draw_rect(Rect2(x + width * 0.36, gy - 15.0, width * 0.20, 3.0), hot_color)
		draw_line(Vector2(x + width * 0.66, gy - 17.0),
			Vector2(x + width * 0.84, gy - 25.0), metal_color, 3.0)

	for wheel_x in [x + width * 0.23, x + width * 0.73]:
		draw_circle(Vector2(wheel_x, gy - 3.0), 4.0, Color("080907"))
		draw_circle(Vector2(wheel_x, gy - 3.0), 1.5, Color("51473a"))

	var center := Vector2(x + width * 0.53, gy - 12.0)
	var flame_a := 8.0 + 4.0 * sin(t * 12.0 + float(seed))
	var flame_b := 6.0 + 3.0 * sin(t * 15.0 + float(seed) * 1.9)
	var flame_c := 5.0 + 2.5 * sin(t * 10.0 + float(seed) * 2.7)
	draw_rect(Rect2(x + width * 0.34, gy - 9.0 - flame_c, 7.0, 10.0), Color(0.92, 0.20, 0.025, 0.94))
	draw_rect(Rect2(x + width * 0.36 + 2.0, gy - 8.0 - flame_c, 3.0, 6.0), Color(1.0, 0.82, 0.32, 1.0))
	draw_rect(Rect2(x + width * 0.49, gy - 13.0 - flame_a, 8.0, 14.0), Color(1.0, 0.29, 0.035, 0.98))
	draw_rect(Rect2(x + width * 0.51 + 2.0, gy - 11.0 - flame_a, 4.0, 9.0), Color(1.0, 0.86, 0.43, 1.0))
	draw_rect(Rect2(x + width * 0.68, gy - 10.0 - flame_b, 6.0, 11.0), Color(0.95, 0.22, 0.025, 0.90))
	draw_rect(Rect2(x + width * 0.69 + 1.0, gy - 8.0 - flame_b, 3.0, 6.0), Color(1.0, 0.73, 0.25, 1.0))

	# A bright ember bed under the wreck keeps it readable from a distance.
	draw_rect(Rect2(x + width * 0.30, gy - 4.0, width * 0.48, 2.0), Color(0.80, 0.19, 0.025, 0.72))
	for puff_index in 5:
		var puff_age := fposmod(t * 0.42 + float(seed) * 0.17 + float(puff_index) * 0.19, 1.0)
		var drift := sin(t * 0.72 + float(seed + puff_index) * 1.3) * (4.0 + puff_age * 7.0)
		var puff_x := center.x + drift + float(puff_index - 2) * 2.5
		var puff_y := gy - 20.0 - puff_age * 34.0 - float(puff_index % 2) * 4.0
		var puff_size := 6.0 + puff_age * 4.5 + float(puff_index % 2) * 2.0
		var alpha := 0.52 * (1.0 - puff_age * 0.48)
		draw_circle(Vector2(puff_x, puff_y), puff_size, Color(0.14, 0.105, 0.085, alpha))

	if int(t * 8.0 + float(seed) * 3.0) % 2 == 0:
		var ember_x := center.x + sin(t * 5.0 + float(seed)) * width * 0.19
		var ember_y := gy - 17.0 - fposmod(t * 22.0 + float(seed) * 7.0, 21.0)
		draw_rect(Rect2(roundf(ember_x / 2.0) * 2.0, roundf(ember_y / 2.0) * 2.0, 3.0, 4.0),
			Color(1.0, 0.62, 0.16, 0.96))

func _draw_military_jeep(x: float, ground_y: float, scale: float):
	var body := Color("35402a")
	var light := Color("586144")
	var dark := Color("1a2118")
	draw_rect(Rect2(x + 5.0 * scale, ground_y - 12.0 * scale, 38.0 * scale, 7.0 * scale), body)
	draw_rect(Rect2(x + 5.0 * scale, ground_y - 13.0 * scale, 38.0 * scale, 2.0 * scale), light)
	draw_rect(Rect2(x + 12.0 * scale, ground_y - 21.0 * scale, 19.0 * scale, 10.0 * scale), body)
	draw_rect(Rect2(x + 14.0 * scale, ground_y - 19.0 * scale, 6.0 * scale, 6.0 * scale), Color("6d8190"))
	draw_rect(Rect2(x + 22.0 * scale, ground_y - 19.0 * scale, 7.0 * scale, 6.0 * scale), Color("506477"))
	draw_rect(Rect2(x + 36.0 * scale, ground_y - 10.0 * scale, 6.0 * scale, 3.0 * scale), Color("c4a36a"))
	draw_rect(Rect2(x + 24.0 * scale, ground_y - 23.0 * scale, 3.0 * scale, 3.0 * scale), dark)
	draw_line(Vector2(x + 26.0 * scale, ground_y - 22.0 * scale),
		Vector2(x + 38.0 * scale, ground_y - 26.0 * scale), dark, 2.0 * scale)
	for wx in [13.0, 35.0]:
		draw_circle(Vector2(x + wx * scale, ground_y - 4.0 * scale), 4.0 * scale, dark)
		draw_circle(Vector2(x + wx * scale, ground_y - 4.0 * scale), 1.8 * scale, Color("77766a"))

func _draw_military_truck(x: float, ground_y: float, scale: float):
	var body := Color("3d4930")
	var dark := Color("1c241a")
	draw_rect(Rect2(x + 2.0 * scale, ground_y - 19.0 * scale, 39.0 * scale, 15.0 * scale), body)
	draw_rect(Rect2(x + 5.0 * scale, ground_y - 22.0 * scale, 33.0 * scale, 4.0 * scale), Color("596347"))
	for stripe in 4:
		draw_rect(Rect2(x + (9.0 + float(stripe) * 8.0) * scale,
			ground_y - 19.0 * scale, 2.0 * scale, 15.0 * scale), Color("303a27"))
	draw_rect(Rect2(x + 42.0 * scale, ground_y - 17.0 * scale, 17.0 * scale, 13.0 * scale), body)
	draw_rect(Rect2(x + 45.0 * scale, ground_y - 16.0 * scale, 10.0 * scale, 6.0 * scale), Color("65798a"))
	draw_rect(Rect2(x + 56.0 * scale, ground_y - 10.0 * scale, 4.0 * scale, 3.0 * scale), Color("c9a66b"))
	draw_rect(Rect2(x + 2.0 * scale, ground_y - 4.0 * scale, 58.0 * scale, 2.0 * scale), dark)
	for wx in [12.0, 34.0, 50.0]:
		draw_circle(Vector2(x + wx * scale, ground_y - 4.0 * scale), 4.0 * scale, dark)
		draw_circle(Vector2(x + wx * scale, ground_y - 4.0 * scale), 1.7 * scale, Color("7b796c"))

func _draw_military_tank(x: float, ground_y: float, scale: float):
	var body := Color("35412b")
	var dark := Color("171d16")
	draw_rect(Rect2(x + 3.0 * scale, ground_y - 11.0 * scale, 56.0 * scale, 10.0 * scale), dark)
	for wx in [10.0, 20.0, 30.0, 40.0, 50.0]:
		draw_circle(Vector2(x + wx * scale, ground_y - 5.0 * scale), 3.6 * scale, Color("6a7058"))
	draw_rect(Rect2(x + 8.0 * scale, ground_y - 17.0 * scale, 43.0 * scale, 8.0 * scale), body)
	draw_rect(Rect2(x + 23.0 * scale, ground_y - 22.0 * scale, 21.0 * scale, 7.0 * scale), Color("4b5837"))
	draw_rect(Rect2(x + 31.0 * scale, ground_y - 25.0 * scale, 6.0 * scale, 4.0 * scale), body)
	draw_rect(Rect2(x + 40.0 * scale, ground_y - 21.0 * scale, 20.0 * scale, 2.0 * scale), dark)
	draw_rect(Rect2(x + 9.0 * scale, ground_y - 16.0 * scale, 40.0 * scale, 2.0 * scale), Color("68724f"))
	draw_rect(Rect2(x + 3.0 * scale, ground_y - 2.0 * scale, 56.0 * scale, 2.0 * scale), Color("252d20"))

func _front_battle():
	# Like Overgrown's _front_green(), draw traffic in the foreground pass:
	# skyline stays behind it, the road is drawn first, and vehicles sit on top.
	_distant_battlefield()
	_helicopter()

func _battle_building(index: int, x: float, width: float, height: float, kind: String, hit_time: float):
	var base_y := BATTLE_GROUND_Y
	var age := t - hit_time if hit_time >= 0.0 else -1.0
	var body_color := Color("21100e") if index % 2 == 0 else Color("29120f")
	var top_y := base_y - height
	if age < 0.0:
		_draw_intact_building(index, x, top_y, width, height, kind, body_color)
		return
	if age < 0.72:
		_draw_intact_building(index, x, top_y, width, height, kind, body_color)
		var flash_size := 10.0 + age * 42.0
		var flash_center := Vector2(x + width * 0.53, top_y + 8.0)
		draw_circle(flash_center, flash_size, Color(1.0, 0.3, 0.06, 0.62 * (1.0 - age / 0.72)))
		draw_circle(flash_center, flash_size * 0.46, Color(1.0, 0.88, 0.52, 0.86 * (1.0 - age / 0.72)))
		return

	var lower_height := height * 0.61
	var remaining_height := lower_height
	if age >= 2.55:
		var collapse_progress := clampf((age - 2.55) / 4.8, 0.0, 1.0)
		collapse_progress = collapse_progress * collapse_progress * (3.0 - 2.0 * collapse_progress)
		remaining_height = lower_height * (1.0 - collapse_progress)
	if remaining_height > 1.0:
		draw_rect(Rect2(x, base_y - remaining_height, width, remaining_height), body_color)
		draw_rect(Rect2(x, base_y - remaining_height, width, 4.0), Color("3b1b16"))
		for row in range(2):
			for col in range(4):
				var wx := x + 9.0 + float(col) * maxf(12.0, (width - 23.0) / 4.0)
				var wy := base_y - remaining_height + 12.0 + float(row) * 17.0
				if wx + 5.0 < x + width - 3.0 and wy + 7.0 < base_y - 3.0:
					draw_rect(Rect2(wx, wy, 5.0, 7.0), Color(0.62, 0.25, 0.11, 0.38))

	if age < 2.75:
		var p := clampf((age - 0.72) / 2.03, 0.0, 1.0)
		var direction := 1.0 if index % 2 == 0 else -1.0
		var drift := p * p * width * 0.38 * direction
		var fall := p * p * height * 0.80
		var chunk_x := x + drift
		var chunk_y := top_y + fall
		var chunk_width := width * 0.76
		var chunk_height := height * 0.34
		var lean := p * 14.0 * direction
		var chunk := PackedVector2Array([
			Vector2(chunk_x + lean, chunk_y),
			Vector2(chunk_x + chunk_width + lean, chunk_y + 3.0),
			Vector2(chunk_x + chunk_width - lean * 0.35, chunk_y + chunk_height),
			Vector2(chunk_x - lean * 0.35, chunk_y + chunk_height - 3.0),
		])
		draw_colored_polygon(chunk, body_color)
		draw_line(chunk[0], chunk[1], Color("543027"), 3.0)
		for piece in 9:
			var piece_age := age - 0.82 - float(piece) * 0.12
			if piece_age < 0.0 or piece_age > 2.4:
				continue
			var side := -1.0 if piece % 2 == 0 else 1.0
			var dx := x + width * 0.48 + side * piece_age * (16.0 + float(piece % 4) * 4.0)
			var dy := top_y + piece_age * piece_age * (17.0 + float(piece % 3) * 4.0)
			draw_rect(Rect2(dx, dy, 4.0 + float(piece % 3), 4.0),
				Color("9a4b25" if piece % 2 == 0 else "5b3023"))

	var rubble_progress := clampf(age / 7.35, 0.0, 1.0)
	var rubble_height := 5.0 + rubble_progress * 17.0
	if age >= 1.45:
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 9.0, base_y), Vector2(x + width * 0.12, base_y - rubble_height * 0.65),
			Vector2(x + width * 0.35, base_y - rubble_height),
			Vector2(x + width * 0.62, base_y - rubble_height * 0.58),
			Vector2(x + width * 0.82, base_y - rubble_height * 0.86),
			Vector2(x + width + 9.0, base_y),
		]), Color("39201a"))
		draw_rect(Rect2(x + width * 0.13, base_y - rubble_height - 3.0, width * 0.22, 4.0), Color("5a3022"))
		draw_rect(Rect2(x + width * 0.64, base_y - rubble_height * 0.75, width * 0.25, 4.0), Color("4b271e"))

	for puff in 4:
		var puff_age := age - 0.82 - float(puff) * 0.28
		if puff_age < 0.0 or puff_age > 5.6:
			continue
		var px := x + width * 0.5 + sin(float(index + puff) + puff_age * 1.2) * (9.0 + puff_age * 5.0)
		var py := base_y - rubble_height - 5.0 - puff_age * 13.0
		var puff_size := 5.0 + puff_age * 2.8 + float(puff % 2) * 2.0
		var alpha := clampf(0.42 - puff_age * 0.075, 0.0, 0.42)
		draw_circle(Vector2(px, py), puff_size, Color(0.13, 0.09, 0.08, alpha))
	if age > 7.35 and age < 11.0:
		var ember := 0.35 + 0.25 * sin(t * 8.0 + float(index))
		draw_circle(Vector2(x + width * 0.56, base_y - 5.0), 3.0, Color(1.0, 0.36, 0.08, ember))

func _draw_intact_building(index: int, x: float, top_y: float, width: float, height: float, kind: String, body_color: Color):
	var outline := Color("120b0b")
	var roof := Color("49302b")
	draw_rect(Rect2(x, top_y, width, height), body_color)
	draw_rect(Rect2(x, top_y, width, 4.0), roof)
	match kind:
		"residence":
			draw_rect(Rect2(x - 3.0, top_y - 3.0, width + 6.0, 4.0), outline)
			draw_rect(Rect2(x + width * 0.72, top_y - 10.0, 4.0, 10.0), outline)
			draw_rect(Rect2(x + width * 0.72 - 2.0, top_y - 10.0, 8.0, 2.0), roof)
			for row in 2:
				for col in 3:
					var wx := x + 8.0 + float(col) * (width - 22.0) / 2.0
					var wy := top_y + 12.0 + float(row) * 18.0
					if wy + 8.0 < top_y + height - 4.0:
						draw_rect(Rect2(wx, wy, 6.0, 8.0), Color("bd7140") if (index + row + col) % 3 == 0 else Color("593024"))
			draw_rect(Rect2(x + width * 0.43, top_y + height - 15.0, 9.0, 15.0), Color("160e0c"))
		"tower":
			draw_rect(Rect2(x - 3.0, top_y + 2.0, width + 6.0, 4.0), outline)
			draw_rect(Rect2(x + width * 0.22, top_y + 7.0, width * 0.12, height - 10.0), Color("3b2522"))
			for row in range(int(height / 15.0)):
				var wy := top_y + 12.0 + float(row) * 15.0
				for col in 2:
					var wx := x + 9.0 + float(col) * (width - 23.0)
					draw_rect(Rect2(wx, wy, 6.0, 7.0), Color("c27b48", 0.65) if (row + col + index) % 4 == 0 else Color("694033"))
			draw_rect(Rect2(x + width * 0.48, top_y - 15.0, 3.0, 15.0), outline)
			draw_rect(Rect2(x + width * 0.48 - 4.0, top_y - 15.0, 11.0, 2.0), roof)
		"bulkhead":
			draw_rect(Rect2(x - 3.0, top_y + 5.0, width + 6.0, height - 5.0), body_color.lightened(0.06))
			draw_rect(Rect2(x - 5.0, top_y, width + 10.0, 7.0), Color("50403a"))
			for crenel in range(0, int(width) - 10, 17):
				draw_rect(Rect2(x + 5.0 + float(crenel), top_y - 5.0, 8.0, 6.0), Color("51413a"))
			draw_rect(Rect2(x + width * 0.32, top_y - 12.0, width * 0.36, 9.0), Color("32211d"))
			draw_rect(Rect2(x + width * 0.30, top_y - 14.0, width * 0.40, 3.0), Color("665047"))
			for slit in range(0, int(width) - 18, 24):
				draw_rect(Rect2(x + 10.0 + float(slit), top_y + 24.0, 10.0, 3.0), Color("bd8052", 0.62))
				draw_rect(Rect2(x + 10.0 + float(slit), top_y + 49.0, 10.0, 3.0), Color("a05f40", 0.48))
		"midrise":
			draw_rect(Rect2(x - 2.0, top_y - 4.0, width + 4.0, 6.0), roof)
			draw_rect(Rect2(x + width * 0.43, top_y + 3.0, 4.0, height - 5.0), Color("3b2522"))
			for row in range(int(height / 17.0)):
				var wy := top_y + 12.0 + float(row) * 17.0
				for col in 3:
					var wx := x + 8.0 + float(col) * (width - 22.0) / 2.0
					draw_rect(Rect2(wx, wy, 5.0, 7.0), Color("b56f42", 0.65) if (row + col + index) % 3 == 0 else Color("5a342b"))

func _helicopter():
	var s: float = PIXEL_ART.PX_BIG + 1.0
	var speed := 55.0
	var run := size.x + 500.0
	var cycle := run / speed + 12.0
	var tc := fposmod(t + 20.0, cycle)
	var x := -250.0 + tc * speed
	if x > size.x + 250.0:
		return
	var tex: Texture2D = PIXEL_ART.plane("heli")
	var bob := roundf(sin(t * 2.2) * 2.0) * s
	var px := roundf(x / s) * s
	var py := roundf((92.0 + bob) / s) * s
	draw_texture_rect(tex, Rect2(px, py, tex.get_width() * s, tex.get_height() * s), false)
	var long_blade := int(t * 24.0) % 2 == 0
	var blade := 30.0 if long_blade else 20.0
	draw_rect(Rect2(px + (18.0 - blade / 2.0 + 1.0) * s, py + 1.0 * s, blade * s, s), Color("1c1517"))
	var tail := 4.0 if int(t * 24.0) % 2 == 0 else 2.0
	draw_rect(Rect2(px, py + (5.0 - tail / 2.0) * s, s, tail * s), Color(0.1, 0.07, 0.07, 0.8))

# ---------- frostbite valley ----------
func _back_winter():
	_grad(0, BASE_H, Color("8fb8e0"), Color("eaf4fb"))
	for i in 5:
		_cloud(Vector2(_drift(i, 5.0 + i, 300.0), 30.0 + (i * 41) % 70), 0.9,
			Color(0.93, 0.95, 0.98, 0.9))
	_ridge(110, 24, 0.0045, 0.4, Color("b9cde0"), BASE_H)
	_ridge(135, 16, 0.006, 2.2, Color("d6e4f0"), BASE_H)
	_ridge(160, 10, 0.008, 4.0, Color("eef5fa"), BASE_H)

func _front_winter():
	draw_rect(Rect2(0, 176, size.x, 20), Color("f4f9fc"))
	var i := 0
	var x := 50.0
	while x < size.x + 60.0:
		_tree(x, 184.0, i)
		x += 150.0 + (i * 53) % 80
		i += 1
	# a far cabin with smoke
	var cx := size.x * 0.62
	draw_rect(Rect2(cx - 30, 150, 60, 30), Color("6b4a2e"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 38, 150), Vector2(cx + 38, 150), Vector2(cx, 126)]), Color("f4f9fc"))
	for k in 6:
		var age := fposmod(t * 0.3 + k * 0.17, 1.0)
		draw_circle(Vector2(cx + 14 + age * 20.0, 130 - age * 60.0), 5.0 + age * 12.0,
			Color(0.85, 0.88, 0.92, (1.0 - age) * 0.6))
