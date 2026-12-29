extends Control
# Top-of-screen HUD in the wooden style of the reference: stopwatch + timer, coin + coins,
# four seed slots on the right, a bag plaque on the left and the weather under the seeds.

const UI := preload("res://scripts/ui_kit.gd")
const ICONS := preload("res://scripts/icons.gd")
const WOOD := Color("3b2616")
const EDGE := Color("1f130b")
const CREAM := Color("fff7c2")
const SEEDS := ["tomato", "corn", "melon"]
const COIN_BAR := preload("res://scripts/coin_bar.gd")

var time_label: Label
var coin_label: Label
var coin_bar: Control
var bag_label: Label
var weather_label: Label
var objective_plaque: Panel
var objective_label: Label
var bucket_plaque: Panel
var bucket_label: Label
var slots: Array[Panel] = []
var packets: Array = []
var locks: Array = []
var selected := "tomato"

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# timer
	_plaque(466, 16, 178, 48)
	time_label = UI.label("0:00", 32, Color.WHITE, 5, EDGE)
	UI.place(time_label, 504, 16, 140, 48)
	add_child(time_label)
	_icon("stopwatch", 421, 6, 64, 64)
	# coins
	_plaque(664, 16, 210, 48)
	coin_label = UI.label("0", 26, Color("fde68a"), 5, EDGE)
	UI.place(coin_label, 752, 17, 118, 30)
	add_child(coin_label)
	# the stars (the coin goal) and the progress bar live inside this plaque
	coin_bar = COIN_BAR.new()
	UI.place(coin_bar, 660, 8, 214, 56)
	coin_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coin_bar)
	# bag
	_plaque(16, 14, 210, 48)
	bag_label = UI.label("Bag 0/4", 28, Color.WHITE, 5, EDGE)
	UI.place(bag_label, 16, 14, 210, 48)
	add_child(bag_label)
	# the suggested objective (only when the level has one)
	objective_plaque = Panel.new()
	objective_plaque.add_theme_stylebox_override("panel", UI.box(WOOD, Color("a7791f"), 5, 10))
	UI.place(objective_plaque, 16, 68, 520, 46)
	objective_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_plaque.visible = false
	add_child(objective_plaque)
	objective_label = UI.label("", 20, Color.WHITE, 5, EDGE)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	objective_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.clip_text = false
	UI.place(objective_label, 28, 68, 496, 46)
	objective_label.visible = false
	add_child(objective_label)
	# bucket (only on the watering levels)
	bucket_plaque = Panel.new()
	bucket_plaque.add_theme_stylebox_override("panel", UI.box(WOOD, EDGE, 5, 10))
	UI.place(bucket_plaque, 16, 68, 260, 40)
	bucket_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bucket_plaque.visible = false
	add_child(bucket_plaque)
	bucket_label = UI.label("", 22, Color.WHITE, 5, EDGE)
	UI.place(bucket_label, 16, 68, 260, 40)
	bucket_label.visible = false
	add_child(bucket_label)
	# seed slots
	for i in 4:
		var slot := Panel.new()
		UI.place(slot, 1000 + i * 68, 10, 60, 60)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(slot)
		slots.append(slot)
		if i < SEEDS.size():
			var packet = ICONS.new()
			packet.kind = "seed"
			packet.accent = Game.CROPS[SEEDS[i]].color
			UI.place(packet, 0, 0, 60, 60)
			slot.add_child(packet)
			packets.append(packet)
			var key := UI.label(str(i + 1), 16, CREAM, 4, EDGE)
			UI.place(key, 4, 2, 16, 18)
			slot.add_child(key)
			var lock = ICONS.new()
			lock.kind = "lock"
			UI.place(lock, 0, 6, 60, 60)
			slot.add_child(lock)
			locks.append(lock)
	# weather
	_plaque(1000, 76, 264, 36)
	weather_label = UI.label("", 22, Color.WHITE, 4, EDGE)
	UI.place(weather_label, 1000, 76, 264, 36)
	add_child(weather_label)
	_paint_slots()

func _plaque(x: float, y: float, w: float, h: float):
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.box(WOOD, EDGE, 5, 10))
	UI.place(p, x, y, w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)

func _icon(kind: String, x: float, y: float, w: float, h: float):
	var ic = ICONS.new()
	ic.kind = kind
	UI.place(ic, x, y, w, h)
	add_child(ic)

func _paint_slots():
	for i in slots.size():
		var on: bool = i < SEEDS.size() and SEEDS[i] == selected
		var edge := CREAM if on else EDGE
		var fill := Color("5a3d22") if on else WOOD
		slots[i].add_theme_stylebox_override("panel", UI.box(fill, edge, 5, 8, on))
	for i in packets.size():
		var id: String = SEEDS[i]
		var open: bool = id == "tomato" or int(Game.upgrades.get(id, 0)) > 0
		packets[i].modulate.a = 1.0 if open else 0.3
		locks[i].visible = not open

# ---------- called by level.gd ----------
func set_time(seconds: float):
	var s := int(ceil(maxf(0.0, seconds)))
	time_label.text = "%d:%02d" % [s / 60, s % 60]
	time_label.add_theme_color_override("font_color",
		Color("ff6b5a") if s <= 10 else Color.WHITE)

func set_coins(coins: int, target: int):
	coin_label.text = "%d" % coins
	coin_bar.set_progress(coins, target)

func set_bag(count: int, capacity: int):
	bag_label.text = "Bag %d/%d" % [count, capacity]

func set_bucket(enabled: bool, splashes: int, capacity: int):
	bucket_plaque.visible = enabled
	bucket_label.visible = enabled
	if not enabled:
		return
	bucket_label.text = ("Bucket %d/%d  Q: splash" % [splashes, capacity]) if splashes > 0 \
		else "Bucket empty  E: well"
	bucket_label.add_theme_color_override("font_color",
		Color("9fd8ff") if splashes > 0 else Color("d6d6d6"))

func set_weather(text: String):
	weather_label.text = text

# Keep the objective plaque readable when the game window is resized.
func _notification(what: int):
	if what == NOTIFICATION_RESIZED:
		_layout_objective()

func _layout_objective():
	if objective_plaque == null or objective_label == null:
		return
	var viewport_width := get_viewport_rect().size.x
	# Give the two-crop objective room to display its full progress on different
	# window sizes. Never center-clip the string down to a trailing fragment like "0/8".
	var panel_width := minf(560.0, maxf(220.0, viewport_width - 32.0))
	var label_width := maxf(180.0, panel_width - 24.0)
	var font_size := 20
	if panel_width < 420.0:
		font_size = 17
	elif objective_label.text.length() > 30:
		font_size = 18
	var y := 112.0 if bucket_plaque != null and bucket_plaque.visible else 68.0
	var panel_height := 46.0
	UI.place(objective_plaque, 16.0, y, panel_width, panel_height)
	UI.place(objective_label, 28.0, y, label_width, panel_height)
	objective_label.add_theme_font_size_override("font_size", font_size)

# The suggested objective, e.g. "Tomatoes 3/8  Corn 2/6". Hidden when there is none.
func set_objective(text: String, done: bool):
	if objective_plaque == null:
		return
	objective_plaque.visible = text != ""
	objective_label.visible = text != ""
	objective_label.text = text
	objective_label.add_theme_color_override("font_color", Color("b9f27a") if done else Color.WHITE)
	_layout_objective()

func set_seed(id: String):
	if id != selected:
		selected = id
		_paint_slots()
