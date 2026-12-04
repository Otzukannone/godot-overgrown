extends Control
# Screen-space weather: rain, storm and dust, plus floating embers on the battleground.
# level.gd sets `mode` (clear, dry, rain, storm) and `ambient` ("" or "embers").

const MAX_DROPS := 240
const MAX_MOTES := 40

var mode := "clear"
var ambient := ""
var drops: Array[Vector4] = []   # x, y, speed, length
var motes: Array[Vector4] = []   # x, y, speed, size

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in MAX_DROPS:
		drops.append(Vector4(randf() * 1400.0, randf() * 720.0,
			700.0 + randf() * 400.0, 14.0 + randf() * 14.0))
	for i in MAX_MOTES:
		motes.append(Vector4(randf() * 1280.0, randf() * 720.0,
			20.0 + randf() * 50.0, 2.0 + randf() * 3.0))

func _process(delta):
	var h := size.y
	var w := size.x
	if mode == "rain" or mode == "storm":
		var wind := 160.0 if mode == "storm" else 70.0
		for i in _drop_count():
			var d := drops[i]
			d.y += d.z * delta
			d.x -= wind * delta
			if d.y > h or d.x < -20.0:
				d.y = -20.0
				d.x = randf() * (w + 200.0)
			drops[i] = d
	if mode == "dry" or ambient == "embers":
		for i in MAX_MOTES:
			var m := motes[i]
			if ambient == "embers":
				m.y -= m.z * delta
				m.x += m.z * 0.5 * delta
				if m.y < -10.0:
					m.y = h + 10.0
					m.x = randf() * w
			else:
				m.x += m.z * delta
				m.y += sin(m.x * 0.02 + i) * 8.0 * delta
				if m.x > w + 10.0:
					m.x = -10.0
					m.y = randf() * h
			motes[i] = m
	queue_redraw()

func _drop_count() -> int:
	return MAX_DROPS if mode == "storm" else 140

func _draw():
	if mode == "rain" or mode == "storm":
		var slant := 0.35 if mode == "storm" else 0.18
		for i in _drop_count():
			var d := drops[i]
			draw_line(Vector2(d.x, d.y), Vector2(d.x - d.w * slant, d.y + d.w),
				Color(0.75, 0.85, 1.0, 0.5), 2.0)
	if ambient == "embers":
		for m in motes:
			draw_rect(Rect2(m.x, m.y, m.w, m.w), Color(1, 0.55, 0.15, 0.5 + 0.4 * sin(m.x * 0.1)))
	elif mode == "dry":
		for m in motes:
			draw_rect(Rect2(m.x, m.y, m.w, 1.5), Color(0.95, 0.8, 0.5, 0.35))
