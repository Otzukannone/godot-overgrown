extends Control
# Dialogue over the live game: the camera pans up to the sky (level.gd does that), and this
# shows the speaker, a name tag and a text box. Call play() and wait for `finished`.
# speaker: {"name": "Old Farmer", "shirt": Color, "bearded": true}   lines: Array of String

signal finished

const UI := preload("res://scripts/ui_kit.gd")
const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const ICONS := preload("res://scripts/icons.gd")
const CHARS_PER_SEC := 48.0
const INK := Color("2b1a14")
const BLUE := Color("1fbcf0")
const AMBER := Color("f7b84a")

var lines: Array = []
var index := 0
var shown := 0.0
var t := 0.0
var holder: Control
var name_label: Label
var text_label: RichTextLabel   # BBCode on: [color] highlights (the suggested objective)
var portrait
var bust
var next_btn: Button
var item_card: Panel
var item_tex: TextureRect
var item_name: Label
var item_hint: Label
var ring: Panel
var tag: Panel
var cancelled := false   # closed with Esc (the prologue then skips the rest)

func _ready():
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# the speaker stands in the sky; the text box covers the bottom of the figure
	bust = ICONS.new()
	bust.kind = "farmer"
	_pixel_figure(holder, bust, Rect2(600, 80, 440, 440), 8)

	var box := Panel.new()
	box.add_theme_stylebox_override("panel", UI.box(AMBER, INK, 7, 40, true))
	UI.place(box, 68, 500, 1144, 190)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.scroll_active = false
	text_label.fit_content = false
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("normal_font_size", 38)
	text_label.add_theme_color_override("default_color", INK)
	UI.place(text_label, 120, 565, 880, 110)
	holder.add_child(text_label)

	tag = Panel.new()
	tag.add_theme_stylebox_override("panel", UI.box(BLUE, INK, 7, 40, true))
	UI.place(tag, 80, 456, 330, 76)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tag)
	name_label = UI.label("", 32, INK)
	UI.place(name_label, 80, 456, 330, 76)
	holder.add_child(name_label)

	ring = Panel.new()
	ring.add_theme_stylebox_override("panel", UI.box(BLUE, INK, 9, 80, true))
	UI.place(ring, 1050, 440, 160, 160)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.clip_contents = true
	holder.add_child(ring)
	portrait = ICONS.new()
	portrait.kind = "farmer"
	_pixel_figure(ring, portrait, Rect2(0, 12, 160, 160), 4)

	# a card for an item handed over in a cutscene (the rifle)
	item_card = Panel.new()
	item_card.add_theme_stylebox_override("panel", UI.box(AMBER, INK, 7, 28, true))
	UI.place(item_card, 150, 100, 380, 280)
	item_card.pivot_offset = Vector2(190, 140)
	item_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_card.visible = false
	holder.add_child(item_card)
	item_name = UI.label("", 34, INK)
	item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.place(item_name, 0, 14, 380, 44)
	item_card.add_child(item_name)
	item_tex = TextureRect.new()
	item_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_tex.stretch_mode = TextureRect.STRETCH_SCALE
	item_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(item_tex, 46, 66, 288, 112)
	item_card.add_child(item_tex)
	item_hint = UI.label("", 22, INK)
	item_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.place(item_hint, 0, 196, 380, 70)
	item_card.add_child(item_hint)

	next_btn = Button.new()
	next_btn.focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "pressed"]:
		next_btn.add_theme_stylebox_override(k, UI.box(Color("f59e0b"), INK, 6, 32, false))
	UI.place(next_btn, 1100, 614, 64, 64)
	next_btn.pressed.connect(_advance)
	next_btn.set_meta("sfx", "")   # _advance() plays the click
	holder.add_child(next_btn)
	var arrow = ICONS.new()
	arrow.kind = "play"
	UI.place(arrow, 0, 0, 64, 64)
	next_btn.add_child(arrow)


# Draws the speaker at a low resolution and stretches it with nearest filtering, so the
# familiar figure keeps its shape but is built from big square pixels (`px` screen pixels
# per art pixel).
func _pixel_figure(parent: Control, icon: Control, area: Rect2, px: int):
	var view := SubViewport.new()
	view.size = Vector2i(int(area.size.x / px), int(area.size.y / px))
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE   # not ALWAYS: it would redraw every frame even while the dialogue is hidden
	icon.size = area.size
	icon.scale = Vector2.ONE / float(px)
	view.add_child(icon)
	var shown_rect := TextureRect.new()
	shown_rect.texture = view.get_texture()
	shown_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown_rect.stretch_mode = TextureRect.STRETCH_SCALE
	shown_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(shown_rect, area.position.x, area.position.y, area.size.x, area.size.y)
	shown_rect.add_child(view)
	parent.add_child(shown_rect)

# Narration for the prologue/epilogue: just the text panel, no speaker, name tag or portrait.
func play_narration(new_lines: Array):
	_set_speaker_visible(false)
	_begin(new_lines)

func _set_speaker_visible(on: bool):
	bust.get_parent().get_parent().visible = on   # bust -> SubViewport -> the TextureRect
	ring.visible = on
	tag.visible = on
	name_label.visible = on

func play(speaker: Dictionary, new_lines: Array, _theme_id := "", item := ""):
	_set_speaker_visible(true)
	lines = new_lines
	index = 0
	for who in [bust, portrait]:
		who.theme_id = str(Game.LEVELS[Game.current_level].get("theme", "green"))
		who.accent = speaker.get("shirt", Color("d97706"))
		who.bearded = bool(speaker.get("bearded", true))
		who.queue_redraw()
	name_label.text = str(speaker.get("name", ""))
	item_card.visible = item == "rifle" or item == "revolver"
	if item_card.visible:
		item_name.text = "BLANK REVOLVER" if item == "revolver" else "BLANK RIFLE"
		item_tex.texture = PIXEL_ART.revolver() if item == "revolver" else PIXEL_ART.rifle()
		item_hint.text = "Press F to fire\nReloads in 5 seconds"
		item_card.scale = Vector2(0.2, 0.2)
		create_tween().tween_property(item_card, "scale", Vector2.ONE, 0.45) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_begin(new_lines)

func _begin(new_lines: Array):
	lines = new_lines
	index = 0
	cancelled = false
	visible = true
	holder.modulate.a = 0.0
	holder.position.y = 40.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(holder, "modulate:a", 1.0, 0.25)
	tw.tween_property(holder, "position:y", 0.0, 0.25)
	_show_line()

func _show_line():
	text_label.text = str(lines[index])
	text_label.visible_characters = 0
	shown = 0.0

func _total() -> int:
	return text_label.get_parsed_text().length()

func _advance():
	Sfx.play("ui_click")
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
	item_card.visible = false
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
		cancelled = true
		_close()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		_advance()
	else:
		return
	get_viewport().set_input_as_handled()
