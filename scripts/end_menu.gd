extends Control
# The menu after a match: stars, coins, Retry / Select level / Next level (icon buttons), and
# two corner buttons: the merchant, and watching the end dialogue again. level.gd calls open() and listens to the signals.

signal retry
signal next_level
signal select_level
signal play_dialogue
signal open_shop

const UI := preload("res://scripts/ui_kit.gd")
const ICONS := preload("res://scripts/icons.gd")
const ART := preload("res://scripts/shop_art.gd")

var card: Control
var title_label: Label
var star_icon
var objective_label: Label
var coins_label: Label
var banked_label: Label
var retry_btn: Button
var next_btn: Button
var select_btn: Button
var dialogue_btn: Button
var shop_btn: Button
var caption: Label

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
	UI.place(coins_label, 0, 226, 600, 44)
	card.add_child(coins_label)
	banked_label = UI.label("", 22, Color("7a3a10"))
	UI.place(banked_label, 0, 266, 600, 34)
	card.add_child(banked_label)
	objective_label = UI.label("", 22, Color("5a3a12"))
	UI.place(objective_label, 0, 300, 600, 32)
	card.add_child(objective_label)

	caption = UI.label("", 26, UI.INK)
	UI.place(caption, 0, 444, 600, 32)
	card.add_child(caption)
	var hint := UI.label("Arrows + Enter     R = retry", 16, Color("7a4a1a"))
	UI.place(hint, 0, 478, 600, 24)
	card.add_child(hint)

	# the three main choices, left to right: retry | select level | next level
	retry_btn = _icon_button("btn_retry", 40, 336, 150, 100, 4, "RETRY")
	retry_btn.pressed.connect(func(): retry.emit())
	select_btn = _icon_button("btn_list", 225, 336, 150, 100, 4, "SELECT LEVEL")
	select_btn.pressed.connect(func(): select_level.emit())
	next_btn = _icon_button("btn_ffw", 410, 336, 150, 100, 4, "NEXT LEVEL")
	next_btn.pressed.connect(func(): next_level.emit())
	# the shop and the end dialogue hang off the bottom corners, outside the card
	shop_btn = _icon_button("btn_shop", 0, 540, 96, 72, 3, "MERCHANT")
	shop_btn.pressed.connect(func(): open_shop.emit())
	dialogue_btn = _icon_button("btn_speech", 504, 540, 96, 72, 3, "PLAY END DIALOGUE")
	dialogue_btn.pressed.connect(func(): play_dialogue.emit())

func _icon_button(icon: String, x: float, y: float, w: float, h: float, px: int,
		text: String) -> Button:
	var b := UI.wood_button("", 20)
	UI.place(b, x, y, w, h)
	var ic := ART.rect(icon, px)
	ic.position = (b.size - ic.size) / 2.0
	b.add_child(ic)
	b.set_meta("icon", ic)
	b.focus_entered.connect(func(): caption.text = text)
	UI.lift_on_focus(b, 6.0, 0.0)
	card.add_child(b)
	return b

# result: cleared, stars, score (coins), target, fixed payout breakdown, has_next, has_dialogue
func open(r: Dictionary):
	var cleared: bool = r.cleared
	title_label.text = "LEVEL CLEARED!" if cleared else "TIME'S UP!"
	star_icon.count = int(r.stars)
	star_icon.queue_redraw()
	coins_label.text = "Score: %d / %d" % [int(r.coins), int(r.target)]
	var ot := str(r.get("objective_text", ""))
	if ot == "":
		objective_label.text = ""
	elif bool(r.get("objective_done", false)) and cleared:
		objective_label.text = "Suggested objective: DONE"
		objective_label.add_theme_color_override("font_color", Color("2e7d32"))
	elif bool(r.get("objective_done", false)):
		objective_label.text = "Suggested objective: DONE (no payout on failure)"
		objective_label.add_theme_color_override("font_color", Color("8a4a28"))
	else:
		objective_label.text = "Suggested objective: %s" % ot
		objective_label.add_theme_color_override("font_color", Color("5a3a12"))
	if cleared:
		if bool(r.get("first_clear", false)):
			banked_label.text = "Wallet +%d (first clear %d, objective %d)" % [
				int(r.banked), int(r.get("base_payout", 0)), int(r.get("objective_reward", 0))]
		else:
			banked_label.text = "Wallet +%d (replay base %d, new stars %d, objective %d)" % [
				int(r.banked), int(r.get("base_payout", 0)), int(r.get("star_bonus", 0)),
				int(r.get("objective_reward", 0))]
	else:
		banked_label.text = "No payout on failed level"
	next_btn.disabled = not (cleared and bool(r.has_next))
	(next_btn.get_meta("icon") as Control).modulate = Color(0.55, 0.55, 0.6, 0.8) \
		if next_btn.disabled else Color.WHITE
	dialogue_btn.visible = bool(r.has_dialogue)
	_wire_focus()
	Sfx.hush_hover(0.5)
	visible = true
	card.scale = Vector2(0.9, 0.9)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.2)
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	var first: Button = retry_btn if next_btn.disabled else next_btn
	first.grab_focus.call_deferred()

func _wire_focus():
	var row: Array[Button] = [retry_btn, select_btn]
	if not next_btn.disabled:
		row.append(next_btn)
	for i in row.size():
		var b := row[i]
		b.focus_neighbor_left = b.get_path_to(row[(i + row.size() - 1) % row.size()])
		b.focus_neighbor_right = b.get_path_to(row[(i + 1) % row.size()])
		b.focus_neighbor_top = NodePath(".")
		var down := shop_btn
		if dialogue_btn.visible and i == row.size() - 1:
			down = dialogue_btn
		b.focus_neighbor_bottom = b.get_path_to(down)
	shop_btn.focus_neighbor_top = shop_btn.get_path_to(row[0])
	shop_btn.focus_neighbor_bottom = NodePath(".")
	shop_btn.focus_neighbor_left = NodePath(".")
	shop_btn.focus_neighbor_right = shop_btn.get_path_to(dialogue_btn) if dialogue_btn.visible \
		else NodePath(".")
	dialogue_btn.focus_neighbor_top = dialogue_btn.get_path_to(row[row.size() - 1])
	dialogue_btn.focus_neighbor_bottom = NodePath(".")
	dialogue_btn.focus_neighbor_right = NodePath(".")
	dialogue_btn.focus_neighbor_left = dialogue_btn.get_path_to(shop_btn)

func close():
	visible = false

func _unhandled_input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		Sfx.play("ui_back")
		get_viewport().set_input_as_handled()
		select_level.emit()
