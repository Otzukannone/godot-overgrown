extends Control

const UI := preload("res://scripts/ui_kit.gd")
const SKY := preload("res://scripts/sky_bg.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")
const BACK_SCENE := "res://scenes/level_select.tscn"

var rows: Array[Button] = []
var coins_label: Label
var msg_label: Label
var back_btn: Button
var msg_time := 0.0

func _ready():
	var sky = SKY.new()
	add_child(sky)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.08, 0.16, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UI.label("MERCHANT", 54, Color("facc15"), 10)
	UI.place(title, 340, 14, 600, 72)
	add_child(title)
	coins_label = UI.label("", 30, Color.WHITE, 6)
	UI.place(coins_label, 440, 88, 400, 40)
	add_child(coins_label)

	for i in Game.SHOP.size():
		var b := UI.shop_row(str(Game.SHOP[i].name), "", Rect2(250, 140 + i * 64, 780, 56))
		b.pressed.connect(_buy.bind(i))
		add_child(b)
		rows.append(b)
	msg_label = UI.label("", 28, Color.WHITE, 6)
	UI.place(msg_label, 240, 596, 800, 40)
	add_child(msg_label)
	back_btn = UI.wood_button("BACK", 30)
	UI.place(back_btn, 540, 644, 200, 58)
	back_btn.pressed.connect(_back)
	add_child(back_btn)

	var n := rows.size()
	for i in n:
		rows[i].focus_neighbor_left = NodePath(".")
		rows[i].focus_neighbor_right = NodePath(".")
		rows[i].focus_neighbor_top = rows[i].get_path_to(rows[i - 1] if i > 0 else back_btn)
		rows[i].focus_neighbor_bottom = rows[i].get_path_to(rows[i + 1] if i < n - 1 else back_btn)
	back_btn.focus_neighbor_top = back_btn.get_path_to(rows[n - 1])
	back_btn.focus_neighbor_bottom = back_btn.get_path_to(rows[0])
	back_btn.focus_neighbor_left = NodePath(".")
	back_btn.focus_neighbor_right = NodePath(".")
	_refresh()
	rows[0].grab_focus.call_deferred()
	var mode := INPUT_MODE.new()
	mode.default_focus = func(): rows[0].grab_focus()
	add_child(mode)

func _process(delta):
	if msg_time > 0.0:
		msg_time -= delta
		msg_label.modulate.a = clampf(msg_time / 0.5, 0.0, 1.0)

func _buy(i: int):
	msg_label.text = Game.buy_shop(i)
	msg_label.modulate.a = 1.0
	msg_time = 2.5
	_refresh()

func _refresh():
	coins_label.text = "Coins: %d" % Game.money
	for i in rows.size():
		var item: Dictionary = Game.SHOP[i]
		var owned := Game.shop_owned(item)
		var maxed := owned >= int(item.limit)
		var is_level: bool = item.get("kind", "") == "level"
		var b := rows[i]
		b.text = str(item.name)
		if not is_level and int(item.limit) > 1:
			b.text += "   [%d/%d]" % [owned, int(item.limit)]
		var price: Label = b.get_node("Price")
		if maxed:
			price.text = "READY" if is_level else "SOLD OUT"
		else:
			price.text = "%d coins" % Game.shop_cost(item)
		b.modulate.a = 0.6 if maxed else 1.0

func _back():
	get_tree().change_scene_to_file(BACK_SCENE)

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		_back()
