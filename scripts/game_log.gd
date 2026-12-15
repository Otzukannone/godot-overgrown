extends CanvasLayer
# Autoload "GameLog": the in-game console.
#
#   ~  (or F3)   show / hide the console
#   F4           filter: everything  <->  sounds only
#
# It keeps logging while hidden, so open it any time to see what just happened.
# Anything can write to it:   GameLog.add("FARM", "planted tomato")
# Every sound played through Sfx is logged automatically (category SFX).

const MAX_ENTRIES := 400
const VISIBLE_LINES := 16
const COLLAPSE_WITHIN := 1.5     # same line again within this many seconds: "x3" instead of a new line
const COLORS := {
	"SFX": "5fd7ff", "AMB": "5fd7ff", "GAME": "ffffff", "FARM": "7ddc5a", "SHOP": "ffd86a",
	"WEATHER": "8fa8ff", "BIRD": "ff9a4a", "BOMB": "ff6a3a", "MSG": "d6d6d6", "SCENE": "c58aff",
}

var entries: Array = []     # each: {"t": seconds, "cat": String, "text": String, "key": String, "n": int}
var sfx_only := false
var panel: Panel
var header: Label
var body: RichTextLabel
var _last_scene: Node
var _dirty := true

func _ready():
	layer = 110                       # above the pixel filter (100)
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = Panel.new()
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE   # never blocks clicks
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.07, 0.82)
	style.border_color = Color(0.37, 0.84, 1.0, 0.9)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(10, 10)
	panel.size = Vector2(660, 372)
	add_child(panel)
	header = Label.new()
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color("5fd7ff"))
	header.position = Vector2(10, 6)
	header.size = Vector2(640, 24)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(header)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.scroll_active = false
	body.fit_content = false
	body.add_theme_font_size_override("normal_font_size", 16)
	body.add_theme_font_size_override("bold_font_size", 16)
	body.position = Vector2(10, 34)
	body.size = Vector2(640, 330)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(body)
	Sfx.played.connect(_on_sfx)
	Sfx.ambience_changed.connect(_on_ambience)
	add("GAME", "console ready  (~ or F3 = hide, F4 = sounds only)")

# ---------- writing ----------
func add(cat: String, text: String, key := "") -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if key != "" and not entries.is_empty():
		var last: Dictionary = entries[-1]
		if last.key == key and now - float(last.t) < COLLAPSE_WITHIN:
			last.n += 1
			last.t = now
			_dirty = true
			print("[%s] %s" % [cat, text])
			return
	entries.append({"t": now, "cat": cat, "text": text, "key": key, "n": 1})
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()
	_dirty = true
	print("[%s] %s" % [cat, text])    # also in the editor's Output panel

func _on_sfx(id: String, file: String) -> void:
	add("SFX", "%s  (%s)" % [id, file.get_file()], "sfx:" + id)

func _on_ambience(theme_id: String) -> void:
	add("AMB", "ambience: " + (theme_id if theme_id != "" else "fade out"))

# ---------- showing ----------
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F3 or event.keycode == KEY_QUOTELEFT \
			or event.keycode == KEY_ASCIITILDE or event.physical_keycode == KEY_QUOTELEFT:
		panel.visible = not panel.visible
		_dirty = true
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F4 and panel.visible:
		sfx_only = not sfx_only
		_dirty = true
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != null and scene != _last_scene:
		_last_scene = scene
		add("SCENE", scene.scene_file_path.get_file())
	if _dirty and panel.visible:
		_dirty = false
		_render()

func _render() -> void:
	header.text = "CONSOLE   [~ / F3] hide   [F4] filter: %s" % ("SOUNDS ONLY" if sfx_only else "ALL")
	var shown: Array = []
	for i in range(entries.size() - 1, -1, -1):
		var e: Dictionary = entries[i]
		if sfx_only and e.cat != "SFX" and e.cat != "AMB":
			continue
		shown.push_front(e)
		if shown.size() >= VISIBLE_LINES:
			break
	var text := ""
	for e in shown:
		var color: String = COLORS.get(e.cat, "ffffff")
		var times := "  x%d" % int(e.n) if int(e.n) > 1 else ""
		text += "[color=#7a8294]%6.1f[/color] [color=#%s]%-7s[/color] %s%s\n" % [
			float(e.t), color, str(e.cat), _escape(str(e.text)), times]
	body.text = text

# "[" in a message must not be read as a bbcode tag
func _escape(s: String) -> String:
	return s.replace("[", "[lb]")
