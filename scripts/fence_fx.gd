extends Control
# The fence along the back of the main plow: a hand-placed pixel-art segment per theme
# (see pixel_art.gd), repeated along the field. theme_id: green, island, desert, winter, battle

const PIXEL_ART := preload("res://scripts/pixel_art.gd")

var theme_id := "green"

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw():
	var tex: Texture2D = PIXEL_ART.fence(theme_id)
	var s := PIXEL_ART.PX_BIG
	var w := tex.get_width() * s
	var h := tex.get_height() * s
	var x := 0.0
	while x < size.x:
		draw_texture_rect(tex, Rect2(x, size.y - h, w, h), false)
		x += w
