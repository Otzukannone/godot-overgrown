extends Control
# The pause menu: Esc during a level opens it and freezes the match. Three choices, left to
# right: select level | retry | finish. Esc again (or the close() call) resumes.
# level.gd calls open() / close() and listens to the signals. It keeps running while the
# game tree is paused, so its buttons and the Esc key still work.

signal select_level
signal retry
signal finish
signal resume

const UI := preload("res://scripts/ui_kit.gd")
const ART := preload("res://scripts/shop_art.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")

var card: Control
var caption: Label
var select_btn: Button
var retry_btn: Button
var finish_btn: Button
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

	var title := UI.label("PAUSED", 54, Color("fff7c2"), 10, UI.BOARD_DARK)
	UI.place(title, 0, 34, 600, 76)
	card.add_child(title)
	caption = UI.label("", 26, UI.INK)
	UI.place(caption, 0, 272, 600, 32)
	card.add_child(caption)
	var hint := UI.label("Arrows + Enter     Esc = resume", 16, Color("7a4a1a"))
	UI.place(hint, 0, 322, 600, 24)
	card.add_child(hint)

	select_btn = _icon_button("btn_list", 40, 140, "SELECT LEVEL")
	select_btn.pressed.connect(func(): select_level.emit())
	retry_btn = _icon_button("btn_retry", 225, 140, "RETRY")
	retry_btn.pressed.connect(func(): retry.emit())
	finish_btn = _icon_button("btn_ffw", 410, 140, "FINISH")
	finish_btn.pressed.connect(func(): finish.emit())

	var row: Array[Button] = [select_btn, retry_btn, finish_btn]
	for i in row.size():
		var b := row[i]
		b.focus_neighbor_left = b.get_path_to(row[(i + row.size() - 1) % row.size()])
		b.focus_neighbor_right = b.get_path_to(row[(i + 1) % row.size()])
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")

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

func close():
	visible = false
	if input_mode != null:
		input_mode.queue_free()
		input_mode = null

func _unhandled_input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume.emit()
