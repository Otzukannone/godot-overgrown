extends Control
# Tiny drawn icons for the menu buttons. Set `kind` before adding to the scene:
# sprout, tomato, gear, door, lock, stars (uses `count`).

const PIXEL_ART := preload("res://scripts/pixel_art.gd")

var kind := ""
var count := 0
var accent := Color("d97706")   # shirt colour of the farmer
var bearded := true
var theme_id := "green"   # which pixel character the "bust" kind shows

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

# the pixel-art character, head and shoulders, at a whole-number scale
func _bust():
	var tex: Texture2D = PIXEL_ART.bust(theme_id)
	var s := mini(int(minf(size.x / tex.get_width(), size.y / tex.get_height())), 20)
	var w := tex.get_width() * s
	var h := tex.get_height() * s
	draw_texture_rect(tex, Rect2((size.x - w) / 2.0, size.y - h, w, h), false)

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

# the shared head: face circle and eyes
func _face(skin: Color):
	draw_circle(Vector2(0, -8), 19, skin)
	draw_circle(Vector2(-7, -10), 2.2, Color("2b1a14"))
	draw_circle(Vector2(7, -10), 2.2, Color("2b1a14"))

func _half_dome(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 15:
		var a := PI + PI * k / 14.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _island_keeper():
	var skin := Color("d99a6c")
	draw_rect(Rect2(-30, 12, 60, 80), Color("1fa6a8"))            # teal shirt
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, 12), Vector2(9, 12), Vector2(0, 34)]), skin)  # open collar
	for f in [Vector2(-20, 26), Vector2(14, 40), Vector2(-8, 52), Vector2(22, 20), Vector2(-22, 62)]:
		draw_circle(f, 5.0, Color("ff6f91"))
		draw_circle(f, 2.0, Color("ffe27a"))
	_face(skin)
	draw_arc(Vector2(0, -2), 8.0, 0.3, PI - 0.3, 8, Color("7a3a2a"), 2.0)   # smile
	draw_colored_polygon(_ellipse(Vector2(0, -22), 46.0, 9.0, 0.0), Color("ecc864"))
	draw_rect(Rect2(-17, -46, 34, 26), Color("e0b84e"))
	draw_rect(Rect2(-17, -29, 34, 7), Color("d9493f"))            # red band

func _cowboy():
	var skin := Color("e0a878")
	draw_rect(Rect2(-30, 12, 60, 80), Color("d8d0b8"))            # shirt
	draw_rect(Rect2(-30, 12, 20, 80), Color("6b4423"))            # leather vest
	draw_rect(Rect2(10, 12, 20, 80), Color("6b4423"))
	_face(skin)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, 4), Vector2(0, 0), Vector2(12, 4), Vector2(8, 9), Vector2(0, 5),
		Vector2(-8, 9)]), Color("5a3a1a"))                        # moustache
	draw_colored_polygon(PackedVector2Array([
		Vector2(-19, 10), Vector2(19, 10), Vector2(0, 36)]), Color("c0392b"))   # bandana
	for d in [Vector2(-8, 16), Vector2(6, 17), Vector2(0, 26)]:
		draw_circle(d, 1.8, Color("f2e6d8"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-42, -20), Vector2(-30, -26), Vector2(30, -26), Vector2(42, -20),
		Vector2(34, -15), Vector2(-34, -15)]), Color("8a5a2b"))   # wide brim
	draw_colored_polygon(PackedVector2Array([
		Vector2(-16, -24), Vector2(-14, -46), Vector2(-4, -43), Vector2(4, -43),
		Vector2(14, -46), Vector2(16, -24)]), Color("8a5a2b"))    # creased crown
	draw_rect(Rect2(-16, -31, 32, 7), Color("3a2418"))            # dark band

func _snow_explorer():
	var skin := Color("f0c0a0")
	draw_rect(Rect2(-36, 12, 72, 80), Color("2f7fd0"))            # puffy jacket
	for q in 5:
		draw_rect(Rect2(-36, 24 + q * 14, 72, 2), Color("2562a6"))   # quilting
	draw_rect(Rect2(-36, 44, 72, 7), Color("f2d24a"))             # reflective stripe
	draw_colored_polygon(_ellipse(Vector2(0, 14), 26.0, 8.0, 0.0), Color("2a68ad"))   # collar
	_face(skin)
	draw_circle(Vector2(-12, -3), 3.5, Color("f09a8a"))           # cold cheeks
	draw_circle(Vector2(12, -3), 3.5, Color("f09a8a"))
	draw_colored_polygon(_half_dome(Vector2(0, -20), 23.0, 24.0), Color("d1453b"))   # beanie
	draw_rect(Rect2(-23, -22, 46, 9), Color("b3342c"))            # folded cuff
	draw_circle(Vector2(0, -47), 8.0, Color("f4f9fc"))            # pompom
	draw_rect(Rect2(-24, -19, 48, 5), Color("3a3f48"))            # goggle strap
	for gx in [-9.0, 9.0]:
		draw_circle(Vector2(gx, -17), 8.0, Color("3a3f48"))
		draw_circle(Vector2(gx, -17), 5.5, Color("7fd3f0"))
		draw_circle(Vector2(gx - 2, -19), 1.8, Color("e8f8ff"))

func _soldier():
	var skin := Color("d9a37e")
	draw_rect(Rect2(-30, 12, 60, 80), Color("6a7a4a"))            # jacket
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 12), Vector2(-14, 12), Vector2(-18, 22), Vector2(-12, 28),
		Vector2(-22, 38), Vector2(-30, 32)]), Color("3f4a2a"))    # torn patch
	draw_rect(Rect2(-30, 24, 12, 9), Color("e8e4d4"))             # arm bandage
	draw_rect(Rect2(-27, 27, 5, 3), Color("a33a2a"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 12), Vector2(-24, 12), Vector2(26, 70), Vector2(20, 78)]),
		Color("3a2a1a"))                                          # ammo strap
	for b in 4:
		draw_rect(Rect2(-14 + b * 11, 22 + b * 11, 5, 8), Color("c8a23a"))
	_face(skin)
	draw_rect(Rect2(-17, 4, 34, 6), Color(0.2, 0.12, 0.08, 0.45))   # stubble
	draw_colored_polygon(PackedVector2Array([
		Vector2(5, -3), Vector2(16, -9), Vector2(19, -3), Vector2(8, 4)]),
		Color("e8e4d4"))                                          # cheek bandage
	draw_line(Vector2(9, -3), Vector2(14, -6), Color("a33a2a"), 1.5)
	draw_circle(Vector2(-10, 4), 3.0, Color(0.25, 0.15, 0.1, 0.6))   # dirt
	draw_line(Vector2(-19, -12), Vector2(-16, 22), Color("3a2a1a"), 3.0)   # helmet strap
	draw_line(Vector2(19, -12), Vector2(16, 22), Color("3a2a1a"), 3.0)
	draw_colored_polygon(_half_dome(Vector2(0, -16), 27.0, 28.0), Color("5d6b4a"))   # helmet
	draw_rect(Rect2(-27, -19, 54, 6), Color("3c4630"))            # helmet rim
	for d in [Vector2(-12, -34), Vector2(8, -38), Vector2(16, -26)]:
		draw_circle(d, 5.0, Color("4a5638"))                      # camo patches

func _farmer(c: Vector2):
	var s := minf(size.x, size.y) / 100.0
	draw_set_transform(c, 0.0, Vector2(s, s))
	# same body and head as the farmer, with a different costume for each level
	match theme_id:
		"island":
			_island_keeper()
			return
		"desert":
			_cowboy()
			return
		"winter":
			_snow_explorer()
			return
		"battle":
			_soldier()
			return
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
		"bust":
			_bust()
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
		"prologue":   # an open storybook
			var k := minf(size.x, size.y) / 40.0
			draw_set_transform(c, 0.0, Vector2(k, k))
			draw_rect(Rect2(-17, -12, 34, 25), Color("5a2a0a"))
			draw_rect(Rect2(-15, -14, 14, 24), Color("fff7c2"))
			draw_rect(Rect2(1, -14, 14, 24), Color("f3e6c4"))
			for ly in [-9, -4, 1, 6]:
				draw_rect(Rect2(-12, ly, 9, 1.5), Color("8a6a40"))
				draw_rect(Rect2(4, ly, 9, 1.5), Color("8a6a40"))
			draw_rect(Rect2(-1, -14, 2, 24), Color("c0702c"))
		"epilogue":   # a closed storybook with a small sunrise and sprout
			var k := minf(size.x, size.y) / 40.0
			draw_set_transform(c, 0.0, Vector2(k, k))
			draw_rect(Rect2(-17, -13, 34, 26), Color("49351f"))
			draw_rect(Rect2(-15, -11, 30, 22), Color("d7a84b"))
			draw_rect(Rect2(-12, -8, 24, 16), Color("f3e6c4"))
			draw_rect(Rect2(-1, -8, 2, 16), Color("9a6a35"))
			draw_circle(Vector2(5, -2), 5, Color("e9a83a"))
			draw_rect(Rect2(-9, 4, 18, 2), Color("8b6a40"))
			draw_line(Vector2(0, 8), Vector2(0, 2), Color("4b8b42"), 2.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, 5), Vector2(-7, 1), Vector2(-5, 7)]), Color("4f963f"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, 3), Vector2(7, -1), Vector2(5, 5)]), Color("6eaa4c"))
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
