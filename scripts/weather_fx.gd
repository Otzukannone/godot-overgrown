extends Control
# Screen-space weather. level.gd sets `mode`:
# clear, sunny, cloudy, light_rain, rain, storm, dry, snow
# `ambient` is "" or "embers" (floating sparks on the battleground).

const MAX_DROPS := 240
const MAX_MOTES := 40
const MAX_FLAKES := 140
const RAIN_COUNT := {"light_rain": 70, "rain": 140, "storm": 240}
const RAIN_WIND := {"light_rain": 25.0, "rain": 70.0, "storm": 160.0}
const RAIN_SLANT := {"light_rain": 0.08, "rain": 0.18, "storm": 0.35}

var mode := "clear"
var ambient := ""
var t := 0.0
var drops: Array[Vector4] = []     # x, y, speed, length
var motes: Array[Vector4] = []     # x, y, speed, size  (dust and embers)
var flakes: Array[Vector4] = []    # x, y, fall speed, size
var shadows: Array[Vector3] = []   # x, y, radius  (cloud shadows)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in MAX_DROPS:
		drops.append(Vector4(randf() * 1400.0, randf() * 720.0,
			700.0 + randf() * 400.0, 14.0 + randf() * 14.0))
	for i in MAX_MOTES:
		motes.append(Vector4(randf() * 1280.0, randf() * 720.0,
			20.0 + randf() * 50.0, 2.0 + randf() * 3.0))
	for i in MAX_FLAKES:
		flakes.append(Vector4(randf() * 1300.0, randf() * 720.0,
			40.0 + randf() * 60.0, 2.0 + randf() * 3.0))
	for i in 6:
		shadows.append(Vector3(randf() * 1400.0, randf() * 720.0, 120.0 + randf() * 120.0))

func _process(delta):
	t += delta
	var h := size.y
	var w := size.x
	if RAIN_COUNT.has(mode):
		var wind: float = RAIN_WIND[mode]
		for i in int(RAIN_COUNT[mode]):
			var d := drops[i]
			d.y += d.z * delta
			d.x -= wind * delta
			if d.y > h or d.x < -20.0:
				d.y = -20.0
				d.x = randf() * (w + 200.0)
			drops[i] = d
	if mode == "snow":
		for i in MAX_FLAKES:
			var f := flakes[i]
			f.y += f.z * delta
			f.x += (sin(t * 1.5 + i) * 25.0 - 12.0) * delta
			if f.y > h:
				f.y = -10.0
				f.x = randf() * (w + 100.0)
			flakes[i] = f
	if mode == "cloudy":
		for i in shadows.size():
			var s := shadows[i]
			s.x += 14.0 * delta
			if s.x - s.z > w:
				s.x = -s.z
			shadows[i] = s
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

func _draw():
	if RAIN_COUNT.has(mode):
		var slant: float = RAIN_SLANT[mode]
		var light := mode == "light_rain"
		var color := Color(0.75, 0.85, 1.0, 0.35 if light else 0.5)
		for i in int(RAIN_COUNT[mode]):
			var d := drops[i]
			var seg := d.w * (0.6 if light else 1.0)
			draw_line(Vector2(d.x, d.y), Vector2(d.x - seg * slant, d.y + seg),
				color, 1.5 if light else 2.0)
	elif mode == "snow":
		for f in flakes:
			draw_rect(Rect2(f.x, f.y, f.w, f.w), Color(1, 1, 1, 0.85))
	elif mode == "cloudy":
		for s in shadows:
			draw_circle(Vector2(s.x, s.y), s.z, Color(0, 0, 0, 0.06))
			draw_circle(Vector2(s.x + s.z * 0.6, s.y + 20.0), s.z * 0.7, Color(0, 0, 0, 0.06))
	elif mode == "sunny":
		var glare := Vector2(size.x - 40.0, -30.0)
		draw_circle(glare, 300, Color(1, 0.95, 0.7, 0.05))
		draw_circle(glare, 200, Color(1, 0.95, 0.7, 0.07))
		draw_circle(glare, 110, Color(1, 0.97, 0.8, 0.10))
	if ambient == "embers":
		for m in motes:
			draw_rect(Rect2(m.x, m.y, m.w, m.w), Color(1, 0.55, 0.15, 0.5 + 0.4 * sin(m.x * 0.1)))
	elif mode == "dry":
		for m in motes:
			draw_rect(Rect2(m.x, m.y, m.w, 1.5), Color(0.95, 0.8, 0.5, 0.35))
