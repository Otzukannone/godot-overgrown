extends Control
# The merchant's shop: a counter, the old man behind it, and three item cards at a time.
# Left / Right pick an item (the page turns at the edge), Enter buys, Down goes to the back button.
# The arrows on screen turn a whole page of three.
# The mouse works too: hover a card to look at it, click to buy.

const UI := preload("res://scripts/ui_kit.gd")
const ART := preload("res://scripts/shop_art.gd")
const BACK_SCENE := "res://scenes/level_select.tscn"

const CARD_W := 250
const CARD_H := 392
const CARD_Y := 138
const CARD_X := [330, 620, 910]
const GOLD := Color("ffd86a")
const INK := Color("2b1633")

# per item: card title, short text, icon, diamond colour, and what the merchant says about it
const INFO := {
	"bag": {"title": "BIGGER BAG", "desc": "Carry one more crop at a time.",
		"icon": "ic_bag", "badge": "badge_purple",
		"say": "A roomy bag, sir. Fewer trips back to the shed!"},
	"boots": {"title": "FAST BOOTS", "desc": "Run a little faster. Forever.",
		"icon": "ic_boots", "badge": "badge_pink",
		"say": "Light on the foot, hard on the mud."},
	"fert": {"title": "FERTILIZER", "desc": "Crops grow faster. Forever.",
		"icon": "ic_fert", "badge": "badge_green",
		"say": "Secret recipe. Do not ask what is in it."},
	"bucket": {"title": "BIGGER BUCKET", "desc": "One more splash per fill. Dry maps.",
		"icon": "ic_bucket", "badge": "badge_blue",
		"say": "Five splashes from one fill, sir. The desert will not know what hit it."},
	"corn": {"title": "CORN SEEDS", "desc": "Unlocks corn. Press 2 to plant it.",
		"icon": "ic_corn", "badge": "badge_blue",
		"say": "Corn pays better than tomatoes, but it takes its time."},
	"melon": {"title": "MELON SEEDS", "desc": "Unlocks melons. Press 3 to plant them.",
		"icon": "ic_melon", "badge": "badge_gold",
		"say": "Melons! Slow to grow, and worth every coin."},
	"drink": {"title": "ENERGY DRINK", "desc": "Faster for your next level only.",
		"icon": "ic_drink", "badge": "badge_red",
		"say": "One gulp and you will outrun the crows."},
	"time": {"title": "HEAD START", "desc": "Twenty extra seconds on your next level.",
		"icon": "ic_time", "badge": "badge_purple",
		"say": "Time is money, sir. I sell a little of both."},
}

var slots: Array[Dictionary] = []
var left_arrow: Control
var right_arrow: Control
var back_btn: Button
var bubble_label: Label
var coins_label: Label
var sel := 0
var first := 0
var on_back := false
var msg := ""
var msg_time := 0.0
var back_lit := false

func _ready():
	_build_room()
	_build_cards()
	_build_counter()
	_refresh()
	Sfx.play("shop_open")

func _build_room():
	var wall := TextureRect.new()
	wall.texture = ART.scaled("wall", 3)
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(wall, 0, 0, 1280, 720)
	add_child(wall)
	var frieze := TextureRect.new()
	frieze.texture = ART.scaled("frieze", 3)
	frieze.stretch_mode = TextureRect.STRETCH_TILE
	frieze.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frieze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(frieze, 0, 66, 1280, 30)
	add_child(frieze)
	var shade := ColorRect.new()    # darkens the edges so the cards stand out
	shade.color = Color(0.05, 0.02, 0.1, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(shade, 0, 96, 1280, 500)
	add_child(shade)

	var beam := Panel.new()
	beam.add_theme_stylebox_override("panel", UI.plank_panel(UI.BOARD, UI.BOARD_DARK))
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(beam, -12, -14, 1304, 80)
	add_child(beam)
	var banner := ART.rect("banner", 4)
	banner.position = Vector2(512, 20)
	add_child(banner)
	var title := UI.label("SHOP", 46, Color("fff7c2"), 8, INK)
	UI.place(title, 512, 44, 256, 60)
	add_child(title)

	var man := ART.rect("merchant", ART.PX_BIG)
	man.position = Vector2(-16, 252)
	add_child(man)

	var bubble := Panel.new()
	bubble.add_theme_stylebox_override("panel", ART.nine("bubble", 5, 3))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(bubble, 24, 112, 282, 118)
	add_child(bubble)
	var tail := ART.rect("tail", 3)
	tail.position = Vector2(84, 226)
	add_child(tail)
	bubble_label = UI.label("", 20, INK)
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.place(bubble_label, 40, 120, 250, 102)
	add_child(bubble_label)

func _build_cards():
	for i in 3:
		var root := Panel.new()
		root.mouse_filter = Control.MOUSE_FILTER_STOP
		UI.place(root, CARD_X[i], CARD_Y, CARD_W, CARD_H)
		root.pivot_offset = Vector2(CARD_W / 2.0, CARD_H / 2.0)
		add_child(root)
		root.mouse_entered.connect(_hover_slot.bind(i))
		root.gui_input.connect(_slot_input.bind(i))
		var s := {"root": root}
		var badge := ART.rect("badge_purple", 3)
		badge.position = Vector2((CARD_W - badge.size.x) / 2.0, 26)
		root.add_child(badge)
		var icon := ART.rect("ic_bag", 3)
		icon.position = Vector2((CARD_W - icon.size.x) / 2.0, 26 + (108 - 54) / 2.0)
		root.add_child(icon)
		var pill := Panel.new()
		pill.add_theme_stylebox_override("panel", UI.box(Color("1a0f1f"), Color("7a4a2a"), 3, 0, false))
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(pill, 75, 146, 100, 26)
		root.add_child(pill)
		var fill := ColorRect.new()
		fill.color = Color("e0a63a")
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(fill, 78, 149, 94, 20)
		root.add_child(fill)
		var count := UI.label("", 16, Color.WHITE, 4, Color("1a0f1f"))
		UI.place(count, 75, 146, 100, 26)
		root.add_child(count)
		var title := UI.label("", 25, GOLD, 5, INK)
		UI.place(title, 8, 184, CARD_W - 16, 34)
		root.add_child(title)
		var desc := UI.label("", 19, Color("fff7c2"))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		UI.place(desc, 24, 224, CARD_W - 48, 84)
		root.add_child(desc)
		var plate := Panel.new()
		plate.add_theme_stylebox_override("panel", UI.plank_panel(UI.WOOD, UI.WOOD_DARK))
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(plate, 30, 322, 190, 52)
		root.add_child(plate)
		var coin := ART.rect("coin", 3)
		coin.position = Vector2(44, 322 + (52 - 36) / 2.0)
		root.add_child(coin)
		var price := UI.label("", 26, Color("fff7c2"), 5, UI.WOOD_DARK)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UI.place(price, 80, 322, 126, 52)
		root.add_child(price)
		s["badge"] = badge
		s["icon"] = icon
		s["fill"] = fill
		s["count"] = count
		s["title"] = title
		s["desc"] = desc
		s["plate"] = plate
		s["coin"] = coin
		s["price"] = price
		slots.append(s)

	left_arrow = ART.rect("chevron", 3, true)
	left_arrow.position = Vector2(276, 300)
	left_arrow.mouse_filter = Control.MOUSE_FILTER_STOP
	left_arrow.gui_input.connect(_arrow_input.bind(-1))
	add_child(left_arrow)
	right_arrow = ART.rect("chevron", 3)
	right_arrow.position = Vector2(1180, 300)
	right_arrow.mouse_filter = Control.MOUSE_FILTER_STOP
	right_arrow.gui_input.connect(_arrow_input.bind(1))
	add_child(right_arrow)

func _build_counter():
	var counter := Panel.new()
	counter.add_theme_stylebox_override("panel", UI.plank_panel(Color("a85a22"), Color("6a3410")))
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(counter, -12, 590, 1304, 150)
	add_child(counter)
	var pouch := ART.rect("pouch", 4)
	pouch.position = Vector2(1168, 590 - 104)
	add_child(pouch)

	var tray := Panel.new()
	tray.add_theme_stylebox_override("panel", UI.plank_panel(Color("5a2a0a"), Color("2b1306")))
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(tray, 990, 626, 270, 66)
	add_child(tray)
	var coin := ART.rect("coin", 4)
	coin.position = Vector2(1010, 626 + 9)
	add_child(coin)
	coins_label = UI.label("", 32, Color("fff7c2"), 6, Color("2b1306"))
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.place(coins_label, 1060, 626, 180, 66)
	add_child(coins_label)

	back_btn = UI.wood_button("", 20)
	back_btn.focus_mode = Control.FOCUS_NONE
	UI.place(back_btn, 28, 622, 92, 74)
	back_btn.pressed.connect(_back)
	back_btn.set_meta("sfx", "")   # _back() plays the shop-close sound
	back_btn.mouse_entered.connect(func():
		if not on_back:
			Sfx.play("ui_hover")
		on_back = true
		_refresh())
	var back_icon := ART.rect("btn_back", 3)
	back_icon.position = Vector2((92 - back_icon.size.x) / 2.0, (74 - back_icon.size.y) / 2.0)
	back_btn.add_child(back_icon)
	add_child(back_btn)

func _process(delta):
	if msg_time > 0.0:
		msg_time -= delta
		if msg_time <= 0.0:
			msg = ""
			_refresh()

func _hover_slot(i: int):
	var idx := first + i
	if idx != sel or on_back:
		Sfx.play("ui_hover")
		sel = idx
		on_back = false
		_refresh()

func _slot_input(event: InputEvent, i: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		sel = first + i
		on_back = false
		_buy()

func _arrow_input(event: InputEvent, dir: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_turn_page(dir)

# Jumps three items, keeping the same card position (the last page may be shorter).
func _turn_page(dir: int):
	var page := sel / 3 + dir
	if page < 0 or page > (Game.SHOP.size() - 1) / 3:
		return
	_move(dir * 3)

func _move(dir: int):
	var moved := clampi(sel + dir, 0, Game.SHOP.size() - 1)
	if moved != sel or on_back:
		Sfx.play("ui_hover")
	sel = moved
	on_back = false
	_refresh()

func _buy():
	var reply: String = Game.buy_shop(sel)
	if reply.begins_with("Bought"):
		msg = "Fine choice! Pleasure doing business."
		Sfx.play("item_purchase")
		var card: Control = slots[sel - first]["root"]
		card.scale = Vector2(1.07, 1.07)
		create_tween().tween_property(card, "scale", Vector2.ONE, 0.18)
	elif reply.begins_with("Not enough"):
		msg = "Come back with more coins, friend."
		Sfx.play("no_money")
	else:
		msg = "Sorry, that one is all taken care of."
		Sfx.play("no_money")
	msg_time = 2.5
	_refresh()

func _refresh():
	var n: int = Game.SHOP.size()
	first = sel / 3 * 3   # the page that holds the picked item: 0, 3, 6...
	coins_label.text = str(Game.money)
	left_arrow.modulate.a = 1.0 if first > 0 else 0.25
	right_arrow.modulate.a = 1.0 if first + 3 < n else 0.25
	for i in 3:
		var s: Dictionary = slots[i]
		var idx := first + i
		var root: Panel = s["root"]
		root.visible = idx < n
		if idx >= n:
			continue
		var item: Dictionary = Game.SHOP[idx]
		var info: Dictionary = INFO[str(item.id)]
		var owned: int = Game.shop_owned(item)
		var limit := int(item.limit)
		var maxed := owned >= limit
		var is_level: bool = item.get("kind", "") == "level"
		var picked := (idx == sel) and not on_back
		var frame := "frame_off" if maxed else ("frame_sel" if picked else "frame")
		root.add_theme_stylebox_override("panel", ART.nine(frame, 10, 3))
		(s["badge"] as TextureRect).texture = ART.tex(info["badge"])
		(s["icon"] as TextureRect).texture = ART.tex(info["icon"])
		(s["title"] as Label).text = info["title"]
		(s["desc"] as Label).text = info["desc"]
		(s["count"] as Label).text = "%d/%d" % [owned, limit]
		var fill: ColorRect = s["fill"]
		fill.size.x = 94.0 * float(owned) / float(limit)
		var price: Label = s["price"]
		var affordable: bool = Game.money >= Game.shop_cost(item)
		if maxed:
			price.text = "READY" if is_level else "SOLD OUT"
			price.add_theme_font_size_override("font_size", 22)
		else:
			price.text = str(Game.shop_cost(item))
			price.add_theme_font_size_override("font_size", 28)
		price.add_theme_color_override("font_color", Color("fff7c2") if (affordable or maxed) \
			else Color("ff9a8a"))
		(s["coin"] as TextureRect).visible = not maxed
		root.modulate = Color(0.7, 0.7, 0.75) if maxed else Color.WHITE
		var target := 1.05 if picked else 1.0
		if absf(root.scale.x - target) > 0.001:
			create_tween().tween_property(root, "scale", Vector2(target, target), 0.08)
	_set_back_lit(on_back)
	if msg != "":
		bubble_label.text = msg
	elif on_back:
		bubble_label.text = "Leaving already? Come back soon!"
	else:
		var item: Dictionary = Game.SHOP[sel]
		bubble_label.text = str(INFO[str(item.id)]["say"])

func _set_back_lit(lit: bool):
	if lit == back_lit:
		return
	back_lit = lit
	back_btn.add_theme_stylebox_override("normal",
		UI.PIXEL_ART.plank(UI.WOOD_LIGHT, UI.CREAM) if lit else UI.PIXEL_ART.plank(UI.WOOD, UI.WOOD_DARK))
	create_tween().tween_property(back_btn, "position:y", 612.0 if lit else 622.0, 0.08)

func _back():
	Sfx.play("shop_close")
	var target := BACK_SCENE
	if Game.return_scene != "":   # opened from an end menu: go back to that menu
		target = Game.return_scene
		Game.return_scene = ""
	else:
		Game.return_end = {}
	get_tree().change_scene_to_file(target)

func _unhandled_input(event):
	var vp := get_viewport()   # grabbed first: leaving the scene removes this node from the tree
	if event.is_action_pressed("ui_cancel"):
		vp.set_input_as_handled()
		_back()
	elif event.is_action_pressed("ui_left"):
		_move(-1)
		vp.set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_move(1)
		vp.set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		on_back = true
		_refresh()
		vp.set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		on_back = false
		_refresh()
		vp.set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		vp.set_input_as_handled()
		if on_back:
			_back()
		else:
			_buy()
