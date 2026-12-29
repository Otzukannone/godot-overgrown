extends Control

const UI := preload("res://scripts/ui_kit.gd")
const SKY := preload("res://scripts/sky_bg.gd")
const ICONS := preload("res://scripts/icons.gd")
const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")
const LEVEL_SELECT := "res://scenes/level_select.tscn"

var current := "menu"
var slot_mode := "new"            # "new" or "load"
var screens := {}                 # screen name -> Control
var menu_buttons: Array[Button] = []
var cards: Array[Button] = []
var card_labels: Array = []       # per card: {"empty", "levels", "stars", "coins"}
var delete_buttons: Array[Button] = []
var slot_title: Label
var slot_hint: Label
var slot_back: Button
var option_buttons := {}                 # setting key -> Button or HSlider
var option_category_buttons := {}        # category key -> Button
var option_controls_order: Array[Control] = []
var option_value_labels := {}             # slider key -> percentage Label
var current_option_category := "video"
var option_content: Control
var option_back: Button
var dialog: Control
var dialog_msg: Label
var dialog_yes: Button
var dialog_no: Button
var on_yes := Callable()
var dialog_back := "menu"
var toast: Label
var toast_time := 0.0

func _ready():
	var sky = SKY.new()
	add_child(sky)
	for key in ["menu", "slots", "options"]:
		var s := Control.new()
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screens[key] = s
	_build_slots()
	_build_options()
	_build_dialog()
	toast = UI.label("", 28, Color.WHITE, 8)
	UI.place(toast, 240, 440, 800, 50)
	toast.visible = false
	add_child(toast)
	show_screen("menu")
	var mode := INPUT_MODE.new()
	mode.default_focus = _focus_for_keys
	add_child(mode)

# the arrow keys came back after the mouse: light up something
func _focus_for_keys():
	if dialog.visible:
		dialog_yes.grab_focus()
	else:
		_focus_default()

func _process(delta):
	if toast_time > 0.0:
		toast_time -= delta
		toast.modulate.a = clampf(toast_time / 0.5, 0.0, 1.0)
		if toast_time <= 0.0:
			toast.visible = false

func show_toast(text: String):
	toast.text = text
	toast.visible = true
	toast.modulate.a = 1.0
	toast_time = 2.2

# ---------- screens ----------
func show_screen(key: String):
	current = key
	if key == "menu":
		_build_menu()
	elif key == "slots":
		_refresh_slots()
	elif key == "options":
		_refresh_options()
	for k in screens:
		screens[k].visible = (k == key)
	_focus_default.call_deferred()

func _focus_default():
	var target: Control = null
	if current == "menu" and not menu_buttons.is_empty():
		target = menu_buttons[0]
	elif current == "slots":
		target = cards[0]
	elif current == "options":
		target = option_category_buttons.get(current_option_category)
	if target:
		target.grab_focus()

# ---------- main menu ----------
func _build_menu():
	var root: Control = screens["menu"]
	for c in root.get_children():
		c.queue_free()
	menu_buttons.clear()

	# the title board: a worn, weathered wooden sign painted in pixel art
	var board := TextureRect.new()
	board.texture = PIXEL_ART.sign_board(234, 104, 11)
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_SCALE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(board, 289, 40, 702, 312)
	root.add_child(board)
	var title := UI.label("OVERGROWN", 120, Color("fff7c2"), 16, Color("5a2a0a"))
	UI.place(title, 290, 40, 700, 312)
	root.add_child(title)

	var items := [["NEW GAME", "sprout"]]
	if Game.any_save():
		items.append(["LOAD", "tomato"])
	items.append(["OPTIONS", "gear"])
	if not OS.has_feature("web"):
		items.append(["EXIT", "door"])
	var n := items.size()
	var bw := 210.0
	var bh := 170.0
	var gap := 30.0
	var x0 := (1280.0 - (n * bw + (n - 1) * gap)) / 2.0
	for i in n:
		var b := Button.new()
		UI.style_button(b)
		UI.place(b, x0 + i * (bw + gap), 450, bw, bh)
		UI.grab_on_hover(b)
		UI.lift_on_focus(b, 10.0, 0.07)   # rises and leans right
		b.pressed.connect(_menu_action.bind(items[i][0]))
		root.add_child(b)
		var l := UI.label(items[i][0], 30, Color.WHITE, 6, UI.WOOD_DARK)
		UI.place(l, 0, 14, bw, 44)
		b.add_child(l)
		var icon = ICONS.new()
		icon.kind = items[i][1]
		UI.place(icon, 0, 70, bw, 90)
		b.add_child(icon)
		menu_buttons.append(b)
	for i in n:
		menu_buttons[i].focus_neighbor_left = menu_buttons[i].get_path_to(menu_buttons[(i + n - 1) % n])
		menu_buttons[i].focus_neighbor_right = menu_buttons[i].get_path_to(menu_buttons[(i + 1) % n])
		menu_buttons[i].focus_neighbor_top = NodePath(".")
		menu_buttons[i].focus_neighbor_bottom = NodePath(".")
	var hint := UI.label("Arrow keys + Enter, or click", 20, Color.WHITE, 4)
	UI.place(hint, 340, 670, 600, 32)
	root.add_child(hint)

func _menu_action(label: String):
	if label == "NEW GAME":
		if Game.any_save():
			_confirm("Start a new game?", func(): _open_slots("new"), "menu")
		else:
			_open_slots("new")
	elif label == "LOAD":
		_open_slots("load")
	elif label == "OPTIONS":
		show_screen("options")
	else:
		get_tree().quit()

# ---------- save slots ----------
func _build_slots():
	var root: Control = screens["slots"]
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.08, 0.16, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot_title = UI.label("", 56, Color("facc15"), 10)
	UI.place(slot_title, 190, 40, 900, 80)
	root.add_child(slot_title)
	slot_hint = UI.label("", 24)
	UI.place(slot_hint, 190, 125, 900, 36)
	root.add_child(slot_hint)

	var cw := 330.0
	var gap := 40.0
	var x0 := (1280.0 - (3 * cw + 2 * gap)) / 2.0
	for i in Game.SLOT_COUNT:
		var card := Button.new()
		UI.style_button(card, 16)
		UI.place(card, x0 + i * (cw + gap), 190, cw, 340)
		UI.grab_on_hover(card)
		UI.lift_on_focus(card)
		card.pressed.connect(_slot_pressed.bind(i))
		root.add_child(card)
		var t := UI.label("SLOT %d" % (i + 1), 38, Color.WHITE, 6, UI.WOOD_DARK)
		UI.place(t, 0, 16, cw, 56)
		card.add_child(t)
		var lbl := {}
		lbl["empty"] = UI.label("EMPTY", 46, Color("e5e7eb"), 6, UI.WOOD_DARK)
		UI.place(lbl["empty"], 0, 140, cw, 60)
		lbl["levels"] = UI.label("", 28, Color.WHITE, 5, UI.WOOD_DARK)
		UI.place(lbl["levels"], 0, 100, cw, 40)
		lbl["stars"] = UI.label("", 28, Color("fde68a"), 5, UI.WOOD_DARK)
		UI.place(lbl["stars"], 0, 146, cw, 40)
		lbl["coins"] = UI.label("", 28, Color.WHITE, 5, UI.WOOD_DARK)
		UI.place(lbl["coins"], 0, 192, cw, 40)
		for k in lbl:
			card.add_child(lbl[k])
		card_labels.append(lbl)
		var del := Button.new()
		del.text = "DELETE"
		del.add_theme_font_size_override("font_size", 22)
		del.focus_mode = Control.FOCUS_NONE
		del.add_theme_stylebox_override("normal", UI.box(Color("b91c1c"), Color("7f1d1d"), 3, 8, false))
		del.add_theme_stylebox_override("hover", UI.box(Color("dc2626"), Color("7f1d1d"), 3, 8, false))
		del.add_theme_stylebox_override("pressed", UI.box(Color("991b1b"), Color("7f1d1d"), 3, 8, false))
		UI.place(del, 60, 272, cw - 120, 48)
		del.pressed.connect(_ask_delete.bind(i))
		card.add_child(del)
		cards.append(card)
		delete_buttons.append(del)
	slot_back = UI.wood_button("BACK", 30)
	UI.place(slot_back, 540, 580, 200, 70)
	slot_back.pressed.connect(show_screen.bind("menu"))
	root.add_child(slot_back)
	for i in cards.size():
		var n := cards.size()
		cards[i].focus_neighbor_left = cards[i].get_path_to(cards[(i + n - 1) % n])
		cards[i].focus_neighbor_right = cards[i].get_path_to(cards[(i + 1) % n])
		cards[i].focus_neighbor_bottom = cards[i].get_path_to(slot_back)
		cards[i].focus_neighbor_top = NodePath(".")
	slot_back.focus_neighbor_top = slot_back.get_path_to(cards[1])
	slot_back.focus_neighbor_left = NodePath(".")
	slot_back.focus_neighbor_right = NodePath(".")
	slot_back.focus_neighbor_bottom = NodePath(".")

func _open_slots(mode: String):
	slot_mode = mode
	show_screen("slots")

func _refresh_slots():
	if slot_mode == "new":
		slot_title.text = "CHOOSE A SAVE SLOT"
		slot_hint.text = "Pick an empty slot for your new farm"
	else:
		slot_title.text = "LOAD GAME"
		slot_hint.text = "Pick a save to continue   (Delete / X = delete)"
	for i in cards.size():
		var d := Game.read_slot(i)
		var has := not d.is_empty()
		var lbl: Dictionary = card_labels[i]
		lbl["empty"].visible = not has
		lbl["levels"].visible = has
		lbl["stars"].visible = has
		lbl["coins"].visible = has
		if has:
			lbl["levels"].text = "Levels: %d/%d" % [Game.cleared_levels(d), Game.LEVELS.size()]
			lbl["stars"].text = "Stars: %d" % Game.total_stars(d)
			lbl["coins"].text = "Coins: %d" % int(d.get("money", 0))
		delete_buttons[i].visible = has and slot_mode == "load"
		var dimmed := (slot_mode == "new" and has) or (slot_mode == "load" and not has)
		cards[i].modulate.a = 0.55 if dimmed else 1.0

func _slot_pressed(i: int):
	var has := Game.has_slot(i)
	if slot_mode == "new":
		if has:
			show_toast("Slot in use - pick an empty slot")
			return
		Game.new_game(i)
		Game.current_level = 0
		_play_story("prologue")
		return
	else:
		if not has:
			show_toast("That slot is empty")
			return
		Game.load_slot(i)
	Game.current_level = Game.first_open_level()
	# Resume a story sequence if the player closed the game before it finished.
	if not Game.prologue_seen:
		_play_story("prologue")
	elif Game.final_level_cleared() and not Game.epilogue_seen:
		_play_story("epilogue")
	else:
		get_tree().change_scene_to_file(LEVEL_SELECT)

func _play_story(kind: String):
	Game.story_kind = kind
	Game.after_prologue = LEVEL_SELECT
	get_tree().change_scene_to_file(Game.PROLOGUE_SCENE)

func _ask_delete(i: int):
	_confirm("Delete Slot %d?" % (i + 1), func():
		Game.delete_slot(i)
		if Game.any_save():
			_open_slots("load")
		else:
			show_screen("menu"), "slots")

# ---------- options ----------
# Two-panel options layout: categories on the left, selected settings on the right.
func _build_options():
	var root: Control = screens["options"]
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.08, 0.16, 0.48)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := UI.label("OPTIONS", 56, Color("facc15"), 10)
	UI.place(title, 250, 12, 780, 70)
	root.add_child(title)
	var hint := UI.label("Choose a category     Enter / click to change settings", 19, Color.WHITE, 4)
	UI.place(hint, 250, 78, 780, 28)
	root.add_child(hint)

	# Narrow category panel.
	var left_board := Panel.new()
	left_board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 14))
	UI.place(left_board, 118, 126, 278, 516)
	root.add_child(left_board)
	var left_inner := Panel.new()
	left_inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 8, false))
	UI.place(left_inner, 132, 140, 250, 488)
	root.add_child(left_inner)

	# Wide settings panel.
	var right_board := Panel.new()
	right_board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 14))
	UI.place(right_board, 414, 126, 748, 516)
	root.add_child(right_board)
	var right_inner := Panel.new()
	right_inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 8, false))
	UI.place(right_inner, 430, 140, 716, 488)
	root.add_child(right_inner)

	var category_heading := UI.label("SETTINGS", 28, UI.INK, 2, UI.BOARD_DARK)
	UI.place(category_heading, 136, 146, 242, 46)
	root.add_child(category_heading)
	var ordered_categories: Array[Button] = []
	for i in Game.OPTION_CATEGORIES.size():
		var category: Dictionary = Game.OPTION_CATEGORIES[i]
		var key := str(category.key)
		var b := UI.wood_button(str(category.title), 25)
		b.toggle_mode = true
		UI.place(b, 142, 202 + i * 78, 230, 60)
		b.pressed.connect(_select_option_category.bind(key))
		root.add_child(b)
		option_category_buttons[key] = b
		ordered_categories.append(b)
	for i in ordered_categories.size():
		var category_button := ordered_categories[i]
		category_button.focus_neighbor_top = category_button.get_path_to(ordered_categories[(i - 1 + ordered_categories.size()) % ordered_categories.size()])
		category_button.focus_neighbor_bottom = category_button.get_path_to(ordered_categories[(i + 1) % ordered_categories.size()])
		category_button.focus_neighbor_left = NodePath(".")

	option_back = UI.wood_button("BACK", 27)
	UI.place(option_back, 142, 548, 230, 62)
	option_back.pressed.connect(show_screen.bind("menu"))
	root.add_child(option_back)
	option_back.focus_neighbor_top = option_back.get_path_to(ordered_categories[ordered_categories.size() - 1])
	option_back.focus_neighbor_bottom = NodePath(".")
	option_back.focus_neighbor_left = NodePath(".")
	option_back.focus_neighbor_right = NodePath(".")
	ordered_categories[ordered_categories.size() - 1].focus_neighbor_bottom = ordered_categories[ordered_categories.size() - 1].get_path_to(option_back)

	option_content = Control.new()
	option_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(option_content, 430, 140, 716, 488)
	root.add_child(option_content)
	_select_option_category(current_option_category, false)

func _select_option_category(key: String, move_focus := true):
	current_option_category = key
	for category_key in option_category_buttons:
		var b: Button = option_category_buttons[category_key]
		b.button_pressed = str(category_key) == key
	_build_option_settings()
	if move_focus and not option_controls_order.is_empty():
		option_controls_order[0].grab_focus.call_deferred()

func _build_option_settings():
	if option_content == null:
		return
	for child in option_content.get_children():
		child.queue_free()
	option_buttons.clear()
	option_value_labels.clear()
	option_controls_order.clear()

	var category_title := ""
	var category_description := ""
	for category in Game.OPTION_CATEGORIES:
		if str(category.key) == current_option_category:
			category_title = str(category.title)
			category_description = str(category.description)
			break
	var heading := UI.label(category_title, 34, UI.INK, 3, UI.BOARD_DARK)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.place(heading, 18, 8, 680, 44)
	option_content.add_child(heading)
	var description := UI.label(category_description, 19, Color("70431c"), 1, Color("f4d49a"))
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.place(description, 20, 50, 680, 32)
	option_content.add_child(description)

	var category_defs: Array = []
	for def in Game.OPTION_DEFS:
		if str(def.get("category", "")) == current_option_category:
			category_defs.append(def)

	var y := 96.0
	for def in category_defs:
		var key := str(def.key)
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", UI.box(Color("d8a35e"), Color("a96a2c"), 2, 5, false))
		UI.place(row, 12, y, 692, 70)
		option_content.add_child(row)

		var label := UI.label(str(def.title), 25, UI.INK, 1, Color("f4d49a"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.place(label, 18, 8, 300, 54)
		row.add_child(label)

		if str(def.type) == "slider":
			var slider := HSlider.new()
			slider.min_value = 0.0
			slider.max_value = 100.0
			slider.step = 5.0
			slider.value = float(Game.options.get(key, 100))
			slider.focus_mode = Control.FOCUS_ALL
			UI.place(slider, 326, 19, 276, 34)
			slider.value_changed.connect(_set_option_slider.bind(key))
			row.add_child(slider)
			option_buttons[key] = slider
			option_controls_order.append(slider)
			var value_label := UI.label("%d%%" % int(slider.value), 24, UI.INK, 1, Color("f4d49a"))
			UI.place(value_label, 606, 8, 72, 54)
			row.add_child(value_label)
			option_value_labels[key] = value_label
		else:
			var b := UI.wood_button(Game.option_text(def), 24)
			UI.place(b, 410, 8, 252, 54)
			b.pressed.connect(_change_option.bind(key, 1))
			b.gui_input.connect(_option_gui_input.bind(key))
			row.add_child(b)
			option_buttons[key] = b
			option_controls_order.append(b)
		y += 78.0

	for i in option_controls_order.size():
		var control := option_controls_order[i]
		control.focus_neighbor_top = control.get_path_to(option_controls_order[i - 1] if i > 0 else option_category_buttons[current_option_category])
		control.focus_neighbor_bottom = control.get_path_to(option_controls_order[i + 1] if i + 1 < option_controls_order.size() else option_back)
		control.focus_neighbor_left = control.get_path_to(option_category_buttons[current_option_category])
		control.focus_neighbor_right = NodePath(".")
	if not option_controls_order.is_empty():
		option_back.focus_neighbor_top = option_back.get_path_to(option_controls_order[option_controls_order.size() - 1])
		option_category_buttons[current_option_category].focus_neighbor_right = option_category_buttons[current_option_category].get_path_to(option_controls_order[0])

func _refresh_options():
	for def in Game.OPTION_DEFS:
		var key := str(def.key)
		if not option_buttons.has(key):
			continue
		if str(def.type) == "slider":
			var slider: HSlider = option_buttons[key]
			slider.set_value_no_signal(float(Game.options.get(key, 100)))
			var value_label: Label = option_value_labels[key]
			value_label.text = "%d%%" % int(slider.value)
		else:
			var b: Button = option_buttons[key]
			b.text = Game.option_text(def)

func _change_option(key: String, dir: int):
	Game.cycle_option(key, dir)
	_refresh_options()

func _set_option_slider(value: float, key: String):
	Game.set_option_slider(key, value)
	if option_value_labels.has(key):
		var value_label: Label = option_value_labels[key]
		value_label.text = "%d%%" % int(round(value / 5.0) * 5.0)

# Left / Right on a focused toggle/choice cycles the setting immediately.
func _option_gui_input(event: InputEvent, key: String):
	if event.is_action_pressed("ui_left"):
		_change_option(key, -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_change_option(key, 1)
		get_viewport().set_input_as_handled()

# ---------- confirm dialog ----------
func _build_dialog():
	dialog = Control.new()
	dialog.visible = false
	add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dialog.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", UI.plank_panel())
	UI.place(board, 380, 230, 520, 260)
	dialog.add_child(board)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 12, false))
	UI.place(inner, 398, 248, 484, 224)
	dialog.add_child(inner)
	dialog_msg = UI.label("", 38, UI.INK)
	UI.place(dialog_msg, 398, 270, 484, 70)
	dialog.add_child(dialog_msg)
	dialog_yes = UI.wood_button("YES", 30)
	UI.place(dialog_yes, 430, 370, 170, 66)
	dialog_yes.pressed.connect(_close_dialog.bind(true))
	dialog.add_child(dialog_yes)
	dialog_no = UI.wood_button("NO", 30)
	UI.place(dialog_no, 680, 370, 170, 66)
	dialog_no.pressed.connect(_close_dialog.bind(false))
	dialog.add_child(dialog_no)
	dialog_yes.focus_neighbor_left = dialog_yes.get_path_to(dialog_no)
	dialog_yes.focus_neighbor_right = dialog_yes.get_path_to(dialog_no)
	dialog_yes.focus_neighbor_top = NodePath(".")
	dialog_yes.focus_neighbor_bottom = NodePath(".")
	dialog_no.focus_neighbor_left = dialog_no.get_path_to(dialog_yes)
	dialog_no.focus_neighbor_right = dialog_no.get_path_to(dialog_yes)
	dialog_no.focus_neighbor_top = NodePath(".")
	dialog_no.focus_neighbor_bottom = NodePath(".")

func _confirm(msg: String, yes: Callable, back: String):
	on_yes = yes
	dialog_back = back
	dialog_msg.text = msg
	_lock_focus(true)
	dialog.visible = true
	dialog_yes.grab_focus()

func _close_dialog(accepted: bool):
	dialog.visible = false
	_lock_focus(false)
	if accepted:
		on_yes.call()
	else:
		show_screen(dialog_back)

# While the dialog is open, the screen behind it must not take keyboard focus.
func _lock_focus(lock: bool):
	for b in screens[current].find_children("*", "Button", true, false):
		if lock:
			b.set_meta("focus_before", b.focus_mode)
			b.focus_mode = Control.FOCUS_NONE
		elif b.has_meta("focus_before"):
			b.focus_mode = b.get_meta("focus_before")

# ---------- keys ----------
func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		if dialog.visible:
			_close_dialog(false)
		elif current != "menu":
			show_screen("menu")
		get_viewport().set_input_as_handled()
	elif current == "slots" and slot_mode == "load" and not dialog.visible \
			and event is InputEventKey and event.pressed \
			and (event.keycode == KEY_DELETE or event.keycode == KEY_X):
		var i := cards.find(get_viewport().gui_get_focus_owner())
		if i >= 0 and Game.has_slot(i):
			_ask_delete(i)
