extends Control
# Animated sky: gradient, twinkling stars, drifting clouds, optional green hills.

const CLOUDS := [
	[40.0, 150.0, 1.3, 9.0], [380.0, 400.0, 1.7, 6.0], [760.0, 110.0, 1.1, 12.0],
	[150.0, 520.0, 1.4, 8.0], [1000.0, 380.0, 1.2, 10.0],
]

var hills := false
var t := 0.0

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta):
	t += delta
	queue_redraw()

func _draw():
	var w := size.x
	var h := size.y
	var top := Color("1f6fd6")
	var bottom := Color("a8dcff")
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([top, top, bottom, bottom]))
	for i in 28:
		var a := 0.4 + 0.5 * absf(sin(t * 2.0 + i))
		draw_rect(Rect2(fmod(i * 137.0 * 1.6, w), fmod(i * 53.0 * 1.6, 260.0), 4, 4),
			Color(1, 1, 1, a))
	for c in CLOUDS:
		var x := fposmod(float(c[0]) + t * float(c[3]), w + 450.0) - 225.0
		_cloud(Vector2(x, float(c[1])), float(c[2]))
	if hills:
		_hill(Vector2(220.0, h + 50.0), 620.0, 200.0, Color("4ade80"))
		_hill(Vector2(1000.0, h + 70.0), 600.0, 200.0, Color("22c55e"))

func _cloud(p: Vector2, s: float):
	for d in [[0.0, 0.0, 40.0], [38.0, -14.0, 34.0], [76.0, 0.0, 38.0], [34.0, 10.0, 36.0]]:
		draw_circle(p + Vector2(d[0], d[1]) * s, d[2] * s, Color(1, 1, 1))

func _hill(c: Vector2, rx: float, ry: float, color: Color):
	var pts := PackedVector2Array()
	for k in 64:
		var a := TAU * k / 64.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
