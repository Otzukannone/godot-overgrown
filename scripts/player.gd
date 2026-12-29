extends CharacterBody2D

signal delivered(value)       # coins for everything in the bag
signal delivered_crops(counts)   # {"corn": 3, ...} what was delivered, for the side objective
signal message(text)          # short hint for the HUD
signal bag_changed
signal grocer_requested
signal shot_fired(power)
signal water_changed

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const RIFLE_RELOAD := 5.0      # seconds between shots
const AIM_CONE_DEG := 40.0     # a bird must be this close to straight ahead
const SWAY_RANGE := 230.0      # plants this close lean away from the blast
const AIM_RANGE := 1300.0      # the blast carries far; birds also flee if you just walk up
const EJECT_AT := 0.12         # the empty shell pops out this far into the holstering
# raise = original-speed draw animation; post_raise_wait = pause while fully raised before firing.
# holster = time to put the gun away (you can walk meanwhile). The weapon stays steady during the wait.
# muzzle / puffs / speed describe the shot effects; hip / aim describe the weapon's drawn position.
const WEAPONS := {
	"rifle": {"raise": 0.4, "post_raise_wait": 0.3, "holster": 0.45, "muzzle": 62.0, "puffs": 38, "speed": 330.0,
		"power": 1.0, "hip": Vector2(10, -10), "aim": Vector2(30, -26), "brass": false},
	"revolver": {"raise": 0.3, "post_raise_wait": 0.2, "holster": 0.4, "muzzle": 44.0, "puffs": 22, "speed": 230.0,
		"power": 0.6, "hip": Vector2(10, -8), "aim": Vector2(26, -24), "brass": true},
}
# The bucket swing (Q). The splash lands in an ellipse in front of us: its centre is SPLASH_REACH
# ahead (x, y in screen pixels) and SPLASH_RADIUS is its half width / half height. One swing
# waters the Game.SPLASH_PLOTS dry plots closest to the centre.
const SPLASH_REACH := Vector2(120.0, 70.0)
const SPLASH_RADIUS := Vector2(200.0, 105.0)
const SWING_TIME := 0.6        # the whole swing: wind-up, swing, recover
const SWING_RELEASE := 0.3     # the water leaves the bucket this far into the swing
const STEP_EVERY := 0.32       # seconds between footstep sounds (faster boots = quicker steps)
const STUN_TIME := 3.0         # a mortar blast knocks us down for this long
const KNOCK_SPEED := 560.0     # how hard the blast throws us
const KNOCK_TIME := 0.55       # the throw itself; for the rest of the stun we lie there dazed
const GET_UP_TIME := 0.4       # standing back up at the end of the stun
const R_IDLE := 0
const R_RAISE := 1
const R_POST_RAISE_WAIT := 2
const R_HOLSTER := 3

@export var speed := 170.0
@export var reach := 70.0
var bag: Array[String] = []   # crop ids, e.g. ["tomato", "corn"]
var max_bag := 4
var speed_mul := 1.0
var ground_mul: Callable   # level hook: weather slowdown at a world position (plots only)
var seed_id := "tomato"
var frozen := false           # true while a shop is open
var bounds := Rect2()         # set by level.gd
var art: Sprite2D
var walk_time := 0.0
var step_timer := 0.0
var water_enabled := false     # true on the dry levels that have a well
var water_cap := 3             # plots one splash can water (level.gd sets it from the upgrades)
var water_left := 0            # splashes left in the bucket (a fill gives water_cap of them)
var swing_t := -1.0            # seconds into the bucket swing, -1 = not swinging
var swing_fired := false
var swing_targets: Array = []  # the plots this swing will soak
var swing_center := Vector2.ZERO
var drops: Array = []          # droplets: [ground pos, velocity, height, vertical speed, age, delay]
var rings: Array = []          # ripples where water lands: [ground pos, age, size]
var stun_left := 0.0          # seconds still knocked out by a blast (0 = fine)
var knock_t := 0.0            # seconds since the blast hit
var knock_vel := Vector2.ZERO
var spin_dir := 1.0           # which way we tumble (away from the blast)
var has_rifle := false
var weapon := "rifle"          # "rifle" or "revolver"
var reload_left := 0.0
var facing := Vector2.RIGHT    # the way we last walked
var side := 1.0                # which way the sprite looks (1 right, -1 left)
var rifle_art: Sprite2D
var flash_t := 0.0
var rstate := R_IDLE           # holstered / raising to fire / lowering again
var rtime := 0.0
var ejected := false
var shells: Array = []         # spent 12 gauge shells lying around: dictionaries
var smoke: Array = []          # puffs: [world position, velocity, life, max life, size]

func _ready():
	$Body.visible = false   # the old flat box
	art = Sprite2D.new()
	art.texture = PIXEL_ART.player()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * PIXEL_ART.PX_BIG
	art.centered = false
	var tex: Texture2D = art.texture
	var s := PIXEL_ART.PX_BIG
	art.position = Vector2(-tex.get_width() * s / 2.0, -tex.get_height() * s)
	add_child(art)
	rifle_art = Sprite2D.new()
	rifle_art.texture = PIXEL_ART.rifle()
	rifle_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rifle_art.scale = Vector2.ONE * PIXEL_ART.PX_BIG
	rifle_art.visible = false
	add_child(rifle_art)

# level.gd calls this with the level's theme: farmer, island keeper, cowboy, ...
func set_character(theme_id: String):
	art.texture = PIXEL_ART.player(theme_id)

func set_rifle(on: bool, kind := "rifle"):
	has_rifle = on
	weapon = kind
	rifle_art.texture = PIXEL_ART.revolver() if kind == "revolver" else PIXEL_ART.rifle()
	rstate = R_IDLE
	rifle_art.visible = false

func _physics_process(delta):
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
		queue_redraw()
	if not smoke.is_empty():
		for s in smoke:
			s[0] += s[1] * delta
			s[1] *= pow(0.25, delta)          # the blast slows quickly, then it just billows
			s[1].y -= 14.0 * delta
			s[2] -= delta
		smoke = smoke.filter(func(s): return s[2] > 0.0)
		queue_redraw()
	_step_rifle(delta)
	_step_shells(delta)
	_step_swing(delta)
	_step_drops(delta)
	if water_left > 0 or swing_t >= 0.0:
		queue_redraw()   # the bucket bobs along with us
	if frozen:
		return
	if stun_left > 0.0:
		_step_stun(delta)   # thrown by a blast: no walking, no tools until we are up again
		return
	# while the rifle comes up you stand your ground
	var dir := Vector2.ZERO
	if rstate != R_RAISE and swing_t < 0.0:   # we stand still for the draw and the swing
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var ground := float(ground_mul.call(global_position)) if ground_mul.is_valid() else 1.0
	velocity = Vector2(dir.x, dir.y * 0.6) * speed * speed_mul * ground
	move_and_slide()
	# face the way we walk, and hop one art pixel with each step
	if dir.length() > 0.1:
		facing = dir.normalized()
	if absf(dir.x) > 0.1:
		art.flip_h = dir.x < 0.0
		side = signf(dir.x)
	var base_y: float = -art.texture.get_height() * PIXEL_ART.PX_BIG
	if dir.length() > 0.1:
		walk_time += delta * 10.0
		art.position.y = base_y - (PIXEL_ART.PX_BIG if int(walk_time) % 2 == 0 else 0)
		step_timer -= delta * speed_mul * ground
		if step_timer <= 0.0:
			step_timer = STEP_EVERY
			Sfx.play("footstep")
	else:
		walk_time = 0.0
		step_timer = 0.0   # the first step lands right away when we start walking again
		art.position.y = base_y
	_pose_rifle(art.position.y - base_y)
	if bounds.has_area():
		position = position.clamp(bounds.position, bounds.end)

func _unhandled_input(event):
	if frozen or stun_left > 0.0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_pick_seed("tomato")
		elif event.keycode == KEY_2:
			_pick_seed("corn")
		elif event.keycode == KEY_3:
			_pick_seed("melon")
		elif event.keycode == KEY_F:
			_start_fire()
		elif event.keycode == KEY_Q:
			_splash()
	if event.is_action_pressed("plant"):
		var plot = _nearest("plots")
		if plot:
			plot.plant(seed_id)
	elif event.is_action_pressed("interact"):
		_interact()

# A mortar went off close by (`from` = where it landed): we are thrown away from it, tumble
# over, and lie stunned for STUN_TIME seconds. A second blast while we are down does nothing.
func blast_hit(from: Vector2):
	if stun_left > 0.0:
		return
	var away := global_position - from
	if away.length() < 6.0:
		away = Vector2(1.0 if randf() < 0.5 else -1.0, 0.3)
	spin_dir = signf(away.x) if absf(away.x) > 1.0 else 1.0
	knock_vel = Vector2(away.x, away.y * 0.6).normalized() * KNOCK_SPEED
	knock_t = 0.0
	stun_left = STUN_TIME
	swing_t = -1.0            # whatever we were doing is dropped
	swing_fired = false
	rstate = R_IDLE
	rifle_art.visible = false
	walk_time = 0.0
	step_timer = 0.0
	GameLog.add("GAME", "player hit by a blast, stunned for %.0fs" % STUN_TIME)
	message.emit("Blown off your feet!")
	queue_redraw()

# The throw, the dazed lying-down, and getting back up. The sprite turns around our feet.
func _step_stun(delta: float):
	stun_left = maxf(0.0, stun_left - delta)
	knock_t += delta
	var tex: Texture2D = art.texture
	var s := PIXEL_ART.PX_BIG
	var feet_to_art := Vector2(-tex.get_width() * s / 2.0, -tex.get_height() * s)
	var angle := 0.0
	var lift := 0.0
	if knock_t < KNOCK_TIME:
		var k := knock_t / KNOCK_TIME
		velocity = knock_vel * pow(1.0 - k, 1.5)
		angle = spin_dir * (PI * 0.5 + TAU) * k   # tumbles over and ends up lying down
		lift = sin(k * PI) * 70.0                  # tossed up, then back down
	else:
		velocity = Vector2.ZERO
		angle = spin_dir * PI * 0.5                # lying there, dazed
		if stun_left < GET_UP_TIME:
			angle *= stun_left / GET_UP_TIME       # ... and getting back up
	move_and_slide()
	art.rotation = angle
	art.position = feet_to_art.rotated(angle) + Vector2(0.0, -lift)
	if stun_left <= 0.0:
		art.rotation = 0.0
		art.position = feet_to_art
	if bounds.has_area():
		position = position.clamp(bounds.position, bounds.end)
	queue_redraw()

# Little stars circling the head while we lie there.
func _draw_stars(px: float):
	var head := Vector2(spin_dir * art.texture.get_height() * PIXEL_ART.PX_BIG * 0.8, -20.0)
	for i in 3:
		var a := knock_t * 7.0 + i * TAU / 3.0
		var c := head + Vector2(cos(a) * 28.0, sin(a) * 9.0 - 12.0)
		var cx := roundf(c.x / px) * px
		var cy := roundf(c.y / px) * px
		draw_rect(Rect2(cx - px * 1.5, cy - px * 0.5, px * 3.0, px), Color("ffe14a"))
		draw_rect(Rect2(cx - px * 0.5, cy - px * 1.5, px, px * 3.0), Color("ffe14a"))

# F: cock, draw at the original speed, pause with the gun fully raised, fire, then holster.
func _start_fire():
	if not has_rifle or rstate != R_IDLE:
		return
	if reload_left > 0.0:
		message.emit("Reloading... %ds" % ceili(reload_left))
		return
	# Cock audio starts on button press. The original-speed raise animation runs unchanged;
	# the extra delay happens only after the weapon has reached its fully raised position.
	Sfx.play("weapon_cock")
	rstate = R_RAISE
	rtime = 0.0

func _step_rifle(delta: float):
	if rstate == R_RAISE:
		rtime += delta
		if rtime >= float(WEAPONS[weapon]["raise"]):
			rstate = R_POST_RAISE_WAIT
			rtime = 0.0
	elif rstate == R_POST_RAISE_WAIT:
		rtime += delta
		if rtime >= float(WEAPONS[weapon]["post_raise_wait"]):
			_fire()
			rstate = R_HOLSTER
			rtime = 0.0
			ejected = false
	elif rstate == R_HOLSTER:
		rtime += delta
		if not ejected and rtime >= EJECT_AT:
			ejected = true
			_eject_shell()
		if rtime >= float(WEAPONS[weapon]["holster"]):
			rstate = R_IDLE

# The rifle swings up from the hip to the shoulder, kicks when it fires, then drops back.
func _pose_rifle(bob: float):
	if rstate == R_IDLE:
		rifle_art.visible = false
		return
	rifle_art.visible = true
	rifle_art.flip_h = side < 0.0
	var up := 1.0
	var kick := 0.0
	if rstate == R_RAISE:
		up = smoothstep(0.0, 1.0, rtime / float(WEAPONS[weapon]["raise"]))
	elif rstate == R_POST_RAISE_WAIT:
		up = 1.0  # fully raised; hold this exact pose until the firing delay expires
	else:
		up = 1.0 - smoothstep(0.0, 1.0, rtime / float(WEAPONS[weapon]["holster"]))
		kick = maxf(0.0, 1.0 - rtime / 0.14) * 0.3
	var w: Dictionary = WEAPONS[weapon]
	var hip: Vector2 = w["hip"]
	var aim: Vector2 = w["aim"]
	hip.x *= side
	aim.x *= side
	var weapon_bob := 0.0 if rstate == R_POST_RAISE_WAIT else bob
	rifle_art.position = hip.lerp(aim, up) + Vector2(0.0, weapon_bob)
	rifle_art.rotation = side * ((1.0 - up) * 1.45 - kick)

# The empty red shell flips out of the rifle, bounces and lies there for a few seconds.
func _eject_shell():
	shells.append({"p": global_position + Vector2(side * 12.0, 0.0), "h": 26.0,
		"vx": -side * randf_range(30.0, 70.0), "vy": randf_range(-14.0, 14.0),
		"vh": randf_range(150.0, 210.0), "age": 0.0, "rest": false, "bounces": 0,
		"brass": bool(WEAPONS[weapon]["brass"])})
	queue_redraw()

func _step_shells(delta: float):
	if shells.is_empty():
		return
	for sh in shells:
		sh["age"] = float(sh["age"]) + delta
		if sh["rest"]:
			continue
		sh["p"] = (sh["p"] as Vector2) + Vector2(float(sh["vx"]), float(sh["vy"])) * delta
		sh["vh"] = float(sh["vh"]) - 700.0 * delta
		sh["h"] = float(sh["h"]) + float(sh["vh"]) * delta
		if float(sh["h"]) <= 0.0:
			sh["h"] = 0.0
			if int(sh["bounces"]) < 2 and float(sh["vh"]) < -80.0:
				sh["vh"] = -float(sh["vh"]) * 0.35
				sh["vx"] = float(sh["vx"]) * 0.5
				sh["vy"] = float(sh["vy"]) * 0.5
				sh["bounces"] = int(sh["bounces"]) + 1
			else:
				sh["rest"] = true
	shells = shells.filter(func(sh): return float(sh["age"]) < 4.0)
	queue_redraw()

# The shot itself. A blank can't hurt a bird, but the bang and the blast of smoke scare off
# every bird in the cone in front of us, however far away. It then takes 5s to reload.
func _fire():
	reload_left = RIFLE_RELOAD
	# Match the report to the equipped weapon. This runs after the existing raise delay.
	Sfx.play("revolver_fire" if weapon == "revolver" else "rifle_fire")
	GameLog.add("GAME", "fired the %s" % weapon)
	flash_t = 0.14
	_puff_smoke()
	shot_fired.emit(float(WEAPONS[weapon]["power"]))
	var muzzle := global_position + Vector2(0, -26)
	var scared := 0
	for g in get_tree().get_nodes_in_group("hostile"):
		if not g.is_shootable():
			continue
		var to: Vector2 = g.global_position + Vector2(0, -20) - muzzle
		if to.length() > AIM_RANGE:
			continue
		if absf(rad_to_deg(Vector2(side, 0.0).angle_to(to))) > AIM_CONE_DEG:
			continue
		g.shoo(global_position)
		scared += 1
	if scared > 0:
		message.emit("BANG! Blank round - shooed %d bird%s off!" % [scared, "s" if scared > 1 else ""])
	else:
		message.emit("BANG! (blank round)")

# A big blackpowder-style plume: a thick white-grey cloud that blasts forward, rolls
# upward and lingers for a couple of seconds.
func _puff_smoke():
	var w: Dictionary = WEAPONS[weapon]
	var tip := global_position + Vector2(side * (float(w["muzzle"]) + 2.0), (w["aim"] as Vector2).y)
	for i in int(w["puffs"]):
		var spread := randf_range(-0.55, 0.55)
		var speed := randf_range(40.0, float(w["speed"]))
		var v := Vector2(side * speed * cos(spread), speed * sin(spread) - randf_range(0.0, 40.0))
		var life := randf_range(1.1, 2.4)
		smoke.append([tip + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)), v, life, life,
			randf_range(2.0, 4.0)])
	# the plants right next to the gun are blown away from it
	var sway_range := SWAY_RANGE * (0.6 + 0.4 * float(w["power"]))
	for p in get_tree().get_nodes_in_group("plots"):
		if not p.has_crop():
			continue
		var d: float = p.global_position.distance_to(tip)
		if d < sway_range:
			p.sway(side, 0.55 * (1.0 - d / sway_range) + 0.1)

func _draw():
	var px := float(PIXEL_ART.PX_BIG)
	for d in drops:
		if float(d[5]) > 0.0:
			continue
		var dp: Vector2 = to_local(d[0]) + Vector2(0.0, -float(d[2]))
		draw_rect(Rect2(roundf(dp.x / px) * px, roundf(dp.y / px) * px, px, px), Color("7cc4ff"))
	for r in rings:
		_draw_ring(r, px)
	if water_left > 0 or swing_t >= 0.0:
		_draw_bucket(px)
	for sh in shells:
		_draw_shell(sh, px)
	if stun_left > GET_UP_TIME and knock_t >= KNOCK_TIME:
		_draw_stars(px)
	for s in smoke:
		var p: Vector2 = to_local(s[0])
		var age := 1.0 - float(s[2]) / float(s[3])
		var sz := roundf((float(s[4]) + age * 5.0))
		var warm := clampf(1.0 - age * 4.0, 0.0, 1.0)          # fresh smoke is a bit yellow
		var grey := 0.95 - age * 0.3
		var col := Color(grey, grey - 0.03 * warm * 0.0 - 0.06 * warm, grey - 0.14 * warm,
			0.85 * (1.0 - age * age))
		var cx := roundf(p.x / px) * px
		var cy := roundf(p.y / px) * px
		var w := sz * px
		# a blocky puff: a square with the corners left out, so it reads as a cloud
		draw_rect(Rect2(cx - w / 2.0, cy - w / 2.0 + px, w, w - 2.0 * px), col)
		draw_rect(Rect2(cx - w / 2.0 + px, cy - w / 2.0, w - 2.0 * px, w), col)
		if sz >= 4.0:
			draw_rect(Rect2(cx - w / 4.0, cy - w / 4.0, w / 2.0, w / 2.0),
				Color(col.r - 0.1, col.g - 0.1, col.b - 0.1, col.a * 0.6))   # a darker core
	if flash_t <= 0.0:
		return
	var wp: Dictionary = WEAPONS[weapon]
	var x := side * float(wp["muzzle"])
	var gun_y: float = (wp["aim"] as Vector2).y
	var rects := [Rect2(0, -3, 4, 1), Rect2(1, -4, 3, 3), Rect2(4, -2, 4, 1), Rect2(0, 0, 3, 1),
		Rect2(2, -6, 1, 2), Rect2(2, 1, 1, 2), Rect2(5, -3, 2, 3)]
	for r in rects:
		var rr := Rect2(x + (r.position.x * px if side > 0 else -r.position.x * px - r.size.x * px),
			gun_y + r.position.y * px, r.size.x * px, r.size.y * px)
		draw_rect(rr, Color("fff2a0") if r.position.x < 3.0 else Color("ff9a2a"))

func _draw_shell(sh: Dictionary, px: float):
	var ground := to_local(sh["p"] as Vector2)
	var h: float = sh["h"]
	var age: float = sh["age"]
	var fade := clampf(4.0 - age, 0.0, 1.0)
	if h > 2.0:
		draw_rect(Rect2(roundf(ground.x) - px, roundf(ground.y), px * 2.0, px * 0.5),
			Color(0, 0, 0, 0.25 * fade))
	var c := Vector2(roundf(ground.x / px) * px, roundf((ground.y - h) / px) * px)
	var flat := true
	if not sh["rest"]:
		flat = int(age * 14.0) % 2 == 0       # it tumbles: flat, upright, flat...
	var brass: bool = sh["brass"]
	var w := (14.0 if flat else 8.0) if not brass else (9.0 if flat else 6.0)
	var t := (8.0 if flat else 14.0) if not brass else (6.0 if flat else 9.0)
	var edge := Color("3a2a0a", fade) if brass else Color("3a0f0f", fade)
	var main := Color("d9a62a", fade) if brass else Color("d3281e", fade)
	var shine := Color("f6df7a", fade) if brass else Color("f0594a", fade)
	var cap := Color("a8741a", fade) if brass else Color("e0aa2c", fade)
	draw_rect(Rect2(c.x - w / 2.0, c.y - t / 2.0, w, t), edge)
	var body := Rect2(c.x - w / 2.0 + 1.0, c.y - t / 2.0 + 1.0, w - 2.0, t - 2.0)
	draw_rect(body, main)
	if flat:
		draw_rect(Rect2(body.position.x, body.position.y, body.size.x, 2.0), shine)
		draw_rect(Rect2(body.end.x - 3.0, body.position.y, 3.0, body.size.y), cap)
	else:
		draw_rect(Rect2(body.position.x, body.position.y, 2.0, body.size.y), shine)
		draw_rect(Rect2(body.position.x, body.end.y - 3.0, body.size.x, 3.0), cap)

# ---------- bucket ----------
func _fill_bucket():
	if water_left >= water_cap:
		message.emit("Bucket is already full - press Q to swing it")
		return
	water_left = water_cap
	water_changed.emit()
	GameLog.add("FARM", "filled the bucket (%d splashes)" % water_cap)
	Sfx.play("bucket_fill")
	message.emit("Bucket full: %d splashes! Press Q to swing" % water_cap)

# Q: swing the bucket. The wind-up and swing take a moment (we stand still), then the splash
# flies out over the dry plots in front of us and soaks up to Game.SPLASH_PLOTS of them.
func _splash():
	if not water_enabled or swing_t >= 0.0 or rstate != R_IDLE:
		return
	if water_left <= 0:
		message.emit("Bucket is empty - fill it at the well (E)")
		return
	swing_center = global_position + facing * SPLASH_REACH
	var dry: Array = []
	for p in get_tree().get_nodes_in_group("plots"):
		if not p.can_water():
			continue
		var d: Vector2 = p.global_position - swing_center
		var k := pow(d.x / SPLASH_RADIUS.x, 2.0) + pow(d.y / SPLASH_RADIUS.y, 2.0)
		if k <= 1.0:
			dry.append([k, p])
	if dry.is_empty():
		message.emit("Nothing dry there - swing it over dry soil")
		return
	dry.sort_custom(func(a, b): return a[0] < b[0])
	swing_targets.clear()
	for entry in dry.slice(0, Game.SPLASH_PLOTS):
		swing_targets.append(entry[1])
	swing_t = 0.0
	swing_fired = false

func _step_swing(delta: float):
	if swing_t < 0.0:
		return
	swing_t += delta
	if not swing_fired and swing_t >= SWING_RELEASE:
		swing_fired = true
		_release_splash()
	if swing_t >= SWING_TIME:
		swing_t = -1.0
		water_changed.emit()
	queue_redraw()

# The moment the water leaves the bucket: a stream of drops flies to every target plot, and
# each plot is soaked when its drops land.
func _release_splash():
	water_left -= 1
	water_changed.emit()
	var start := global_position + Vector2(side * 34.0, 0.0)
	var count := 0
	for p in swing_targets:
		if not is_instance_valid(p):
			continue
		var t := clampf(0.3 + start.distance_to(p.global_position) / 800.0, 0.3, 0.7)
		_throw_drops(start, p.global_position, 8, t)
		get_tree().create_timer(t + 0.05).timeout.connect(_soak.bind(p))
		count += 1
	# a little loose spray around the middle of the splash
	for i in 10:
		var spot := swing_center + Vector2(randf_range(-1.0, 1.0) * SPLASH_RADIUS.x * 0.6,
			randf_range(-1.0, 1.0) * SPLASH_RADIUS.y * 0.6)
		_throw_drops(start, spot, 1, clampf(0.3 + start.distance_to(spot) / 800.0, 0.3, 0.7))
	GameLog.add("FARM", "splash! %d plots watered (%d splashes left)" % [count, water_left])
	Sfx.play("splash")
	message.emit("Splash! %d plot%s soaked%s" % [count, "" if count == 1 else "s",
		"" if water_left > 0 else " - bucket empty"])

func _soak(plot):
	if not is_instance_valid(plot):
		return
	plot.water()
	rings.append([plot.global_position, 0.0, 1.0])
	queue_redraw()

func _throw_drops(from: Vector2, to: Vector2, n: int, t: float):
	for i in n:
		var tt := t + randf_range(-0.05, 0.06)
		var target := to + Vector2(randf_range(-34.0, 34.0), randf_range(-18.0, 18.0))
		var h0 := 26.0
		var vh := (0.5 * 700.0 * tt * tt - h0) / tt   # comes down exactly after tt seconds
		drops.append([from, (target - from) / tt, h0, vh, 0.0, randf_range(0.0, 0.1)])

func _step_drops(delta: float):
	if drops.is_empty() and rings.is_empty():
		return
	var alive: Array = []
	for d in drops:
		if float(d[5]) > 0.0:
			d[5] = float(d[5]) - delta
			alive.append(d)
			continue
		d[0] = (d[0] as Vector2) + (d[1] as Vector2) * delta
		d[3] = float(d[3]) - 700.0 * delta
		d[2] = float(d[2]) + float(d[3]) * delta
		d[4] = float(d[4]) + delta
		if float(d[2]) <= 0.0 and float(d[4]) > 0.05:
			rings.append([d[0], 0.0, 0.45])   # a tiny ripple where each drop lands
		elif float(d[4]) < 1.5:
			alive.append(d)
	drops = alive
	for r in rings:
		r[1] = float(r[1]) + delta
	rings = rings.filter(func(r): return float(r[1]) < 0.45)
	queue_redraw()

# bucket position and tilt: [offset from the hand, angle] through the swing
func _bucket_pose() -> Array:
	var off := Vector2.ZERO
	var ang := 0.0
	var t := swing_t
	if t >= 0.0:
		if t < 0.18:                                   # wind up: pull it back and up
			var u := smoothstep(0.0, 1.0, t / 0.18)
			off = Vector2(-10.0 * u, -10.0 * u)
			ang = -0.9 * u
		elif t < 0.34:                                 # swing it forward and tip it over
			var u := smoothstep(0.0, 1.0, (t - 0.18) / 0.16)
			off = Vector2(lerpf(-10.0, 18.0, u), lerpf(-10.0, -4.0, u))
			ang = lerpf(-0.9, 1.6, u)
		else:                                          # bring it back
			var u := smoothstep(0.0, 1.0, (t - 0.34) / (SWING_TIME - 0.34))
			off = Vector2(lerpf(18.0, 0.0, u), lerpf(-4.0, 0.0, u))
			ang = lerpf(1.6, 0.0, u)
	return [Vector2(off.x * side, off.y), ang * side]

func _draw_bucket(px: float):
	var pose := _bucket_pose()
	var bob: float = art.position.y + art.texture.get_height() * PIXEL_ART.PX_BIG   # 0, or -1 px on a hop
	var hand := Vector2(side * 20.0, -14.0 + bob) + (pose[0] as Vector2)
	draw_set_transform(hand, float(pose[1]), Vector2.ONE)
	var w := px * 5.0
	var l := -w / 2.0
	var ink := Color("1e2a3a")
	draw_rect(Rect2(l, -px * 4.0, w, px), ink)                                      # handle
	draw_rect(Rect2(l, -px * 4.0, px, px * 3.0), ink)
	draw_rect(Rect2(l + w - px, -px * 4.0, px, px * 3.0), ink)
	draw_rect(Rect2(l - px, -px, w + px * 2.0, px), ink)                            # rim
	if water_left > 0 or not swing_fired:                                           # the water
		draw_rect(Rect2(l, -px, w, px), Color("3f9bff"))
	draw_rect(Rect2(l, 0.0, w, px * 3.0), Color("8a96a6"))                          # body
	draw_rect(Rect2(l, 0.0, px, px * 3.0), Color("c3ccd8"))
	draw_rect(Rect2(l + px, px * 3.0, w - px * 2.0, px), Color("5a6573"))           # base
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# a ripple on the ground, drawn as a squashed ring of pixels
func _draw_ring(r: Array, px: float):
	var a := float(r[1]) / 0.45
	var radius := (8.0 + a * 34.0) * float(r[2])
	var c := to_local(r[0] as Vector2)
	var col := Color(0.8, 0.93, 1.0, 1.0 - a)
	for k in 12:
		var ang := float(k) * TAU / 12.0
		var pt := c + Vector2(cos(ang) * radius, sin(ang) * radius * 0.5)
		draw_rect(Rect2(roundf(pt.x / px) * px, roundf(pt.y / px) * px, px, px), col)

func _pick_seed(id: String):
	if id != "tomato" and int(Game.upgrades.get(id, 0)) < 1:
		message.emit("%s locked - buy seeds at the merchant" % Game.CROPS[id].name)
		return
	if id != seed_id:
		GameLog.add("GAME", "seed: " + id)
		Sfx.play("tool_swap")
	seed_id = id
	Game.seed_id = id
	bag_changed.emit()

func _interact():
	if _nearest("bin"):
		if bag.is_empty():
			message.emit("Bag is empty")
			return
		var value := 0
		var counts := {}
		for id in bag:
			value += int(Game.CROPS[id].value)
			counts[id] = int(counts.get(id, 0)) + 1
		GameLog.add("GAME", "delivered %d crops for %d coins" % [bag.size(), value])
		Sfx.play("coin_multi" if bag.size() >= 3 else "coin_sell")
		bag.clear()
		delivered_crops.emit(counts)
		delivered.emit(value)
		bag_changed.emit()
		message.emit("+%d delivered!" % value)
		return
	if _nearest("grocer"):
		grocer_requested.emit()
		return
	if _nearest("well"):
		_fill_bucket()
		return
	var plot = _nearest("plots")
	if plot == null:
		return
	if plot.is_rotten():
		plot.clear_rot()
		message.emit("Rotten! Cleared it away")
	elif plot.needs_shake():
		plot.shake()   # too much snow on it: shake it clean first, then pick it
	elif plot.shaking > 0.0:
		pass
	elif plot.is_ready():
		if bag.size() >= max_bag:
			message.emit("Bag full! Deliver to the drop off")
			return
		bag.append(plot.harvest())
		bag_changed.emit()
	elif plot.chop():
		message.emit("Chopped")

# Nearest node of a group within `reach` pixels on screen, or null.
func _nearest(group_name: String):
	var best = null
	var best_dist: float = reach
	for node in get_tree().get_nodes_in_group(group_name):
		var d: float = global_position.distance_to(node.global_position)
		if d <= best_dist:
			best = node
			best_dist = d
	return best
