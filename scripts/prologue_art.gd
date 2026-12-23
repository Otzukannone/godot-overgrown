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
	_r(110, 79, 18, 2, Color("d8b868"))           # straw hat brim
	_r(114, 76, 10, 4, Color("d8b868"))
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
