extends Control
# Bottom-left rifle indicator: the rifle, an F key, and a bar that fills while it reloads.

const PIXEL_ART := preload("res://scripts/pixel_art.gd")

var player

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(236, 72)
	position = Vector2(24, 628)

func _process(_delta):
	queue_redraw()

func _draw():
	var ink := Color("2b1a14")
	var gold := Color("f7b84a")
	draw_rect(Rect2(0, 0, size.x, size.y), ink)
	draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), Color("4a3322"))
	draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), gold, false, 3.0)
	var tex: Texture2D = PIXEL_ART.revolver() if player and player.weapon == "revolver" \
		else PIXEL_ART.rifle()
	draw_texture_rect(tex, Rect2(14, 38 - tex.get_height() * 2, tex.get_width() * 4, tex.get_height() * 4), false)
	draw_rect(Rect2(172, 14, 44, 44), ink)       # the F key cap
	draw_rect(Rect2(175, 17, 38, 38), gold)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(185, 47), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	var left: float = float(player.reload_left) if player else 0.0
	if left > 0.0:
		var f: float = 1.0 - left / float(player.RIFLE_RELOAD)
		draw_rect(Rect2(14, 54, 140, 8), ink)
		draw_rect(Rect2(14, 54, 140.0 * f, 8), Color("ff9a2a"))
		draw_string(font, Vector2(90, 20), "%.0fs" % ceilf(left), HORIZONTAL_ALIGNMENT_LEFT,
			-1, 18, gold)
	else:
		draw_rect(Rect2(14, 54, 140, 8), Color("5fbf4a"))
		draw_string(font, Vector2(90, 20), "READY", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color("9be37a"))
