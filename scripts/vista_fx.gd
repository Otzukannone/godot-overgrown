extends Control
# Placeholder animated backdrop, drawn with shapes (no sprites yet).
# layer "back" sits behind the distant scenery, "front" in front of it.
# theme_id: green, island, desert, battle.

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const BASE_H := 190.0   # the scenery below is drawn for a 190px-tall band
const BATTLE_GROUND_Y := 188.0
const BATTLE_JET_SPEED := 155.0
const BATTLE_BOMB_FALL := 1.15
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
const BATTLE_SHOTDOWN_JET_SPEED := 142.0
const BATTLE_SHOTDOWN_JET_Y := 53.0
const BATTLE_SHOTDOWN_JET_WIDTH := 84.0
const BATTLE_SHOTDOWN_JET_HEIGHT := 33.0

const SKY_TOP := {
	"green": Color("3d9bff"), "island": Color("49b4ff"),
	"desert": Color("f0b868"), "battle": Color("2b0d0a"), "winter": Color("8fb8e0"),
}

var theme_id := "green"
var layer := "back"
var t := 0.0
var _redraw_accum := 0.0
var _battle_cache_width := -1.0
var _battle_layout_cache: Array = []
var _battle_strike_indices_cache: Array = []
var _battle_strikes_cache: Array = []
var _battle_hit_times_cache: Dictionary = {}
var _battle_aa_sites_cache: Array = []
var _battle_ground_aa_x_cache := 0.0
var _battle_shotdown_seed := 91271
var _battle_shotdown_state_cache: Dictionary = {}

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shotdown_rng := RandomNumberGenerator.new()
	shotdown_rng.randomize()
	_battle_shotdown_seed = shotdown_rng.randi()

func _process(delta):
	t += delta
	if theme_id == "battle":
		_redraw_accum += delta
		if _redraw_accum < BATTLE_REDRAW_INTERVAL:
			return
		_redraw_accum = fposmod(_redraw_accum, BATTLE_REDRAW_INTERVAL)
	queue_redraw()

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
	_battle_skyline()
	_distant_battlefield()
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
		var release_elapsed := maxf(0.0, (target_x - 72.0 + 200.0) / BATTLE_JET_SPEED)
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
			var x := -200.0 + elapsed * BATTLE_JET_SPEED
			var jet: Texture2D = PIXEL_ART.plane("jet")
			var px := roundf(x / s) * s
			var py := roundf(35.0 / s) * s
			draw_texture_rect(jet, Rect2(px, py, jet.get_width() * s, jet.get_height() * s), false)
			var flame := 3 + int(t * 17.0 + order) % 2 * 2
			draw_rect(Rect2(px - flame * s, py + 5.0 * s, flame * s, s), Color("ff9b27"))
			draw_rect(Rect2(px - (flame - 1) * s, py + 5.0 * s, (flame - 1) * s, s), Color("fff0a0"))
		var bomb_age := elapsed - release_elapsed
		if bomb_age >= 0.0 and bomb_age < BATTLE_BOMB_FALL:
			var bx := roundf(target_x / s) * s
			var by := roundf((74.0 + 66.0 * bomb_age + 20.0 * bomb_age * bomb_age) / s) * s
			draw_rect(Rect2(bx - s, by, 2.0 * s, 4.0 * s), Color("1c1517"))
			draw_rect(Rect2(bx - 2.0 * s, by - s, 4.0 * s, s), Color("1c1517"))
		var blast_age := t - float(strike["hit"])
		if blast_age >= 0.0 and blast_age < 4.5:
			_draw_distant_blast(target_x, BATTLE_GROUND_Y - 10.0, blast_age, 0.92, 30.0 + float(order))
	_draw_shotdown_jet()

func _shotdown_state() -> Dictionary:
	if not _battle_shotdown_state_cache.is_empty():
		return _battle_shotdown_state_cache
	var sites := _battle_aa_sites()
	if sites.is_empty():
		return {}

	var launch_time := BATTLE_SHOTDOWN_FIRST

	# Choose one AA source randomly for the level's interception. The fixed seed
	# keeps the choice stable across redraws instead of changing every frame.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_battle_shotdown_seed + roundi(size.x))
	var source_id := rng.randi_range(0, sites.size() - 1)
	var site: Dictionary = sites[source_id]
	var muzzle := Vector2(float(site["x"]), float(site["roof_y"]) - 2.0)
	var target_left_x := clampf(
		float(site["x"]) + rng.randf_range(-size.x * 0.10, size.x * 0.10),
		size.x * 0.06, size.x * 0.94)
	var target := Vector2(target_left_x + BATTLE_SHOTDOWN_JET_WIDTH * 0.5,
		BATTLE_SHOTDOWN_JET_Y + BATTLE_SHOTDOWN_JET_HEIGHT * 0.5)
	var travel_time := muzzle.distance_to(target) / BATTLE_AA_PROJECTILE_SPEED
	var hit_time := launch_time + (target_left_x + 200.0) / BATTLE_SHOTDOWN_JET_SPEED
	var fire_time := hit_time - travel_time
	_battle_shotdown_state_cache = {
		"event": 0,
		"source_id": source_id,
		"muzzle": muzzle,
		"target": target,
		"target_left_x": target_left_x,
		"launch": launch_time,
		"fire": fire_time,
		"hit": hit_time,
		"travel_time": travel_time,
	}
	return _battle_shotdown_state_cache

func _draw_jet_interception_tracer(state: Dictionary):
	var fire_time := float(state["fire"])
	var hit_time := float(state["hit"])
	if t < fire_time or t > hit_time:
		return
	var muzzle: Vector2 = state["muzzle"]
	var target: Vector2 = state["target"]
	var direction := (target - muzzle).normalized()
	var age := t - fire_time
	var head := muzzle + direction * BATTLE_AA_PROJECTILE_SPEED * age
	var tail := head - direction * BATTLE_AA_TRAIL_LENGTH
	var pixel := float(PIXEL_ART.PX_BIG)
	head = Vector2(roundf(head.x / pixel) * pixel, roundf(head.y / pixel) * pixel)
	tail = Vector2(roundf(tail.x / pixel) * pixel, roundf(tail.y / pixel) * pixel)
	draw_line(tail, head, Color(1.0, 0.36, 0.11, 0.92), 3.0, false)
	draw_line(tail, head, Color(1.0, 0.93, 0.72, 1.0), 1.0, false)
	if age < 0.055:
		draw_rect(Rect2(muzzle.x - pixel, muzzle.y - pixel, pixel * 2.0, pixel * 2.0),
			Color(1.0, 0.75, 0.35, 0.9))

func _draw_shotdown_jet():
	var state := _shotdown_state()
	if state.is_empty():
		return
	var launch_time := float(state["launch"])
	var hit_time := float(state["hit"])
	if t < launch_time:
		return

	var s: float = PIXEL_ART.PX_BIG
	var jet: Texture2D = PIXEL_ART.plane("jet")
	var speed := BATTLE_SHOTDOWN_JET_SPEED
	var target_left_x := float(state["target_left_x"])
	if t < hit_time:
		var elapsed := t - launch_time
		var x := -200.0 + elapsed * speed
		var px := roundf(x / s) * s
		var py := roundf(BATTLE_SHOTDOWN_JET_Y / s) * s
		draw_texture_rect(jet, Rect2(px, py, jet.get_width() * s, jet.get_height() * s), false)
		draw_rect(Rect2(px - 4.0 * s, py + 5.0 * s, 4.0 * s, s), Color("ffb02a"))
		_draw_jet_interception_tracer(state)
		return

	var fall_age := t - hit_time
	if fall_age < 1.75:
		var x := target_left_x + speed * 0.25 * fall_age
		var y := BATTLE_SHOTDOWN_JET_Y + 82.0 * fall_age
		var px := roundf(x / s) * s
		var py := roundf(y / s) * s
		draw_texture_rect(jet, Rect2(px, py, jet.get_width() * s, jet.get_height() * s), false)
		draw_rect(Rect2(px + 3.0 * s, py + 4.0 * s, 10.0 * s, 3.0 * s), Color("ff6a18"))
		draw_rect(Rect2(px + 8.0 * s, py + 5.0 * s, 5.0 * s, 2.0 * s), Color("fff0a0"))
		for i in 4:
			var puff_age := fall_age - float(i) * 0.18
			if puff_age < 0.0:
				continue
			var sx := x - 18.0 - puff_age * 19.0 + sin(t * 5.0 + i) * 5.0
			var sy := y - 4.0 - puff_age * 18.0
			var puff := 5.0 + puff_age * 3.0
			draw_circle(Vector2(sx, sy), puff,
				Color(0.16, 0.11, 0.1, clampf(0.62 - puff_age * 0.18, 0.0, 0.62)))
	if fall_age >= 1.0 and fall_age < 5.4:
		_draw_distant_blast(target_left_x + 60.0, BATTLE_GROUND_Y - 10.0, fall_age - 1.0, 0.78, 8.0 + float(state["event"]))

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
	for site in sites:
		var source_id := int(site["source_id"])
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

		var muzzle := Vector2(float(site["x"]), float(site["roof_y"]) - 2.0)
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
	draw_rect(Rect2(0.0, 174.0, size.x, 16.0), Color(0.12, 0.075, 0.065, 0.72))
	draw_rect(Rect2(0.0, 174.0, size.x, 2.0), Color(0.48, 0.22, 0.12, 0.42))
	for i in range(0, int(size.x / 54.0) + 1):
		var lx := float(i) * 54.0 + 18.0
		draw_rect(Rect2(lx, 183.0, 18.0, 1.0), Color(0.72, 0.48, 0.28, 0.28))
	_military_vehicle("jeep", 31.0, 38.0, 0.0, 1.05, 167.0)
	_military_vehicle("jeep", 31.0, 38.0, 2.8, 0.92, 167.0)
	_military_vehicle("truck", 25.0, 52.0, 7.0, 0.98, 166.0)
	_military_vehicle("tank", 17.0, 78.0, 18.0, 1.0, 168.0)

func _military_vehicle(kind: String, speed: float, pause: float, offset: float, scale: float, ground_y: float):
	var base_width := 48.0
	if kind == "truck":
		base_width = 64.0
	elif kind == "tank":
		base_width = 62.0
	var width := base_width * scale
	var travel := size.x + width * 2.0
	var cycle := travel / speed + pause
	var distance := fposmod(t + offset, cycle) * speed
	if distance > travel:
		return
	var x := -width + distance
	match kind:
		"jeep":
			_draw_military_jeep(x, ground_y, scale)
		"truck":
			_draw_military_truck(x, ground_y, scale)
		"tank":
			_draw_military_tank(x, ground_y, scale)
	for i in 2:
		var puff_age := fposmod(t * 0.75 + float(i) * 0.43 + offset, 1.0)
		var puff_x := x - 4.0 - puff_age * 13.0
		var puff_y := ground_y - 3.0 - puff_age * 5.0
		draw_circle(Vector2(puff_x, puff_y), 2.0 + puff_age * 2.2,
			Color(0.18, 0.13, 0.11, 0.22 * (1.0 - puff_age)))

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
		draw_circle(Vector2(x + wx * scale, ground_y - 3.0 * scale), 4.0 * scale, dark)
		draw_circle(Vector2(x + wx * scale, ground_y - 3.0 * scale), 1.8 * scale, Color("77766a"))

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
		draw_circle(Vector2(x + wx * scale, ground_y - 3.0 * scale), 4.0 * scale, dark)
		draw_circle(Vector2(x + wx * scale, ground_y - 3.0 * scale), 1.7 * scale, Color("7b796c"))

func _draw_military_tank(x: float, ground_y: float, scale: float):
	var body := Color("35412b")
	var dark := Color("171d16")
	draw_rect(Rect2(x + 3.0 * scale, ground_y - 13.0 * scale, 56.0 * scale, 10.0 * scale), dark)
	for wx in [10.0, 20.0, 30.0, 40.0, 50.0]:
		draw_circle(Vector2(x + wx * scale, ground_y - 8.0 * scale), 3.6 * scale, Color("6a7058"))
	draw_rect(Rect2(x + 8.0 * scale, ground_y - 17.0 * scale, 43.0 * scale, 8.0 * scale), body)
	draw_rect(Rect2(x + 23.0 * scale, ground_y - 22.0 * scale, 21.0 * scale, 7.0 * scale), Color("4b5837"))
	draw_rect(Rect2(x + 31.0 * scale, ground_y - 25.0 * scale, 6.0 * scale, 4.0 * scale), body)
	draw_rect(Rect2(x + 40.0 * scale, ground_y - 21.0 * scale, 20.0 * scale, 2.0 * scale), dark)
	draw_rect(Rect2(x + 9.0 * scale, ground_y - 16.0 * scale, 40.0 * scale, 2.0 * scale), Color("68724f"))

func _front_battle():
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
