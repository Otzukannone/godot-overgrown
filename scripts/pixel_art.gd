extends RefCounted
# True pixel art, placed pixel by pixel. Sprites are small grids (one character = one
# pixel) or are painted onto a tiny Image with rectangles. They are drawn with nearest
# filtering at a whole-number scale, so every art pixel is one clean block on screen.
# To swap in a real sprite later, return load("res://art/....png") from the same function.

const PX := 4        # screen pixels per art pixel for crops and tiles
const PX_BIG := 3    # screen pixels per art pixel for the player and the fence

# one letter = one colour
const PAL := {
	"o": Color("2a1c14"), "c": Color("8f8a3c"), "d": Color("5c5724"),
	"s": Color("f0b98a"), "e": Color("2a1c14"), "h": Color("6b3e1f"),
	"t": Color("e8e0c8"), "b": Color("3d6ea8"), "B": Color("2c4f7e"),
	"w": Color("f2d24a"), "k": Color("5a3a22"),
	"G": Color("63c24c"), "D": Color("2f7d36"), "T": Color("7a4f2c"), "S": Color("45291a"),
	"r": Color("e23b2e"), "R": Color("a31f22"), "W": Color("ffb09c"),
	"y": Color("f5cd2e"), "Y": Color("d4960f"),
	"m": Color("6fcf5a"), "M": Color("2b8a3a"), "H": Color("c9f5a0"),
}

const PLAYER_ROWS := [
	"...oooooo...",
	"..occcccco..",
	".occcccccco.",
	".oddddddddo.",
	".ohssssssho.",
	".ohsessesho.",
	".osssssssso.",
	"..osssssso..",
	"..ottttttto.",
	".ostbbbbbtso",
	".osbbwbbwbso",
	".obbbbbbbbo.",
	"..obbbbbbo..",
	"..obbo.obbo.",
	"..obbo.obbo.",
	"..obbo.obbo.",
	".okkko.okkko",
	".ooooo.ooooo",
]

const ISLAND_PAL := {
	"c": Color("ecc864"), "d": Color("d9493f"), "h": Color("3a2418"), "s": Color("d99a6c"),
	"t": Color("1fa6a8"), "w": Color("ff6f91"), "b": Color("e0cc8c"), "B": Color("bba76a"),
	"k": Color("7a5230"),
}
const ISLAND_ROWS := [
	"...oooooo...",
	"..occcccco..",
	".ocddddddco.",
	"ooccccccccoo",
	".osssssssso.",
	".ohsessesho.",
	".osssssssso.",
	"..osssssso..",
	"..ottwttwto.",
	".ostwttttwso",
	".osttttwttso",
	".osbbbbbbbso",
	"..obbbbbbo..",
	"..obbo.obbo.",
	"..osso.osso.",
	"..osso.osso.",
	".okkko.okkko",
	".ooooo.ooooo",
]

const COWBOY_PAL := {
	"c": Color("8a5a2b"), "d": Color("3a2418"), "s": Color("e0a878"), "h": Color("5a3a1a"),
	"r": Color("c0392b"), "v": Color("6b4423"), "t": Color("d8d0b8"), "b": Color("3d5a8a"),
	"B": Color("2c4366"), "k": Color("5a3a22"), "w": Color("f2c230"),
}
const COWBOY_ROWS := [
	"....oooo....",
	"...occcco...",
	"...ocddddco.",
	"ooccccccccoo",
	".ohssssssho.",
	".ohsessesho.",
	".osshhhhsso.",
	"..orrrrrro..",
	"..ovvtttvvo.",
	".osvvtttvvso",
	".osvvvttvvso",
	".okkkkwkkkko",
	"..obbbbbbo..",
	"..obbo.obbo.",
	"..obbo.obbo.",
	"..obbo.obbo.",
	".okkko.okkko",
	".ooooo.ooooo",
]

const SNOW_PAL := {
	"c": Color("d1453b"), "w": Color("f4f9fc"), "g": Color("3a3f48"), "L": Color("7fd3f0"),
	"s": Color("f0c0a0"), "j": Color("2f7fd0"), "z": Color("f2d24a"), "P": Color("3a3f48"),
	"b": Color("3a4a6a"), "B": Color("2a3650"), "k": Color("5a3a22"),
}
const SNOW_ROWS := [
	"....wwww....",
	"...oooooo...",
	"..occcccco..",
	".occcccccco.",
	".ogLLggLLgo.",
	".osesssesso.",
	".osssssssso.",
	"..ojjjjjjo..",
	".ojjjjjjjjo.",
	"ojjjjzzjjjjo",
	"ojjjjzzjjjjo",
	"oPjjjzzjjjPo",
	".ojjjjjjjjo.",
	"..obbo.obbo.",
	"..obbo.obbo.",
	"..obbo.obbo.",
	".okkko.okkko",
	".ooooo.ooooo",
]

const SOLDIER_PAL := {
	"c": Color("5d6b4a"), "d": Color("3c4630"), "s": Color("d9a37e"), "h": Color("4a3020"),
	"W": Color("e8e4d4"), "t": Color("6a7a4a"), "T": Color("3f4a2a"), "k": Color("3a2a1a"),
	"A": Color("c8a23a"), "b": Color("5a5a3a"), "B": Color("3a3a26"),
}
const SOLDIER_ROWS := [
	"...oooooo...",
	"..occcccco..",
	".occcdcccco.",
	".oddddddddo.",
	".ohssssssho.",
	".ohsessesho.",
	".osssWWsso..",
	"..osssssso..",
	"..ottttttto.",
	".ostttTtttso",
	".ostWttttTso",
	".okAkkAkkAko",
	"..obbbbbbo..",
	"..obbo.obbo.",
	"..obBo.obbo.",
	"..obbo.oBbo.",
	".okkko.okkko",
	".ooooo.ooooo",
]

const SPROUT_ROWS := [
	"...DD..DD...",
	"..DGGDDGGD..",
	"..DGGGGGGD..",
	"...DDGGDD...",
	".....GD.....",
	".....GD.....",
	".....GD.....",
	"..TTSSSSTT..",
]

const TOMATO_ROWS := [
	"....GDDG....",
	"..DGGGGGGD..",
	".DGGDGGDGGD.",
	"..DDGGGGDD..",
	".rrr.GG.rrr.",
	"rrWrrGGrrWrr",
	"rrrRrGGrRrrr",
	".rRR.GG.RRr.",
	".....GG.....",
	".....GD.....",
	"..TTTGDTTT..",
	".TSSSSSSSST.",
]

const CORN_ROWS := [
	".....GD.....",
	"..G..GD..G..",
	".GGG.GD.GGG.",
	"GGDGGGDGGDGG",
	".DGGyyYyGGD.",
	"..DGyYyyGD..",
	"...GyyYyG...",
	"...DGyyGD...",
	".....GD.....",
	".....GD.....",
	"..TTTGDTTT..",
	".TSSSSSSSST.",
]

const MELON_ROWS := [
	".....DG.....",
	"...MMMMMM...",
	"..MmMmmMmmM.",
	".MmMmmMmmMmM",
	".MmMmHMmmMmM",
	".MmMmmMmmMmM",
	"..MmMmmMmMM.",
	"...MMMMMM...",
	"..TTSSSSTT..",
]

static var _cache := {}

static func _from_rows(rows: Array, pal := PAL) -> ImageTexture:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, str(r).length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var line := str(rows[y])
		for x in line.length():
			var ch := line[x]
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)

static func _sprite(key: String, rows: Array, pal := PAL) -> ImageTexture:
	if not _cache.has(key):
		_cache[key] = _from_rows(rows, pal)
	return _cache[key]

# The hero changes with the level: farmer, island keeper, cowboy, snow explorer, soldier.
static func player(theme_id := "green") -> ImageTexture:
	match theme_id:
		"island":
			return _sprite("hero_island", ISLAND_ROWS, PAL.merged(ISLAND_PAL, true))
		"desert":
			return _sprite("hero_desert", COWBOY_ROWS, PAL.merged(COWBOY_PAL, true))
		"winter":
			return _sprite("hero_winter", SNOW_ROWS, PAL.merged(SNOW_PAL, true))
		"battle":
			return _sprite("hero_battle", SOLDIER_ROWS, PAL.merged(SOLDIER_PAL, true))
	return _sprite("player", PLAYER_ROWS)

# head and shoulders only, for the dialogue portraits
static func bust(theme_id := "green") -> ImageTexture:
	var key := "bust_" + theme_id
	if _cache.has(key):
		return _cache[key]
	var full := player(theme_id).get_image()
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.blit_rect(full, Rect2i(0, 0, 12, 12), Vector2i.ZERO)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func crop(id: String, ripe: bool) -> ImageTexture:
	if not ripe:
		return _sprite("sprout", SPROUT_ROWS)
	match id:
		"corn":
			return _sprite("corn", CORN_ROWS)
		"melon":
			return _sprite("melon", MELON_ROWS)
	return _sprite("tomato", TOMATO_ROWS)

# ---------- helpers for painting on an Image ----------
static func _px(img: Image, x: int, y: int, c: Color):
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

static func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color):
	for yy in h:
		for xx in w:
			_px(img, x + xx, y + yy, c)

# a lit, shaded wooden bar: light top row, dark bottom row, grain dashes
static func _bar(img: Image, x: int, y: int, w: int, h: int, c: Color):
	_fill(img, x, y, w, h, c)
	_fill(img, x, y, w, 1, c.lightened(0.25))
	_fill(img, x, y + h - 1, w, 1, c.darkened(0.35))
	var gx := x + 3
	while gx < x + w - 3:
		_px(img, gx, y + h / 2, c.darkened(0.18))
		gx += 7 + (gx % 3)

# a lit, shaded post
static func _post(img: Image, x: int, y: int, w: int, h: int, c: Color):
	_fill(img, x, y, w, h, c)
	_fill(img, x, y, 1, h, c.lightened(0.25))
	_fill(img, x + w - 1, y, 1, h, c.darkened(0.35))
	_fill(img, x, y, w, 1, c.lightened(0.35))
	_px(img, x + 1, y + h / 2, c.darkened(0.2))
	_px(img, x + 1, y + h / 2 + 5, c.darkened(0.2))

# ---------- tilled soil: a path rim around furrowed earth, 30 x 30 art pixels ----------
static func plot(rim: Color, body: Color) -> ImageTexture:
	var key := "plot_%s_%s" % [rim.to_html(), body.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		for x in 30:
			var n := (x * 7 + y * 13 + x * y) % 11   # fixed "random" speckle
			var inner := x >= 5 and x < 25 and y >= 5 and y < 25
			if not inner:
				var c := rim
				if n == 0:
					c = rim.lightened(0.18)
				elif n == 5:
					c = rim.darkened(0.15)
				if x == 0 or y == 0 or x == 29 or y == 29:
					c = rim.darkened(0.25)
				img.set_pixel(x, y, c)
			else:
				var c := body
				var furrow := (y - 5) % 4
				if furrow == 0:
					c = body.darkened(0.28)
				elif furrow == 1:
					c = body.lightened(0.1)
				if n == 3:
					c = c.lightened(0.14)
				elif n == 8:
					c = c.darkened(0.12)
				if x == 5 or y == 5:
					c = body.darkened(0.4)   # inner edge shadow
				if x == 24 or y == 24:
					c = rim.darkened(0.1)
				img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ---------- fence pieces: one post + rails, 40 art pixels wide, repeated along the field ----------
static func fence(theme_id: String) -> ImageTexture:
	var key := "fence_" + theme_id
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(40, 26, false, Image.FORMAT_RGBA8)
	match theme_id:
		"island":
			_fence_island(img)
		"desert":
			_fence_desert(img)
		"winter":
			_fence_winter(img)
		"battle":
			_fence_battle(img)
		_:
			_fence_green(img)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func _fence_green(img: Image):
	var wood := Color("8b5a2b")
	_bar(img, 0, 6, 40, 4, wood)
	_bar(img, 0, 15, 40, 4, wood)
	_post(img, 0, 1, 5, 24, Color("6b4423"))
	# grass tufts at the foot
	for p in [[6, 0], [8, 1], [30, 0], [32, 1], [-1, 0]]:
		_px(img, int(p[0]), 24 - int(p[1]) - 1, Color("63c24c"))
		_px(img, int(p[0]), 24 - int(p[1]) - 2, Color("2f7d36"))
	_fill(img, 5, 24, 8, 2, Color("2f7d36"))
	_fill(img, 27, 24, 9, 2, Color("2f7d36"))

static func _fence_island(img: Image):
	var cane := Color("d9b97a")
	_post(img, 0, 2, 4, 23, cane)
	for ny in [8, 15, 21]:
		_fill(img, 0, ny, 4, 1, cane.darkened(0.4))
	# two ropes that sag between the posts
	var rope := Color("a8803f")
	for x in range(4, 40):
		var f := float(x - 4) / 35.0
		var sag := int(round(sin(f * PI) * 3.0))
		_px(img, x, 7 + sag, rope)
		_px(img, x, 8 + sag, rope.darkened(0.3))
		_px(img, x, 16 + sag, rope)
		_px(img, x, 17 + sag, rope.darkened(0.3))
	_fill(img, 0, 24, 40, 2, Color("e8d3a0"))
	_px(img, 12, 23, Color("63c24c"))
	_px(img, 13, 22, Color("2f7d36"))

static func _fence_desert(img: Image):
	var wood := Color("a07850")
	_post(img, 0, 4, 5, 21, Color("8a6a4a"))
	_bar(img, 5, 8, 17, 4, wood)       # broken: the rail stops short
	_bar(img, 5, 16, 30, 4, wood.darkened(0.1))
	_px(img, 22, 12, wood.darkened(0.3))   # splinters
	_px(img, 23, 10, wood.darkened(0.3))
	_post(img, 36, 7, 4, 18, Color("8a6a4a"))
	_fill(img, 0, 24, 40, 2, Color("e0a95a"))
	_fill(img, 14, 23, 9, 1, Color("e0a95a"))
	_px(img, 25, 22, Color("c88a3a"))

static func _fence_winter(img: Image):
	var wood := Color("7a5a3a")
	var snow := Color("f4f9fc")
	_bar(img, 0, 6, 40, 4, wood)
	_bar(img, 0, 15, 40, 4, wood)
	_post(img, 0, 2, 5, 23, Color("6a4a2e"))
	# snow on top of the rails and the post, icicles under
	_fill(img, 0, 4, 40, 2, snow)
	_fill(img, 0, 13, 40, 2, snow)
	_fill(img, -1, 0, 6, 3, snow)
	_fill(img, 0, 1, 5, 1, Color("cfe6f5"))
	for ix in [12, 20, 31]:
		_fill(img, ix, 10, 1, 2, Color("cfe6f5"))
		_px(img, ix, 12, Color("a9cde6"))
	_fill(img, 0, 24, 40, 2, snow)
	_fill(img, 6, 23, 10, 1, snow)

static func _fence_battle(img: Image):
	var iron := Color("2e2a28")
	_post(img, 1, 3, 3, 22, iron)
	_post(img, 36, 5, 3, 20, iron)
	# barbed wire zig-zag between the posts
	var wire := Color("8a8a8a")
	for k in 2:
		var y0 := 8 + k * 7
		for x in range(4, 36):
			var zig := 1 if (x / 2) % 2 == 0 else -1
			_px(img, x, y0 + zig, wire)
		for bx in range(8, 35, 8):
			_px(img, bx, y0 - 2, wire.lightened(0.3))
			_px(img, bx, y0 + 3, wire.lightened(0.3))
	# a little stack of sandbags
	var bag := Color("8a7a52")
	for i in 2:
		_fill(img, 13 + i * 6, 21, 6, 4, bag)
		_fill(img, 13 + i * 6, 21, 6, 1, bag.lightened(0.2))
		_fill(img, 13 + i * 6, 24, 6, 1, bag.darkened(0.4))
		_fill(img, 13 + i * 6 + 5, 21, 1, 4, bag.darkened(0.4))
	_fill(img, 16, 18, 6, 3, bag.darkened(0.1))
	_fill(img, 16, 18, 6, 1, bag.lightened(0.2))
	_fill(img, 16, 20, 6, 1, bag.darkened(0.4))

# ---------- background trees (painted pixel by pixel on a grid) ----------
static func _blob(img: Image, cx: int, cy: int, r: int, c: Color):
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r * r + r / 2:
				_px(img, x, y, c)

# a dark one-pixel outline around everything that is drawn
static func _outline(img: Image, c: Color):
	var w := img.get_width()
	var h := img.get_height()
	var edge := []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and img.get_pixel(nx, ny).a > 0.0:
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		img.set_pixel(p.x, p.y, c)

# leaves in three tones, lit from the top left, with a few leaf-clump specks
static func _canopy(img: Image, blobs: Array, dark: Color, mid: Color, light: Color):
	for b in blobs:
		_blob(img, b[0], b[1], b[2], dark)
	for b in blobs:
		_blob(img, b[0] - 1, b[1] - 2, maxi(1, b[2] - 2), mid)
	for b in blobs:
		_blob(img, b[0] - 2, b[1] - 3, maxi(1, b[2] - 4), light)
	for i in 26:
		var x := (i * 11 + 3) % img.get_width()
		var y := (i * 17 + 5) % int(img.get_height() * 0.6)
		var c := img.get_pixel(x, y)
		if c.a > 0.0 and c == mid:
			_px(img, x, y, light)
		elif c.a > 0.0 and c == dark:
			_px(img, x, y, mid.darkened(0.15))

static func tree(theme_id: String) -> ImageTexture:
	var key := "tree_" + theme_id
	if _cache.has(key):
		return _cache[key]
	var img: Image
	match theme_id:
		"island":
			img = _palm()
		"winter":
			img = _pine()
		"desert":
			img = _cactus()
		_:
			img = _oak()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func _oak() -> Image:
	var img := Image.create(40, 44, false, Image.FORMAT_RGBA8)
	var bark := Color("6b4423")
	# trunk with two roots and a branch
	_fill(img, 17, 26, 6, 18, bark)
	_fill(img, 17, 26, 1, 18, bark.lightened(0.25))
	_fill(img, 22, 26, 1, 18, bark.darkened(0.35))
	_fill(img, 15, 41, 3, 3, bark)
	_fill(img, 22, 41, 3, 3, bark.darkened(0.15))
	_fill(img, 13, 24, 5, 2, bark)
	for y in range(30, 42, 4):
		_px(img, 19, y, bark.darkened(0.25))
	_canopy(img, [[20, 11, 10], [10, 17, 8], [30, 17, 8], [20, 21, 9], [14, 10, 6], [27, 9, 6]],
		Color("23602b"), Color("2f7d36"), Color("5fbf4a"))
	_outline(img, Color("163d1c"))
	return img

static func _pine() -> Image:
	var img := Image.create(32, 46, false, Image.FORMAT_RGBA8)
	_fill(img, 14, 38, 4, 8, Color("5a3a22"))
	var green := Color("1f5a3a")
	var snow := Color("f4f9fc")
	for k in 4:
		var top := 2 + k * 9
		var half := 5 + k * 3
		for row in 12:
			var w := int(round(float(row) / 11.0 * half))
			var y := top + row
			if y >= 40:
				continue
			_fill(img, 16 - w, y, w * 2, 1, green)
			if row < 4 + (3 - k):
				_fill(img, 16 - w, y, w * 2, 1, snow if row % 2 == 0 or k == 0 else Color("cfe6f5"))
			_px(img, 16 - w, y, green.lightened(0.15))
			_px(img, 15 + w, y, green.darkened(0.3))
	_outline(img, Color("0f2f20"))
	return img

static func _palm() -> Image:
	var img := Image.create(36, 48, false, Image.FORMAT_RGBA8)
	var bark := Color("8a5a2b")
	# curved trunk, one pixel column shifting right as it climbs
	for i in 34:
		var x := 8 + int(round(sin(float(i) / 34.0 * 1.6) * 8.0))
		var y := 46 - i
		_fill(img, x, y, 4, 1, bark)
		_px(img, x, y, bark.lightened(0.25))
		_px(img, x + 3, y, bark.darkened(0.35))
		if i % 4 == 0:
			_fill(img, x, y, 4, 1, bark.darkened(0.25))
	var top := Vector2i(21, 12)
	# fronds: pixel lines that droop at the ends
	var green := Color("2f8f3a")
	for k in 7:
		var a := -PI + (k + 0.5) * PI / 7.0
		for s in 15:
			var f := float(s)
			var px := top.x + int(round(cos(a) * f))
			var py := top.y + int(round(sin(a) * f * 0.55 + f * f * 0.025))
			_fill(img, px, py, 2, 2, green if s % 3 != 0 else green.lightened(0.2))
	_fill(img, top.x - 2, top.y, 5, 4, Color("5a3a1a"))
	_outline(img, Color("17421d"))
	return img

static func _cactus() -> Image:
	var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	var g := Color("2f7d32")
	_fill(img, 6, 2, 5, 22, g)
	_fill(img, 1, 11, 5, 3, g)
	_fill(img, 1, 6, 3, 8, g)
	_fill(img, 11, 13, 4, 3, g)
	_fill(img, 12, 8, 3, 8, g)
	for c in [[6, 2, 1, 22], [1, 6, 1, 8], [12, 8, 1, 8]]:
		_fill(img, c[0], c[1], c[2], c[3], g.lightened(0.25))
	for c in [[10, 2, 1, 22], [3, 6, 1, 8], [14, 8, 1, 8]]:
		_fill(img, c[0], c[1], c[2], c[3], g.darkened(0.3))
	for p in [[8, 5], [8, 10], [9, 16], [7, 20], [2, 9]]:
		_px(img, p[0], p[1], Color("e8f0c0"))
	_outline(img, Color("173f19"))
	return img

# ---------- a puffy pixel cloud, white with a soft blue-grey underside ----------
static func cloud() -> ImageTexture:
	if _cache.has("cloud"):
		return _cache["cloud"]
	var img := Image.create(38, 15, false, Image.FORMAT_RGBA8)
	for b in [[8, 9, 5], [15, 6, 6], [24, 7, 6], [31, 10, 4], [12, 10, 4], [21, 10, 5]]:
		_blob(img, b[0], b[1], b[2], Color.WHITE)
	var shade := Color("d3e3f2")
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a <= 0.0:
				continue
			var below_empty := y + 1 >= img.get_height() or img.get_pixel(x, y + 1).a <= 0.0
			if below_empty or y >= 12:
				img.set_pixel(x, y, shade)
	var tex := ImageTexture.create_from_image(img)
	_cache["cloud"] = tex
	return tex

# ---------- battleground aircraft (all face right) and desert tumbleweed ----------
static func plane(kind: String) -> ImageTexture:
	var key := "plane_" + kind
	if _cache.has(key):
		return _cache[key]
	var img: Image
	match kind:
		"bomber":
			img = _bomber()
		"heli":
			img = _heli()
		_:
			img = _jet()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func _jet() -> Image:
	var img := Image.create(28, 11, false, Image.FORMAT_RGBA8)
	var g := Color("1c1517")
	var lit := Color("4a3434")
	_fill(img, 4, 4, 20, 3, g)         # fuselage
	_fill(img, 8, 3, 13, 1, g)
	_fill(img, 24, 5, 3, 1, g)         # pointed nose
	_px(img, 24, 4, g)
	_fill(img, 5, 1, 4, 3, g)          # tail fin
	_px(img, 4, 0, g)
	_px(img, 5, 0, g)
	_fill(img, 11, 7, 10, 1, g)        # swept wing
	_fill(img, 13, 8, 6, 1, g)
	_fill(img, 15, 9, 3, 1, g)
	_fill(img, 8, 3, 13, 1, lit)       # lit top edge
	_fill(img, 17, 2, 3, 1, Color("6a9fb5"))   # cockpit glass
	_fill(img, 3, 5, 2, 1, Color("3a2a2a"))    # exhaust nozzle
	return img

static func _bomber() -> Image:
	var img := Image.create(46, 16, false, Image.FORMAT_RGBA8)
	var g := Color("1c1517")
	var lit := Color("4a3434")
	_fill(img, 5, 6, 36, 5, g)         # fat fuselage
	_fill(img, 9, 5, 26, 1, g)
	_fill(img, 41, 7, 3, 3, g)         # rounded nose
	_fill(img, 42, 6, 1, 1, Color("6a9fb5"))
	_fill(img, 4, 1, 6, 6, g)          # tall tail fin
	_fill(img, 2, 0, 3, 2, g)
	_fill(img, 17, 11, 14, 2, g)       # wing
	_fill(img, 20, 13, 9, 1, g)
	for ex in [19, 26]:                # two engines under the wing
		_fill(img, ex, 13, 3, 2, lit)
	_fill(img, 9, 5, 26, 1, lit)
	for wx in [30, 34, 38]:            # window row
		_px(img, wx, 7, Color("6a9fb5"))
	return img

static func _heli() -> Image:
	var img := Image.create(34, 16, false, Image.FORMAT_RGBA8)
	var g := Color("1c1517")
	var green := Color("3b4a2a")
	_blob(img, 22, 8, 5, green)        # cabin
	_fill(img, 16, 6, 12, 5, green)
	_fill(img, 24, 6, 6, 4, Color("6a9fb5"))   # glass nose
	_fill(img, 3, 7, 14, 2, green)     # tail boom
	_fill(img, 1, 3, 2, 6, green)      # tail fin
	_fill(img, 17, 2, 2, 3, g)         # rotor mast
	_fill(img, 15, 14, 16, 1, g)       # skids
	_fill(img, 18, 12, 1, 2, g)
	_fill(img, 27, 12, 1, 2, g)
	_fill(img, 16, 6, 12, 1, green.lightened(0.2))
	return img

static func tumbleweed(frame: int) -> ImageTexture:
	var key := "weed_%d" % (frame % 4)
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(13, 13, false, Image.FORMAT_RGBA8)
	var c := Color("8a5a2a")
	for y in 13:
		for x in 13:
			var d := Vector2(x - 6, y - 6).length()
			if d >= 4.6 and d <= 6.2:
				img.set_pixel(x, y, c)
	var a := (frame % 4) * PI / 4.0
	for s in range(-6, 7):
		_px(img, 6 + int(round(cos(a) * s)), 6 + int(round(sin(a) * s)), c.lightened(0.15))
		_px(img, 6 + int(round(cos(a + 1.1) * s * 0.8)), 6 + int(round(sin(a + 1.1) * s * 0.8)), c.darkened(0.2))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ---------- seagull (faces right): 0 wings up, 1 wings down, 2 standing, 3 pecking ----------
static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color):
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	for i in steps + 1:
		var f := float(i) / float(maxi(steps, 1))
		_px(img, roundi(lerpf(x0, x1, f)), roundi(lerpf(y0, y1, f)), c)

static func gull(frame: int) -> ImageTexture:
	var key := "gull_%d" % frame
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(20, 14, false, Image.FORMAT_RGBA8)
	var white := Color("f6f6f2")
	var gray := Color("8d96a3")
	var beak := Color("f2b21f")
	var peck := frame == 3
	_fill(img, 4, 6, 10, 4, white)               # body
	_fill(img, 5, 5, 8, 1, white)
	_fill(img, 2, 7, 3, 2, white)                # tail
	_fill(img, 1, 8, 2, 1, gray)
	var hy := 5 if peck else 3                   # head (lower when pecking)
	var hx := 14 if not peck else 14
	_fill(img, hx, hy, 3, 3, white)
	_fill(img, hx + 3, hy + 1, 2, 1, beak)
	_px(img, hx + 1, hy + 1, Color("1c1517"))
	if peck:
		_fill(img, 13, 7, 2, 2, white)
	match frame:
		0:
			_line(img, 7, 6, 3, 0, gray)
			_line(img, 8, 6, 4, 0, gray)
			_line(img, 9, 6, 6, 0, gray)
			_fill(img, 3, 0, 2, 1, Color("2a2a33"))
		1:
			_line(img, 7, 9, 3, 13, gray)
			_line(img, 8, 9, 4, 13, gray)
			_line(img, 9, 9, 6, 13, gray)
			_fill(img, 3, 13, 2, 1, Color("2a2a33"))
		_:
			_fill(img, 5, 6, 7, 2, gray)         # folded wing
			_fill(img, 6, 10, 1, 3, Color("f08a2a"))   # legs
			_fill(img, 10, 10, 1, 3, Color("f08a2a"))
	_outline(img, Color("2b2b33"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ---------- the blank-firing rifle (faces right), 18 x 7 ----------
static func rifle() -> ImageTexture:
	if _cache.has("rifle"):
		return _cache["rifle"]
	var img := Image.create(18, 7, false, Image.FORMAT_RGBA8)
	var steel := Color("6b7280")
	var dark := Color("3a3f48")
	var wood := Color("8a5a2b")
	_fill(img, 0, 3, 6, 3, wood)                 # stock
	_fill(img, 0, 3, 6, 1, wood.lightened(0.25))
	_fill(img, 0, 5, 6, 1, wood.darkened(0.3))
	_fill(img, 6, 2, 5, 3, dark)                 # receiver
	_fill(img, 11, 2, 7, 1, steel)               # barrel
	_fill(img, 11, 3, 5, 1, wood)                # wooden fore-end
	_fill(img, 11, 4, 5, 1, wood.darkened(0.3))
	_fill(img, 8, 0, 5, 1, dark)                 # scope
	_fill(img, 9, 1, 1, 1, dark)
	_fill(img, 12, 1, 1, 1, dark)
	_px(img, 8, 5, dark)                         # trigger guard
	_px(img, 9, 5, dark)
	_px(img, 9, 4, steel)
	_fill(img, 6, 2, 5, 1, steel)
	_outline(img, Color("1c1517"))
	var tex := ImageTexture.create_from_image(img)
	_cache["rifle"] = tex
	return tex
