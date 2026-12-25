extends Control
# Pixel-art stills for the prologue. Drawn in a 320x180 grid (one art pixel = 4 screen
# pixels, see prologue.gd) and shown with nearest filtering. Keep the action above y=112:
# the text panel covers the bottom of the screen.
# slide: "city" = a street that has run out of food, "lab" = the last seedling under a grow lamp, "farm" = handing it to the farmer at dawn.

const W := 320
const H := 180
const GROUND := 118   # where the buildings stand

var slide := "city"

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _draw():
	match slide:
		"city":
			_city()
		"lab":
			_lab()
		"farm":
			_farm()
		"epilogue_review":
			_epilogue_review()
		"epilogue_handover":
			_epilogue_handover()
		"epilogue_harvest":
			_epilogue_harvest()
		"epilogue_sunrise":
			_epilogue_sunrise()

# a tiny person, `h` art pixels tall, slumped a little when `tired`
func _person(x: float, base: float, shirt: Color, pants: Color, hair: Color, skin: Color,
		h := 16.0, tired := false) -> void:
	var top := base - h
	var lean := 1.0 if tired else 0.0
	_r(x + 1 + lean, top, 4, 4, skin)
	_r(x + 1 + lean, top, 4, 1, hair)
	_r(x + lean * 0.5, top + 4, 6, h * 0.45, shirt)
	_r(x + 1, top + 4 + h * 0.45, 2, h * 0.3, pants)
	_r(x + 3, top + 4 + h * 0.45, 2, h * 0.3, pants)
	_r(x + 1, base - 1, 2, 1, Color("1a1410"))
	_r(x + 3, base - 1, 2, 1, Color("1a1410"))

# a straw hat that sits on the head of a _person at (x, top): wide brim over the forehead,
# a crown with a band, no gap
func _straw_hat(x: float, top: float) -> void:
	var straw := Color("d8b868")
	_r(x - 2, top, 10, 2, straw)
	_r(x - 2, top + 1, 10, 1, Color("b8964c"))
	_r(x, top - 4, 6, 4, straw)
	_r(x, top - 1, 6, 1, Color("8a5a2a"))

func _city() -> void:
	# --- sky: dusk bands, dithered where they meet ---
	var bands := [Color("141a2e"), Color("1f2540"), Color("33304f"), Color("4b3a58"),
		Color("6e4a5a"), Color("94586a"), Color("b86a66"), Color("d98a62")]
	var bh := float(GROUND) / bands.size()
	for i in bands.size():
		_r(0, i * bh, W, bh + 1, bands[i])
		if i > 0:
			for x in range(0, W, 2):
				_r(x + (i % 2), i * bh - 1, 1, 1, bands[i])
	# a low, hazy sun
	for k in [[26, "c9714f"], [20, "e09a5a"], [13, "f2c07a"]]:
		draw_circle(Vector2(176, 100), k[0], Color(k[1]))
	# --- far skyline: dark, almost no lights (the power is rationed too) ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -6
	while x < W:
		var bw := rng.randi_range(14, 26)
		var bhgt := rng.randi_range(26, 64)
		_r(x, GROUND - bhgt, bw, bhgt, Color("2a2740"))
		_r(x, GROUND - bhgt, bw, 2, Color("3a3350"))
		for wy in range(GROUND - bhgt + 6, GROUND - 6, 7):
			for wx in range(x + 3, x + bw - 3, 6):
				_r(wx, wy, 2, 3, Color("1d1a30"))
		if rng.randf() < 0.12:
			_r(x + 4, GROUND - bhgt + 6, 2, 3, Color("f2c05a"))
		x += bw + rng.randi_range(0, 3)
	# --- left: the dairy, shuttered ---
	_r(0, 52, 112, 66, Color("4a3b3d"))
	_r(0, 52, 112, 3, Color("5e4c4c"))
	_r(0, 55, 112, 1, Color("2e2427"))
	# sign board with a milk carton crossed out
	_r(8, 57, 96, 14, Color("231c20"))
	_r(8, 57, 96, 1, Color("5e4c4c"))
	_r(46, 60, 9, 10, Color("f0ece4"))     # carton
	_r(46, 60, 9, 3, Color("9fb6d6"))
	_r(48, 58, 5, 2, Color("f0ece4"))
	for i in 12:                               # red cross
		_r(42 + i, 58 + i, 2, 1, Color("d1342f"))
		_r(53 - i, 58 + i, 2, 1, Color("d1342f"))
	# faded awning
	for i in 14:
		_r(4 + i * 7.5, 73, 7.5, 7, Color("8a3a36") if i % 2 == 0 else Color("b8aa90"))
	_r(4, 80, 104, 2, Color("2e2427"))
	# rolled-down shutter over the window
	_r(8, 84, 52, 32, Color("55575e"))
	for y in range(85, 116, 3):
		_r(8, y, 52, 1, Color("3c3e44"))
	_r(8, 84, 52, 1, Color("7a7d86"))
	# door, boarded
	_r(70, 84, 22, 34, Color("2a2023"))
	_r(66, 92, 30, 3, Color("8a6a40"))
	_r(66, 104, 30, 3, Color("7a5c38"))
	_r(76, 90, 2, 2, Color("c8b060"))
	# empty crates and bottles by the wall
	for i in 3:
		_r(98, 112 - i * 8, 12, 7, Color("6a4a2a"))
		_r(100, 114 - i * 8, 8, 3, Color("231a14"))
		_r(98, 112 - i * 8, 12, 1, Color("8a6a40"))
	_r(112, 112, 2, 6, Color("a8c4d8"))       # one empty bottle on the kerb
	_r(112, 110, 2, 2, Color("a8c4d8"))
	# --- lamp post, dark ---
	_r(130, 66, 2, 52, Color("1d1a24"))
	_r(126, 64, 10, 4, Color("1d1a24"))
	_r(128, 68, 6, 2, Color("3a3646"))
	# --- right: the ration hatch with a queue ---
	_r(214, 46, 106, 72, Color("3b4150"))
	_r(214, 46, 106, 3, Color("55607a"))
	_r(222, 56, 40, 14, Color("1f232d"))        # sign
	_r(224, 58, 36, 10, Color("2a2f3c"))
	_r(236, 59, 6, 8, Color("a8c4d8"))          # empty bottle outline
	_r(237, 61, 4, 5, Color("2a2f3c"))
	_r(238, 57, 2, 3, Color("a8c4d8"))
	# a big red zero
	for p in [[246, 59, 5, 1], [246, 66, 5, 1], [246, 59, 1, 8], [250, 59, 1, 8]]:
		_r(p[0], p[1], p[2], p[3], Color("d1342f"))
	_r(222, 78, 46, 26, Color("14161d"))        # the hatch
	_r(222, 78, 46, 2, Color("6a748c"))
	_r(222, 104, 46, 3, Color("6a748c"))
	_r(274, 78, 40, 36, Color("2a2f3c"))        # metal door
	_r(274, 78, 40, 1, Color("55607a"))
	for t in 5:                                  # tally marks scratched on the wall
		_r(278 + t * 3, 84, 1, 8, Color("55607a"))
	_r(277, 91, 14, 1, Color("55607a"))
	# --- the queue: tired, patient, nobody speaks ---
	var cols := [
		[Color("5a6c6a"), Color("2a2c3a"), Color("2a1a14"), Color("d8a880")],
		[Color("8a5a4a"), Color("3a2a2a"), Color("1a1410"), Color("a8744c")],
		[Color("4a6a8a"), Color("2a2a34"), Color("6a6a70"), Color("e0b898")],
		[Color("6a7a4a"), Color("3a3424"), Color("1a1410"), Color("8a5a3a")],
		[Color("7a4a5a"), Color("2a2430"), Color("3a2418"), Color("d8a880")],
	]
	var qx := [136, 152, 168, 184, 200]
	for i in qx.size():
		var c: Array = cols[i]
		_person(qx[i], GROUND + 1 + (i % 2), c[0], c[1], c[2], c[3], 17.0, i % 2 == 1)
	# a child with an empty bottle, last in line
	_person(116, GROUND + 1, Color("c46a5a"), Color("2a2430"), Color("5a3a20"), Color("e0b898"), 11.0)
	_r(122, GROUND - 5, 2, 5, Color("a8c4d8"))
	_r(122, GROUND - 7, 2, 2, Color("a8c4d8"))
	# --- street ---
	_r(0, GROUND, W, H - GROUND, Color("252432"))
	_r(0, GROUND, W, 2, Color("3a384a"))
	_r(0, GROUND + 2, W, 1, Color("1a1924"))
	for i in 9:
		_r(10 + i * 38, GROUND + 14 + (i % 3) * 7, 14, 1, Color("1a1924"))
	_r(40, GROUND + 9, 3, 2, Color("6a6a74"))     # a dropped can
	_r(240, GROUND + 12, 4, 2, Color("b8aa90"))   # scrap paper
	_r(70, GROUND + 18, 5, 1, Color("1a1924"))
	# --- grime vignette ---
	for i in 6:
		var a := 0.07 * (6 - i)
		_r(i * 3, 0, 3, H, Color(0, 0, 0, a))
		_r(W - (i + 1) * 3, 0, 3, H, Color(0, 0, 0, a))


func _lab() -> void:
	# back wall and ceiling
	_r(0, 0, W, GROUND, Color("1a2a30"))
	for x in range(0, W, 40):
		_r(x, 0, 1, GROUND, Color("223840"))
	for y in range(14, GROUND, 26):
		_r(0, y, W, 1, Color("223840"))
	_r(0, 0, W, 10, Color("10181c"))
	for lx in [40, 160, 280]:
		_r(lx - 14, 10, 28, 2, Color("cfe8e0"))
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 14, 12), Vector2(lx + 14, 12),
			Vector2(lx + 30, 60), Vector2(lx - 30, 60)]), Color(0.8, 1.0, 0.9, 0.05))
	# a big window onto the dark, empty city
	_r(8, 22, 112, 78, Color("0c1220"))
	_r(10, 24, 108, 74, Color("141b32"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 14:
		_r(12 + rng.randi() % 100, 26 + rng.randi() % 24, 1, 1, Color("c8d4f0"))   # stars
	var bx := 10
	while bx < 116:
		var bw := rng.randi_range(8, 15)
		var bh := rng.randi_range(14, 38)
		_r(bx, 98 - bh, bw, bh, Color("1c2040"))
		bx += bw + 1
	_r(40, 76, 2, 2, Color("f2c05a"))                   # the only lit window
	_r(8, 22, 112, 2, Color("3a4a52"))
	_r(8, 98, 112, 3, Color("3a4a52"))
	_r(8, 22, 2, 78, Color("3a4a52"))
	_r(118, 22, 2, 78, Color("3a4a52"))
	_r(63, 22, 2, 78, Color("3a4a52"))
	# whiteboard: a tomato, an arrow, a steep curve
	_r(206, 26, 94, 54, Color("5a6870"))
	_r(208, 28, 90, 50, Color("e8ece4"))
	draw_circle(Vector2(226, 46), 7, Color("d1342f"))
	_r(223, 37, 6, 2, Color("3f9b3a"))
	for i in 12:
		_r(238 + i, 46, 1, 1, Color("2b3a44"))
	_r(248, 44, 3, 5, Color("2b3a44"))
	for i in 34:
		var cy := 72.0 - pow(i / 34.0, 2.2) * 30.0
		_r(250 + i, cy, 2, 2, Color("3f9b3a"))
	_r(250, 74, 36, 1, Color("2b3a44"))
	_r(250, 52, 1, 22, Color("2b3a44"))
	_r(216, 62, 24, 2, Color("2b3a44"))
	_r(216, 68, 18, 2, Color("2b3a44"))
	# floor
	_r(0, GROUND, W, H - GROUND, Color("1f2c31"))
	_r(0, GROUND, W, 2, Color("34464c"))
	for x in range(0, W, 28):
		_r(x, GROUND + 2, 1, H - GROUND, Color("17222a"))
	for y in range(GROUND + 14, H, 14):
		_r(0, y, W, 1, Color("17222a"))
	# the bench
	_r(110, 96, 130, 5, Color("8a6a40"))
	_r(110, 96, 130, 1, Color("b08a58"))
	_r(114, 101, 122, 17, Color("39474d"))
	_r(114, 101, 122, 1, Color("55666e"))
	for dx in [124, 164, 204]:
		_r(dx, 106, 30, 9, Color("2b373c"))
		_r(dx + 12, 109, 6, 1, Color("8a9aa2"))
	# flasks with green liquid, a microscope
	for fx in [118, 226]:
		_r(fx, 86, 8, 10, Color("a8d8c0"))
		_r(fx + 3, 80, 2, 6, Color("a8d8c0"))
		_r(fx + 1, 90, 6, 5, Color("3f9b3a"))
	_r(128, 82, 4, 14, Color("55666e"))
	_r(126, 82, 8, 3, Color("55666e"))
	_r(122, 94, 14, 2, Color("55666e"))
	# the lamp, hanging low over a single pot
	_r(171, 10, 2, 22, Color("10181c"))
	_r(160, 32, 24, 5, Color("2b373c"))
	_r(158, 37, 28, 2, Color("e8f0a8"))
	draw_colored_polygon(PackedVector2Array([Vector2(160, 39), Vector2(184, 39),
		Vector2(204, 96), Vector2(140, 96)]), Color(0.9, 1.0, 0.5, 0.16))
	draw_colored_polygon(PackedVector2Array([Vector2(166, 39), Vector2(178, 39),
		Vector2(188, 96), Vector2(156, 96)]), Color(0.9, 1.0, 0.5, 0.14))
	_r(164, 88, 16, 8, Color("a8603a"))              # pot
	_r(162, 87, 20, 2, Color("c07a4a"))
	_r(171, 72, 2, 15, Color("4fb83a"))              # seedling
	_r(165, 74, 6, 3, Color("6fd04a"))
	_r(173, 70, 7, 3, Color("6fd04a"))
	_r(168, 78, 4, 2, Color("6fd04a"))
	_r(170, 68, 4, 3, Color("d1342f"))               # a first tiny tomato
	# two scientists lean in
	_person(142, GROUND, Color("e8ece4"), Color("2a3340"), Color("2a1a14"), Color("d8a880"), 32.0)
	_r(148, GROUND - 22, 14, 2, Color("e8ece4"))      # reaching toward the plant
	_person(194, GROUND, Color("e8ece4"), Color("2a3340"), Color("c8c8c8"), Color("e0b898"), 32.0)
	_r(184, GROUND - 22, 10, 2, Color("e8ece4"))
	_r(180, GROUND - 25, 5, 7, Color("a8d8f0"))      # a tablet
	for i in 6:
		var a := 0.07 * (6 - i)
		_r(i * 3, 0, 3, H, Color(0, 0, 0, a))
		_r(W - (i + 1) * 3, 0, 3, H, Color(0, 0, 0, a))


func _farm() -> void:
	var hz := 78   # horizon
	var bands := [Color("e8a87c"), Color("f0b886"), Color("f6c894"), Color("f8d8a4"), Color("fae6b8")]
	var bh := float(hz) / bands.size()
	for i in bands.size():
		_r(0, i * bh, W, bh + 1, bands[i])
		if i > 0:
			for x in range(0, W, 2):
				_r(x + (i % 2), i * bh - 1, 1, 1, bands[i - 1])
	draw_circle(Vector2(236, hz - 2), 20, Color("fbe6a0"))
	draw_circle(Vector2(236, hz - 2), 13, Color("fff4c8"))
	for c in [[30, 20, 40], [200, 34, 52], [270, 14, 36]]:   # flat clouds
		_r(c[0], c[1], c[2], 4, Color("fff0d8"))
		_r(c[0] + 6, c[1] - 3, c[2] - 14, 3, Color("fff0d8"))
	# far hills
	for x in range(0, W, 2):
		var hh := 6.0 + 4.0 * sin(x * 0.03) + 3.0 * sin(x * 0.09 + 1.0)
		_r(x, hz - hh, 2, hh + 1, Color("a8906a"))
	# the barn, a windmill, a few trees
	_r(14, hz - 24, 46, 26, Color("9a3a2e"))
	draw_colored_polygon(PackedVector2Array([Vector2(10, hz - 23), Vector2(37, hz - 38), Vector2(64, hz - 23)]), Color("6a2a24"))
	_r(28, hz - 14, 18, 16, Color("e8d8b8"))
	_r(28, hz - 14, 18, 2, Color("6a2a24"))
	_r(36, hz - 14, 2, 16, Color("6a2a24"))
	_r(76, hz - 30, 3, 32, Color("5a4a3a"))
	for a in [0.4, 1.97, 3.54, 5.11]:
		draw_line(Vector2(77.5, hz - 30), Vector2(77.5, hz - 30) + Vector2(cos(a), sin(a)) * 14.0, Color("e8d8b8"), 2.0)
	for tx in [100, 112, 290, 304]:
		_r(tx, hz - 10, 2, 11, Color("5a4030"))
		draw_circle(Vector2(tx + 1, hz - 13), 6, Color("5a7a3a"))
	# the field: furrows running to the horizon
	_r(0, hz, W, H - hz, Color("6a4a30"))
	for i in range(-12, 13):
		var x0 := 160.0 + i * 30.0
		var x1 := 160.0 + i * 3.0
		draw_line(Vector2(x1, hz), Vector2(x0, H), Color("4a3220"), 2.0)
		draw_line(Vector2(x1 + 1.5, hz), Vector2(x0 + 14, H), Color("8a6440"), 1.0)
	for i in 24:                                  # a few rows of tiny sprouts far away
		_r(112 + (i % 12) * 8, hz + 3 + (i / 12) * 3, 1, 2, Color("6fa84a"))
	# a white lab van on the track at right
	_r(238, 86, 62, 24, Color("e8ece4"))
	_r(238, 86, 62, 2, Color("fff"))
	_r(296, 94, 18, 16, Color("e8ece4"))
	_r(302, 96, 12, 7, Color("7a9ab8"))
	_r(238, 100, 62, 3, Color("4fb83a"))          # a green stripe
	_r(240, 90, 12, 8, Color("4fb83a"))
	_r(244, 92, 4, 4, Color("e8ece4"))            # a leaf mark
	for wx in [250, 296]:
		draw_circle(Vector2(wx, 111), 6, Color("1a1a20"))
		draw_circle(Vector2(wx, 111), 3, Color("8a8a94"))
	# the handover: a crate with the seedling between farmer and scientist
	_r(148, 106, 24, 10, Color("8a6a40"))
	_r(148, 106, 24, 2, Color("b08a58"))
	_r(150, 108, 20, 6, Color("3a2a1a"))
	_r(159, 96, 2, 11, Color("4fb83a"))
	_r(154, 98, 6, 3, Color("6fd04a"))
	_r(161, 95, 7, 3, Color("6fd04a"))
	_r(158, 93, 4, 3, Color("d1342f"))
	# farmer (hat, overalls), scientist (white coat)
	_person(116, 118, Color("e8d8a8"), Color("3a5a98"), Color("2a1a14"), Color("d8a880"), 36.0)
	_straw_hat(116, 118 - 36)
	_r(124, 96, 24, 2, Color("e8d8a8"))           # arm out to the seedling
	_person(194, 118, Color("e8ece4"), Color("2a3340"), Color("c8c8c8"), Color("e0b898"), 36.0)
	_r(172, 96, 22, 2, Color("e8ece4"))
	# birds
	for b in [[60, 22], [74, 28], [150, 14]]:
		_r(b[0], b[1], 3, 1, Color("5a4a5a"))
		_r(b[0] + 3, b[1] - 1, 3, 1, Color("5a4a5a"))
	for i in 6:
		var a := 0.05 * (6 - i)
		_r(i * 3, 0, 3, H, Color(0, 0, 0, a))
		_r(W - (i + 1) * 3, 0, 3, H, Color(0, 0, 0, a))


# The epilogue stills use the same 320x180 pixel grid as the prologue.
# A warm, readable palette and broad silhouettes keep them consistent with the game.

# ---------- epilogue ----------

# horizontal dusk/dawn bands with a dithered seam, from the top down to `hz`
func _sky(cols: Array, hz: int) -> void:
	var bh := float(hz) / cols.size()
	for i in cols.size():
		_r(0, i * bh, W, bh + 1, cols[i])
		if i > 0:
			for x in range(0, W, 2):
				_r(x + (i % 2), i * bh - 1, 1, 1, cols[i - 1])

func _vignette(strength := 0.06) -> void:
	for i in 6:
		var a := strength * (6 - i)
		_r(i * 3, 0, 3, H, Color(0, 0, 0, a))
		_r(W - (i + 1) * 3, 0, 3, H, Color(0, 0, 0, a))

func _hills(hz: int, col: Color, amp := 8.0, ph := 0.0) -> void:
	for x in range(0, W, 2):
		var hh := amp + amp * 0.5 * sin(x * 0.03 + ph) + amp * 0.35 * sin(x * 0.09 + ph * 2.0)
		_r(x, hz - hh, 2, hh + 1, col)

func _tree(x: float, base: float, r := 6.0) -> void:
	_r(x, base - r - 2, 2, r + 3, Color("5a4030"))
	draw_circle(Vector2(x + 1, base - r - 3), r, Color("4f7a38"))
	draw_circle(Vector2(x - 1, base - r - 1), r * 0.6, Color("6a9a48"))

# 1. the lab again, in daylight: every report from the six stages on one table
func _epilogue_review() -> void:
	_r(0, 0, W, GROUND, Color("23383a"))
	for x in range(0, W, 40):
		_r(x, 0, 1, GROUND, Color("2e4648"))
	for y in range(14, GROUND, 26):
		_r(0, y, W, 1, Color("2e4648"))
	_r(0, 0, W, 10, Color("141e20"))
	for lx in [60, 160, 260]:
		_r(lx - 14, 10, 28, 2, Color("e8f4ec"))
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 14, 12), Vector2(lx + 14, 12),
			Vector2(lx + 32, 62), Vector2(lx - 32, 62)]), Color(0.9, 1.0, 0.9, 0.06))
	# the window now looks out on green fields in morning light
	_r(8, 22, 100, 72, Color("8ec4d8"))
	_r(8, 22, 100, 20, Color("a8d4e0"))
	_r(8, 60, 100, 34, Color("6a9a48"))
	for yy in [66, 74, 82, 90]:
		_r(8, yy, 100, 2, Color("4f7a38"))
	draw_circle(Vector2(84, 40), 8, Color("fff0b8"))
	_r(8, 22, 100, 2, Color("46585a"))
	_r(8, 92, 100, 3, Color("46585a"))
	_r(8, 22, 2, 72, Color("46585a"))
	_r(106, 22, 2, 72, Color("46585a"))
	_r(57, 22, 2, 72, Color("46585a"))
	# wall screen: the harvest curve, with six level dots along the bottom
	_r(150, 24, 130, 62, Color("141e20"))
	_r(152, 26, 126, 58, Color("1c3a34"))
	for g in range(0, 5):
		_r(156, 32 + g * 10, 118, 1, Color("2a5a4c"))
	for i in 70:
		var cy := 76.0 - pow(i / 70.0, 1.8) * 40.0
		_r(158 + i * 1.6, cy, 2, 2, Color("e8d060"))
	var dots := [Color("5aa83a"), Color("4a9ac0"), Color("d8a840"), Color("c08850"), Color("a8d0e0"), Color("c05a4a")]
	for i in 6:
		draw_circle(Vector2(170 + i * 20, 80), 3, dots[i])
	# table covered in reports
	_r(60, 98, 200, 5, Color("8a6a40"))
	_r(60, 98, 200, 1, Color("b08a58"))
	_r(66, 103, 6, 15, Color("39474d"))
	_r(248, 103, 6, 15, Color("39474d"))
	for k in [[78, 92], [96, 94], [118, 91], [150, 94], [182, 92], [206, 94], [226, 91]]:
		_r(k[0], k[1], 14, 6, Color("f0ece4"))
		_r(k[0] + 2, k[1] + 2, 10, 1, Color("8a9aa2"))
	_r(132, 86, 3, 12, Color("a8d8c0"))   # a flask
	_r(130, 84, 7, 3, Color("a8d8c0"))
	# floor
	_r(0, GROUND, W, H - GROUND, Color("1f2c31"))
	_r(0, GROUND, W, 2, Color("34464c"))
	for x in range(0, W, 28):
		_r(x, GROUND + 2, 1, H - GROUND, Color("17222a"))
	# three of the team, leaning over the reports
	_person(96, GROUND, Color("e8ece4"), Color("2a3340"), Color("2a1a14"), Color("d8a880"), 34.0)
	_r(102, GROUND - 22, 14, 2, Color("e8ece4"))
	_person(160, GROUND, Color("e8ece4"), Color("2a3340"), Color("c8c8c8"), Color("e0b898"), 34.0)
	_r(166, GROUND - 22, 10, 2, Color("e8ece4"))
	_person(224, GROUND, Color("e8ece4"), Color("2a3340"), Color("5a3a20"), Color("a8744c"), 34.0)
	_r(218, GROUND - 22, 8, 2, Color("e8ece4"))
	_r(212, GROUND - 25, 5, 7, Color("a8d8f0"))   # a tablet
	_vignette()

# 2. dawn at Old Elm: the farmer passes the first seedlings to the people who came to help
func _epilogue_handover() -> void:
	var hz := 76
	_sky([Color("7aa8c0"), Color("9cc0c8"), Color("c8d4b8"), Color("f0d8a0"), Color("f6c888")], hz)
	draw_circle(Vector2(60, hz), 18, Color("fbe6a0"))
	draw_circle(Vector2(60, hz), 11, Color("fff4c8"))
	_hills(hz, Color("7a9a68"), 9.0, 1.0)
	_hills(hz + 3, Color("5a7a48"), 6.0, 3.0)
	for t in [20, 34, 284, 300]:
		_tree(t, hz + 4)
	# fence along the field's far edge
	for fx in range(0, W, 12):
		_r(fx, hz + 2, 2, 8, Color("7a5a38"))
	_r(0, hz + 4, W, 2, Color("8a6a40"))
	# tilled field, rows running to the horizon
	_r(0, hz + 10, W, H, Color("6a4a30"))
	for i in range(-12, 13):
		draw_line(Vector2(160 + i * 3.0, hz + 10), Vector2(160 + i * 30.0, H), Color("4a3220"), 2.0)
		draw_line(Vector2(161.5 + i * 3.0, hz + 10), Vector2(174 + i * 30.0, H), Color("8a6440"), 1.0)
	# the lab van, back doors open, trays of seedlings inside
	_r(222, 66, 62, 42, Color("e8ece4"))
	_r(222, 66, 62, 2, Color.WHITE)
	_r(228, 72, 50, 34, Color("2a3038"))
	for ty in [78, 90]:
		_r(230, ty, 46, 3, Color("8a6a40"))
		for k in 7:
			_r(232 + k * 6, ty - 5, 2, 5, Color("4fb83a"))
			_r(231 + k * 6, ty - 4, 4, 1, Color("6fd04a"))
	_r(222, 100, 62, 3, Color("4fb83a"))
	draw_circle(Vector2(236, 110), 6, Color("1a1a20"))
	draw_circle(Vector2(236, 110), 3, Color("8a8a94"))
	# the farmer holds out a seedling; a kid, a mother, two soldiers wait in a line
	_person(150, 118, Color("e8d8a8"), Color("3a5a98"), Color("2a1a14"), Color("d8a880"), 36.0)
	_straw_hat(150, 118 - 36)
	_r(142, 98, 10, 2, Color("e8d8a8"))
	_r(140, 94, 3, 4, Color("6fd04a"))
	_r(139, 93, 5, 1, Color("4fb83a"))
	_person(122, 118, Color("c46a5a"), Color("2a2430"), Color("5a3a20"), Color("e0b898"), 20.0)
	_r(132, 100, 8, 1, Color("c46a5a"))
	_person(96, 118, Color("7a4a5a"), Color("2a2430"), Color("3a2418"), Color("d8a880"), 32.0)
	_r(100, 103, 5, 5, Color("8a6a40"))           # a basket
	_person(72, 118, Color("5a6a4a"), Color("3a3424"), Color("1a1410"), Color("a8744c"), 34.0)
	_r(80, 90, 2, 28, Color("7a5a38"))            # a hoe over the shoulder
	_r(78, 89, 7, 2, Color("8a8a94"))
	_person(196, 118, Color("e8ece4"), Color("2a3340"), Color("c8c8c8"), Color("e0b898"), 34.0)
	_r(176, 98, 20, 2, Color("e8ece4"))
	_r(172, 96, 5, 5, Color("a8d8f0"))
	# birds over the hills
	for b in [[110, 24], [124, 30], [190, 18]]:
		_r(b[0], b[1], 3, 1, Color("4a5a6a"))
		_r(b[0] + 3, b[1] - 1, 3, 1, Color("4a5a6a"))
	_vignette(0.05)

# 3. the market: one plot became a field, one field became a market full of food
func _epilogue_harvest() -> void:
	_sky([Color("7ab4d8"), Color("94c4e0"), Color("b0d4e8"), Color("d0e4ec")], 70)
	for c in [[40, 14, 40], [210, 24, 50]]:
		_r(c[0], c[1], c[2], 4, Color("f4f8f8"))
		_r(c[0] + 6, c[1] - 3, c[2] - 14, 3, Color("f4f8f8"))
	# town roofs behind the stalls
	for b in [[0, 30, 44, 40], [40, 38, 36, 32], [74, 28, 50, 42], [200, 34, 40, 36], [238, 26, 48, 44], [284, 36, 40, 34]]:
		_r(b[0], b[1], b[2], b[3], Color("b8a088") if (b[0] / 40) % 2 == 0 else Color("a8887a"))
		draw_colored_polygon(PackedVector2Array([Vector2(b[0] - 3, b[1]), Vector2(b[0] + b[2] / 2.0, b[1] - 12),
			Vector2(b[0] + b[2] + 3, b[1])]), Color("8a4a3a"))
		for wx in range(b[0] + 6, b[0] + b[2] - 8, 12):
			_r(wx, b[1] + 8, 5, 7, Color("5a6a7a"))
	_r(0, 70, W, 48, Color("c8b898"))              # cobbles
	for y in range(74, GROUND, 6):
		for x in range(((y / 6) % 2) * 5, W, 10):
			_r(x, y, 9, 1, Color("a8987a"))
	# stalls with striped awnings, each overflowing with a different crop
	var stalls := [[16, Color("c04a3a"), Color("d1342f"), 0], [108, Color("3a8a4a"), Color("e8c040"), 1], [200, Color("c08a30"), Color("6fb83a"), 2]]
	for st in stalls:
		var x: int = st[0]
		_r(x + 2, 60, 2, 50, Color("6a4a2a"))
		_r(x + 84, 60, 2, 50, Color("6a4a2a"))
		for k in 11:
			_r(x + k * 8, 54, 8, 10, st[1] if k % 2 == 0 else Color("f4ecd8"))
		_r(x, 64, 88, 2, Color("00000030"))
		_r(x + 2, 92, 84, 18, Color("8a6a40"))
		_r(x + 2, 92, 84, 2, Color("b08a58"))
		for c in 6:
			var cx := x + 6 + c * 13
			_r(cx - 1, 84, 12, 8, Color("6a4a2a"))
			match st[3]:
				0:
					for q in 3:
						draw_circle(Vector2(cx + 2 + q * 4, 83), 3, Color("d1342f"))
				1:
					_r(cx + 1, 76, 3, 9, Color("e8c040"))
					_r(cx + 5, 78, 3, 7, Color("e8c040"))
					_r(cx, 80, 2, 4, Color("4fb83a"))
				2:
					draw_circle(Vector2(cx + 5, 82), 4, Color("6fb83a"))
					_r(cx + 2, 80, 1, 5, Color("3f8a2a"))
					_r(cx + 6, 80, 1, 5, Color("3f8a2a"))
	# shoppers, and the stallholders behind their counters
	var shoppers := [[70, Color("5a6c6a"), Color("2a2c3a"), Color("2a1a14"), Color("d8a880")],
		[96, Color("8a5a4a"), Color("3a2a2a"), Color("1a1410"), Color("a8744c")],
		[176, Color("4a6a8a"), Color("2a2a34"), Color("6a6a70"), Color("e0b898")],
		[290, Color("7a4a5a"), Color("2a2430"), Color("3a2418"), Color("d8a880")]]
	for sh in shoppers:
		_person(sh[0], GROUND + 2, sh[1], sh[2], sh[3], sh[4], 30.0)
	_person(160, GROUND + 4, Color("c46a5a"), Color("2a2430"), Color("5a3a20"), Color("e0b898"), 18.0)
	_r(166, GROUND - 6, 4, 4, Color("d1342f"))     # a kid with a tomato
	_person(44, 100, Color("e8d8a8"), Color("3a5a98"), Color("2a1a14"), Color("d8a880"), 30.0)
	_person(236, 100, Color("e8ece4"), Color("2a3340"), Color("c8c8c8"), Color("e0b898"), 30.0)
	_r(0, GROUND, W, H - GROUND, Color("b8a888"))
	_r(0, GROUND, W, 1, Color("8a7a5a"))
	_vignette(0.04)

# 4. sunrise over the valley, over the farmer's shoulder: a dark figure with a hoe,
# terraced fields, gold wheat and a vegetable patch in front
func _epilogue_sunrise() -> void:
	var hz := 76
	_sky([Color("5a7aa8"), Color("88a0b8"), Color("c8b0a8"), Color("f0c890"), Color("f8dca0"), Color("fce8b0")], hz)
	for r in [[44, "f6d490", 0.35], [32, "fae0a0", 0.5], [20, "fff0c0", 0.8]]:
		draw_circle(Vector2(150, hz - 8), r[0], Color(1, 0.9, 0.6, r[2] * 0.6) if r[0] > 30 else Color(r[1]))
	# puffy clouds lit from below
	for c in [[20, 18, 50], [214, 12, 60], [260, 40, 44]]:
		_r(c[0], c[1], c[2], 6, Color("fce0b8"))
		_r(c[0] + 6, c[1] - 4, c[2] - 16, 4, Color("fff0d0"))
		_r(c[0] + 2, c[1] + 6, c[2] - 6, 2, Color("e8a888"))
	# mountains, far and near
	_hills(hz, Color("7a96a0"), 14.0, 0.2)
	_hills(hz + 4, Color("5f8a68"), 10.0, 2.4)
	# terraced fields stepping down the valley, alternating green and gold
	var tcols := [Color("7ab048"), Color("d8b848"), Color("5f9a3a"), Color("c8a83a"), Color("6aa840")]
	for i in 5:
		var ty := hz + 4 + i * 7
		_r(0, ty, W, 8, tcols[i])
		_r(0, ty, W, 1, tcols[i].lightened(0.2))
		for x in range(i * 3, W, 6):
			_r(x, ty + 3, 1, 3, tcols[i].darkened(0.2))
	# a farmhouse and a tree in the middle distance
	_r(236, hz + 1, 14, 9, Color("c8a888"))
	draw_colored_polygon(PackedVector2Array([Vector2(234, hz + 1), Vector2(243, hz - 6), Vector2(252, hz + 1)]), Color("8a4a3a"))
	_r(242, hz + 4, 3, 6, Color("5a3a2a"))
	_tree(262, hz + 10, 7.0)
	_tree(222, hz + 11, 5.0)
	# birds
	for b in [[170, 34], [182, 28], [196, 36]]:
		_r(b[0], b[1], 3, 1, Color("3a3a4a"))
		_r(b[0] + 3, b[1] - 1, 3, 1, Color("3a3a4a"))
	# foreground meadow on the right: gold wheat, then cabbages and carrots
	_r(0, 112, W, 70, Color("4f7a38"))
	for x in range(190, W, 3):
		var wh := 14 + (x * 7) % 6
		_r(x, 108 - wh + 10, 1, wh, Color("e0b848"))
		_r(x - 1, 108 - wh + 9, 3, 2, Color("f0cc60"))
	_r(190, 112, 130, 12, Color("c8a038"))
	_r(120, 112, 90, 30, Color("3f6a2a"))
	for k in [[134, 114, 9], [156, 118, 10], [180, 113, 9]]:      # cabbages
		draw_circle(Vector2(k[0], k[1]), k[2], Color("5fa848"))
		draw_circle(Vector2(k[0] - 1, k[1] - 1), k[2] - 3, Color("8ad060"))
		draw_arc(Vector2(k[0], k[1]), k[2] - 1, 0.3, 2.8, 10, Color("3f7a30"), 1.0)
	for cx in [200, 214, 228]:                                   # carrot tops
		_r(cx, 106, 1, 6, Color("5fa848"))
		_r(cx - 2, 104, 1, 5, Color("5fa848"))
		_r(cx + 2, 104, 1, 5, Color("5fa848"))
		_r(cx - 1, 112, 3, 4, Color("e8802a"))
	# the farmer: a dark figure against the light, cap, hoe over the shoulder
	var sil := Color("1c2420")
	var rim := Color("5a6a48")
	draw_colored_polygon(PackedVector2Array([Vector2(8, 126), Vector2(14, 96), Vector2(32, 84),
		Vector2(66, 84), Vector2(84, 98), Vector2(92, 126)]), sil)
	draw_line(Vector2(66, 84), Vector2(84, 98), rim, 1.0)
	draw_line(Vector2(84, 98), Vector2(92, 126), rim, 1.0)
	_r(42, 76, 14, 10, sil)                                      # neck
	draw_circle(Vector2(50, 66), 11, sil)                        # head
	_r(38, 54, 26, 8, sil)                                       # cap crown
	_r(58, 60, 14, 3, sil)                                       # cap brim, toward the view
	draw_arc(Vector2(50, 66), 11, -1.1, 0.5, 8, rim, 1.0)
	# the hoe: handle from the hand in front of the chest up over the shoulder, blade behind
	draw_line(Vector2(88, 108), Vector2(20, 46), Color("6a4a2a"), 3.0)
	draw_line(Vector2(88, 108), Vector2(60, 82), Color("3a2a1a"), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(8, 40), Vector2(20, 36), Vector2(24, 52), Vector2(14, 54)]), Color("8a8a94"))
	draw_colored_polygon(PackedVector2Array([Vector2(8, 40), Vector2(20, 36), Vector2(21, 40), Vector2(10, 43)]), Color("b8b8c4"))
	draw_circle(Vector2(88, 108), 5, sil)                        # the hand
	draw_colored_polygon(PackedVector2Array([Vector2(70, 92), Vector2(90, 104), Vector2(86, 114), Vector2(64, 104)]), sil)
	_vignette(0.04)
