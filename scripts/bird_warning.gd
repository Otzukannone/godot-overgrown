extends Control
# A blinking red "!" on the edge of the screen, pointing at each bird that is still flying in
# from off-screen. It vanishes when the bird comes into view (the bird has its own "!" once it
# lands and starts eating). Added to the HUD by level.gd on levels with gulls or crows.

const PX := 3.0
const RED := Color("e23b2e")
const OUTLINE := Color("1f130b")
const MARGIN_X := 44.0
const MARGIN_TOP := 130.0     # keeps the marker clear of the HUD bar
const MARGIN_BOTTOM := 44.0

var level
var t := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta):
	t += delta
	queue_redraw()

func _draw():
	if not is_instance_valid(level) or not level.running:
		return
	if int(t * 5.0) % 2 != 0:   # blink
		return
	var view := get_viewport_rect()
	var to_screen := get_viewport().get_canvas_transform()
	for bird in get_tree().get_nodes_in_group("hostile"):
		if not bird.has_method("is_incoming") or not bird.is_incoming():
			continue
		var p: Vector2 = to_screen * bird.global_position
		if view.grow(-8.0).has_point(p):
			continue   # already on screen, you can see it
		var spot := Vector2(
			clampf(p.x, MARGIN_X, view.size.x - MARGIN_X),
			clampf(p.y, MARGIN_TOP, view.size.y - MARGIN_BOTTOM))
		_exclaim(spot)

# a pixel "!" centred on `c`: a bar and a dot, with a dark outline
func _exclaim(c: Vector2):
	var o := Vector2(roundf(c.x / PX) * PX - PX, roundf(c.y / PX) * PX - PX * 4.0)
	var bar := Rect2(o, Vector2(PX * 2.0, PX * 5.0))
	var dot := Rect2(o + Vector2(0, PX * 6.0), Vector2(PX * 2.0, PX * 2.0))
	draw_rect(bar.grow(PX), OUTLINE)
	draw_rect(dot.grow(PX), OUTLINE)
	draw_rect(bar, RED)
	draw_rect(dot, RED)
