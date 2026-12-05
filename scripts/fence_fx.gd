extends Control
# The fence along the back of the main plow. Each theme has its own style, drawn with
# shapes for now (swap for a sprite later). level.gd places it just under the horizon.
# theme_id: green, island, desert, winter, battle

const BASE := 76.0   # y of the ground line inside this control

var theme_id := "green"

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var method := "_" + theme_id
	if has_method(method):
		call(method)

func _post(x: float, h: float, w: float, color: Color):
	draw_rect(Rect2(x - w / 2.0, BASE - h, w, h + 4.0), color)
	draw_rect(Rect2(x - w / 2.0, BASE - h, w * 0.3, h + 4.0), color.lightened(0.18))
	draw_rect(Rect2(x - w / 2.0, BASE - h, w, h + 4.0), color.darkened(0.45), false, 2.0)

func _rail(y: float, thick: float, color: Color):
	draw_rect(Rect2(0, y, size.x, thick), color)
	draw_rect(Rect2(0, y + thick - 2.0, size.x, 2.0), color.darkened(0.35))

# ---------- overgrown lands: classic wooden fence ----------
func _green():
	_rail(BASE - 44.0, 8.0, Color("8b5a2b"))
	_rail(BASE - 24.0, 8.0, Color("8b5a2b"))
	var x := 20.0
	var i := 0
	while x < size.x:
		_post(x, 58.0 + (i * 17) % 6, 12.0, Color("6b4423"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 16, BASE + 4), Vector2(x - 12, BASE - 8), Vector2(x - 8, BASE + 4)]),
			Color("3f9b3a"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + 8, BASE + 4), Vector2(x + 13, BASE - 6), Vector2(x + 17, BASE + 4)]),
			Color("2f7d36"))
		x += 120.0
		i += 1

# ---------- island: bamboo-coloured posts and sagging rope ----------
func _island():
	var x := 30.0
	var i := 0
	var prev := -1.0
	while x < size.x + 120.0:
		if prev >= 0.0:
			for k in 2:
				var y0 := BASE - 44.0 + k * 20.0
				var pts := PackedVector2Array()
				for s in 9:
					var f := s / 8.0
					pts.append(Vector2(lerpf(prev, x, f), y0 + sin(f * PI) * 7.0))
				draw_polyline(pts, Color("a8803f"), 3.0)
		_post(x, 56.0 + (i * 23) % 8, 10.0, Color("d9b97a"))
		for b in 3:
			draw_rect(Rect2(x - 5, BASE - 50.0 + b * 16.0, 10, 3), Color("a8803f"))
		prev = x
		x += 110.0
		i += 1

# ---------- dry lands: weathered, broken fence ----------
func _desert():
	var x := 24.0
	var i := 0
	var prev := -1.0
	while x < size.x + 140.0:
		var h := 48.0 + (i * 29) % 16
		if prev >= 0.0 and (i * 7) % 5 != 0:
			draw_rect(Rect2(prev, BASE - 38.0, x - prev, 6), Color("a07850"))
			if (i * 3) % 4 != 0:
				draw_rect(Rect2(prev, BASE - 20.0, x - prev, 6), Color("a07850"))
		_post(x, h, 11.0, Color("8a6a4a"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 26, BASE + 4), Vector2(x, BASE - 6), Vector2(x + 30, BASE + 4)]),
			Color("e0a95a"))
		prev = x
		x += 130.0
		i += 1

# ---------- frostbite valley: wooden fence under snow ----------
func _winter():
	_rail(BASE - 44.0, 8.0, Color("7a5a3a"))
	_rail(BASE - 24.0, 8.0, Color("7a5a3a"))
	draw_rect(Rect2(0, BASE - 49.0, size.x, 5), Color("f4f9fc"))
	draw_rect(Rect2(0, BASE - 29.0, size.x, 5), Color("f4f9fc"))
	var x := 20.0
	var i := 0
	while x < size.x:
		_post(x, 58.0, 12.0, Color("6a4a2e"))
		draw_rect(Rect2(x - 9, BASE - 64.0, 18, 8), Color("f4f9fc"))
		if i % 2 == 0:
			draw_colored_polygon(PackedVector2Array([
				Vector2(x + 20, BASE - 36), Vector2(x + 26, BASE - 36), Vector2(x + 23, BASE - 24)]),
				Color("cfe6f5"))
		x += 120.0
		i += 1

# ---------- battleground: barbed wire, sandbags, tank traps ----------
func _battle():
	var x := 24.0
	var i := 0
	var prev := -1.0
	while x < size.x + 120.0:
		var lean := ((i * 13) % 7 - 3) * 1.2
		if prev >= 0.0:
			for k in 2:
				var y0 := BASE - 46.0 + k * 20.0
				var pts := PackedVector2Array()
				for s in 12:
					var f := s / 11.0
					pts.append(Vector2(lerpf(prev, x, f), y0 + (6.0 if s % 2 == 0 else -6.0)))
				draw_polyline(pts, Color("7a7a7a"), 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 5, BASE + 4), Vector2(x + 5, BASE + 4),
			Vector2(x + 4 + lean, BASE - 62), Vector2(x - 4 + lean, BASE - 62)]),
			Color("2e2a28"))
		if i % 4 == 2:
			for s in 3:
				draw_rect(Rect2(x - 26 + s * 18, BASE - 10, 20, 12), Color("8a7a52"))
				draw_rect(Rect2(x - 26 + s * 18, BASE - 10, 20, 12), Color("4a3f28"), false, 2.0)
			draw_rect(Rect2(x - 17, BASE - 22, 20, 12), Color("8a7a52"))
			draw_rect(Rect2(x - 17, BASE - 22, 20, 12), Color("4a3f28"), false, 2.0)
		if i % 5 == 3:
			var c := Vector2(x + 40, BASE - 14)
			draw_line(c + Vector2(-16, -16), c + Vector2(16, 16), Color("3a3a3a"), 5.0)
			draw_line(c + Vector2(-16, 16), c + Vector2(16, -16), Color("3a3a3a"), 5.0)
			draw_line(c + Vector2(0, -20), c + Vector2(0, 20), Color("3a3a3a"), 5.0)
		prev = x
		x += 110.0
		i += 1
