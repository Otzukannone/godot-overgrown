extends Control
# The menu after a match: stars, coins, Retry / Next level / Select level, and a corner
# button to watch the end dialogue again. level.gd calls open() and listens to the signals.

signal retry
signal next_level
signal select_level
signal play_dialogue

const UI := preload("res://scripts/ui_kit.gd")
const ICONS := preload("res://scripts/icons.gd")

var card: Control
var title_label: Label
var star_icon
var coins_label: Label
var banked_label: Label
var retry_btn: Button
var next_btn: Button
var select_btn: Button
var dialogue_btn: Button

func _ready():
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
	UI.place(card, 340, 100, 600, 520)
	card.pivot_offset = Vector2(300, 260)
	add_child(card)
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 24))
	UI.place(board, 0, 0, 600, 520)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(board)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 14, false))
	UI.place(inner, 16, 16, 568, 488)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)

	title_label = UI.label("", 54, Color("fff7c2"), 10, UI.BOARD_DARK)
	UI.place(title_label, 0, 34, 600, 76)
	card.add_child(title_label)
	star_icon = ICONS.new()
	star_icon.kind = "stars"
	UI.place(star_icon, 100, 120, 400, 100)
	card.add_child(star_icon)
	coins_label = UI.label("", 36, UI.INK)
	UI.place(coins_label, 0, 238, 600, 50)
	card.add_child(coins_label)
	banked_label = UI.label("", 26, Color("7a3a10"))
	UI.place(banked_label, 0, 288, 600, 40)
	card.add_child(banked_label)

	retry_btn = UI.wood_button("RETRY", 24)
	UI.place(retry_btn, 30, 360, 170, 72)
	retry_btn.pressed.connect(func(): retry.emit())
	card.add_child(retry_btn)
	next_btn = UI.wood_button("NEXT LEVEL", 22)
	UI.place(next_btn, 215, 360, 170, 72)
	next_btn.pressed.connect(func(): next_level.emit())
	card.add_child(next_btn)
	select_btn = UI.wood_button("SELECT LEVEL", 22)
	UI.place(select_btn, 400, 360, 170, 72)
	select_btn.pressed.connect(func(): select_level.emit())
	card.add_child(select_btn)

	dialogue_btn = UI.wood_button("PLAY END DIALOGUE", 18)
	UI.place(dialogue_btn, 316, 452, 254, 40)
	dialogue_btn.pressed.connect(func(): play_dialogue.emit())
	card.add_child(dialogue_btn)

	var hint := UI.label("Arrows + Enter     R = retry", 18, Color("7a4a1a"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.place(hint, 34, 456, 270, 30)
	card.add_child(hint)

# result: cleared, stars, coins, target, banked, has_next, has_dialogue
func open(r: Dictionary):
	var cleared: bool = r.cleared
	title_label.text = "LEVEL CLEARED!" if cleared else "TIME'S UP!"
	star_icon.count = int(r.stars)
	star_icon.queue_redraw()
	coins_label.text = "Coins: %d / %d" % [int(r.coins), int(r.target)]
	if cleared:
		banked_label.text = "+%d coins banked" % int(r.banked)
	else:
		banked_label.text = "+%d consolation coins" % int(r.banked)
	next_btn.disabled = not (cleared and bool(r.has_next))
	dialogue_btn.visible = bool(r.has_dialogue)
	_wire_focus()
	visible = true
	card.scale = Vector2(0.9, 0.9)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.2)
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	var first: Button = retry_btn if next_btn.disabled else next_btn
	first.grab_focus.call_deferred()

func _wire_focus():
	var row: Array[Button] = [retry_btn]
	if not next_btn.disabled:
		row.append(next_btn)
	row.append(select_btn)
	for i in row.size():
		var b := row[i]
		b.focus_neighbor_left = b.get_path_to(row[(i + row.size() - 1) % row.size()])
		b.focus_neighbor_right = b.get_path_to(row[(i + 1) % row.size()])
		b.focus_neighbor_top = NodePath(".")
		if dialogue_btn.visible:
			b.focus_neighbor_bottom = b.get_path_to(dialogue_btn)
		else:
			b.focus_neighbor_bottom = NodePath(".")
	dialogue_btn.focus_neighbor_top = dialogue_btn.get_path_to(row[0])
	dialogue_btn.focus_neighbor_bottom = NodePath(".")
	dialogue_btn.focus_neighbor_left = NodePath(".")
	dialogue_btn.focus_neighbor_right = NodePath(".")

func close():
	visible = false

func _unhandled_input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		select_level.emit()
		get_viewport().set_input_as_handled()
