extends Control
# Tiny drawn icons for the menu buttons. Set `kind` before adding to the scene:
# sprout, tomato, gear, door, lock, stars (uses `count`).

var kind := ""
var count := 0
var accent := Color("d97706")   # shirt colour of the farmer
var bearded := true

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

func _farmer(c: Vector2):
	var s := minf(size.x, size.y) / 100.0
	draw_set_transform(c, 0.0, Vector2(s, s))
	draw_rect(Rect2(-30, 12, 60, 80), accent)
	draw_rect(Rect2(-20, 28, 40, 70), Color("3d5a8a"))
	draw_line(Vector2(-14, 12), Vector2(-14, 32), Color("3d5a8a"), 5.0)
	draw_line(Vector2(14, 12), Vector2(14, 32), Color("3d5a8a"), 5.0)
	draw_circle(Vector2(0, -8), 19, Color("e8b88a"))
	if bearded:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-17, -2), Vector2(17, -2), Vector2(12, 22), Vector2(0, 32),
			Vector2(-12, 22)]), Color("ececec"))
	draw_circle(Vector2(-7, -10), 2.2, Color("2b1a14"))
	draw_circle(Vector2(7, -10), 2.2, Color("2b1a14"))
	draw_colored_polygon(_ellipse(Vector2(0, -22), 32.0, 7.0, 0.0), Color("d4a017"))
	draw_rect(Rect2(-16, -44, 32, 24), Color("e0b030"))
	draw_rect(Rect2(-16, -26, 32, 5), Color("8a5a1a"))

func _draw():
	var c := size / 2.0
	match kind:
		"farmer":
			_farmer(c)
		"stopwatch":
			draw_rect(Rect2(c.x - 6, c.y - 28, 12, 8), Color("b8860b"))
			draw_circle(c + Vector2(0, 4), 25, Color("b8860b"))
			draw_circle(c + Vector2(0, 4), 20, Color("d4a017"))
			draw_circle(c + Vector2(0, 4), 16, Color("fff7e6"))
			draw_line(c + Vector2(0, 4), c + Vector2(0, -8), Color("2b1a14"), 3.0)
			draw_line(c + Vector2(0, 4), c + Vector2(8, 8), Color("2b1a14"), 3.0)
			draw_circle(c + Vector2(0, 4), 3, Color("2b1a14"))
		"coin":
			draw_circle(c, 24, Color("a8700a"))
			draw_circle(c, 21, Color("f5b82e"))
			draw_arc(c, 15, 0, TAU, 24, Color("c88a10"), 3.0)
			draw_arc(c, 17, PI * 1.1, PI * 1.5, 8, Color("fff3b0"), 3.0)
		"seed":
			var r := Rect2(c + Vector2(-17, -22), Vector2(34, 44))
			draw_rect(r, Color("f3e6c4"))
			draw_rect(Rect2(r.position, Vector2(34, 10)), accent.darkened(0.2))
			draw_rect(r, Color("2b1a14"), false, 2.0)
			draw_circle(c + Vector2(0, 8), 9, accent)
			draw_arc(c + Vector2(0, 8), 9, 0, TAU, 16, accent.darkened(0.45), 2.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, c.y - 2), Vector2(c.x + 7, c.y - 8), Vector2(c.x + 1, c.y + 1)]),
				Color("3f9b3a"))
		"play":
			var s := minf(size.x, size.y) / 40.0
			draw_set_transform(c, 0.0, Vector2(s, s))
			draw_colored_polygon(PackedVector2Array([
				Vector2(-6, -11), Vector2(-6, 11), Vector2(11, 0)]), Color("2b1a14"))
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
			var u := size.y / 36.0
			for k in 3:
				_star(c + Vector2((k - 1) * 38.0 * u, 0), 16.0 * u, k < count)
