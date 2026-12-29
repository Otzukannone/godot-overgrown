extends Control
# Reusable in-level Options overlay. It stays interactive while the gameplay tree is paused.

signal closed

const UI := preload("res://scripts/ui_kit.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")

var category_buttons := {}
var option_buttons := {}
var option_value_labels := {}
var option_controls_order: Array[Control] = []
var current_category := "video"
var option_content: Control
var back_button: Button
var input_mode: Node

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := UI.label("OPTIONS", 56, Color("facc15"), 10)
	UI.place(title, 250, 12, 780, 70)
	add_child(title)
	var hint := UI.label("Adjust settings     Enter / click to change     Esc = back to pause", 19, Color.WHITE, 4)
	UI.place(hint, 250, 78, 780, 28)
	add_child(hint)

	# Narrow category panel.
	var left_board := Panel.new()
	left_board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 14))
	UI.place(left_board, 118, 126, 278, 516)
	add_child(left_board)
	var left_inner := Panel.new()
	left_inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 8, false))
	UI.place(left_inner, 132, 140, 250, 488)
	add_child(left_inner)

	# Wide settings panel.
	var right_board := Panel.new()
	right_board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 14))
	UI.place(right_board, 414, 126, 748, 516)
	add_child(right_board)
	var right_inner := Panel.new()
	right_inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 8, false))
	UI.place(right_inner, 430, 140, 716, 488)
	add_child(right_inner)

	var category_heading := UI.label("SETTINGS", 28, UI.INK, 2, UI.BOARD_DARK)
	UI.place(category_heading, 136, 146, 242, 46)
	add_child(category_heading)

	var ordered_categories: Array[Button] = []
	for i in Game.OPTION_CATEGORIES.size():
		var category: Dictionary = Game.OPTION_CATEGORIES[i]
		var key := str(category.key)
		var button := UI.wood_button(str(category.title), 25)
		button.toggle_mode = true
		UI.place(button, 142, 202 + i * 78, 230, 60)
		button.pressed.connect(_select_category.bind(key))
		add_child(button)
		category_buttons[key] = button
		ordered_categories.append(button)

	for i in ordered_categories.size():
		var button := ordered_categories[i]
		button.focus_neighbor_top = button.get_path_to(ordered_categories[(i - 1 + ordered_categories.size()) % ordered_categories.size()])
		button.focus_neighbor_bottom = button.get_path_to(ordered_categories[(i + 1) % ordered_categories.size()])
		button.focus_neighbor_left = NodePath(".")

	back_button = UI.wood_button("BACK TO PAUSE", 24)
	UI.place(back_button, 142, 548, 230, 62)
	back_button.pressed.connect(_close)
	add_child(back_button)
	back_button.focus_neighbor_top = back_button.get_path_to(ordered_categories[ordered_categories.size() - 1])
	back_button.focus_neighbor_bottom = NodePath(".")
	back_button.focus_neighbor_left = NodePath(".")
	back_button.focus_neighbor_right = NodePath(".")
	ordered_categories[ordered_categories.size() - 1].focus_neighbor_bottom = ordered_categories[ordered_categories.size() - 1].get_path_to(back_button)

	option_content = Control.new()
	option_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(option_content, 430, 140, 716, 488)
	add_child(option_content)
	_select_category(current_category, false)

	input_mode = INPUT_MODE.new()
	input_mode.default_focus = func():
		if category_buttons.has(current_category):
			(category_buttons[current_category] as Control).grab_focus()
	add_child(input_mode)
	category_buttons[current_category].grab_focus.call_deferred()

func _select_category(key: String, move_focus := true):
	current_category = key
	for category_key in category_buttons:
		var button: Button = category_buttons[category_key]
		button.button_pressed = str(category_key) == key
	_build_option_settings()
	if move_focus and not option_controls_order.is_empty():
		option_controls_order[0].grab_focus.call_deferred()

func _build_option_settings():
	for child in option_content.get_children():
		child.queue_free()
	option_buttons.clear()
	option_value_labels.clear()
	option_controls_order.clear()

	var category_title := ""
	var category_description := ""
	for category in Game.OPTION_CATEGORIES:
		if str(category.key) == current_category:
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

	var definitions: Array = []
	for definition in Game.OPTION_DEFS:
		if str(definition.get("category", "")) == current_category:
			definitions.append(definition)

	var y := 96.0
	for definition in definitions:
		var key := str(definition.key)
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", UI.box(Color("d8a35e"), Color("a96a2c"), 2, 5, false))
		UI.place(row, 12, y, 692, 70)
		option_content.add_child(row)

		var label := UI.label(str(definition.title), 25, UI.INK, 1, Color("f4d49a"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.place(label, 18, 8, 300, 54)
		row.add_child(label)

		if str(definition.type) == "slider":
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
			var button := UI.wood_button(Game.option_text(definition), 23)
			UI.place(button, 394, 8, 268, 54)
			button.pressed.connect(_change_option.bind(key, 1))
			button.gui_input.connect(_option_gui_input.bind(key))
			row.add_child(button)
			option_buttons[key] = button
			option_controls_order.append(button)
		y += 78.0

	for i in option_controls_order.size():
		var control := option_controls_order[i]
		control.focus_neighbor_top = control.get_path_to(option_controls_order[i - 1] if i > 0 else category_buttons[current_category])
		control.focus_neighbor_bottom = control.get_path_to(option_controls_order[i + 1] if i + 1 < option_controls_order.size() else back_button)
		control.focus_neighbor_left = control.get_path_to(category_buttons[current_category])
		control.focus_neighbor_right = NodePath(".")
	if not option_controls_order.is_empty():
		back_button.focus_neighbor_top = back_button.get_path_to(option_controls_order[option_controls_order.size() - 1])
		category_buttons[current_category].focus_neighbor_right = category_buttons[current_category].get_path_to(option_controls_order[0])

func _refresh_options():
	for definition in Game.OPTION_DEFS:
		var key := str(definition.key)
		if not option_buttons.has(key):
			continue
		if str(definition.type) == "slider":
			var slider: HSlider = option_buttons[key]
			slider.set_value_no_signal(float(Game.options.get(key, 100)))
			var value_label: Label = option_value_labels[key]
			value_label.text = "%d%%" % int(slider.value)
		else:
			var button: Button = option_buttons[key]
			button.text = Game.option_text(definition)

func _change_option(key: String, direction: int):
	Game.cycle_option(key, direction)
	_refresh_options()

func _set_option_slider(value: float, key: String):
	Game.set_option_slider(key, value)
	if option_value_labels.has(key):
		var value_label: Label = option_value_labels[key]
		value_label.text = "%d%%" % int(round(value / 5.0) * 5.0)

func _option_gui_input(event: InputEvent, key: String):
	if event.is_action_pressed("ui_left"):
		_change_option(key, -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_change_option(key, 1)
		get_viewport().set_input_as_handled()

func _close():
	closed.emit()

func _unhandled_input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
