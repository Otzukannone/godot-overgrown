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
var option_buttons := {}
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
		target = option_buttons["fullscreen"]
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
# One wooden row per entry in Game.OPTION_DEFS. Enter / click steps the setting forward,
# Left / Right step it back / forward.
func _build_options():
	var root: Control = screens["options"]
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.08, 0.16, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UI.label("OPTIONS", 56, Color("facc15"), 10)
	UI.place(title, 290, 28, 700, 80)
	root.add_child(title)
	var hint := UI.label("Enter / click to change     Left / Right to adjust", 20, Color.WHITE, 4)
	UI.place(hint, 290, 108, 700, 30)
	root.add_child(hint)
	var ordered: Array[Button] = []
	for i in Game.OPTION_DEFS.size():
		var def: Dictionary = Game.OPTION_DEFS[i]
		var b := UI.wood_button("", 32)
		UI.place(b, 380, 150 + i * 78, 520, 64)
		b.pressed.connect(_change_option.bind(def.key, 1))
		b.gui_input.connect(_option_gui_input.bind(def.key))
		root.add_child(b)
		option_buttons[def.key] = b
		ordered.append(b)
	option_back = UI.wood_button("BACK", 30)
	UI.place(option_back, 540, 636, 200, 64)
	option_back.pressed.connect(show_screen.bind("menu"))
	root.add_child(option_back)
	ordered.append(option_back)
	for i in ordered.size():
		var b := ordered[i]
		b.focus_neighbor_top = b.get_path_to(ordered[(i + ordered.size() - 1) % ordered.size()])
		b.focus_neighbor_bottom = b.get_path_to(ordered[(i + 1) % ordered.size()])
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")

func _refresh_options():
	for def in Game.OPTION_DEFS:
		var b: Button = option_buttons[def.key]
		b.text = Game.option_text(def)

func _change_option(key: String, dir: int):
	Game.cycle_option(key, dir)
	_refresh_options()

# Left / Right on a focused row adjusts it (this runs before the focus navigation).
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
