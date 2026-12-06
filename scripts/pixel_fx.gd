extends CanvasLayer
# Makes the WHOLE game blocky: world, characters, weather and UI alike. It sits on top of
# everything and re-draws the screen as big square pixels (nearest sampling, no smoothing).
# Off by default now (the real pixel art replaces it). P cycles off -> 3 -> 4 -> 2.
# When real pixel-art sprites arrive, set Game.options["pixel"] to 0 or 1 and draw them
# at their own resolution instead.

const SIZES := [0, 3, 4, 2]   # block size in game pixels; 0 = off
const BASE := Vector2(1280, 720)

const SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float block = 4.0;
uniform float levels = 28.0;
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cell = floor(FRAGCOORD.xy / block);
	vec2 uv = (cell * block + vec2(block * 0.5)) / res;
	vec3 c = texture(screen_tex, uv).rgb;
	c = floor(c * levels + 0.5) / levels;
	COLOR = vec4(c, 1.0);
}
"""

var rect := ColorRect.new()
var mat := ShaderMaterial.new()

func _ready():
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shader := Shader.new()
	shader.code = SHADER
	mat.shader = shader
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.size_changed.connect(apply)
	apply()

func apply():
	var game_px := int(Game.options.get("pixel", SIZES[0]))
	rect.visible = game_px > 0
	if game_px <= 0:
		return
	var win := Vector2(get_tree().root.size)
	var fit := minf(win.x / BASE.x, win.y / BASE.y)
	mat.set_shader_parameter("block", maxf(1.0, game_px * fit))

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_P:
		var cur := int(Game.options.get("pixel", SIZES[0]))
		var i := SIZES.find(cur)
		Game.options["pixel"] = SIZES[(i + 1) % SIZES.size()]
		Game.save_options()
		apply()
