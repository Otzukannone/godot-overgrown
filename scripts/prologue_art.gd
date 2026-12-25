extends Control
# Pixel-art stills for the prologue and epilogue. Drawn in a 320x180 grid (one art pixel = 4 screen
# pixels, see prologue.gd) and shown with nearest filtering. Story figures are composed fully
# inside the illustration frame; the final sunrise uses a deliberate waist-up foreground crop.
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
	var floor_y := 104.0
	_r(0, floor_y, W, H - floor_y, Color("1f2c31"))
	_r(0, floor_y, W, 2, Color("34464c"))
	for x in range(0, W, 28):
		_r(x, floor_y + 2, 1, H - floor_y, Color("17222a"))
	# Three of the team lean over the reports; the full figures stay clear of narration.
	_person(96, 104, Color("e8ece4"), Color("2a3340"), Color("2a1a14"), Color("d8a880"), 34.0)
	_r(102, 86, 14, 2, Color("e8ece4"))
	_person(160, 104, Color("e8ece4"), Color("2a3340"), Color("c8c8c8"), Color("e0b898"), 34.0)
	_r(166, 86, 10, 2, Color("e8ece4"))
	_person(224, 104, Color("e8ece4"), Color("2a3340"), Color("5a3a20"), Color("a8744c"), 34.0)
	_r(218, 86, 8, 2, Color("e8ece4"))
	_r(212, 83, 5, 7, Color("a8d8f0"))   # a tablet
	_vignette()

# 2. dawn at Old Elm: the farmer and community plant the first new crop together.
# The field perspective deliberately follows the prologue farm slide: long furrows
# converge at the horizon, with seedlings growing directly from the soil (no odd crate/plot slab).
func _draw_handover_worker(cx: float, foot_y: float, shirt: Color, pants: Color,
		hair: Color, skin: Color, wears_hat := false, reach_dir := 0) -> void:
	# Chunkier, grounded figures: boots, separated legs, a shaped torso and visible arms.
	# The baseline is deliberately above the narration panel (y=125 in the art canvas).
	var x := roundf(cx)
	var base := roundf(foot_y)
	var boot := Color("29231d")
	var boot_lit := Color("64503a")
	_r(x - 5, base, 12, 1, Color(0.16, 0.12, 0.08, 0.36))
	# Legs and boots.
	_r(x - 4, base - 13, 4, 10, pants.darkened(0.08))
	_r(x + 1, base - 13, 4, 10, pants)
	_r(x - 5, base - 4, 5, 3, boot)
	_r(x + 1, base - 4, 5, 3, boot)
	_r(x - 5, base - 4, 3, 1, boot_lit)
	_r(x + 1, base - 4, 3, 1, boot_lit)
	# Body and arms, with a darker side plane to give each worker some volume.
	_r(x - 5, base - 27, 11, 14, shirt)
	_r(x + 2, base - 26, 4, 12, shirt.darkened(0.18))
	_r(x - 7, base - 25, 3, 11, shirt.darkened(0.06))
	_r(x + 6, base - 25, 3, 10, shirt)
	_r(x - 7, base - 15, 3, 4, skin.darkened(0.05))
	_r(x + 6, base - 16, 3, 4, skin.darkened(0.05))
	# Head, hair and a small neck gap.
	_r(x - 3, base - 35, 8, 8, skin)
	_r(x - 4, base - 36, 9, 3, hair)
	_r(x - 4, base - 34, 2, 4, hair.darkened(0.08))
	_r(x + 3, base - 32, 1, 2, Color("30251d"))
	_r(x - 1, base - 28, 4, 1, skin.darkened(0.12))
	if wears_hat:
		_r(x - 6, base - 38, 12, 2, Color("c5a45d"))
		_r(x - 3, base - 42, 8, 4, Color("d8bb75"))
		_r(x - 3, base - 39, 8, 1, Color("9a713e"))
	else:
		_r(x - 4, base - 37, 9, 2, hair)
	# A reaching arm is drawn toward the shared seedling, not across another figure.
	if reach_dir > 0:
		_r(x + 4, base - 25, 22, 3, shirt)
		_r(x + 20, base - 25, 5, 3, skin)
	elif reach_dir < 0:
		_r(x - 29, base - 25, 25, 3, shirt)
		_r(x - 34, base - 25, 5, 3, skin)


# 2. dawn at Old Elm: the farmer passes the first seedlings to the people who came to help.
# The field remains the dominant subject; the figures are grounded along its near edge.
func _epilogue_handover() -> void:
	var hz := 75
	_sky([Color("6d91aa"), Color("91b6bb"), Color("c6cba9"), Color("e9c18a"), Color("f4d5a0")], hz)
	draw_circle(Vector2(54, 63), 17, Color("f9df9a"))
	draw_circle(Vector2(54, 63), 10, Color("fff0c2"))
	_hills(hz, Color("8aa276"), 8.0, 0.8)
	_hills(hz + 6, Color("557b4a"), 6.0, 2.2)
	# Small homes and trees stay behind the field and do not collide with the van.
	for home in [[18, 67, 25, 17], [276, 63, 30, 21]]:
		_r(home[0], home[1], home[2], home[3], Color("b89a73"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(home[0] - 3, home[1] + 1),
			Vector2(home[0] + home[2] * 0.5, home[1] - 9),
			Vector2(home[0] + home[2] + 3, home[1] + 1)]), Color("75453a"))
		_r(home[0] + 10, home[1] + 7, 5, 10, Color("49352a"))
	for tx in [92.0, 218.0, 303.0]:
		_tree(tx, 84.0, 5.0 if tx != 218.0 else 7.0)

	# Field rows converge toward the centre of the horizon, matching the prologue farm.
	_r(0, 82, W, H - 82, Color("6a4a30"))
	for i in range(-12, 13):
		var top_x := 160.0 + float(i) * 3.0
		var bottom_x := 160.0 + float(i) * 30.0
		draw_line(Vector2(top_x, 83), Vector2(bottom_x, H), Color("4a3220"), 2.0, false)
		draw_line(Vector2(top_x + 1.5, 83), Vector2(bottom_x + 9.0, H), Color("927049"), 1.0, false)

	# A single narrow farm track leads to the delivery van on the far-right edge.
	# It is painted after the furrows so the track cleanly separates from the planted rows.
	for y in range(84, 121, 2):
		var p := float(y - 84) / 37.0
		var path_x := lerpf(240.0, 271.0, p) + sin(p * PI) * 7.0
		var path_w := lerpf(7.0, 19.0, p)
		_r(path_x - path_w * 0.5, y, path_w, 2, Color("b49a68"))
		_r(path_x - path_w * 0.5 + 1.0, y, 1.0, 2, Color("c8b184"))

	# Fewer, deliberately spaced seedling rows. Keep the central handover clear.
	var plant_rows := [
		[93.0, [112.0, 136.0, 184.0, 208.0]],
		[101.0, [91.0, 116.0, 143.0, 177.0, 204.0, 229.0]],
		[109.0, [23.0, 57.0, 94.0, 229.0, 293.0, 311.0]],
	]
	for row in plant_rows:
		var py := float(row[0])
		for plant_x_value in row[1]:
			var plant_x := float(plant_x_value)
			_r(plant_x, py, 2.0, 5.0, Color("3d7838"))
			_r(plant_x - 4.0, py + 1.0, 5.0, 2.0, Color("70ad4b"))
			_r(plant_x + 1.0, py - 1.0, 5.0, 2.0, Color("8bc65c"))
			_r(plant_x + 1.0, py + 3.0, 3.0, 2.0, Color("5c9b42"))

	# Compact lab van on the track. Wheels touch the road and the body stays behind people.
	_r(258, 78, 58, 28, Color("d8ddd5"))
	_r(258, 78, 58, 3, Color("f1f0df"))
	_r(263, 83, 46, 18, Color("26343a"))
	_r(267, 87, 38, 2, Color("80613d"))
	_r(267, 94, 38, 2, Color("80613d"))
	for row_y in [86, 93]:
		for k in 6:
			var sx := 270 + k * 6
			_r(sx, row_y, 2, 4, Color("398844"))
			_r(sx - 2, row_y + 1, 3, 2, Color("73b94d"))
	_r(258, 101, 58, 4, Color("4b9b43"))
	for wx in [271.0, 304.0]:
		draw_circle(Vector2(wx, 110), 6, Color("20242a"))
		draw_circle(Vector2(wx, 110), 3, Color("a2a6a4"))
		_r(wx - 6.0, 116, 12, 1, Color(0.13, 0.11, 0.08, 0.32))

	# The seedling is passed at chest height between the two main figures.
	_r(155, 91, 2, 10, Color("3f8b43"))
	_r(149, 92, 7, 3, Color("77bd4e"))
	_r(157, 89, 7, 3, Color("77bd4e"))
	_r(154, 86, 4, 3, Color("77bd4e"))
	_r(151, 101, 11, 3, Color("8a6a40"))

	# Two neighbours stand to the left; the farmer and scientist exchange the seedling.
	# Their boots share one baseline and their bodies are drawn over the furrows/seedlings.
	_draw_handover_worker(47, 120, Color("657b57"), Color("343b32"), Color("30261e"), Color("b98261"))
	_draw_handover_worker(82, 120, Color("a85f52"), Color("34313a"), Color("493023"), Color("dfb18c"))
	_draw_handover_worker(126, 120, Color("e1d4a9"), Color("405f83"), Color("35251c"), Color("d6a17d"), true, 1)
	_draw_handover_worker(190, 120, Color("e7e9df"), Color("34414a"), Color("c5c2b5"), Color("d9aa8a"), false, -1)
	# Short coat highlights and the farmer's familiar straw brim make the main pair readable.
	_r(120, 93, 9, 2, Color("f0e1bd"))
	_r(185, 93, 8, 2, Color("f4f0e5"))
	# Soft contact shadows reinforce that all four figures stand on the same field edge.
	for shadow_x in [47.0, 82.0, 126.0, 190.0]:
		_r(shadow_x - 6.0, 120, 13.0, 1.0, Color(0.12, 0.10, 0.07, 0.38))
	_vignette(0.045)

# 3. the market: several farms now supply a busy, welcoming village market.
# Vendors stand behind their counters; shoppers stand on the same pavement baseline.
func _epilogue_harvest() -> void:
	_sky([Color("75a9c6"), Color("91bdd3"), Color("b6d4d8"), Color("d9dfcf")], 67)
	for c in [[24, 17, 42], [207, 13, 55], [267, 31, 36]]:
		_r(c[0], c[1], c[2], 4, Color("f4edda"))
		_r(c[0] + 7, c[1] - 3, c[2] - 16, 3, Color("fff5e2"))
	_hills(80, Color("86a36e"), 7.0, 0.7)
	_hills(86, Color("547d48"), 5.0, 2.5)
	# Village buildings behind the market.
	for b in [[3, 43, 39, 37], [48, 48, 34, 32], [88, 39, 43, 41],
			[193, 45, 37, 35], [235, 39, 42, 41], [281, 46, 38, 34]]:
		_r(b[0], b[1], b[2], b[3], Color("b7a18a") if int(b[0]) % 2 == 0 else Color("a18a78"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(b[0] - 3, b[1] + 1), Vector2(b[0] + b[2] * 0.5, b[1] - 11),
			Vector2(b[0] + b[2] + 3, b[1] + 1)]), Color("805044"))
		for wx in range(int(b[0]) + 7, int(b[0] + b[2]) - 5, 12):
			_r(wx, b[1] + 9, 5, 7, Color("536a75"))

	# Street and pavement. The walkable baseline is y=120.
	_r(0, 83, W, H - 83, Color("9a896b"))
	for y in range(86, 120, 6):
		for x in range((floori(float(y) / 6.0) % 2) * 5, W, 12):
			_r(x, y, 10, 1, Color("b8a989"))
	_r(0, 119, W, 1, Color("78694f"))

	var stalls := [
		{"x": 8, "awning": Color("b94c3c"), "crop": 0,
			"shirt": Color("e0d3ad"), "pants": Color("3d5144"), "hair": Color("433124"), "skin": Color("d2a07c")},
		{"x": 112, "awning": Color("4b8c4c"), "crop": 1,
			"shirt": Color("e6e6da"), "pants": Color("3b4b50"), "hair": Color("c6bca8"), "skin": Color("d9ad8e")},
		{"x": 216, "awning": Color("bd8a36"), "crop": 2,
			"shirt": Color("d8c08d"), "pants": Color("46523b"), "hair": Color("30231c"), "skin": Color("a87452")},
	]

	# Stall posts and awnings are drawn first.
	for stall in stalls:
		var sx := int(stall["x"])
		_r(sx + 2, 61, 2, 59, Color("65472e"))
		_r(sx + 84, 61, 2, 59, Color("65472e"))
		for k in 11:
			_r(sx + k * 8, 56, 8, 11, stall["awning"] if k % 2 == 0 else Color("eee3c9"))
		_r(sx, 66, 88, 3, Color("5b4030"))

	# Vendors are drawn at the real pavement baseline (feet at y=120), behind the counter.
	# The counter front is drawn afterwards, so their lower bodies naturally sit behind it.
	_person(43, 120, stalls[0]["shirt"], stalls[0]["pants"], stalls[0]["hair"], stalls[0]["skin"], 43.0)
	_person(147, 120, stalls[1]["shirt"], stalls[1]["pants"], stalls[1]["hair"], stalls[1]["skin"], 43.0)
	_person(251, 120, stalls[2]["shirt"], stalls[2]["pants"], stalls[2]["hair"], stalls[2]["skin"], 43.0)
	# Simple arms rest on the counter edge.
	_r(31, 88, 12, 3, stalls[0]["shirt"])
	_r(27, 87, 4, 4, stalls[0]["skin"])
	_r(135, 88, 12, 3, stalls[1]["shirt"])
	_r(131, 87, 4, 4, stalls[1]["skin"])
	_r(239, 88, 12, 3, stalls[2]["shirt"])
	_r(235, 87, 4, 4, stalls[2]["skin"])

	# Produce sits above the counter shelf.
	for stall in stalls:
		var sx := int(stall["x"])
		_r(sx, 89, 88, 3, Color("5b4030"))
		for c in 6:
			var cx := sx + 8 + c * 12
			_r(cx - 1, 84, 11, 5, Color("6a4a2a"))
			match int(stall["crop"]):
				0:
					for q in 3:
						draw_circle(Vector2(cx + q * 4, 82), 3, Color("d94b3e"))
					_r(cx + 2, 78, 2, 3, Color("4f9a42"))
				1:
					_r(cx + 2, 74, 3, 10, Color("e0bd4b"))
					_r(cx + 7, 76, 3, 8, Color("d9aa3c"))
					_r(cx + 1, 74, 2, 4, Color("5c9942"))
				2:
					draw_circle(Vector2(cx + 5, 82), 5, Color("67a84a"))
					_r(cx + 2, 79, 2, 6, Color("3d7d37"))
		# Counter face occludes the vendors' lower torsos; their feet still land on pavement.
		_r(sx + 2, 94, 84, 17, Color("795332"))
		_r(sx + 2, 94, 84, 3, Color("bd9254"))
		_r(sx + 5, 107, 78, 2, Color("5b3d2b"))

	# Shoppers stand in front of the stalls, all feet aligned with the same pavement line.
	_person(84, 120, Color("6b8190"), Color("344052"), Color("38271e"), Color("c99373"), 30.0)
	_person(190, 120, Color("a66b58"), Color("3d3b42"), Color("4a3325"), Color("dfb28e"), 31.0)
	_person(298, 120, Color("6d8059"), Color("3b4037"), Color("2a201a"), Color("a87452"), 28.0)
	_person(154, 120, Color("c16d56"), Color("414052"), Color("5a3a25"), Color("e2b694"), 23.0)
	_r(160, 105, 9, 7, Color("9b7040"))
	_r(161, 104, 7, 2, Color("c69a55"))
	# Ground contact shadows under the shoppers make their footing explicit.
	for shadow_x in [84.0, 190.0, 298.0, 154.0]:
		_r(shadow_x - 3.0, 120.0, 12.0, 1.0, Color(0.18, 0.16, 0.12, 0.42))
	for crate in [[12, 105], [276, 105]]:
		_r(crate[0], crate[1], 16, 8, Color("815a38"))
		_r(crate[0] + 2, crate[1] - 2, 12, 3, Color("6ba64a"))
	_vignette(0.035)

# 4. sunrise over the valley, seen from behind the farmer.
# The farmer is a close foreground figure entering from below the frame. His torso
# continues past H, so the crop happens at the viewport edge rather than at a drawn waist.
func _epilogue_sunrise() -> void:
	var hz := 70
	_sky([Color("627fa4"), Color("8da5b2"), Color("c5b6a0"), Color("e9c28d"), Color("f5d99e"), Color("fbe9b8")], hz)
	# Warm sunrise, kept behind the distant valley.
	for glow in [[43, Color(1.0, 0.72, 0.39, 0.10)], [31, Color(1.0, 0.78, 0.43, 0.18)], [20, Color("ffe6a5")], [12, Color("fff2cc")]]:
		draw_circle(Vector2(183, 65), glow[0], glow[1])
	for c in [[19, 19, 42], [230, 14, 49], [270, 39, 35]]:
		_r(c[0], c[1], c[2], 3, Color("f7e2c0"))
		_r(c[0] + 6, c[1] - 3, c[2] - 15, 3, Color("fff0d5"))
	_hills(hz + 2, Color("849b9a"), 13.0, 0.4)
	_hills(hz + 7, Color("64875f"), 9.0, 2.1)
	_hills(hz + 12, Color("456f43"), 6.0, 0.8)
	for tx in [108.0, 125.0, 143.0, 262.0, 281.0, 301.0]:
		_tree(tx, 91.0, 4.0 if tx < 200.0 else 5.0)

	# Terraced fields and a winding track lead toward the farmhouse.
	var terrace_cols := [Color("78a64b"), Color("c9a847"), Color("639544"), Color("b99838"), Color("4f833b")]
	for i in 5:
		var yy := 82 + i * 7
		_r(0, yy, W, 8, terrace_cols[i])
		_r(0, yy, W, 1, terrace_cols[i].lightened(0.16))
		for x in range((i % 2) * 3, W, 7):
			_r(x, yy + 3, 1, 3, terrace_cols[i].darkened(0.22))
	for y in range(83, 116, 2):
		var progress := float(y - 83) / 33.0
		var track_x := lerpf(224.0, 177.0, progress) + sin(progress * PI) * 13.0
		var track_w := lerpf(10.0, 28.0, progress)
		_r(track_x - track_w * 0.5, y, track_w, 2, Color("b49a68"))

	# Small farmhouse and windbreak on the right; leave the left foreground for the farmer.
	_r(245, 68, 25, 17, Color("c4a27d"))
	draw_colored_polygon(PackedVector2Array([Vector2(241, 69), Vector2(257, 57), Vector2(274, 69)]), Color("805044"))
	_r(255, 75, 5, 10, Color("49352a"))
	_r(249, 72, 5, 4, Color("9eb9b4"))
	_tree(282, 86, 8.0)
	_tree(222, 86, 5.0)

	# Foreground crop rows remain visible on the right side of the composition.
	_r(105, 103, 215, 13, Color("426f35"))
	for row in range(3):
		var ry := 104 + row * 4
		for x in range(116 + row * 7, 316, 17):
			_r(x, ry, 2, 6, Color("2f6331"))
			_r(x - 3, ry, 4, 3, Color("70ad4b"))
			_r(x + 1, ry - 1, 4, 3, Color("86c35a"))

	# --- Foreground farmer: a close, back-facing crop like the reference illustration. ---
	# The lower torso and arms continue beyond y=H. There is deliberately NO waist,
	# hem, belt, or visible lower-body endpoint; the SubViewport clips the figure.
	var coat := Color("070909")
	var coat_mid := Color("0c0f0e")
	var coat_shadow := Color("030505")
	var rim := Color("d2a36c")
	var seam := Color("252a25")
	var wood_dark := Color("302319")
	var wood := Color("775331")
	var wood_light := Color("9a7043")

	# Hoe rests across the farmer's shoulders, nearly horizontal. The shaft is drawn
	# first, behind the head and upper body, so it disappears naturally at the neck.
	draw_line(Vector2(5, 51), Vector2(126, 88), wood_dark, 7.0, false)
	draw_line(Vector2(7, 50), Vector2(125, 87), wood, 4.0, false)
	draw_line(Vector2(10, 50), Vector2(120, 84), wood_light, 1.0, false)
	# Flat steel blade at the left end, aligned across the shaft like a carried hoe.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11, 38), Vector2(9, 34), Vector2(18, 40),
		Vector2(13, 57), Vector2(-7, 61), Vector2(-15, 53)]), Color("515b5c"))
	_r(-8, 39, 16, 3, Color("87908d"))
	_r(-8, 55, 17, 3, Color("3b4545"))
	_r(5, 47, 9, 7, wood_dark)

	# Coat/back silhouette. These sides run past the bottom of the 320x180 art canvas.
	# The lower edge is outside the viewport, not a visible cut across the body.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, 220), Vector2(-22, 164), Vector2(-20, 137),
		Vector2(-14, 119), Vector2(-5, 105), Vector2(8, 96),
		Vector2(24, 90), Vector2(43, 88), Vector2(61, 91),
		Vector2(78, 98), Vector2(94, 109), Vector2(107, 125),
		Vector2(112, 150), Vector2(114, 220)]), coat)
	# Left shoulder and hanging upper arm merge into the off-screen torso.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-23, 220), Vector2(-20, 132), Vector2(-12, 111),
		Vector2(2, 101), Vector2(17, 107), Vector2(14, 134),
		Vector2(7, 165), Vector2(5, 220)]), coat_shadow)
	# The near arm rises just enough to steady the hoe at shoulder height.
	draw_colored_polygon(PackedVector2Array([
		Vector2(66, 94), Vector2(76, 91), Vector2(87, 84),
		Vector2(100, 81), Vector2(111, 84), Vector2(116, 90),
		Vector2(108, 96), Vector2(96, 96), Vector2(84, 103),
		Vector2(72, 105)]), coat_mid)
	# Neck and head, viewed from behind with a slight right-facing profile.
	_r(38, 76, 23, 21, coat_shadow)
	draw_colored_polygon(PackedVector2Array([
		Vector2(31, 54), Vector2(38, 48), Vector2(57, 48),
		Vector2(67, 55), Vector2(69, 68), Vector2(65, 80),
		Vector2(56, 88), Vector2(43, 86), Vector2(34, 77),
		Vector2(29, 65)]), coat_mid)
	# Ear/cheek profile facing the valley; no visible facial features.
	_r(61, 66, 8, 11, coat)
	_r(59, 68, 4, 7, rim)
	# Cap crown and forward brim, kept broad and low like the reference silhouette.
	draw_colored_polygon(PackedVector2Array([
		Vector2(27, 54), Vector2(31, 43), Vector2(40, 37),
		Vector2(55, 37), Vector2(65, 43), Vector2(68, 50),
		Vector2(83, 53), Vector2(84, 57), Vector2(62, 58),
		Vector2(43, 57), Vector2(27, 58)]), coat_shadow)
	_r(35, 40, 19, 3, rim)
	_r(61, 52, 22, 3, coat)

	# Strong, warm rim light from the sunrise: keep the figure itself nearly black,
	# and let only the cap, cheek, shoulder and sleeve edges catch the light.
	_draw_farmer_line(Vector2(31, 43), Vector2(40, 37), rim, 2.0)
	_draw_farmer_line(Vector2(40, 37), Vector2(55, 37), Color("e5bd82"), 2.0)
	_draw_farmer_line(Vector2(65, 43), Vector2(68, 50), rim, 2.0)
	_draw_farmer_line(Vector2(68, 55), Vector2(70, 67), Color("d6a36a"), 2.0)
	_draw_farmer_line(Vector2(69, 68), Vector2(64, 80), rim, 2.0)
	_draw_farmer_line(Vector2(77, 94), Vector2(89, 87), Color("d2a36c"), 2.5)
	_draw_farmer_line(Vector2(89, 87), Vector2(103, 84), rim, 2.5)
	_draw_farmer_line(Vector2(103, 84), Vector2(111, 88), Color("bd8958"), 2.0)
	# Faint secondary folds stay charcoal, not olive, so the silhouette remains black.
	_draw_farmer_line(Vector2(12, 105), Vector2(2, 139), seam, 1.5)
	_draw_farmer_line(Vector2(75, 103), Vector2(91, 125), seam, 1.5)
	_draw_farmer_line(Vector2(81, 124), Vector2(92, 151), seam, 1.5)
	_draw_farmer_line(Vector2(29, 100), Vector2(36, 127), seam, 1.5)
	# Hand closes over the shaft on top of the shoulder; no arm reaches down across the chest.
	_r(99, 79, 11, 7, coat_shadow)
	_r(103, 80, 9, 3, rim)
	_r(111, 82, 4, 4, coat_mid)
	_vignette(0.035)

func _draw_farmer_line(a: Vector2, b: Vector2, col: Color, width: float = 2.0) -> void:
	draw_line(a, b, col, width, false)
