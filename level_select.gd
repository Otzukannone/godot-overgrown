extends Control

const UI := preload("res://scripts/ui_kit.gd")
const SKY := preload("res://scripts/sky_bg.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")
const ICONS := preload("res://scripts/icons.gd")
const MENU_SCENE := "res://scenes/main_menu.tscn"
const LEVEL_SCENE := "res://scenes/level_test.tscn"

var buttons: Array[Button] = []
var info_title: Label
var info_sub: Label
var toast: Label
var toast_time := 0.0

func _ready():
	var sky = SKY.new()
	sky.hills = true
	add_child(sky)

	var title := UI.label("SELECT LEVEL", 54, Color("facc15"), 10)
	UI.place(title, 340, 24, 600, 70)
	add_child(title)
	var coins := UI.label("Coins: %d" % Game.money, 28, Color.WHITE, 6)
	UI.place(coins, 440, 96, 400, 40)
	add_child(coins)

	var n := Game.LEVELS.size()
	var path := Control.new()
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(path)
	path.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	path.draw.connect(func():
		for i in range(1, n):
			path.draw_dashed_line(_pos(i - 1), _pos(i), Color(1, 1, 1, 0.85), 6.0, 14.0))

	for i in n:
		_make_level_button(i)
	for i in n:
		var b := buttons[i]
		b.focus_neighbor_left = b.get_path_to(buttons[(i + n - 1) % n])
		b.focus_neighbor_right = b.get_path_to(buttons[(i + 1) % n])
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")

	info_title = UI.label("", 36, Color.WHITE, 7)
	UI.place(info_title, 240, 600, 800, 50)
	add_child(info_title)
	info_sub = UI.label("", 24, Color("fef9c3"), 5)
	UI.place(info_sub, 100, 650, 1080, 36)
	add_child(info_sub)

	var menu_btn := UI.wood_button("MENU", 26)
	UI.place(menu_btn, 30, 30, 170, 60)
	menu_btn.pressed.connect(_to_menu)
	menu_btn.set_meta("sfx", "ui_back")
	add_child(menu_btn)
	var shop_btn := UI.wood_button("MERCHANT [B]", 22)
	UI.place(shop_btn, 1020, 30, 230, 60)
	shop_btn.pressed.connect(_to_merchant)
	add_child(shop_btn)

	toast = UI.label("", 26, Color.WHITE, 8)
	UI.place(toast, 240, 150, 800, 44)
	toast.visible = false
	add_child(toast)

	var start := Game.first_open_level()
	buttons[start].grab_focus.call_deferred()
	_select(start)
	var mode := INPUT_MODE.new()
	mode.default_focus = func(): buttons[Game.first_open_level()].grab_focus()
	add_child(mode)

func _process(delta):
	if toast_time > 0.0:
		toast_time -= delta
		toast.modulate.a = clampf(toast_time / 0.5, 0.0, 1.0)
		if toast_time <= 0.0:
			toast.visible = false

# Level circles zig-zag along the dotted path, up to six per row.
func _pos(i: int) -> Vector2:
	var per_row := 6
	var step := 190.0 if Game.LEVELS.size() > 5 else 235.0
	var col := i % per_row
	var row := floori(float(i) / per_row)
	return Vector2(150.0 + col * step, 380.0 + row * 210.0 + (-50.0 if col % 2 == 1 else 50.0))

func _make_level_button(i: int):
	var p := _pos(i)
	var locked := not Game.unlocked(i)
	var st := int(Game.stars.get(str(i), 0))
	var col := Color("6b7280")
	if not locked:
		col = Color("f59e0b") if st > 0 else Color("3b82f6")
	var b := Button.new()
	UI.place(b, p.x - 56.0, p.y - 56.0, 112, 112)
	b.pivot_offset = Vector2(56, 56)
	b.add_theme_stylebox_override("normal", UI.round_box(col, Color.WHITE, 5, 56))
	b.add_theme_stylebox_override("hover", UI.round_box(col.lightened(0.15), UI.CREAM, 7, 56))
	b.add_theme_stylebox_override("pressed", UI.round_box(col.lightened(0.15), UI.CREAM, 7, 56))
	b.add_theme_stylebox_override("focus", UI.round_box(col.lightened(0.15), UI.CREAM, 7, 56, false))
	b.add_theme_font_size_override("font_size", 56)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.text = "" if locked else str(i + 1)
	b.pressed.connect(_pick.bind(i))
	b.set_meta("sfx", "")   # _pick() plays level_confirm, or the "locked" sound
	b.focus_entered.connect(_select.bind(i))
	UI.grab_on_hover(b)
	add_child(b)
	buttons.append(b)
	if locked:
		var lock = ICONS.new()
		lock.kind = "lock"
		UI.place(lock, 0, 0, 112, 112)
		b.add_child(lock)
	var star_row = ICONS.new()
	star_row.kind = "stars"
	star_row.count = st
	UI.place(star_row, p.x - 70.0, p.y + 62.0, 140, 36)
	add_child(star_row)

func _select(i: int):
	for k in buttons.size():
		var target := Vector2.ONE * (1.12 if k == i else 1.0)
		buttons[k].create_tween().tween_property(buttons[k], "scale", target, 0.08)
	var d: Dictionary = Game.LEVELS[i]
	info_title.text = "Level %d: %s" % [i + 1, d.get("name", "")]
	var secs := int(d.time)
	var cols_n := int(d.get("cols", 3))
	var rows_n := int(d.get("rows", 3))
	if d.has("layout"):
		rows_n = d.layout.size()
		cols_n = 1
		for line in d.layout:
			cols_n = maxi(cols_n, str(line).length())
	info_sub.text = "Target %d coins  |  %d:%02d  |  %s  |  %d x %d plots" % [
		d.target, secs / 60, secs % 60, Game.forecast(d), cols_n,
		rows_n]

func _pick(i: int):
	if not Game.unlocked(i):
		Sfx.play("no_money")
		toast.text = "Locked - clear the previous level first"
		toast.visible = true
		toast.modulate.a = 1.0
		toast_time = 2.2
		return
	Sfx.play("level_confirm")
	Game.current_level = i
	get_tree().change_scene_to_file(LEVEL_SCENE)

func _to_merchant():
	get_tree().change_scene_to_file("res://scenes/merchant.tscn")

func _to_menu():
	get_tree().change_scene_to_file(MENU_SCENE)

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		Sfx.play("ui_back")
		_to_menu()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_B:
		Sfx.play("ui_click")
		_to_merchant()
