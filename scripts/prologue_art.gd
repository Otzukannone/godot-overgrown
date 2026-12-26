extends Control
# Pixel-art stills for the prologue and epilogue. Drawn in a 320x180 grid (one art pixel = 4 screen
# pixels, see prologue.gd) and shown with nearest filtering. Story figures are composed fully
# inside the illustration frame and stay above the narration panel (y = 125).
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
	_r(0, hz, W, H - hz, cols[-1])   # the sky carries on behind the hills, so no gap shows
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

# ---------- epilogue figures ----------
# One shared villager for every epilogue still, so scale and footing stay consistent.
# `cx` = middle of the body, `base` = the line the boots stand on. `face`: -1 left, 0 front, 1 right.
# `arms`: "down", "reach" (both hands forward, towards `face`), "none" (the caller draws them).
func _shadow(cx: float, base: float, w := 16.0) -> void:
	_r(cx - w * 0.5, base - 1, w, 2, Color(0.08, 0.06, 0.04, 0.30))
	_r(cx - w * 0.5 + 2, base + 1, w - 4, 1, Color(0.08, 0.06, 0.04, 0.20))

func _limb(a: Vector2, b: Vector2, col: Color, width := 3.0) -> void:
	draw_line(a, b, col, width, false)

func _folk(cx: float, base: float, shirt: Color, pants: Color, hair: Color, skin: Color,
		face := 0, arms := "down", hat := false) -> void:
	var boot := Color("29231d")
	_shadow(cx, base)
	# legs and boots
	_r(cx - 4, base - 14, 8, 3, pants)
	_r(cx - 4, base - 11, 3, 9, pants.darkened(0.10))
	_r(cx + 1, base - 11, 3, 9, pants)
	_r(cx - 5 + mini(face, 0), base - 3, 4, 3, boot)
	_r(cx + 1 + maxi(face, 0), base - 3, 4, 3, boot)
	# torso
	_r(cx - 5, base - 28, 10, 14, shirt)
	_r(cx + 2, base - 27, 3, 13, shirt.darkened(0.16))
	_r(cx - 5, base - 16, 10, 2, shirt.darkened(0.28))
	# neck and head
	_r(cx - 2, base - 30, 4, 2, skin.darkened(0.15))
	_r(cx - 4, base - 38, 8, 8, skin)
	_r(cx - 4, base - 39, 8, 3, hair)
	if face <= 0:
		_r(cx + 3, base - 37, 2, 5, hair)
	if face >= 0:
		_r(cx - 5, base - 37, 2, 5, hair)
	var eye := Color("30251d")
	_r(cx - 2 + face, base - 34, 1, 2, eye)
	_r(cx + 1 + face, base - 34, 1, 2, eye)
	if hat:
		_r(cx - 7, base - 38, 14, 2, Color("c5a45d"))
		_r(cx - 4, base - 43, 8, 5, Color("d8bb75"))
		_r(cx - 4, base - 40, 8, 1, Color("9a713e"))
	# arms
	if arms == "down":
		_r(cx - 7, base - 27, 2, 11, shirt.darkened(0.08))
		_r(cx + 5, base - 27, 2, 11, shirt.darkened(0.14))
		_r(cx - 7, base - 16, 2, 3, skin)
		_r(cx + 5, base - 16, 2, 3, skin)
	elif arms == "reach":
		var d := float(face)
		_r(cx + d * 6 - 1, base - 27, 3, 6, shirt.darkened(0.08))
		_limb(Vector2(cx + d * 6, base - 22), Vector2(cx + d * 11, base - 21), shirt)
		_r(cx + d * 12 - 1, base - 23, 3, 3, skin)

# a small clay pot with a seedling; (x, y) = bottom middle
func _seedling_pot(x: float, y: float) -> void:
	_r(x - 4, y - 5, 8, 5, Color("a8603c"))
	_r(x - 5, y - 6, 10, 2, Color("c07a50"))
	_r(x - 1, y - 12, 2, 6, Color("3f8b43"))
	_r(x - 5, y - 11, 4, 2, Color("77bd4e"))
	_r(x + 1, y - 13, 4, 2, Color("8bc65c"))

# 1. the lab again, in daylight: every report from the six stages on one table
func _epilogue_review() -> void:
	_r(0, 0, W, H, Color("23383a"))
	for x in range(0, W, 40):
		_r(x, 0, 1, 102, Color("2e4648"))
	for y in [40, 76]:
		_r(0, y, W, 1, Color("2e4648"))
	_r(0, 0, W, 9, Color("141e20"))
	for lx in [64, 160, 256]:
		_r(lx - 14, 9, 28, 2, Color("e8f4ec"))
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 14, 11), Vector2(lx + 14, 11),
			Vector2(lx + 30, 70), Vector2(lx - 30, 70)]), Color(0.9, 1.0, 0.9, 0.05))
	# the window now looks out on green fields in morning light
	_r(14, 18, 92, 52, Color("8ec4d8"))
	_r(14, 18, 92, 14, Color("a8d4e0"))
	draw_circle(Vector2(84, 33), 7, Color("fff0b8"))
	_r(14, 48, 92, 22, Color("6a9a48"))
	for yy in [53, 59, 66]:
		_r(14, yy, 92, 2, Color("4f7a38"))
	for bar in [[12, 16, 96, 2], [12, 70, 96, 3], [12, 16, 2, 56], [106, 16, 2, 56], [59, 18, 2, 52]]:
		_r(bar[0], bar[1], bar[2], bar[3], Color("46585a"))
	# wall screen: the harvest curve with six level dots, all above head height
	_r(150, 16, 130, 56, Color("141e20"))
	_r(153, 19, 124, 50, Color("1c3a34"))
	for g in 4:
		_r(157, 25 + g * 9, 116, 1, Color("2a5a4c"))
	for i in 70:
		_r(160 + i * 1.55, 54.0 - pow(i / 70.0, 1.8) * 30.0, 2, 2, Color("e8d060"))
	var dots := [Color("5aa83a"), Color("4a9ac0"), Color("d8a840"), Color("c08850"), Color("a8d0e0"), Color("c05a4a")]
	for i in 6:
		draw_circle(Vector2(168 + i * 19, 62), 3, dots[i])
	# floor
	_r(0, 102, W, H - 102, Color("1f2c31"))
	_r(0, 102, W, 2, Color("34464c"))
	for x in range(0, W, 28):
		_r(x, 104, 1, H - 104, Color("17222a"))
	_r(64, 121, 192, 3, Color(0, 0, 0, 0.28))
	# the team stands behind the table, so the table hides their legs
	var coat := Color("e8ece4")
	var trousers := Color("2a3340")
	_folk(92, 116, coat, trousers, Color("2a1a14"), Color("d8a880"), 1, "none")
	_folk(160, 116, coat, trousers, Color("c8c8c8"), Color("e0b898"), 0, "none")
	_folk(228, 116, coat, trousers, Color("5a3a20"), Color("a8744c"), -1, "none")
	# table: top, front edge and four legs that reach the floor
	for lx in [68, 248]:
		_r(lx, 102, 4, 20, Color("5a4228"))
	for lx in [78, 238]:
		_r(lx, 102, 3, 15, Color("46331f"))
	_r(62, 96, 196, 3, Color("b08a58"))
	_r(62, 99, 196, 4, Color("8a6a40"))
	# reports lying flat on the table top
	for px in [70, 112, 146, 184, 204]:
		_r(px, 94, 13, 2, Color("f0ece4"))
		_r(px + 2, 94, 8, 1, Color("8a9aa2"))
	_r(56 + 190, 93, 8, 3, Color("f0ece4"))
	_seedling_pot(136, 96)
	# arms and hands resting on the table
	for a in [[92, 1, Color("d8a880")], [228, -1, Color("a8744c")]]:
		var x: float = a[0]
		var d: float = a[1]
		_limb(Vector2(x + d * 5, 89), Vector2(x + d * 9, 94), coat)
		_limb(Vector2(x + d * 9, 94), Vector2(x + d * 15, 95), coat)
		_r(x + d * 17 - 1, 93, 3, 3, a[2])
	for d in [-1.0, 1.0]:
		_limb(Vector2(160 + d * 6, 89), Vector2(160 + d * 9, 95), coat)
		_r(160 + d * 8 - 1, 93, 3, 3, Color("e0b898"))
	_vignette()

# 2. dawn at Old Elm: the farmer passes the first seedlings to the people who came to help.
# Everyone, and the van, stands on one farm track along the near edge of the field.
func _epilogue_handover() -> void:
	var hz := 75
	_sky([Color("6d91aa"), Color("91b6bb"), Color("c6cba9"), Color("e9c18a"), Color("f4d5a0")], hz)
	draw_circle(Vector2(54, 61), 17, Color("f9df9a"))
	draw_circle(Vector2(54, 61), 10, Color("fff0c2"))
	_r(0, hz, W, 10, Color("557b4a"))
	_hills(hz, Color("8aa276"), 8.0, 0.8)
	_hills(hz + 8, Color("557b4a"), 6.0, 2.2)
	# field rows converge toward the horizon, matching the prologue farm
	_r(0, 83, W, H - 83, Color("6a4a30"))
	for i in range(-12, 13):
		var top_x := 160.0 + float(i) * 3.0
		var bottom_x := 160.0 + float(i) * 30.0
		draw_line(Vector2(top_x, 83), Vector2(bottom_x, H), Color("4a3220"), 2.0, false)
		draw_line(Vector2(top_x + 1.5, 83), Vector2(bottom_x + 9.0, H), Color("927049"), 1.0, false)
	# homes and trees rest on the far edge of the field
	for home in [[20, 68, 25, 17], [190, 70, 22, 15]]:
		_r(home[0], home[1], home[2], home[3], Color("b89a73"))
		draw_colored_polygon(PackedVector2Array([Vector2(home[0] - 3, home[1] + 1),
			Vector2(home[0] + home[2] * 0.5, home[1] - 9), Vector2(home[0] + home[2] + 3, home[1] + 1)]),
			Color("75453a"))
		_r(home[0] + 9, home[1] + 7, 5, home[3] - 7, Color("49352a"))
	for t in [[8, 5.0], [92, 5.0], [104, 6.0], [178, 5.0], [305, 7.0]]:
		_tree(t[0], 85.0, t[1])
	# new seedlings in straight rows
	for row in 3:
		var py := 90 + row * 6
		for x in range(14 + row * 9, W - 10, 26):
			_r(x, py, 2, 4, Color("3d7838"))
			_r(x - 3, py, 3, 2, Color("70ad4b"))
			_r(x + 2, py - 1, 3, 2, Color("8bc65c"))
	# the farm track
	_r(0, 108, W, 17, Color("b49a68"))
	_r(0, 108, W, 1, Color("c8b184"))
	_r(0, 124, W, 2, Color("80653f"))
	for x in range(6, W, 23):
		_r(x, 112 + (x % 3) * 4, 4, 1, Color("9a8052"))
	# the lab van, parked on the track: cargo body, cab with a window, wheels on the ground
	_r(222, 118, 88, 3, Color(0.08, 0.06, 0.04, 0.32))
	_r(222, 76, 60, 35, Color("e8ece4"))
	_r(222, 76, 60, 3, Color("f8f8f0"))
	_r(282, 86, 18, 25, Color("e8ece4"))
	_r(300, 96, 10, 15, Color("d8ddd5"))
	_r(285, 89, 13, 10, Color("6f93ac"))
	_r(286, 90, 5, 2, Color("b8d4e0"))
	_r(307, 101, 3, 4, Color("fbe6a0"))
	_r(222, 101, 88, 4, Color("4b9b43"))
	_r(240, 83, 14, 12, Color("4b9b43"))
	_r(245, 86, 4, 6, Color("e8ece4"))
	_r(222, 111, 88, 2, Color("8a8f8a"))
	for wx in [237, 293]:
		draw_circle(Vector2(wx, 113), 7, Color("20242a"))
		draw_circle(Vector2(wx, 113), 3, Color("a2a6a4"))
	# neighbours, the farmer with the first crate, and the scientists
	_folk(58, 120, Color("657b57"), Color("343b32"), Color("30261e"), Color("b98261"), 1)
	_folk(84, 120, Color("a85f52"), Color("34313a"), Color("493023"), Color("dfb18c"), 1)
	_folk(106, 120, Color("5f7f9a"), Color("3b3a34"), Color("5a3a25"), Color("e2b694"), 1, "reach")
	_folk(141, 120, Color("e1d4a9"), Color("405f83"), Color("c5c2b5"), Color("d6a17d"), -1, "reach", true)
	# the crate sits between both pairs of hands
	for s in 3:
		var sx := 120 + s * 4
		_r(sx, 89, 2, 7, Color("3f8b43"))
		_r(sx - 2, 90, 3, 2, Color("77bd4e"))
		_r(sx + 1, 88, 3, 2, Color("8bc65c"))
	_r(117, 95, 14, 7, Color("8a6a40"))
	_r(117, 95, 14, 2, Color("b08a58"))
	_r(116, 98, 3, 3, Color("dfb18c"))
	_r(129, 98, 3, 3, Color("d6a17d"))
	_folk(178, 120, Color("e7e9df"), Color("34414a"), Color("c5c2b5"), Color("d9aa8a"), -1)
	_folk(202, 120, Color("e7e9df"), Color("34414a"), Color("2a1a14"), Color("a8744c"), -1)
	_vignette(0.045)

# 3. the market: several farms now supply a busy, welcoming village market.
# Vendors stand behind their counters (head and shoulders clear of the produce);
# shoppers stand in front, in the lanes between the stalls.
func _epilogue_harvest() -> void:
	_sky([Color("75a9c6"), Color("91bdd3"), Color("b6d4d8"), Color("d9dfcf")], 67)
	for c in [[24, 17, 42], [207, 13, 55], [267, 29, 36]]:
		_r(c[0], c[1], c[2], 4, Color("f4edda"))
		_r(c[0] + 7, c[1] - 3, c[2] - 16, 3, Color("fff5e2"))
	_r(0, 79, W, 11, Color("547d48"))
	_hills(80, Color("86a36e"), 7.0, 0.7)
	_hills(86, Color("547d48"), 5.0, 2.5)
	# village houses stand on the far edge of the square
	for b in [[0, 46, 34], [52, 52, 30], [96, 40, 40], [152, 50, 32], [196, 44, 36], [256, 41, 42], [300, 52, 26]]:
		var bx: int = b[0]
		var by: int = b[1]
		var bw: int = b[2]
		_r(bx, by, bw, 90 - by, Color("b7a18a") if bx % 8 == 0 else Color("a18a78"))
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 3, by + 1),
			Vector2(bx + bw * 0.5, by - 11), Vector2(bx + bw + 3, by + 1)]), Color("805044"))
		for wx in range(bx + 6, bx + bw - 6, 12):
			_r(wx, by + 8, 5, 7, Color("536a75"))
	# cobbled square
	_r(0, 89, W, H - 89, Color("9a896b"))
	for y in range(92, H, 6):
		for x in range((int(y / 6) % 2) * 6, W, 12):
			_r(x, y, 9, 1, Color("b8a989"))
	var stalls := [
		[14, Color("b94c3c"), 0, Color("e0d3ad"), Color("433124"), Color("d2a07c")],
		[118, Color("4b8c4c"), 1, Color("6f8fa6"), Color("c6bca8"), Color("d9ad8e")],
		[222, Color("bd8a36"), 2, Color("b76a54"), Color("30231c"), Color("a87452")],
	]
	for s in stalls:
		var sx: int = s[0]
		var awning: Color = s[1]
		_r(sx + 1, 114, 84, 3, Color(0.08, 0.06, 0.04, 0.30))
		# posts and awning
		_r(sx + 3, 60, 3, 55, Color("65472e"))
		_r(sx + 78, 60, 3, 55, Color("65472e"))
		for k in 7:
			var col: Color = awning if k % 2 == 0 else Color("eee3c9")
			_r(sx + k * 12, 52, 12, 9, col)
			_r(sx + k * 12 + 2, 61, 8, 3, col)
		_r(sx, 50, 84, 2, Color("5b4030"))
		# the vendor, then the counter in front of them
		_folk(sx + 42, 112, s[3], Color("3d4446"), s[4], s[5], 0, "none")
		_r(sx + 2, 95, 80, 4, Color("bd9254"))
		_r(sx + 2, 99, 80, 16, Color("795332"))
		_r(sx + 5, 106, 74, 2, Color("5b3d2b"))
		# forearms resting on the counter
		for d in [-1.0, 1.0]:
			_r(sx + 42 + d * 6 - 1, 85, 3, 10, (s[3] as Color).darkened(0.10))
			_r(sx + 42 + d * 6 - 1, 93, 3, 3, s[5])
		# produce in two trays, either side of the vendor
		for tray in [sx + 7, sx + 55]:
			_r(tray, 91, 22, 5, Color("5b3d24"))
			for q in 4:
				var px: float = tray + 3 + q * 5.4
				match int(s[2]):
					0:
						draw_circle(Vector2(px, 90), 3, Color("d94b3e"))
						_r(px - 1, 86, 2, 2, Color("4f9a42"))
					1:
						_r(px - 2, 83, 4, 9, Color("e0bd4b"))
						_r(px - 3, 87, 2, 5, Color("5c9942"))
					2:
						draw_circle(Vector2(px, 89), 4, Color("67a84a"))
						_r(px - 1, 86, 2, 7, Color("3d7d37"))
	# shoppers on the near pavement
	_folk(108, 122, Color("6b8190"), Color("344052"), Color("38271e"), Color("c99373"), -1)
	_folk(208, 122, Color("a66b58"), Color("3d3b42"), Color("4a3325"), Color("dfb28e"), 1)
	_folk(310, 123, Color("6d8059"), Color("3b4037"), Color("2a201a"), Color("a87452"), -1)
	for basket in [[99, 107], [216, 107]]:
		_r(basket[0], basket[1], 9, 7, Color("9b7040"))
		_r(basket[0] + 1, basket[1] - 1, 7, 2, Color("c69a55"))
		_r(basket[0] + 2, basket[1] - 3, 3, 3, Color("d94b3e"))
	_vignette(0.035)

# 4. sunrise over the valley: the farmer stands on a knoll, seen in profile against the light,
# with the hoe resting on his shoulder and one hand on the handle.
func _epilogue_sunrise() -> void:
	var hz := 70
	_sky([Color("627fa4"), Color("8da5b2"), Color("c5b6a0"), Color("e9c28d"), Color("f5d99e"), Color("fbe9b8")], hz)
	for glow in [[43, Color(1.0, 0.72, 0.39, 0.10)], [31, Color(1.0, 0.78, 0.43, 0.18)], [20, Color("ffe6a5")], [12, Color("fff2cc")]]:
		draw_circle(Vector2(183, 65), glow[0], glow[1])
	for c in [[98, 19, 42], [230, 14, 49], [270, 39, 35]]:
		_r(c[0], c[1], c[2], 3, Color("f7e2c0"))
		_r(c[0] + 6, c[1] - 3, c[2] - 15, 3, Color("fff0d5"))
	_r(0, hz, W, 13, Color("456f43"))
	_hills(hz + 2, Color("849b9a"), 13.0, 0.4)
	_hills(hz + 7, Color("64875f"), 9.0, 2.1)
	_hills(hz + 12, Color("456f43"), 6.0, 0.8)
	for tx in [108.0, 125.0, 143.0, 262.0, 281.0, 301.0]:
		_tree(tx, 91.0, 4.0 if tx < 200.0 else 5.0)
	# terraced fields all the way to the bottom of the frame
	var terrace_cols := [Color("78a64b"), Color("c9a847"), Color("639544"), Color("b99838"), Color("4f833b")]
	var yy := 82
	var band := 0
	while yy < H:
		var col: Color = terrace_cols[band % 5]
		var bh := 7 + band
		_r(0, yy, W, bh, col)
		_r(0, yy, W, 1, col.lightened(0.16))
		for x in range((band % 2) * 3, W, 7):
			_r(x, yy + 3, 1, 3, col.darkened(0.22))
		yy += bh
		band += 1
	for y in range(83, H, 2):
		var progress := float(y - 83) / 60.0
		var track_x := 224.0 - progress * 40.0 + sin(progress * PI) * 12.0
		var track_w := 8.0 + progress * 24.0
		_r(track_x - track_w * 0.5, y, track_w, 2, Color("b49a68"))
	# farmhouse and windbreak
	_r(245, 68, 25, 17, Color("c4a27d"))
	draw_colored_polygon(PackedVector2Array([Vector2(241, 69), Vector2(257, 57), Vector2(274, 69)]), Color("805044"))
	_r(255, 75, 5, 10, Color("49352a"))
	_r(249, 72, 5, 4, Color("9eb9b4"))
	_tree(282, 86, 8.0)
	_tree(222, 86, 5.0)
	# the knoll he stands on
	draw_colored_polygon(PackedVector2Array([Vector2(0, 112), Vector2(30, 117), Vector2(52, 119),
		Vector2(88, 119), Vector2(112, 125), Vector2(140, 141), Vector2(168, 180), Vector2(0, 180)]),
		Color("2f4a2c"))
	for p in [[6, 113], [20, 116], [36, 118], [92, 119], [104, 123], [122, 131], [44, 132], [80, 140], [20, 146]]:
		_r(p[0], p[1] - 3, 1, 3, Color("4f7a38"))
		_r(p[0] + 2, p[1] - 2, 1, 2, Color("6a9a48"))
	_farmer_at_sunrise()
	_vignette(0.035)

# Lean, backlit profile facing the sun (right). Drawn back to front.
func _farmer_at_sunrise() -> void:
	var shirt := Color("5b3f33")
	var shirt_dark := Color("402c26")
	var denim := Color("27364a")
	var denim_dark := Color("1c2736")
	var skin := Color("9a6a4c")
	var boot := Color("1a140f")
	var rim := Color("f2bd76")
	var hair := Color("8f8a82")
	_r(52, 119, 32, 2, Color(0, 0, 0, 0.35))
	# far arm, hanging relaxed behind the body
	_limb(Vector2(61, 66), Vector2(57, 78), shirt_dark, 4.0)
	_limb(Vector2(57, 78), Vector2(58, 88), shirt_dark, 3.0)
	_r(57, 87, 3, 4, skin.darkened(0.25))
	# legs, a small relaxed stance
	draw_colored_polygon(PackedVector2Array([Vector2(60, 87), Vector2(68, 87), Vector2(64, 116), Vector2(58, 116)]), denim_dark)
	draw_colored_polygon(PackedVector2Array([Vector2(65, 87), Vector2(73, 87), Vector2(76, 116), Vector2(70, 116)]), denim)
	_r(56, 115, 10, 5, boot)
	_r(69, 115, 11, 5, boot)
	# torso: shoulders a little wider than the hips
	draw_colored_polygon(PackedVector2Array([Vector2(61, 62), Vector2(70, 62), Vector2(75, 68),
		Vector2(73, 80), Vector2(73, 87), Vector2(60, 87), Vector2(60, 77), Vector2(58, 67)]), shirt)
	# overalls: waist and one strap over the shoulder
	_r(60, 81, 13, 8, denim)
	_limb(Vector2(63, 63), Vector2(69, 82), denim, 2.0)
	# neck, head, nose, beard and grey hair
	_r(64, 58, 6, 5, skin.darkened(0.15))
	_r(62, 49, 11, 11, skin)
	_r(73, 53, 2, 3, skin)
	_r(62, 49, 4, 10, hair.darkened(0.2))
	_r(67, 58, 7, 4, hair)
	_r(70, 52, 1, 2, boot)
	# straw hat
	_r(54, 48, 27, 3, Color("8a6c3c"))
	_r(60, 41, 14, 7, Color("9e7d46"))
	_r(61, 39, 12, 2, Color("9e7d46"))
	_r(60, 45, 14, 2, Color("5a3a24"))
	# the hoe: the handle lies on the near shoulder and slopes up and back; blade behind him
	_limb(Vector2(87, 77), Vector2(29, 40), Color("3a2617"), 4.0)
	_limb(Vector2(87, 76), Vector2(29, 39), Color("9a7043"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(28, 37), Vector2(34, 41), Vector2(28, 53), Vector2(19, 49)]), Color("59656a"))
	_limb(Vector2(20, 49), Vector2(28, 52), Color("a8b4b4"), 2.0)
	# near arm: elbow down by the side, forearm up to the handle
	_limb(Vector2(65, 66), Vector2(69, 80), shirt_dark, 6.0)
	_limb(Vector2(69, 80), Vector2(80, 74), shirt, 4.0)
	_r(79, 71, 5, 5, skin)
	# warm light along the sun-facing edges
	_r(73, 41, 1, 7, rim)
	_r(61, 39, 12, 1, rim)
	_r(72, 48, 9, 1, rim)
	_r(73, 51, 1, 2, rim)
	_r(74, 53, 1, 3, rim)
	_limb(Vector2(71, 62), Vector2(75, 68), rim, 1.0)
	_limb(Vector2(75, 68), Vector2(73, 71), rim, 1.0)
	_limb(Vector2(73, 80), Vector2(73, 88), rim, 1.0)
	_limb(Vector2(73, 89), Vector2(76, 114), rim, 1.0)
	_r(79, 115, 1, 4, rim)
