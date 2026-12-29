extends Control
# The grocer's list. level.gd gives it `level` (needs grocer_status, buy_grocer, wallet).

signal closed

const UI := preload("res://scripts/ui_kit.gd")

var level: Node
var rows: Array[Button] = []
var indices: Array = []    # which GROCER entries this level sells
var coins_label: Label
var msg_label: Label
var close_btn: Button

func _ready():
	# This overlay must keep receiving input while the actual level tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 20))
	UI.place(board, 290, 20, 700, 680)
	add_child(board)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 12, false))
	UI.place(inner, 308, 38, 664, 644)
	add_child(inner)
	var title := UI.label("GROCER", 44, Color("fff7c2"), 8, UI.BOARD_DARK)
	UI.place(title, 308, 44, 300, 60)
	add_child(title)
	coins_label = UI.label("", 30, UI.INK)
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.place(coins_label, 640, 52, 310, 44)
	add_child(coins_label)

	# The catalog data and purchase routines remain in the project for later reconfiguration.
	# The shop is intentionally presenting no purchasable rows for this version.
	indices = level.grocer_indices()
	rows.clear()
	var empty_label := UI.label("NO ITEMS AVAILABLE RIGHT NOW", 34, UI.INK, 2, Color("f4d49a"))
	UI.place(empty_label, 340, 278, 600, 72)
	add_child(empty_label)
	var detail_label := UI.label("The grocer is currently restocking.", 24, Color("70431c"))
	UI.place(detail_label, 340, 340, 600, 48)
	add_child(detail_label)

	msg_label = UI.label("", 28, UI.INK)
	UI.place(msg_label, 308, 540, 664, 44)
	add_child(msg_label)
	close_btn = UI.wood_button("CLOSE  (E)", 28)
	UI.place(close_btn, 490, 610, 300, 60)
	close_btn.pressed.connect(close)
	close_btn.set_meta("sfx", "")   # close() plays the shop-close sound
	add_child(close_btn)
	close_btn.focus_neighbor_top = NodePath(".")
	close_btn.focus_neighbor_bottom = NodePath(".")
	close_btn.focus_neighbor_left = NodePath(".")
	close_btn.focus_neighbor_right = NodePath(".")

# Retained catalog builder: call this again when grocer items are ready to be re-enabled.
func _build_catalog_rows():
	for i in indices.size():
		var b := UI.shop_row(str(Game.GROCER[indices[i]].name), "",
			Rect2(320, 118 + i * 68, 640, 58))
		b.pressed.connect(_buy.bind(i))
		b.set_meta("sfx", "")
		add_child(b)
		rows.append(b)
	var n := rows.size()
	for i in n:
		rows[i].focus_neighbor_left = NodePath(".")
		rows[i].focus_neighbor_right = NodePath(".")
		rows[i].focus_neighbor_top = rows[i].get_path_to(rows[(i + n - 1) % n] if i > 0 else close_btn)
		rows[i].focus_neighbor_bottom = rows[i].get_path_to(rows[i + 1] if i < n - 1 else close_btn)
	if n > 0:
		close_btn.focus_neighbor_top = close_btn.get_path_to(rows[n - 1])

func open():
	msg_label.text = ""
	_refresh()
	Sfx.hush_hover()
	visible = true
	close_btn.grab_focus()
	Sfx.play("shop_open")

func close():
	visible = false
	Sfx.play("shop_close")
	closed.emit()

func _buy(i: int):
	var before: int = level.wallet()
	msg_label.text = level.buy_grocer(indices[i])
	# coins went down = it was bought (even if the Pawang failed); otherwise it was refused
	Sfx.play("item_purchase" if level.wallet() < before else "no_money")
	_refresh()

func _refresh():
	coins_label.text = "Coins: %d" % level.wallet()
	for i in rows.size():
		var status: String = level.grocer_status(indices[i])
		rows[i].get_node("Price").text = status
		rows[i].modulate.a = 0.6 if status == "ACTIVE" else 1.0

func _unhandled_input(event):
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close()
		get_viewport().set_input_as_handled()
