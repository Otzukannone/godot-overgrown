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
	var key := "plot2_%s_%s" % [rim.to_html(), body.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		for x in 30:
			var n := (x * 7 + y * 13 + x * y) % 11   # fixed "random" speckle
			var inner := x >= 5 and x < 25 and y >= 5 and y < 25
			if not inner:
				# the rim is a flat path colour with a few specks, so neighbouring
				# plots (which overlap by one rim) blend into one path with no lines
				var c := rim
				if n == 0:
					c = rim.lightened(0.07)
				elif n == 5:
					c = rim.darkened(0.06)
				img.set_pixel(x, y, c)
			else:
				var c := body
				var furrow := (y - 5) % 4
				if furrow == 0:
					c = body.darkened(0.16)
				elif furrow == 1:
					c = body.lightened(0.05)
				if n == 3:
					c = c.lightened(0.08)
				elif n == 8:
					c = c.darkened(0.07)
				if x == 5 or y == 5:
					c = body.darkened(0.22)   # a thin shadow along the top and left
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
# ---------- fighter jets (side view, nose RIGHT: every jet in the game flies left to right) ----------
# Drawn on the same 3 px art grid as the player and the skyline (PX_BIG), so their pixels match
# the scenery. One letter = one pixel; `.` is empty. The outline, the light top edge and the
# dark belly edge are part of the art. vista_fx.gd draws them with jet() below.
# f16 = F-16 Fighting Falcon (gunmetal grey)    f4 = F-4 Phantom II (green / tan Vietnam camo)
const F16_PAL := {
	"G": Color("#b9dde8"), "a": Color("#2d3338"), "b": Color("#454d56"),
	"c": Color("#6b7681"), "f": Color("#222a2a"), "g": Color("#4f8aa3"),
	"i": Color("#0e1010"), "n": Color("#2b2724"), "o": Color("#15181a"),
	"w": Color("#363d44"), "x": Color("#7f8b95"),
}

const F16_ROWS := [
	".....oooo........................",
	"....occcco.......................",
	"....obbbbco.......oooo...........",
	"....obbbbbco..ooooGGggo..........",
	"....obbbbbbcoocccgggggfo.........",
	".oooobbbbbbbccbbggggggggoooo.....",
	"onnncbbbbbbbbbbbbbbbbbbbccccoooo.",
	"onnnbbbbbbbbbbbbbbbbbbbbbbbbcccco",
	"onnnbbbbbbbbbbbbbbbbbbbbbbbbaaaao",
	".oowwbaaaabbbbbbbaaabbbiiaaaoooo.",
	".owwwwoooowwwwwwwoooaaaiiooo.....",
	"..oooo..owxxxoooo...ooooo........",
	".........oooo....................",
]

const F4_PAL := {
	"G": Color("#b9dde8"), "a": Color("#2a3326"), "b": Color("#3f4b38"),
	"c": Color("#62724f"), "f": Color("#222a2a"), "g": Color("#46687a"),
	"i": Color("#0e1010"), "k": Color("#17191a"), "m": Color("#6f766f"),
	"n": Color("#2b2724"), "o": Color("#15181a"), "r": Color("#c23a2a"),
	"t": Color("#a58c58"), "u": Color("#aab0a6"), "w": Color("#394038"),
	"x": Color("#9ba19a"),
}

const F4_ROWS := [
	"......ooooo................................",
	".....occccco...............................",
	".....obxxxbco............oooooooo..........",
	".....obrrrrbcoo.........ogGGgfGggo.........",
	"....ocbbbbbbbccooooooooogggggfggggo........",
	".oooobbbbbbbbbbccccccccggggggggggggoo......",
	"onnncbbbbbbbbbbbbbbbbbbbbiiibbtbbbbckoo....",
	"onnnbbbtttbbtttttttxxbbbbiiibbtttttbkkkooo.",
	"onnnbbbttbbbbbtttttttttbbiiibbttttbbkkkkkko",
	".ooowwuuuuuuuuuuuuuuuuuuuiiiuuuuuuuukkkkkko",
	"...owwwwoooooooommmmmmmmmmmmmooooooooooooo.",
	"..owwwwwo......ooooooaaooooooo.............",
	"..owwwwo......oxxxxxxxxxxxxxxxo............",
	"...oooo.......oxxxxxxxxxxxxxxxxo...........",
	"...............oooooooooooooooo............",
]

# the engine nozzle, in art pixels from the middle of each sprite (flames start here)
const JET_TAIL := {"f16": Vector2(-12.4, 0.75), "f4": Vector2(-16.1, 0.0)}   # nose-right sprite, already scaled by JET_SCALE

const JET_PITCH_STEP := 7.5   # a falling jet is drawn in frames this many degrees apart

# the pitch (degrees, nose down) a jet() frame really has
static func jet_pitch_deg(pitch_deg: float) -> float:
	return roundf(clampf(pitch_deg, 0.0, 75.0) / JET_PITCH_STEP) * JET_PITCH_STEP

# kind = "f16" or "f4". pitch_deg tilts the nose down; the frame is turned on the art-pixel
# grid (not smoothed), so it stays blocky like everything else. Frames are cached.
static func jet(kind: String, pitch_deg := 0.0) -> ImageTexture:
	var deg := jet_pitch_deg(pitch_deg)
	var key := "jet_%s_%d" % [kind, int(deg * 10.0)]
	if _cache.has(key):
		return _cache[key]
	var full := _rows_image(F4_ROWS, F4_PAL) if kind == "f4" else _rows_image(F16_ROWS, F16_PAL)
	var src := _jet_small_dark(full)
	var img := src if deg <= 0.0 else _rotated(src, deg)
	img.flip_x()   # the sprites are drawn nose-right; the jets fly right to left
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# the jets are drawn 25% smaller than the sprite sheets, and 25% darker
const JET_SCALE := 0.75
const JET_DARKEN := 0.75

static func _jet_small_dark(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var nw := roundi(w * JET_SCALE)
	var nh := roundi(h * JET_SCALE)
	var out := Image.create(nw, nh, false, Image.FORMAT_RGBA8)
	for y in nh:
		for x in nw:
			var c := src.get_pixel(clampi(floori((float(x) + 0.5) / float(nw) * w), 0, w - 1),
				clampi(floori((float(y) + 0.5) / float(nh) * h), 0, h - 1))
			if c.a > 0.0:
				out.set_pixel(x, y, Color(c.r * JET_DARKEN, c.g * JET_DARKEN, c.b * JET_DARKEN, c.a))
	return out

static func _rows_image(rows: Array, pal: Dictionary) -> Image:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, str(r).length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var line := str(rows[y])
		for x in line.length():
			if pal.has(line[x]):
				img.set_pixel(x, y, pal[line[x]])
	return img

# Turns an image clockwise by `deg` around its middle (on screen, y points down), nearest pixel
# only. The result is a square, big enough that no corner is cut off.
static func _rotated(src: Image, deg: float) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var n := int(ceil(sqrt(float(w * w + h * h))))
	n += n % 2
	var out := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var a := deg_to_rad(deg)
	var ca := cos(a)
	var sa := sin(a)
	for oy in n:
		for ox in n:
			var rx := float(ox) + 0.5 - float(n) / 2.0
			var ry := float(oy) + 0.5 - float(n) / 2.0
			var ix := floori(rx * ca + ry * sa + float(w) / 2.0)
			var iy := floori(-rx * sa + ry * ca + float(h) / 2.0)
			if ix >= 0 and iy >= 0 and ix < w and iy < h:
				var c := src.get_pixel(ix, iy)
				if c.a > 0.0:
					out.set_pixel(ox, oy, c)
	return out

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
		"f16":
			img = _rows_image(F16_ROWS, F16_PAL)
		"f4":
			img = _rows_image(F4_ROWS, F4_PAL)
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

static func gull(frame: int, kind := "gull") -> ImageTexture:
	var key := "%s_%d" % [kind, frame]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(20, 14, false, Image.FORMAT_RGBA8)
	var white := Color("f6f6f2")
	var gray := Color("8d96a3")
	var beak := Color("f2b21f")
	var legs := Color("f08a2a")
	var eye := Color("1c1517")
	var edge := Color("2b2b33")
	var sheen := white
	if kind == "crow":           # same bird, black feathers, dark beak, pale eye
		white = Color("2f2f3b")
		gray = Color("1d1d27")
		beak = Color("5a5a66")
		legs = Color("4a4a55")
		eye = Color("e8e8f0")
		edge = Color("0c0c12")
		sheen = Color("4d4d63")
	var peck := frame == 3
	_fill(img, 4, 6, 10, 4, white)               # body
	_fill(img, 5, 5, 8, 1, white)
	_fill(img, 2, 7, 3, 2, white)                # tail
	_fill(img, 1, 8, 2, 1, gray)
	var hy := 5 if peck else 3                   # head (lower when pecking)
	var hx := 14 if not peck else 14
	_fill(img, hx, hy, 3, 3, white)
	_fill(img, hx + 3, hy + 1, 2, 1, beak)
	_px(img, hx + 1, hy + 1, eye)
	if kind == "crow":
		_fill(img, 5, 6, 7, 1, sheen)
		_fill(img, hx, hy, 3, 1, sheen)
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
			_fill(img, 6, 10, 1, 3, legs)   # legs
			_fill(img, 10, 10, 1, 3, legs)
	_outline(img, edge)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ---------- the blank-firing revolver (faces right), 14 x 8 ----------
static func revolver() -> ImageTexture:
	if _cache.has("revolver"):
		return _cache["revolver"]
	var img := Image.create(14, 8, false, Image.FORMAT_RGBA8)
	var steel := Color("8b93a1")
	var light := Color("c4ccd8")
	var dark := Color("4a505c")
	var wood := Color("7a4a22")
	_fill(img, 7, 1, 7, 2, steel)                # barrel
	_fill(img, 7, 1, 7, 1, light)
	_px(img, 13, 0, dark)                        # front sight
	_fill(img, 3, 1, 5, 3, dark)                 # cylinder
	_fill(img, 3, 1, 5, 1, steel)
	_px(img, 4, 2, steel)
	_px(img, 6, 2, steel)
	_fill(img, 2, 1, 1, 2, dark)                 # hammer
	_fill(img, 2, 3, 2, 1, dark)
	_fill(img, 4, 4, 3, 1, dark)                 # trigger guard
	_px(img, 4, 5, dark)
	_fill(img, 0, 3, 3, 5, wood)                 # grip
	_fill(img, 0, 3, 1, 4, wood.lightened(0.25))
	_px(img, 2, 3, dark)
	_outline(img, Color("1c1517"))
	var tex := ImageTexture.create_from_image(img)
	_cache["revolver"] = tex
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

# ---------- wooden plank UI: a pixel-art 9-slice, one art pixel = 3 screen pixels ----------
# base = the plank colour, rim = the edge colour. Corners keep their nails; the middle tiles.
static func plank(base: Color, rim: Color) -> StyleBoxTexture:
	var key := "plank_%s_%s" % [base.to_html(), rim.to_html()]
	if not _cache.has(key):
		var a := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		_fill(a, 0, 0, 16, 16, rim.darkened(0.55))      # dark outline
		_fill(a, 1, 1, 14, 14, rim)                      # rim
		_fill(a, 2, 2, 12, 12, base)                     # plank face
		_fill(a, 2, 2, 12, 1, base.lightened(0.28))      # lit top edge
		_fill(a, 2, 2, 1, 12, base.lightened(0.14))
		_fill(a, 2, 13, 12, 1, base.darkened(0.32))      # shaded bottom edge
		_fill(a, 13, 2, 1, 12, base.darkened(0.2))
		_fill(a, 2, 7, 12, 1, base.darkened(0.24))       # board seam (tiles across)
		_fill(a, 2, 8, 12, 1, base.lightened(0.12))
		_fill(a, 7, 9, 1, 1, base.darkened(0.15))        # a knot
		for n in [Vector2i(4, 4), Vector2i(11, 4), Vector2i(4, 11), Vector2i(11, 11)]:
			_px(a, n.x, n.y, Color("4a4a52"))            # nail heads
			_px(a, n.x, n.y - 1, Color("9a9aa6"))
		a.resize(48, 48, Image.INTERPOLATE_NEAREST)
		_cache[key] = ImageTexture.create_from_image(a)
	var s := StyleBoxTexture.new()
	s.texture = _cache[key]
	s.texture_margin_left = 15.0
	s.texture_margin_right = 15.0
	s.texture_margin_top = 15.0
	s.texture_margin_bottom = 15.0
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s

# ---------- a weathered wooden sign board, painted pixel by pixel ----------
# Rough planks in mixed greys and browns with ragged, splintered ends, grain streaks, drips,
# knots, cracks and sun-bleached patches. w x h are art pixels (draw at 3 screen pixels each).
static func sign_board(w: int, h: int, seed_value := 11) -> ImageTexture:
	var key := "sign_%d_%d_%d" % [w, h, seed_value]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var tones := [Color("d99a4a"), Color("e3a859"), Color("cf8f40"), Color("c98838"),
		Color("e8b068"), Color("d4944a"), Color("c7873f")]   # the same wood as the buttons
	var gap := Color("7a4418")
	var y := 3
	while y < h - 9:
		var ph := rng.randi_range(14, 23)
		if y + ph > h - 3:
			ph = h - 3 - y
		var tone: Color = tones[rng.randi_range(0, tones.size() - 1)]
		var left := rng.randi_range(2, 12)
		var right := w - 1 - rng.randi_range(2, 12)
		# splintered ends: some rows are cut back a long way. each: [row, length, depth]
		var notches_l: Array = []
		var notches_r: Array = []
		for n in rng.randi_range(1, 3):
			notches_l.append([rng.randi_range(1, maxi(2, ph - 5)), rng.randi_range(2, 5),
				rng.randi_range(5, 18)])
		for n in rng.randi_range(1, 3):
			notches_r.append([rng.randi_range(1, maxi(2, ph - 5)), rng.randi_range(2, 5),
				rng.randi_range(5, 18)])
		var wl := 0
		var wr := 0
		for r in ph:
			wl = clampi(wl + rng.randi_range(-1, 1), -3, 4)    # a wobbly edge
			wr = clampi(wr + rng.randi_range(-1, 1), -3, 4)
			var l := left + wl
			var rr := right - wr
			for nt in notches_l:
				if r >= nt[0] and r < nt[0] + nt[1]:
					l += nt[2]
			for nt in notches_r:
				if r >= nt[0] and r < nt[0] + nt[1]:
					rr -= nt[2]
			var streak := 0.0
			var run := 0
			for x in range(l, rr + 1):
				if run <= 0:
					streak = rng.randf_range(-0.13, 0.09)
					run = rng.randi_range(4, 30)
				run -= 1
				var shade := streak
				if r == 0:
					shade += 0.16
				elif r == 1:
					shade += 0.06
				elif r >= ph - 2:
					shade -= 0.18
				if r == ph - 1:
					shade -= 0.12
				if rng.randf() < 0.2:
					shade += rng.randf_range(-0.07, 0.07)
				var c: Color = tone.lightened(shade) if shade >= 0.0 else tone.darkened(-shade)
				img.set_pixel(x, y + r, c)
		if y + ph < h - 2:   # the dark crack between planks, with a few gaps
			for x in range(4, w - 4):
				if rng.randf() < 0.93:
					img.set_pixel(x, y + ph, gap)
		y += ph + 1
	# sun-bleached, dry patches
	for i in 22:
		var cx := rng.randi_range(8, w - 9)
		var cy := rng.randi_range(5, h - 6)
		var rx := rng.randi_range(5, 18)
		var ry := rng.randi_range(1, 3)
		for yy in range(cy - ry, cy + ry + 1):
			for xx in range(cx - rx, cx + rx + 1):
				if xx < 0 or yy < 0 or xx >= w or yy >= h:
					continue
				var d := pow(float(xx - cx) / rx, 2.0) + pow(float(yy - cy) / ry, 2.0)
				var px: Color = img.get_pixel(xx, yy)
				if d <= 1.0 and px.a > 0.0 and px != gap and rng.randf() < 0.55:
					img.set_pixel(xx, yy, px.lerp(Color("f6dca4"), 0.32))
	# dark water stains running down
	for i in 8:
		var sx := rng.randi_range(10, w - 11)
		var sy := rng.randi_range(3, h - 20)
		for s in rng.randi_range(8, 20):
			var px: Color = img.get_pixel(sx, sy + s)
			if px.a > 0.0 and px != gap:
				img.set_pixel(sx, sy + s, px.darkened(0.16))
	# knots
	for i in 5:
		var kx := rng.randi_range(20, w - 21)
		var ky := rng.randi_range(8, h - 9)
		for yy in range(-2, 3):
			for xx in range(-4, 5):
				var d := pow(xx / 4.0, 2.0) + pow(yy / 2.0, 2.0)
				var px: Color = img.get_pixel(kx + xx, ky + yy)
				if d <= 1.0 and px.a > 0.0 and px != gap:
					img.set_pixel(kx + xx, ky + yy, px.darkened(0.32 if d > 0.35 else 0.1))
	# cracks
	for i in 12:
		var x := rng.randi_range(8, w - 50)
		var cy := rng.randi_range(5, h - 6)
		for s in rng.randi_range(14, 46):
			if rng.randf() < 0.3:
				cy = clampi(cy + rng.randi_range(-1, 1), 2, h - 3)
			var px: Color = img.get_pixel(x + s, cy)
			if px.a > 0.0 and px != gap:
				img.set_pixel(x + s, cy, px.darkened(0.38))
	_outline(img, Color("4a230a"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ---------- level 1 farm scenery: a red barn with a silo, and a cow ----------
static func barn() -> ImageTexture:
	if _cache.has("barn"):
		return _cache["barn"]
	var img := Image.create(54, 40, false, Image.FORMAT_RGBA8)
	var red := Color("b8372b")
	var white := Color("f4efe2")
	var roof := Color("6b4a3a")
	var silo := Color("b4bec8")
	var stone := Color("8a8478")
	# silo with a domed top
	_fill(img, 42, 6, 10, 34, silo)
	_fill(img, 42, 6, 2, 34, silo.lightened(0.3))
	_fill(img, 50, 6, 2, 34, silo.darkened(0.25))
	for y in range(10, 38, 5):
		_fill(img, 42, y, 10, 1, silo.darkened(0.2))
	_fill(img, 43, 3, 8, 3, silo.darkened(0.1))
	_fill(img, 45, 1, 4, 2, silo.darkened(0.15))
	_fill(img, 46, 0, 2, 1, silo.darkened(0.3))
	# gambrel roof, wider row by row, with shingle lines
	var half := [5, 7, 9, 11, 13, 15, 17, 18, 19, 20]
	for r in half.size():
		for x in range(20 - half[r], 20 + half[r]):
			var c := roof
			if r % 2 == 1:
				c = roof.darkened(0.12)
			if (x + r) % 5 == 0:
				c = c.darkened(0.2)
			_px(img, x, r, c)
		_px(img, 20 - half[r], r, roof.lightened(0.25))
	_fill(img, 0, 9, 40, 1, white)                  # roof trim
	# walls with board lines, white corner trim and a stone foundation
	_fill(img, 0, 10, 40, 30, red)
	for x in range(2, 40, 4):
		_fill(img, x, 10, 1, 30, red.darkened(0.18))
	_fill(img, 0, 10, 1, 30, white)
	_fill(img, 39, 10, 1, 30, white)
	_fill(img, 0, 37, 40, 3, stone)
	for x in range(0, 40, 5):
		_fill(img, x, 38, 3, 1, stone.darkened(0.2))
	# hayloft window and the big X-braced door
	_fill(img, 16, 12, 8, 7, white)
	_fill(img, 17, 13, 6, 5, Color("2a1c14"))
	_fill(img, 19, 13, 2, 5, white)
	_fill(img, 11, 21, 18, 16, white)
	_fill(img, 12, 22, 16, 15, red.darkened(0.25))
	for k in 15:
		_px(img, 12 + k, 22 + k, white)
		_px(img, 27 - k, 22 + k, white)
	_fill(img, 19, 22, 2, 15, white)
	_outline(img, Color("3a1812"))
	var tex := ImageTexture.create_from_image(img)
	_cache["barn"] = tex
	return tex

# a black-and-white cow facing right: 0 / 1 walking, 2 grazing
static func cow(frame: int) -> ImageTexture:
	var key := "cow_%d" % frame
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(22, 12, false, Image.FORMAT_RGBA8)
	var white := Color("f6f2ea")
	var spot := Color("2b2623")
	var pink := Color("e8a0a0")
	var leg := Color("d8d2c6")
	_fill(img, 4, 3, 11, 5, white)                  # body
	_fill(img, 5, 2, 9, 1, white)
	_fill(img, 6, 3, 3, 3, spot)
	_fill(img, 11, 4, 3, 3, spot)
	_fill(img, 5, 2, 2, 1, spot)
	_fill(img, 2, 3, 2, 1, white)                   # tail
	_px(img, 2, 4, spot)
	_px(img, 2, 5, spot)
	if frame == 2:                                  # head down, eating grass
		_fill(img, 14, 3, 2, 4, white)
		_fill(img, 15, 6, 4, 4, white)
		_px(img, 18, 9, pink)
		_px(img, 19, 9, pink)
		_px(img, 16, 6, spot)
		_px(img, 15, 5, spot)
	else:
		_fill(img, 14, 2, 4, 4, white)
		_fill(img, 17, 4, 2, 2, pink)
		_px(img, 15, 3, spot)
		_px(img, 14, 1, spot)
		_px(img, 17, 1, spot)
	var a := 0 if frame == 0 else 1
	for lx in [5, 7, 11, 13]:
		var up := a if (lx == 5 or lx == 13) else 1 - a
		var lh := 3 if up == 0 else 2
		_fill(img, lx, 8, 1, lh, leg)
		_px(img, lx, 8 + lh - 1, spot)
	_outline(img, Color("2b2623"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ---------- farm vehicles (face right): "tractor" and "truck" (a milk truck), 2 wheel frames ----------
static func _wheel(img: Image, cx: int, cy: int, r: int, frame: int, tire: Color, hub: Color,
		spoke: Color):
	_blob(img, cx, cy, r, tire)
	_blob(img, cx, cy, maxi(1, r - 2), hub)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	if frame == 1:
		dirs = [Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]
	for d in dirs:
		for k in range(1, maxi(2, r - 1)):
			_px(img, cx + d.x * k, cy + d.y * k, spoke)
	_px(img, cx, cy, spoke)

static func vehicle(kind: String, frame: int) -> ImageTexture:
	var key := "veh_%s_%d" % [kind, frame % 2]
	if _cache.has(key):
		return _cache[key]
	var img: Image
	if kind == "truck":
		img = _milk_truck(frame % 2)
	else:
		img = _tractor(frame % 2)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func _tractor(frame: int) -> Image:
	var img := Image.create(36, 24, false, Image.FORMAT_RGBA8)
	var green := Color("3f8f3a")
	var dk := green.darkened(0.3)
	var lt := green.lightened(0.25)
	var glass := Color("9fd8f0")
	_fill(img, 16, 10, 17, 7, green)                # hood
	_fill(img, 16, 10, 17, 1, lt)
	_fill(img, 16, 16, 17, 1, dk)
	_fill(img, 32, 11, 2, 6, dk)
	_fill(img, 33, 12, 1, 4, Color("c8c8d0"))       # grille
	_fill(img, 25, 5, 2, 6, Color("7a7a86"))        # exhaust pipe
	_fill(img, 25, 4, 2, 1, Color("2b2b33"))
	_fill(img, 4, 2, 12, 2, dk)                     # cab roof
	_fill(img, 4, 4, 12, 9, green)
	_fill(img, 5, 5, 10, 6, glass)
	_fill(img, 9, 5, 1, 6, green)
	_fill(img, 5, 5, 10, 1, glass.lightened(0.4))
	_fill(img, 4, 4, 1, 9, lt)
	_fill(img, 4, 13, 13, 3, dk)
	_wheel(img, 9, 16, 7, frame, Color("26262e"), Color("f2c230"), Color("8a6a10"))
	_wheel(img, 28, 19, 4, frame, Color("26262e"), Color("f2c230"), Color("8a6a10"))
	_outline(img, Color("1c2a1a"))
	return img

static func _milk_truck(frame: int) -> Image:
	var img := Image.create(56, 26, false, Image.FORMAT_RGBA8)
	var white := Color("f4f4f0")
	var blue := Color("3b82c4")
	_fill(img, 0, 3, 33, 16, white)                 # the tank/box
	_fill(img, 0, 4, 33, 1, Color("dcdcd6"))
	_fill(img, 0, 17, 33, 2, Color("c4c4be"))
	_fill(img, 0, 12, 33, 3, blue)                  # blue stripe
	_fill(img, 0, 15, 33, 1, blue.darkened(0.3))
	_fill(img, 15, 5, 4, 2, blue)                   # milk bottle emblem
	_fill(img, 14, 7, 6, 1, blue)
	_fill(img, 13, 8, 8, 4, blue)
	_fill(img, 14, 9, 1, 2, Color("cfe6ff"))
	_fill(img, 16, 5, 2, 1, white)
	_fill(img, 1, 6, 2, 4, Color("dcdcd6"))
	_fill(img, 34, 8, 14, 11, blue)                 # cab
	_fill(img, 34, 8, 14, 1, blue.lightened(0.3))
	_fill(img, 38, 10, 9, 5, Color("bfe6fa"))
	_fill(img, 42, 10, 1, 5, blue)
	_fill(img, 48, 13, 5, 6, blue)
	_fill(img, 48, 13, 5, 1, blue.lightened(0.3))
	_fill(img, 52, 14, 1, 3, Color("f2e18a"))       # headlight
	_fill(img, 0, 19, 53, 2, Color("3a3f48"))       # chassis
	_fill(img, 51, 18, 3, 3, Color("9a9aa6"))       # bumper
	for cx in [7, 23, 41]:
		_wheel(img, cx, 21, 4, frame, Color("26262e"), Color("b8b8c4"), Color("6a6a76"))
	_outline(img, Color("1c2230"))
	return img
