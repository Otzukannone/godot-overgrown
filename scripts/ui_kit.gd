extends RefCounted
# Small helpers so every menu looks the same (wooden buttons, outlined labels).

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const WOOD := Color("d99a4a")
const WOOD_LIGHT := Color("f2b45a")
const WOOD_DARK := Color("8a4a1c")
const CREAM := Color("fff7c2")
const BOARD := Color("c0702c")
const BOARD_DARK := Color("7a3a10")
const PANEL := Color("e0b068")
const INK := Color("5a2a0a")

static func box(fill: Color, border: Color, border_w: int, _radius: int,
		shadow := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(0)   # boxy on purpose: `radius` is ignored now
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.3)
		s.shadow_size = 2
		s.shadow_offset = Vector2(5, 6)
	return s

# the old rounded box, kept for things that must stay round (the level circles)
static func round_box(fill: Color, border: Color, border_w: int, radius: int,
		shadow := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.25)
		s.shadow_size = 6
		s.shadow_offset = Vector2(3, 6)
	return s

static func place(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)

static func label(text: String, font_size: int, color := Color.WHITE, outline := 0,
		outline_color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func style_button(b: Button, _radius := 14) -> void:
	var picked := PIXEL_ART.plank(WOOD_LIGHT, CREAM)
	b.add_theme_stylebox_override("normal", PIXEL_ART.plank(WOOD, WOOD_DARK))
	b.add_theme_stylebox_override("hover", picked)
	b.add_theme_stylebox_override("pressed", PIXEL_ART.plank(WOOD.darkened(0.12), CREAM))
	b.add_theme_stylebox_override("focus", picked)
	b.add_theme_stylebox_override("disabled", PIXEL_ART.plank(Color("8b8f98"), Color("5b5f68")))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)

# a wooden panel (title boards and the like)
static func plank_panel(base := BOARD, rim := BOARD_DARK) -> StyleBoxTexture:
	return PIXEL_ART.plank(base, rim)

# A wooden button with a text label. Position it with place() afterwards.
static func wood_button(text: String, font_size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	style_button(b)
	grab_on_hover(b)
	return b

# Mouse hover moves the keyboard focus, so mouse and arrow keys never disagree.
static func grab_on_hover(b: Control) -> void:
	b.mouse_entered.connect(func():
		if b.focus_mode != Control.FOCUS_NONE and b.is_visible_in_tree():
			b.grab_focus())

# The focused (or hovered) button rises a few pixels and, if `tilt` > 0, leans to the right.
# Call after place().
static func lift_on_focus(b: Control, amount := 10.0, tilt := 0.0) -> void:
	var base := b.position.y
	b.pivot_offset = b.size / 2.0
	b.focus_entered.connect(func():
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "position:y", base - amount, 0.08)
		tw.tween_property(b, "rotation", tilt, 0.1))
	b.focus_exited.connect(func():
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "position:y", base, 0.08)
		tw.tween_property(b, "rotation", 0.0, 0.1))

# A wide wooden row: name on the left, price (or status) on the right.
static func shop_row(title: String, right_text: String, rect: Rect2) -> Button:
	var b := wood_button(title, 26)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("h_separation", 0)
	for k in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s: StyleBox = b.get_theme_stylebox(k).duplicate()
		s.content_margin_left = 22
		b.add_theme_stylebox_override(k, s)
	place(b, rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	var price := label(right_text, 26, Color("fff7c2"), 5, WOOD_DARK)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	place(price, rect.size.x - 280, 0, 262, rect.size.y)
	price.name = "Price"
	b.add_child(price)
	return b
