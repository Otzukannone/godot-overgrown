extends Control
# The pause menu: Esc during a level opens it and freezes the match. Three choices, left to
# right: select level | retry | finish. Esc again (or the close() call) resumes.
# level.gd calls open() / close() and listens to the signals. It keeps running while the
# game tree is paused, so its buttons and the Esc key still work.

signal select_level
signal retry
signal finish
signal resume
signal settings

const UI := preload("res://scripts/ui_kit.gd")
const ART := preload("res://scripts/shop_art.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")

var card: Control
var pause_title: Label
var caption: Label
var hint: Label
var select_btn: Button
var retry_btn: Button
var finish_btn: Button
var settings_btn: Button
var confirm_panel: Control
var confirm_cancel_btn: Button
var confirm_finish_btn: Button
var input_mode: Node   # exists only while the menu is open: it swallows Enter/Space otherwise

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	card = Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(card, 340, 170, 600, 380)
	card.pivot_offset = Vector2(300, 190)
	add_child(card)
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 24))
	UI.place(board, 0, 0, 600, 380)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(board)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 14, false))
	UI.place(inner, 16, 16, 568, 348)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)

	pause_title = UI.label("PAUSED", 54, Color("fff7c2"), 10, UI.BOARD_DARK)
	UI.place(pause_title, 0, 34, 600, 76)
	card.add_child(pause_title)
	caption = UI.label("", 26, UI.INK)
	UI.place(caption, 0, 272, 600, 32)
	card.add_child(caption)
	hint = UI.label("Arrows + Enter     Esc = resume", 16, Color("7a4a1a"))
	UI.place(hint, 0, 322, 600, 24)
	card.add_child(hint)

	select_btn = _icon_button("btn_list", 40, 140, "SELECT LEVEL")
	select_btn.pressed.connect(func(): select_level.emit())
	retry_btn = _icon_button("btn_retry", 225, 140, "RETRY")
	retry_btn.pressed.connect(func(): retry.emit())
	finish_btn = _icon_button("btn_ffw", 410, 140, "FINISH")
	finish_btn.pressed.connect(_show_finish_confirmation)

	# Compact fourth action beneath Select Level: a standalone pixel-art gear.
	# It uses the same palette and pixel-grid renderer as the three main pause icons.
	settings_btn = UI.wood_button("", 20)
	UI.place(settings_btn, 40, 258, 150, 66)
	settings_btn.tooltip_text = "SETTINGS"
	var gear := ART.rect("btn_gear", 2)
	UI.place(gear, (settings_btn.size.x - gear.size.x) / 2.0,
		(settings_btn.size.y - gear.size.y) / 2.0, gear.size.x, gear.size.y)
	settings_btn.add_child(gear)
	settings_btn.focus_entered.connect(func(): caption.text = "SETTINGS")
	settings_btn.pressed.connect(func(): settings.emit())
	UI.lift_on_focus(settings_btn, 4.0, 0.0)
	card.add_child(settings_btn)

	var row: Array[Button] = [select_btn, retry_btn, finish_btn]
	for i in row.size():
		var b := row[i]
		b.focus_neighbor_left = b.get_path_to(row[(i + row.size() - 1) % row.size()])
		b.focus_neighbor_right = b.get_path_to(row[(i + 1) % row.size()])
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = b.get_path_to(settings_btn)
	settings_btn.focus_neighbor_top = settings_btn.get_path_to(select_btn)
	settings_btn.focus_neighbor_bottom = NodePath(".")
	settings_btn.focus_neighbor_left = NodePath(".")
	settings_btn.focus_neighbor_right = NodePath(".")

	_build_finish_confirmation()

func _build_finish_confirmation() -> void:
	# This confirmation is drawn inside the existing pause card and remains interactive
	# while the SceneTree is paused. It replaces the pause choices rather than opening
	# another scene, so Cancel always returns to the exact same pause menu.
	confirm_panel = Control.new()
	confirm_panel.name = "FinishConfirmation"
	confirm_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_panel.visible = false
	UI.place(confirm_panel, 0, 0, 600, 380)
	card.add_child(confirm_panel)

	var inset_board := Panel.new()
	inset_board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 4, 0))
	UI.place(inset_board, 28, 48, 544, 274)
	inset_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_panel.add_child(inset_board)

	var inset_panel := Panel.new()
	inset_panel.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 0, false))
	UI.place(inset_panel, 36, 56, 528, 258)
	inset_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_panel.add_child(inset_panel)

	var confirm_title := UI.label("FINISH THIS RUN?", 42, Color("fff7c2"), 7, UI.BOARD_DARK)
	UI.place(confirm_title, 20, 78, 560, 58)
	confirm_panel.add_child(confirm_title)

	var confirm_message := UI.label(
		"End this run and view your results?\nYour current score will be recorded in the results.",
		21, UI.INK)
	confirm_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.place(confirm_message, 48, 144, 504, 68)
	confirm_panel.add_child(confirm_message)

	confirm_cancel_btn = UI.wood_button("CANCEL", 25)
	UI.place(confirm_cancel_btn, 105, 238, 170, 64)
	confirm_cancel_btn.pressed.connect(_cancel_finish_confirmation)
	UI.lift_on_focus(confirm_cancel_btn, 4.0, 0.0)
	confirm_panel.add_child(confirm_cancel_btn)

	confirm_finish_btn = UI.wood_button("FINISH", 25)
	UI.place(confirm_finish_btn, 325, 238, 170, 64)
	confirm_finish_btn.pressed.connect(_confirm_finish)
	UI.lift_on_focus(confirm_finish_btn, 4.0, 0.0)
	confirm_panel.add_child(confirm_finish_btn)

	confirm_cancel_btn.focus_neighbor_left = confirm_cancel_btn.get_path_to(confirm_finish_btn)
	confirm_cancel_btn.focus_neighbor_right = confirm_cancel_btn.get_path_to(confirm_finish_btn)
	confirm_cancel_btn.focus_neighbor_top = NodePath(".")
	confirm_cancel_btn.focus_neighbor_bottom = NodePath(".")
	confirm_finish_btn.focus_neighbor_left = confirm_finish_btn.get_path_to(confirm_cancel_btn)
	confirm_finish_btn.focus_neighbor_right = confirm_finish_btn.get_path_to(confirm_cancel_btn)
	confirm_finish_btn.focus_neighbor_top = NodePath(".")
	confirm_finish_btn.focus_neighbor_bottom = NodePath(".")

func _set_pause_choices_visible(value: bool) -> void:
	pause_title.visible = value
	caption.visible = value
	hint.visible = value
	select_btn.visible = value
	retry_btn.visible = value
	finish_btn.visible = value
	settings_btn.visible = value

func _show_finish_confirmation() -> void:
	_set_pause_choices_visible(false)
	confirm_panel.visible = true
	confirm_cancel_btn.grab_focus.call_deferred()

func _cancel_finish_confirmation() -> void:
	confirm_panel.visible = false
	_set_pause_choices_visible(true)
	caption.text = "FINISH"
	finish_btn.grab_focus.call_deferred()

func _confirm_finish() -> void:
	confirm_panel.visible = false
	finish.emit()

func _icon_button(icon: String, x: float, y: float, text: String) -> Button:
	var b := UI.wood_button("", 20)
	UI.place(b, x, y, 150, 100)
	var ic := ART.rect(icon, 4)
	ic.position = (b.size - ic.size) / 2.0
	b.add_child(ic)
	b.focus_entered.connect(func(): caption.text = text)
	UI.lift_on_focus(b, 6.0, 0.0)
	card.add_child(b)
	return b

func open():
	visible = true
	# arrow keys after the mouse light the buttons up again (same as the other menus).
	# Created only now: Godot switches a node's _input on by itself when it enters the
	# scene, and this helper would eat Enter/Space (dialogue, planting) while playing.
	if input_mode == null:
		input_mode = INPUT_MODE.new()
		input_mode.default_focus = func(): select_btn.grab_focus()
		add_child(input_mode)
	card.scale = Vector2(0.9, 0.9)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.15)
	tw.tween_property(card, "modulate:a", 1.0, 0.15)
	caption.text = "SELECT LEVEL"
	select_btn.grab_focus.call_deferred()

func focus_settings():
	if visible:
		settings_btn.grab_focus.call_deferred()

func close():
	visible = false
	if confirm_panel != null:
		confirm_panel.visible = false
	_set_pause_choices_visible(true)
	if input_mode != null:
		input_mode.queue_free()
		input_mode = null

func _unhandled_input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if confirm_panel != null and confirm_panel.visible:
			_cancel_finish_confirmation()
		else:
			resume.emit()
