extends Control
# Tiny drawn icons for the menu buttons. Set `kind` before adding to the scene:
# sprout, tomato, gear, door, lock, stars (uses `count`).

var kind := ""
var count := 0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ellipse(c: Vector2, rx: float, ry: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts

func _leaf(c: Vector2, rot: float, s := 1.0):
	var pts := _ellipse(c, 22.0 * s, 10.0 * s, rot)
	draw_colored_polygon(pts, Color("3f9b3a"))
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, Color("1f5a1c"), 2.0)

func _star(c: Vector2, r: float, filled: bool):
	var pts := PackedVector2Array()
	for k in 10:
		var rad := r if k % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * rad)
	draw_colored_polygon(pts, Color("facc15") if filled else Color("4b5563"))

func _draw():
	var c := size / 2.0
	match kind:
		"sprout":
			draw_line(c + Vector2(0, 22), c + Vector2(0, -4), Color("2f7d2f"), 5.0)
			_leaf(c + Vector2(-14, -6), -0.5)
			_leaf(c + Vector2(14, -6), 0.5)
		"tomato":
			draw_circle(c + Vector2(0, 5), 18, Color("f0866e"))
			draw_arc(c + Vector2(0, 5), 18, 0, TAU, 32, Color("8a3a2a"), 3.0)
			_leaf(c + Vector2(6, -14), -0.6, 0.8)
		"gear":
			draw_circle(c, 15, Color("9ca3af"))
			for k in 8:
				var d := Vector2.from_angle(k * PI / 4.0)
				draw_line(c + d * 15.0, c + d * 23.0, Color("555555"), 5.0)
			draw_arc(c, 15, 0, TAU, 32, Color("555555"), 3.0)
			draw_circle(c, 6, Color("e8b968"))
		"door":
			draw_rect(Rect2(c + Vector2(-20, -18), Vector2(24, 40)), Color("8a4a1c"))
			draw_line(c + Vector2(-2, 2), c + Vector2(24, 2), Color("f59e0b"), 4.0)
			draw_polyline(PackedVector2Array([
				c + Vector2(14, -8), c + Vector2(24, 2), c + Vector2(14, 12)]),
				Color("f59e0b"), 4.0)
		"lock":
			draw_arc(c + Vector2(0, -4), 11, PI, TAU, 16, Color("e5e7eb"), 5.0)
			draw_rect(Rect2(c + Vector2(-15, -2), Vector2(30, 24)), Color("e5e7eb"))
		"stars":
			for k in 3:
				_star(c + Vector2((k - 1) * 38.0, 0), 16.0, k < count)
