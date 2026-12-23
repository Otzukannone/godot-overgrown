extends Control

const UI := preload("res://scripts/ui_kit.gd")
const SKY := preload("res://scripts/sky_bg.gd")
const INPUT_MODE := preload("res://scripts/input_mode.gd")
const ICONS := preload("res://scripts/icons.gd")
const MENU_SCENE := "res://scenes/main_menu.tscn"
const LEVEL_SCENE := "res://scenes/level_test.tscn"

# A line of hearsay under each level's name: a feel for the place and a hint about the weather,
# told the way a local would, never as a stat block.
const BLURBS := {
	"Overgrown Lands": "A quiet patch the old farmer swears by. He says it's sunny out there, though he wouldn't bet on the clouds staying away.",
	"Island": "Little gardens scattered across the island. A fisher told me it starts out grey, and the rain only turns up later. The gulls don't care.",
	"Dry Lands": "Cracked ground and a hard sun. I heard it hasn't rained there in ages, and the soil gets thirsty fast.",
	"Wild West": "The same dry country, with worse company. They say the crows out there aren't scared of anything, and neither is the sheriff.",
	"Frostbite Valley": "A grey sky over a frozen valley. Word is the snow comes down sooner than you'd like, so wrap up.",
	"Battleground": "Nobody farms here by choice. I heard the sky's already turning, and a storm is on its way. Keep your head down when the shells fall.",
}

var buttons: Array[Button] = []
var info_title: Label
var info_sub: Label
var toast: Label
var toast_time := 0.0
var panel: Control          # the "level info" card that opens when a level is picked
var panel_title: Label
var panel_rows: Array = []   # per star: {"row": Control, "coins": Label, "tag": Label}
var panel_play: Button
var panel_level := -1
var panel_from: Control      # the level circle to give focus back to

func _ready():
	var sky = SKY.new()
	sky.hills = true
	add_child(sky)

	var title := UI.label("SELECT LEVEL", 54, Color("facc15"), 10)
	UI.place(title, 340, 24, 600, 70)
	add_child(title)
	var coins := UI.label("Coins: %d" % Game.money, 28, Color.WHITE, 6)
	UI.place(coins, 440, 96, 400, 40)
	add_child(coins)

	var n := Game.LEVELS.size()
	var path := Control.new()
	path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(path)
	path.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	path.draw.connect(func():
		for i in range(1, n):
			path.draw_dashed_line(_pos(i - 1), _pos(i), Color(1, 1, 1, 0.85), 6.0, 14.0))

	for i in n:
		_make_level_button(i)
	for i in n:
		var b := buttons[i]
		b.focus_neighbor_left = b.get_path_to(buttons[(i + n - 1) % n])
		b.focus_neighbor_right = b.get_path_to(buttons[(i + 1) % n])
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")

	info_title = UI.label("", 36, Color.WHITE, 7)
	UI.place(info_title, 240, 600, 800, 50)
	add_child(info_title)
	info_sub = UI.label("", 22, Color("fef9c3"), 5)
	info_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.place(info_sub, 140, 648, 1000, 60)
	add_child(info_sub)

	# a small circle above level 1 replays the prologue
	var pro := Button.new()
	UI.place(pro, 60, 262, 68, 68)
	pro.pivot_offset = Vector2(34, 34)
	var pcol := Color("a86a2a")
	pro.add_theme_stylebox_override("normal", UI.round_box(pcol, Color.WHITE, 4, 34))
	for k in ["hover", "pressed", "focus"]:
		pro.add_theme_stylebox_override(k, UI.round_box(pcol.lightened(0.15), UI.CREAM, 6, 34, k != "focus"))
	pro.set_meta("sfx", "ui_click")
	pro.pressed.connect(_to_prologue)
	UI.grab_on_hover(pro)
	add_child(pro)
	var pico = ICONS.new()
	pico.kind = "prologue"
	UI.place(pico, 0, 0, 68, 68)
	pro.add_child(pico)
	var plabel := UI.label("INTRO", 18, Color.WHITE, 5)
	UI.place(plabel, 44, 332, 100, 24)
	add_child(plabel)
	buttons[0].focus_neighbor_top = buttons[0].get_path_to(pro)
	pro.focus_neighbor_bottom = pro.get_path_to(buttons[0])
	pro.focus_neighbor_left = NodePath(".")
	pro.focus_neighbor_right = NodePath(".")

	# Once the final level is cleared, the matching storybook icon replays the epilogue.
	if Game.final_level_cleared():
		var epilogue := Button.new()
		var ep_pos := _epilogue_pos()
		UI.place(epilogue, ep_pos.x - 34.0, ep_pos.y - 34.0, 68, 68)
		epilogue.pivot_offset = Vector2(34, 34)
		var ecol := Color("557b46")
		epilogue.add_theme_stylebox_override("normal", UI.round_box(ecol, Color.WHITE, 4, 34))
		for k in ["hover", "pressed", "focus"]:
			epilogue.add_theme_stylebox_override(k,
				UI.round_box(ecol.lightened(0.15), UI.CREAM, 6, 34, k != "focus"))
		epilogue.set_meta("sfx", "ui_click")
		epilogue.pressed.connect(_to_epilogue)
		UI.grab_on_hover(epilogue)
		add_child(epilogue)
		var eico = ICONS.new()
		eico.kind = "epilogue"
		UI.place(eico, 0, 0, 68, 68)
		epilogue.add_child(eico)
		var elabel := UI.label("EPILOGUE", 18, Color.WHITE, 5)
		UI.place(elabel, ep_pos.x - 62.0, ep_pos.y + 38.0, 124, 24)
		add_child(elabel)
		buttons[Game.LEVELS.size() - 1].focus_neighbor_bottom = buttons[Game.LEVELS.size() - 1].get_path_to(epilogue)
		epilogue.focus_neighbor_top = epilogue.get_path_to(buttons[Game.LEVELS.size() - 1])
		epilogue.focus_neighbor_bottom = NodePath(".")
		epilogue.focus_neighbor_left = NodePath(".")
		epilogue.focus_neighbor_right = NodePath(".")

	var menu_btn := UI.wood_button("MENU", 26)
	UI.place(menu_btn, 30, 30, 170, 60)
	menu_btn.pressed.connect(_to_menu)
	menu_btn.set_meta("sfx", "ui_back")
	add_child(menu_btn)
	var shop_btn := UI.wood_button("MERCHANT [B]", 22)
	UI.place(shop_btn, 1020, 30, 230, 60)
	shop_btn.pressed.connect(_to_merchant)
	add_child(shop_btn)

	toast = UI.label("", 26, Color.WHITE, 8)
	UI.place(toast, 240, 150, 800, 44)
	toast.visible = false
	add_child(toast)

	_build_panel()

	var start := Game.first_open_level()
	buttons[start].grab_focus.call_deferred()
	_select(start)
	var mode := INPUT_MODE.new()
	mode.default_focus = func():
		if panel.visible:
			panel_play.grab_focus()
		else:
			buttons[Game.first_open_level()].grab_focus()
	add_child(mode)

func _process(delta):
	if toast_time > 0.0:
		toast_time -= delta
		toast.modulate.a = clampf(toast_time / 0.5, 0.0, 1.0)
		if toast_time <= 0.0:
			toast.visible = false

# Level circles zig-zag along the dotted path, up to six per row.
func _pos(i: int) -> Vector2:
	var per_row := 6
	var step := 190.0 if Game.LEVELS.size() > 5 else 235.0
	var col := i % per_row
	var row := floori(float(i) / per_row)
	var p := Vector2(150.0 + col * step, 380.0 + row * 210.0 + (-50.0 if col % 2 == 1 else 50.0))
	# Follow the marked route: lift Level 2, drop Level 5 slightly, and lift Level 6.
	match i:
		1:
			p += Vector2(24.0, -38.0)
		4:
			p += Vector2(22.0, 50.0)
		5:
			p += Vector2(24.0, -50.0)
	return p

func _epilogue_pos() -> Vector2:
	# The ending book sits beneath the last level, matching the Intro badge's scale.
	return _pos(Game.LEVELS.size() - 1) + Vector2(-12.0, 184.0)

func _make_level_button(i: int):
	var p := _pos(i)
	var locked := not Game.unlocked(i)
	var st := int(Game.stars.get(str(i), 0))
	var col := Color("6b7280")
	if not locked:
		col = Color("f59e0b") if st > 0 else Color("3b82f6")
	var b := Button.new()
	UI.place(b, p.x - 56.0, p.y - 56.0, 112, 112)
	b.pivot_offset = Vector2(56, 56)
	b.add_theme_stylebox_override("normal", UI.round_box(col, Color.WHITE, 5, 56))
	b.add_theme_stylebox_override("hover", UI.round_box(col.lightened(0.15), UI.CREAM, 7, 56))
	b.add_theme_stylebox_override("pressed", UI.round_box(col.lightened(0.15), UI.CREAM, 7, 56))
	b.add_theme_stylebox_override("focus", UI.round_box(col.lightened(0.15), UI.CREAM, 7, 56, false))
	b.add_theme_font_size_override("font_size", 56)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.text = "" if locked else str(i + 1)
	b.pressed.connect(_pick.bind(i))
	b.set_meta("sfx", "")   # _pick() plays level_confirm, or the "locked" sound
	b.focus_entered.connect(_select.bind(i))
	UI.grab_on_hover(b)
	add_child(b)
	buttons.append(b)
	if locked:
		var lock = ICONS.new()
		lock.kind = "lock"
		UI.place(lock, 0, 0, 112, 112)
		b.add_child(lock)
	var star_row = ICONS.new()
	star_row.kind = "stars"
	star_row.count = st
	UI.place(star_row, p.x - 70.0, p.y + 62.0, 140, 36)
	add_child(star_row)

func _select(i: int):
	for k in buttons.size():
		var target := Vector2.ONE * (1.12 if k == i else 1.0)
		buttons[k].create_tween().tween_property(buttons[k], "scale", target, 0.08)
	var d: Dictionary = Game.LEVELS[i]
	info_title.text = "Level %d: %s" % [i + 1, d.get("name", "")]
	info_sub.text = str(BLURBS.get(str(d.get("name", "")), ""))

func _pick(i: int):
	if not Game.unlocked(i):
		Sfx.play("no_money")
		toast.text = "Locked - clear the previous level first"
		toast.visible = true
		toast.modulate.a = 1.0
		toast_time = 2.2
		return
	Sfx.play("ui_click")
	_open_panel(i)

func _play(i: int):
	Sfx.play("level_confirm")
	Game.current_level = i
	get_tree().change_scene_to_file(LEVEL_SCENE)

# ---------- level info panel ----------
# The fewest coins that earn `star` stars on a level (asks Game.stars_for, so the two never disagree).
func _coins_for_star(star: int, target: int) -> int:
	var c := target
	while Game.stars_for(c, target) < star and c < target * 4:
		c += 1
	return c

func _build_panel():
	panel = Control.new()
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(func(event: InputEvent):   # a click beside the card closes it
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if not Rect2(340, 110, 600, 500).has_point(event.position):
				Sfx.play("ui_back")
				_close_panel())
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := Control.new()
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(card, 340, 110, 600, 500)
	card.pivot_offset = Vector2(300, 250)
	panel.add_child(card)
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", UI.box(UI.BOARD, UI.BOARD_DARK, 5, 24))
	UI.place(board, 0, 0, 600, 500)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(board)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, Color(0, 0, 0, 0), 0, 14, false))
	UI.place(inner, 16, 16, 568, 468)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)

	panel_title = UI.label("", 48, Color("fff7c2"), 10, UI.BOARD_DARK)
	UI.place(panel_title, 20, 30, 560, 64)
	card.add_child(panel_title)
	var sub := UI.label("Coins needed for each star", 26, UI.INK)
	UI.place(sub, 20, 102, 560, 32)
	card.add_child(sub)

	for k in 3:
		var y := 150.0 + k * 68.0
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", UI.box(Color("c98b45"), UI.BOARD_DARK, 3, 8, false))
		UI.place(row, 50, y, 500, 58)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var stars = ICONS.new()
		stars.kind = "stars"
		stars.count = k + 1
		UI.place(stars, 58, y + 10, 130, 38)
		card.add_child(stars)
		var coins := UI.label("", 34, Color.WHITE, 6, UI.WOOD_DARK)
		coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UI.place(coins, 200, y, 190, 58)
		card.add_child(coins)
		var tag := UI.label("", 22, Color("b9f27a"), 5, UI.WOOD_DARK)
		UI.place(tag, 396, y, 150, 58)
		card.add_child(tag)
		panel_rows.append({"row": row, "coins": coins, "tag": tag})

	panel_play = UI.wood_button("PLAY", 44)
	UI.place(panel_play, 190, 366, 220, 80)
	panel_play.pressed.connect(func(): _play(panel_level))
	panel_play.set_meta("sfx", "")
	panel_play.focus_neighbor_left = NodePath(".")
	panel_play.focus_neighbor_right = NodePath(".")
	panel_play.focus_neighbor_top = NodePath(".")
	panel_play.focus_neighbor_bottom = NodePath(".")
	card.add_child(panel_play)

func _open_panel(i: int):
	panel_level = i
	panel_from = buttons[i]
	_select(i)
	var d: Dictionary = Game.LEVELS[i]
	var best := int(Game.stars.get(str(i), 0))
	panel_title.text = "Level %d: %s" % [i + 1, d.get("name", "")]
	for k in 3:
		var r: Dictionary = panel_rows[k]
		r["coins"].text = "%d coins" % _coins_for_star(k + 1, int(d.target))
		r["tag"].text = "EARNED" if best >= k + 1 else ""
	panel.visible = true
	# the level circles must not take arrow keys or Enter while the card is open
	for b in buttons:
		b.focus_mode = Control.FOCUS_NONE
	var card: Control = panel.get_node("Card")
	card.scale = Vector2(0.9, 0.9)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.15)
	tw.tween_property(card, "modulate:a", 1.0, 0.15)
	panel_play.grab_focus.call_deferred()

func _close_panel():
	panel.visible = false
	for b in buttons:
		b.focus_mode = Control.FOCUS_ALL
	if panel_from != null:
		panel_from.grab_focus()
	panel_level = -1

func _to_merchant():
	get_tree().change_scene_to_file("res://scenes/merchant.tscn")

func _to_prologue():
	Game.story_kind = "prologue"
	Game.after_prologue = "res://scenes/level_select.tscn"
	get_tree().change_scene_to_file(Game.PROLOGUE_SCENE)

func _to_epilogue():
	Game.story_kind = "epilogue"
	Game.after_prologue = "res://scenes/level_select.tscn"
	get_tree().change_scene_to_file(Game.PROLOGUE_SCENE)

func _to_menu():
	get_tree().change_scene_to_file(MENU_SCENE)

func _unhandled_input(event):
	if panel != null and panel.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			Sfx.play("ui_back")
			_close_panel()
		return
	if event.is_action_pressed("ui_cancel"):
		Sfx.play("ui_back")
		_to_menu()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_B:
		Sfx.play("ui_click")
		_to_merchant()
