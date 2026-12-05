extends Control
# Placeholder animated backdrop, drawn with shapes (no sprites yet).
# layer "back" sits behind the distant scenery, "front" in front of it.
# theme_id: green, island, desert, battle.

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

func _ridge(base: float, amp: float, freq: float, phase: float, color: Color, bottom: float):
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= size.x + 40.0:
		var y := base + sin(x * freq + phase) * amp + sin(x * freq * 2.3 + phase * 1.7) * amp * 0.4
		pts.append(Vector2(x, y))
		x += 40.0
	pts.append(Vector2(x, bottom))
	pts.append(Vector2(0, bottom))
	draw_colored_polygon(pts, color)

func _cloud(p: Vector2, s: float, color := Color(1, 1, 1, 0.95)):
	for d in [[0.0, 0.0, 28.0], [26.0, -10.0, 24.0], [52.0, 0.0, 26.0], [24.0, 8.0, 24.0]]:
		draw_circle(p + Vector2(d[0], d[1]) * s, d[2] * s, color)

func _drift(i: int, speed: float, spacing: float) -> float:
	return fposmod(i * spacing + t * speed, size.x + 400.0) - 200.0

# ---------- overgrown lands ----------
func _back_green():
	_grad(0, BASE_H, Color("3d9bff"), Color("bde6ff"))
	for i in 7:
		_cloud(Vector2(_drift(i, 6.0 + i * 2.0, 230.0), 26.0 + (i * 37) % 70), 0.8 + (i % 3) * 0.25)
	_ridge(120, 14, 0.004, 0.0, Color("7cc48a"), BASE_H)
	_ridge(150, 10, 0.006, 2.0, Color("4fa05a"), BASE_H)

func _front_green():
	var i := 0
	var x := 60.0
	while x < size.x + 100.0:
		var sway := sin(t * 1.2 + i) * 1.5
		var c := Vector2(x + sway, 128.0)
		draw_rect(Rect2(x - 7, 140, 14, 46), Color("6b4423"))
		draw_circle(c, 38, Color("2f7d36"))
		draw_circle(c + Vector2(-26, 14), 28, Color("2a6f31"))
		draw_circle(c + Vector2(26, 14), 28, Color("348a3c"))
		x += 170.0 + (i * 37) % 50
		i += 1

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
		var sway := sin(t * 1.5 + i) * 3.0
		var top := Vector2(x + 14 + sway, 70)
		draw_polyline(PackedVector2Array([
			Vector2(x, 178), Vector2(x + 8, 130), Vector2(top.x, top.y)]), Color("6b4423"), 8.0)
		for k in 6:
			var a := -PI / 2.0 + (k - 2.5) * 0.55
			var tip := top + Vector2.from_angle(a + sway * 0.01) * 52.0 + Vector2(0, 16)
			draw_line(top, tip, Color("2f8f3a"), 7.0)
		draw_circle(top + Vector2(-4, 6), 5, Color("5a3a1a"))
		draw_circle(top + Vector2(5, 7), 5, Color("5a3a1a"))
		x += 420.0 + (i * 53) % 90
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
		draw_rect(Rect2(x, 128, 12, 58), Color("2f7d32"))
		draw_rect(Rect2(x - 12, 144, 12, 6), Color("2f7d32"))
		draw_rect(Rect2(x - 12, 128, 6, 22), Color("2f7d32"))
		draw_rect(Rect2(x + 12, 150, 12, 6), Color("2f7d32"))
		draw_rect(Rect2(x + 18, 134, 6, 22), Color("2f7d32"))
		x += 460.0 + (i * 41) % 80
		i += 1
	var tx := fposmod(t * 40.0, size.x + 120.0) - 60.0
	var c := Vector2(tx, 168)
	draw_arc(c, 12, 0, TAU, 16, Color("8a5a2a"), 2.0)
	for k in 3:
		var a := t * 3.0 + k * PI / 3.0
		draw_line(c + Vector2.from_angle(a) * 12.0, c - Vector2.from_angle(a) * 12.0,
			Color("8a5a2a"), 2.0)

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
	for i in 3:
		var px := fposmod(t * (45.0 + i * 15.0) + i * 500.0, size.x + 200.0) - 100.0
		var py := 45.0 + i * 22.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(px - 14, py), Vector2(px + 8, py - 3), Vector2(px + 16, py),
			Vector2(px + 8, py + 3)]), Color(0.07, 0.04, 0.03))
		draw_colored_polygon(PackedVector2Array([
			Vector2(px - 2, py), Vector2(px - 7, py - 11), Vector2(px + 3, py - 11)]),
			Color(0.07, 0.04, 0.03))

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
		var h := 90.0 + (i * 37) % 40
		draw_rect(Rect2(x - 5, 162, 10, 18), Color("5a3a22"))
		for k in 3:
			var w := 52.0 - k * 12.0
			var y := 162.0 - k * (h / 3.2)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - w, y), Vector2(x + w, y), Vector2(x, y - h / 2.4)]), Color("1f5a3a"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - w * 0.55, y - h / 5.0), Vector2(x + w * 0.55, y - h / 5.0),
				Vector2(x, y - h / 2.4)]), Color("f4f9fc"))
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
