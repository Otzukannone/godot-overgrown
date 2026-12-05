extends Control
# Visual-novel style dialogue box. Call play(speaker, lines, theme_id) and wait for `finished`.
# speaker: {"name": "Old Farmer", "shirt": Color, "bearded": true}   lines: Array of String

signal finished

const UI := preload("res://scripts/ui_kit.gd")
const ICONS := preload("res://scripts/icons.gd")
const VISTA_FX := preload("res://scripts/vista_fx.gd")
const CHARS_PER_SEC := 48.0
const INK := Color("2b1a14")
const BLUE := Color("1fbcf0")
const AMBER := Color("f7b84a")

var lines: Array = []
var index := 0
var shown := 0.0
var t := 0.0
var name_label: Label
var text_label: Label
var portrait
var bust
var fx_back
var fx_front
var next_btn: Button

func _ready():
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.45, 0.2, 0.1, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# dark outer frame, then the picture
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UI.box(INK, INK, 0, 46, false))
	UI.place(frame, 68, 60, 1144, 610)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var picture := Control.new()
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(picture, 92, 84, 1096, 420)
	add_child(picture)
	fx_back = VISTA_FX.new()
	fx_back.layer = "back"
	UI.place(fx_back, 0, 0, 1096, 420)
	picture.add_child(fx_back)
	fx_front = VISTA_FX.new()
	fx_front.layer = "front"
	UI.place(fx_front, 0, 0, 1096, 420)
	picture.add_child(fx_front)
	bust = ICONS.new()
	bust.kind = "farmer"
	UI.place(bust, 560, 60, 400, 400)
	picture.add_child(bust)

	# the amber text box overlaps the bottom of the picture
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", UI.box(AMBER, INK, 7, 40, false))
	UI.place(box, 68, 480, 1144, 190)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	text_label = UI.label("", 38, INK)
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.place(text_label, 120, 545, 880, 110)
	add_child(text_label)

	var tag := Panel.new()
	tag.add_theme_stylebox_override("panel", UI.box(BLUE, INK, 7, 40, false))
	UI.place(tag, 80, 436, 330, 76)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)
	name_label = UI.label("", 32, INK)
	UI.place(name_label, 80, 436, 330, 76)
	add_child(name_label)

	var ring := Panel.new()
	ring.add_theme_stylebox_override("panel", UI.box(BLUE, INK, 9, 80, false))
	UI.place(ring, 1050, 420, 160, 160)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.clip_contents = true
	add_child(ring)
	portrait = ICONS.new()
	portrait.kind = "farmer"
	UI.place(portrait, 0, 12, 160, 160)
	ring.add_child(portrait)

	next_btn = Button.new()
	next_btn.focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "pressed"]:
		next_btn.add_theme_stylebox_override(k, UI.box(Color("f59e0b"), INK, 6, 32, false))
	UI.place(next_btn, 1100, 594, 64, 64)
	next_btn.pressed.connect(_advance)
	add_child(next_btn)
	var arrow = ICONS.new()
	arrow.kind = "play"
	UI.place(arrow, 0, 0, 64, 64)
	next_btn.add_child(arrow)

	var hint := UI.label("Enter / E / click = next     Esc = skip", 18, Color("7a4a1a"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.place(hint, 120, 636, 600, 26)
	add_child(hint)

func play(speaker: Dictionary, new_lines: Array, theme_id: String):
	lines = new_lines
	index = 0
	fx_back.theme_id = theme_id
	fx_front.theme_id = theme_id
	for who in [bust, portrait]:
		who.accent = speaker.get("shirt", Color("d97706"))
		who.bearded = bool(speaker.get("bearded", true))
		who.queue_redraw()
	name_label.text = str(speaker.get("name", ""))
	visible = true
	_show_line()

func _show_line():
	text_label.text = str(lines[index])
	text_label.visible_characters = 0
	shown = 0.0

func _total() -> int:
	return text_label.text.length()

func _advance():
	if shown < _total():
		shown = _total()
		text_label.visible_characters = -1
		return
	index += 1
	if index >= lines.size():
		_close()
	else:
		_show_line()

func _close():
	visible = false
	finished.emit()

func _process(delta):
	if not visible:
		return
	t += delta
	if shown < _total():
		shown += CHARS_PER_SEC * delta
		text_label.visible_characters = int(shown)
		next_btn.modulate.a = 0.4
	else:
		text_label.visible_characters = -1
		next_btn.modulate.a = 0.7 + 0.3 * sin(t * 6.0)

# clicks anywhere on the dialogue advance it
func _gui_input(event):
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()

func _unhandled_input(event):
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		_advance()
	else:
		return
	get_viewport().set_input_as_handled()
