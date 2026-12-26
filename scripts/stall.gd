extends Node2D
# A 3D-looking market stall standing on exactly one plot. It is built from boxes in flat field
# coordinates, projected with the same slant and squash as FieldPlane, and painted pixel by pixel
# into an Image, so its footprint lines up with the plots.
# This node sits at the footprint centre + (0, SORT_Y) so the Level's y-sort can put the player
# in front of it or behind it.

const UI := preload("res://scripts/ui_kit.gd")

const PX := 3               # screen pixels per art pixel, same as the player
const HALF := 50.0          # half a plot (level.plot_spacing is 100)
const SORT_Y := 20.0
const SKEW_X := 0.3         # screen x moved per unit of depth (matches FieldPlane)
const SQUASH_Y := 0.6       # screen y moved per unit of depth
const CANVAS := Vector2i(62, 72)
const ORIGIN := Vector2i(31, 57)   # art pixel of the footprint centre

const INK := Color("2a1c14")
const WOOD := Color("9a6134")
const WOOD_LIGHT := Color("c4864a")
const WOOD_DARK := Color("6b3f22")
const CREAM := Color("f3e3b5")
const RED := Color("c8392f")
const WHITE := Color("f4efe2")

var kind := "grocer"        # "grocer" or "drop"
var img: Image

func _ready():
	img = Image.create_empty(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
	_paint()
	var art := Sprite2D.new()
	art.texture = ImageTexture.create_from_image(img)
	art.centered = false
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * PX
	art.position = -Vector2(ORIGIN * PX) - Vector2(0, SORT_Y)
	add_child(art)
	_add_sign("GROCER" if kind == "grocer" else "DROP OFF")
	_add_wall()

# The stall is solid: the player walks around the plot it stands on.
func _add_wall():
	var body := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	var h := HALF - 10.0
	shape.polygon = PackedVector2Array([
		_flat(-h, -h), _flat(h, -h), _flat(h, h), _flat(-h, h)])
	body.add_child(shape)
	add_child(body)

func _flat(u: float, v: float) -> Vector2:
	return Vector2(u + SKEW_X * v, SQUASH_Y * v - SORT_Y)

func _add_sign(text: String):
	var label := UI.label(text, 22, INK)
	var middle := _flat(0.0, 50.0) + Vector2(0, -101.0)
	UI.place(label, middle.x - 48.0, middle.y - 13.0, 96, 26)
	add_child(label)

# ---------- painting ----------
# u = across, v = depth (positive is towards the camera), h = height, all in screen pixels.
func _p(u: float, v: float, h: float) -> Vector2:
	return Vector2(ORIGIN) + Vector2(u + SKEW_X * v, SQUASH_Y * v - h) / float(PX)

func _fill(pts: Array, color: Color, outline := true):
	var poly := PackedVector2Array(pts)
	for y in CANVAS.y:
		for x in CANVAS.x:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
				img.set_pixel(x, y, img.get_pixel(x, y).blend(color))
	if outline:
		for i in pts.size():
			_line(pts[i], pts[(i + 1) % pts.size()], INK)

func _line(a: Vector2, b: Vector2, color: Color):
	var steps := int(ceil(maxf(absf(b.x - a.x), absf(b.y - a.y)))) + 1
	for i in steps + 1:
		var q := a.lerp(b, float(i) / float(steps)).floor()
		if q.x >= 0 and q.y >= 0 and q.x < CANVAS.x and q.y < CANVAS.y:
			img.set_pixel(int(q.x), int(q.y), color)

# A box seen from the front left: top, left side and front.
func _box(u0: float, u1: float, v0: float, v1: float, h0: float, h1: float, color: Color):
	_fill([_p(u0, v0, h0), _p(u0, v1, h0), _p(u0, v1, h1), _p(u0, v0, h1)], color.darkened(0.3))
	_fill([_p(u0, v1, h0), _p(u1, v1, h0), _p(u1, v1, h1), _p(u0, v1, h1)], color)
	_fill([_p(u0, v0, h1), _p(u1, v0, h1), _p(u1, v1, h1), _p(u0, v1, h1)], color.lightened(0.22))

# A small round thing (fruit) resting at (u, v, h).
func _fruit(u: float, v: float, h: float, color: Color):
	var c := Vector2i(_p(u, v, h).floor())
	for y in range(-3, 1):
		for x in range(-2, 2):
			var corner := (x == -2 or x == 1) and (y == -3 or y == 0)
			if not corner:
				img.set_pixel(c.x + x, c.y + y, color)
	img.set_pixel(c.x - 1, c.y - 2, color.lightened(0.45))
	img.set_pixel(c.x, c.y - 3, Color("3f8f36"))

func _paint():
	var grocer := kind == "grocer"
	var h := HALF
	# floor deck: exactly one plot
	_fill([_p(-h, -h, 0), _p(h, -h, 0), _p(h, h, 0), _p(-h, h, 0)], Color("8a5a30"))
	for k in [-25.0, 0.0, 25.0]:
		_line(_p(-h + 4, k, 0), _p(h - 4, k, 0), WOOD_DARK)

	# open on the sides and back: only the four posts hold the roof
	_box(-48, -41, -44, -38, 0, 102, WOOD_DARK)
	_box(42, 49, -44, -38, 0, 102, WOOD_DARK)

	# counter, on the left of the front
	_box(-42, 10, 18, 38, 0, 28, WOOD)
	_box(-44, 12, 16, 41, 28, 32, WOOD_LIGHT)
	for k in [-25.0, -8.0]:   # plank seams
		_line(_p(k, 38, 2), _p(k, 38, 26), WOOD_DARK)

	var red := Color("e23b2e")
	var orange := Color("f08a2a")
	var green := Color("63c24c")
	var yellow := Color("f5cd2e")
	if grocer:
		var jars: Array = [Color("5aa4d8"), Color("b765c9")]
		for i in 2:   # tall jars with lids
			var u := -28.0 + i * 24.0
			_box(u - 6, u + 6, 19, 25, 32, 49, jars[i])
			_box(u - 4, u + 4, 20, 24, 49, 53, WOOD_LIGHT)
		for i in 4:
			_fruit(-33.0 + i * 13.0, 33, 32, red if i < 2 else orange)
	else:   # a crate waiting on the counter
		_box(-36, 2, 20, 35, 32, 42, WOOD_DARK)
		for u in [-27.0, -16.0, -6.0]:
			_fruit(u, 28, 45, red)

	# the display on the right: three steps of produce, highest at the back
	var rows: Array = [green, orange, red] if grocer else [green, yellow, orange]
	for i in 3:
		var v0 := -4.0 + i * 15.0
		var top := 36.0 - i * 11.0
		_box(17, 45, v0, v0 + 15.0, 0, top, WOOD)
		_box(19, 43, v0 + 2.0, v0 + 13.0, top, top + 3.0, WOOD_DARK)
		for k in 3:
			_fruit(23.0 + k * 8.0, v0 + 8.0, top + 3.0, rows[i])

	# front posts
	_box(-48, -41, 38, 45, 0, 96, WOOD_DARK)
	_box(42, 49, 38, 45, 0, 96, WOOD_DARK)

	_paint_roof(grocer)
	_fill([_p(-40, 50, 90), _p(40, 50, 90), _p(40, 50, 112), _p(-40, 50, 112)], CREAM)

# A sloped roof, higher at the back: striped canvas for the grocer, planks for the drop off.
func _paint_roof(grocer: bool):
	var u0 := -55.0
	var u1 := 55.0
	var back := -50.0
	var front := 50.0
	var back_h := 104.0
	var front_h := 96.0
	var strips := 7
	var step := (u1 - u0) / strips
	for i in strips:
		var a := u0 + i * step
		var b := a + step
		var color: Color
		if grocer:
			color = RED if i % 2 == 0 else WHITE
		else:
			color = WOOD_LIGHT if i % 2 == 0 else WOOD
		_fill([_p(a, back, back_h), _p(b, back, back_h), _p(b, front, front_h), _p(a, front, front_h)],
			color, false)
		# the hanging edge, one flap per strip
		var drop := 8.0 if grocer else 6.0
		_fill([_p(a, front, front_h), _p(b, front, front_h), _p(b, front, front_h - drop),
			_p(a, front, front_h - drop)], color.darkened(0.18))
	if not grocer:   # plank rows
		for k in [1.0, 2.0]:
			var v := lerpf(back, front, k / 3.0)
			var rh := lerpf(back_h, front_h, k / 3.0)
			_line(_p(u0, v, rh), _p(u1, v, rh), WOOD_DARK)
	var corners := [_p(u0, back, back_h), _p(u1, back, back_h), _p(u1, front, front_h),
		_p(u0, front, front_h)]
	for i in 4:
		_line(corners[i], corners[(i + 1) % 4], INK)
	_line(_p(u0, back, back_h - 5), _p(u0, front, front_h - 5), INK)
