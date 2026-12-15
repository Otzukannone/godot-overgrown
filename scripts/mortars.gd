extends Node2D
# Battleground mortars. Shells come in from the top right, fast and nearly invisible, and burst
# either far away in the background (a plume of smoke on the horizon, harmless) or in the
# field, where the blast destroys the 4-5 plots nearest to the point of impact.
#
# Rules for a shell that lands in the field:
#   - normally it never lands closer than SAFE_DIST to the player
#   - sometimes ("close" in the level data) it lands near the player; inside HIT_RADIUS the
#     player is thrown and stunned for 3 seconds (player.blast_hit)
#   - once per level, somewhere in the middle of the match, one is aimed at where the player is
#     heading, so getting hit is always possible (a quick walker can still get out of the way)
#
# level.gd creates this node when the level data has "mortars" (see Game.LEVELS). The numbers
# below are the knobs: how fast, how big, how close.

const PIXEL_ART := preload("res://scripts/pixel_art.gd")

const FALL_TIME := 0.85          # seconds from launch to impact (field shells)
const BG_FALL := 0.6             # the same for the far-away ones
const SHELL_FROM := Vector2(760.0, -1180.0)   # where a shell starts, relative to where it lands
const SHADOW_WARN := 0.45        # a faint shadow shows this long before impact (0 = no warning)
const BLAST_RADIUS := 175.0      # plots this close to the impact (flat grid units) can be lost...
const PLOTS_LOST := Vector2i(4, 5)   # ...but only this many, the nearest ones
const HIT_RADIUS := 150.0        # the player is thrown if a shell lands this close (flat units)
const SAFE_DIST := 330.0         # a normal field shell never lands closer than this to the player
const CLOSE_MIN := 100.0         # a "close" shell lands this far from the player at the least...
const CLOSE_MAX := 260.0         # ...and this far at the most (so it hits about one time in three)
const DANGER_WINDOW := Vector2(0.35, 0.75)   # the aimed shell comes between these shares of the match
const BLOCK := 8.0               # size of the blocky pixels in the explosions

var level
var cfg := {}
var plots_node: Node2D      # the flat field plane the plots sit on
var bg_node: Node2D         # draws the distant bursts, behind the ground line
var scorch_node: Node2D     # draws the burn marks on the ground, under the plots
var timer := 0.0
var elapsed := 0.0          # seconds of match played
var danger_at := 0.0
var danger_done := false
var shells: Array = []      # in the air: {"to": landing point, "t": age, "flat": same on the plane, "kind"}
var blasts: Array = []      # explosions in the field
var bg_blasts: Array = []   # explosions on the horizon
var marks: Array = []       # burn marks on the ground: [position on the plane, random seed]

func setup(level_node, config: Dictionary):
	level = level_node
	cfg = config

func _ready():
	z_index = 35   # shells and blasts are in front of the field and the player
	plots_node = level.get_node("FieldPlane/Plots")
	timer = float(cfg.get("first", 20.0))
	danger_at = float(level.time_limit) * randf_range(DANGER_WINDOW.x, DANGER_WINDOW.y)
	# far-away bursts sit behind the ground, so only the plume above the horizon shows
	bg_node = Node2D.new()
	bg_node.z_as_relative = false
	bg_node.z_index = -18
	bg_node.draw.connect(_draw_bg)
	add_child(bg_node)
	# burn marks lie flat on the field plane: above the terrain, under every plot
	scorch_node = Node2D.new()
	scorch_node.draw.connect(_draw_scorch)
	plots_node.add_child(scorch_node)
	plots_node.move_child(scorch_node, mini(1, plots_node.get_child_count() - 1))

func _process(delta):
	_age_blasts(delta)   # smoke keeps drifting even while a dialogue is open
	if not level.running:
		shells.clear()   # the match is over: nothing is left hanging in the air
	elif not level.shopping and not level.talking:
		elapsed += delta
		timer -= delta
		if timer <= 0.0:
			timer = float(cfg.get("every", 8.0)) * randf_range(0.75, 1.25)
			_launch()
		_step_shells(delta)
	queue_redraw()
	bg_node.queue_redraw()

# ---------- launching ----------
func _launch():
	if not danger_done and elapsed >= danger_at:
		danger_done = true
		_launch_field(true)
		return
	if randf() < float(cfg.get("field", 0.35)) and _launch_field(false):
		return
	_launch_bg()

# One shell towards the field. Returns false when there is nothing to aim at.
func _launch_field(aimed: bool) -> bool:
	var hero = level.get_node("Player")
	var hero_flat: Vector2 = plots_node.to_local(hero.global_position)
	var flat := Vector2.ZERO
	if aimed:
		var ahead: Vector2 = hero.global_position + hero.velocity * FALL_TIME * 0.5
		flat = plots_node.to_local(ahead) + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0))
	elif randf() < float(cfg.get("close", 0.15)):
		flat = hero_flat + Vector2.from_angle(randf() * TAU) * randf_range(CLOSE_MIN, CLOSE_MAX)
	else:
		var pool: Array = []
		for p in get_tree().get_nodes_in_group("plots"):
			if p.position.distance_to(hero_flat) >= SAFE_DIST:
				pool.append(p)
		if pool.is_empty():
			return false
		# mostly shells you can actually see, the rest anywhere in the field
		var cx: float = level.cam.get_screen_center_position().x
		var in_view: Array = pool.filter(func(p): return absf(p.global_position.x - cx) < 800.0)
		if not in_view.is_empty() and randf() < 0.8:
			pool = in_view
		var pick = pool.pick_random()
		flat = pick.position + Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 30.0))
	var to: Vector2 = plots_node.to_global(flat)
	to.y = maxf(to.y, level.HORIZON + 20.0)
	shells.append({"to": to, "t": 0.0, "flat": plots_node.to_local(to), "kind": "field"})
	Sfx.play("mortar_whistle")
	GameLog.add("BOMB", "mortar launched%s" % (" (aimed at the player)" if aimed else ""))
	return true

# One shell that bursts far away: just smoke and noise behind the field.
func _launch_bg():
	var cx: float = level.cam.get_screen_center_position().x
	var x := randf_range(60.0, level.world.size.x - 60.0)
	if randf() < 0.8:   # mostly where the player can see it
		x = clampf(cx + randf_range(-760.0, 760.0), 60.0, level.world.size.x - 60.0)
	shells.append({"to": Vector2(x, level.HORIZON - randf_range(0.0, 25.0)), "t": 0.0,
		"flat": Vector2.ZERO, "kind": "bg"})

func _fall_time(s: Dictionary) -> float:
	return FALL_TIME if s["kind"] == "field" else BG_FALL

func _step_shells(delta: float):
	var landed: Array = []
	for s in shells:
		s["t"] += delta
		if float(s["t"]) >= _fall_time(s):
			landed.append(s)
	for s in landed:
		shells.erase(s)
		if s["kind"] == "field":
			_land_field(s)
		else:
			_land_bg(s)

# ---------- landing ----------
func _land_field(s: Dictionary):
	var pos: Vector2 = s["to"]
	var flat: Vector2 = s["flat"]
	marks.append([flat, randi()])
	scorch_node.queue_redraw()
	# the 4-5 plots nearest to the impact are gone
	var near: Array = []
	for p in get_tree().get_nodes_in_group("plots"):
		var d: float = p.position.distance_to(flat)
		if d <= BLAST_RADIUS:
			near.append([d, p])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var lost := mini(near.size(), randi_range(PLOTS_LOST.x, PLOTS_LOST.y))
	for i in lost:
		near[i][1].destroy()
	# the player, if it landed that close
	var hero = level.get_node("Player")
	var hit: bool = plots_node.to_local(hero.global_position).distance_to(flat) <= HIT_RADIUS
	if hit:
		hero.blast_hit(pos)
	blasts.append(_make_blast(pos))
	# shake and flash, stronger the closer the blast is to what the camera is looking at
	var away := absf(pos.x - level.cam.get_screen_center_position().x)
	level.cam.shake(clampf(26.0 - away / 60.0, 8.0, 26.0) * (1.4 if hit else 1.0), 0.45)
	if hit or away < 800.0:
		level.flash = maxf(level.flash, 0.9 if hit else 0.45)   # the "Lightning flash" option covers this too
	Sfx.play("mortar_boom")
	GameLog.add("BOMB", "mortar landed in the field: %d plots lost%s" %
		[lost, ", player hit" if hit else ""])

func _land_bg(s: Dictionary):
	var b := {"pos": s["to"], "t": 0.0, "life": 6.0, "sc": randf_range(0.6, 1.1), "puffs": []}
	for i in 10:
		b["puffs"].append({"delay": randf_range(0.0, 0.8), "dx": randf_range(-24.0, 24.0),
			"rise": randf_range(30.0, 70.0), "sz": randf_range(5.0, 8.0),
			"grow": randf_range(3.0, 6.0)})
	bg_blasts.append(b)
	level.cam.shake(4.0, 0.3)
	Sfx.play("mortar_far")

# A field explosion: a fireball (drawn from its age), smoke puffs and flying dirt.
func _make_blast(pos: Vector2) -> Dictionary:
	var b := {"pos": pos, "t": 0.0, "puffs": [], "debris": []}
	for i in 12:
		b["puffs"].append({"p": Vector2(randf_range(-40.0, 40.0), randf_range(-14.0, 14.0)),
			"v": Vector2(randf_range(-26.0, 26.0), -randf_range(50.0, 120.0)),
			"age": 0.0, "life": randf_range(1.2, 2.2), "sz": randi_range(5, 8)})
	for i in 16:
		var a := randf() * TAU
		var speed := randf_range(120.0, 330.0)
		b["debris"].append({"p": pos, "v": Vector2(cos(a), sin(a) * 0.6) * speed, "h": 0.0,
			"vz": randf_range(260.0, 560.0), "sz": randi_range(1, 2),
			"col": Color("4d2f16") if randf() < 0.6 else Color("2a170a")})
	return b

# ---------- ageing ----------
func _age_blasts(delta: float):
	for b in blasts:
		b["t"] += delta
		for q in b["puffs"]:
			q["age"] += delta
			var v: Vector2 = q["v"]
			v *= pow(0.3, delta)
			v.y -= 20.0 * delta
			q["v"] = v
			q["p"] += v * delta
		for d in b["debris"]:
			var v: Vector2 = d["v"]
			d["p"] += v * delta
			d["h"] += float(d["vz"]) * delta
			d["vz"] -= 1150.0 * delta
			if float(d["h"]) <= 0.0:    # landed: it just lies there
				d["h"] = 0.0
				d["vz"] = 0.0
				d["v"] = Vector2.ZERO
	blasts = blasts.filter(func(b): return float(b["t"]) < 2.6)
	for b in bg_blasts:
		b["t"] += delta
	bg_blasts = bg_blasts.filter(func(b): return float(b["t"]) < float(b["life"]))

# ---------- drawing: shells and field explosions ----------
func _draw():
	for s in shells:
		if s["kind"] == "field":
			_draw_shell(s)
	for b in blasts:
		_draw_blast(b)

func _draw_shell(s: Dictionary):
	var to: Vector2 = s["to"]
	var k := clampf(float(s["t"]) / FALL_TIME, 0.0, 1.0)
	var dir := (-SHELL_FROM).normalized()   # it travels down and to the left
	var head := to + SHELL_FROM * (1.0 - k)
	# a faint shadow on the ground in the last moments: the only real warning
	var left := FALL_TIME - float(s["t"])
	if SHADOW_WARN > 0.0 and left < SHADOW_WARN:
		var w := 1.0 - left / SHADOW_WARN
		var r := 12.0 + 34.0 * w
		_ellipse(self, to, r, r * 0.62, Color(0.0, 0.0, 0.0, 0.10 + 0.22 * w))
	# the shell itself: a dark streak with a bright tip and a very faint trail
	draw_line(head - dir * 150.0, head - dir * 50.0, Color(0.85, 0.85, 0.85, 0.10), 3.0)
	draw_line(head - dir * 50.0, head, Color("23262b"), 7.0)
	draw_line(head - dir * 8.0, head + dir * 8.0, Color("9aa0a8"), 5.0)

func _draw_blast(b: Dictionary):
	var t: float = b["t"]
	var p: Vector2 = b["pos"]
	# the shock ring rushing out across the ground
	if t < 0.45:
		var k := t / 0.45
		var r := 40.0 + 230.0 * k
		var ring := PackedVector2Array()
		for i in 33:
			var a := TAU * i / 32.0
			ring.append(p + Vector2(cos(a) * r, sin(a) * r * 0.62))
		draw_polyline(ring, Color(1.0, 0.85, 0.6, 0.5 * (1.0 - k)), 5.0)
	# the fireball: swells fast, lifts and burns out (white-yellow core, orange, red edge)
	if t < 0.5:
		var k := t / 0.5
		var r := 150.0 * (1.0 - pow(1.0 - k, 2.0)) * (1.0 - 0.35 * k)
		var c := p + Vector2(0.0, -80.0 * k)
		var n := int(r / BLOCK) + 1
		for gy in range(-n, n + 1):
			for gx in range(-n, n + 1):
				var off := Vector2(gx, gy) * BLOCK
				var d := Vector2(off.x, off.y / 0.75).length() / maxf(r, 1.0)
				if d > 1.0:
					continue
				var col := Color("e8501a")
				if d < 0.4:
					col = Color("fff4c2")
				elif d < 0.7:
					col = Color("ffb02e")
				col.a = 1.0 - k * k
				draw_rect(Rect2(c + off - Vector2.ONE * BLOCK / 2.0, Vector2.ONE * BLOCK), col)
	# dark smoke climbing out of it
	for q in b["puffs"]:
		var life: float = q["life"]
		var f: float = float(q["age"]) / life
		if f >= 1.0 or t < 0.08:
			continue
		var qp: Vector2 = p + q["p"]
		var w := roundf(float(q["sz"]) + f * 6.0) * 6.0
		var grey := 0.22 + f * 0.2
		var col := Color(grey, grey, grey, 0.85 * (1.0 - f * f))
		var cx := roundf(qp.x / 6.0) * 6.0
		var cy := roundf(qp.y / 6.0) * 6.0
		# a blocky puff: a square with the corners left out, so it reads as a cloud
		draw_rect(Rect2(cx - w / 2.0, cy - w / 2.0 + 6.0, w, w - 12.0), col)
		draw_rect(Rect2(cx - w / 2.0 + 6.0, cy - w / 2.0, w - 12.0, w), col)
	# flying dirt, each with its own little shadow on the ground
	var fade := clampf(2.6 - t, 0.0, 1.0)
	for d in b["debris"]:
		var dp: Vector2 = d["p"]
		var h: float = d["h"]
		var sz := float(d["sz"]) * float(PIXEL_ART.PX)
		draw_rect(Rect2(dp.x - sz / 2.0, dp.y - sz / 4.0, sz, sz / 2.0), Color(0.0, 0.0, 0.0, 0.25 * fade))
		var col: Color = d["col"]
		col.a = fade
		draw_rect(Rect2(dp.x - sz / 2.0, dp.y - h - sz / 2.0, sz, sz), col)

# ---------- drawing: far-away bursts (on bg_node, behind the ground) ----------
func _draw_bg():
	for b in bg_blasts:
		var t: float = b["t"]
		var p: Vector2 = b["pos"]
		var sc: float = b["sc"]
		# the flash on the horizon
		if t < 0.4:
			var k := t / 0.4
			var r := 46.0 * sc * (1.0 - pow(1.0 - k, 2.0))
			var n := int(r / 6.0) + 1
			for gy in range(-n, n + 1):
				for gx in range(-n, n + 1):
					var off := Vector2(gx, gy) * 6.0
					if off.length() > r:
						continue
					var col := Color("ff9a2a")
					if off.length() < r * 0.5:
						col = Color("fff0b0")
					col.a = 1.0 - k
					bg_node.draw_rect(Rect2(p + off + Vector2(-3.0, -r * 0.6 - 3.0), Vector2(6.0, 6.0)), col)
		# the smoke column rising and spreading behind the ridge
		for q in b["puffs"]:
			var age := t - float(q["delay"])
			var f := age / 4.5
			if age < 0.0 or f >= 1.0:
				continue
			var w := roundf((float(q["sz"]) + age * float(q["grow"])) * sc) * 4.0
			var grey := 0.14 + f * 0.18
			var col := Color(grey, grey, grey, 0.8 * (1.0 - f * f))
			var cx := roundf((p.x + float(q["dx"]) * (1.0 + f)) / 4.0) * 4.0
			var cy := roundf((p.y - age * float(q["rise"]) * sc) / 4.0) * 4.0
			bg_node.draw_rect(Rect2(cx - w / 2.0, cy - w / 2.0 + 4.0, w, w - 8.0), col)
			bg_node.draw_rect(Rect2(cx - w / 2.0 + 4.0, cy - w / 2.0, w - 8.0, w), col)

# ---------- drawing: burn marks (on scorch_node, flat on the field plane) ----------
func _draw_scorch():
	for m in marks:
		var c: Vector2 = m[0]
		var rng := RandomNumberGenerator.new()
		rng.seed = int(m[1])
		var n := 9
		for gy in range(-n, n):
			for gx in range(-n, n):
				var off := Vector2(gx + 0.5, gy + 0.5) * BLOCK
				var d := off.length() / (n * BLOCK)
				if d > 0.55 + rng.randf() * 0.45:
					continue
				var a := 0.55 if d < 0.55 else 0.3
				scorch_node.draw_rect(Rect2(c + off - Vector2.ONE * BLOCK / 2.0, Vector2.ONE * BLOCK),
					Color(0.05, 0.03, 0.02, a))

func _ellipse(canvas: CanvasItem, c: Vector2, rx: float, ry: float, col: Color):
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)
