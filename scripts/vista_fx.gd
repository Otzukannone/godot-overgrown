extends Control
# Placeholder animated backdrop, drawn with shapes (no sprites yet).
# layer "back" sits behind the distant scenery, "front" in front of it.
# theme_id: green, island, desert, battle.

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const BASE_H := 190.0   # the scenery below is drawn for a 190px-tall band
const SKY_TOP := {
	"green": Color("3d9bff"), "island": Color("49b4ff"),
	"desert": Color("f0b868"), "battle": Color("2b0d0a"), "winter": Color("8fb8e0"),
}

var theme_id := "green"
var layer := "back"
var t := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta):
	t += delta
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
	for i in 6:
		var cx := size.x * (0.08 + 0.17 * i)
		for k in 10:
			var age := fposmod(t * 0.25 + k * 0.1 + i * 0.13, 1.0)
			var p := Vector2(cx + sin(age * 5.0 + i) * 12.0 + age * 30.0, 178.0 - age * 160.0)
			draw_circle(p, 14.0 + age * 34.0, Color(0.11, 0.07, 0.06, (1.0 - age) * 0.55))
	_air_raid()

# Fighters and a bomber cross the sky now and then; the bomber drops a bomb that
# explodes on the horizon. Each one waits between passes (a "cycle" longer than the trip).
func _air_raid():
	var s: float = PIXEL_ART.PX_BIG
	var run := size.x + 400.0
	# two fighters on their own schedules
	for i in 2:
		var speed := 150.0 + i * 40.0
		var cycle := run / speed + 9.0 + i * 7.0
		var tc := fposmod(t + i * 11.0, cycle)
		var x := -200.0 + tc * speed
		if x > size.x + 200.0:
			continue
		var y := 40.0 + i * 24.0
		var jet: Texture2D = PIXEL_ART.plane("jet")
		var px := roundf(x / s) * s
		var py := roundf(y / s) * s
		draw_texture_rect(jet, Rect2(px, py, jet.get_width() * s, jet.get_height() * s), false)
		# afterburner flame that flickers between two sizes
		var fl := 3 + int(t * 14.0) % 2 * 2
		draw_rect(Rect2(px - fl * s, py + 5.0 * s, fl * s, s), Color("ffb02a"))
		draw_rect(Rect2(px - (fl - 1) * s, py + 5.0 * s, (fl - 1) * s, s), Color("fff0a0"))
	# the bomber (slower, higher) and its bomb
	var bspeed := 70.0
	var bcycle := run / bspeed + 14.0
	var bt := fposmod(t + 5.0, bcycle)
	var bx := -200.0 + bt * bspeed
	var by := 30.0
	var drop_x := size.x * 0.42
	var drop_t := (drop_x + 200.0) / bspeed
	var fall := 0.9
	if bx < size.x + 200.0:
		var bomber: Texture2D = PIXEL_ART.plane("bomber")
		draw_texture_rect(bomber, Rect2(roundf(bx / s) * s, roundf(by / s) * s,
			bomber.get_width() * s, bomber.get_height() * s), false)
		var blur := 5 if int(t * 20.0) % 2 == 0 else 3   # spinning propellers
		for ex in [19, 26]:
			draw_rect(Rect2(roundf(bx / s) * s + (ex + 1) * s, roundf(by / s) * s + (14 - blur / 2) * s,
				s, blur * s), Color(0.3, 0.2, 0.2, 0.7))
	var dt := bt - drop_t
	if dt >= 0.0 and dt < fall:
		var bomb_x := drop_x + bspeed * dt * 0.5
		var bomb_y := by + 14.0 * s + 120.0 * dt * dt * 1.3 * 1.0 + dt * 40.0
		var bx2 := roundf(bomb_x / s) * s
		var by2 := roundf(bomb_y / s) * s
		draw_rect(Rect2(bx2, by2, 2.0 * s, 4.0 * s), Color("1c1517"))
		draw_rect(Rect2(bx2 - s, by2 - s, 4.0 * s, s), Color("1c1517"))
	elif dt >= fall and dt < fall + 0.7:
		var k := (dt - fall) / 0.7
		var ex := roundf((drop_x + bspeed * fall * 0.5) / s) * s
		var r := (2.0 + k * 9.0) * s
		var a := 1.0 - k
		draw_rect(Rect2(ex - r, 176.0 - r * 0.8, r * 2.0, r * 0.8), Color(1.0, 0.5, 0.1, 0.8 * a))
		draw_rect(Rect2(ex - r * 0.6, 176.0 - r * 1.3, r * 1.2, r * 0.9), Color(1.0, 0.85, 0.3, 0.9 * a))
		draw_rect(Rect2(ex - r * 0.25, 176.0 - r * 1.7, r * 0.5, r * 0.9), Color(0.1, 0.07, 0.06, 0.7 * a))

func _front_battle():
	var i := 0
	var x := 0.0
	while x < size.x:
		var h := 40.0 + (i * 53) % 70
		draw_rect(Rect2(x, 188.0 - h, 70, h), Color(0.12, 0.06, 0.05))
		draw_rect(Rect2(x + 10, 188.0 - h - 12.0, 22, 14), Color(0.12, 0.06, 0.05))
		if i % 3 == 0:
			var lit := 0.5 + 0.5 * sin(t * 4.0 + i)
			draw_rect(Rect2(x + 40, 188.0 - h + 12.0, 10, 14), Color(1, 0.55, 0.15, 0.4 + 0.4 * lit))
		if i % 4 == 1:
			var fc := Vector2(x + 35, 188.0 - h - 4.0)
			draw_circle(fc, 20.0 + 3.0 * sin(t * 7.0 + i), Color(1, 0.4, 0.1, 0.25))
			draw_circle(fc, 9.0 + 2.0 * sin(t * 9.0 + i), Color(1, 0.55, 0.15, 0.9))
			draw_circle(fc + Vector2(0, 2), 4.0, Color(1, 0.9, 0.4))
		x += 110.0
		i += 1
	_helicopter()

# A helicopter that patrols close to the field: bigger and lower than the jets, with a
# spinning rotor and a slight hover bob, then it leaves for a while.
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
	# main rotor: a long blade and a short blur, flipping fast
	var long_blade := int(t * 24.0) % 2 == 0
	var blade := 30.0 if long_blade else 20.0
	draw_rect(Rect2(px + (18.0 - blade / 2.0 + 1.0) * s, py + 1.0 * s, blade * s, s), Color("1c1517"))
	# tail rotor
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
