extends CharacterBody2D

signal delivered(value)       # coins for everything in the bag
signal message(text)          # short hint for the HUD
signal bag_changed
signal grocer_requested
signal shot_fired(power)

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const RIFLE_RELOAD := 5.0      # seconds between shots
const AIM_CONE_DEG := 40.0     # a bird must be this close to straight ahead
const SWAY_RANGE := 230.0      # plants this close lean away from the blast
const AIM_RANGE := 1300.0      # the blast carries far; birds also flee if you just walk up
const EJECT_AT := 0.12         # the empty shell pops out this far into the holstering
# raise = seconds to draw (you stand still, then it fires), holster = seconds to put it away
# (you can walk meanwhile), muzzle = how far in front of you the smoke starts, puffs = size of
# the smoke cloud, power = shake and blast strength, hip / aim = where the gun is drawn
const WEAPONS := {
	"rifle": {"raise": 0.4, "holster": 0.45, "muzzle": 62.0, "puffs": 38, "speed": 330.0,
		"power": 1.0, "hip": Vector2(10, -10), "aim": Vector2(30, -26), "brass": false},
	"revolver": {"raise": 0.3, "holster": 0.4, "muzzle": 44.0, "puffs": 22, "speed": 230.0,
		"power": 0.6, "hip": Vector2(10, -8), "aim": Vector2(26, -24), "brass": true},
}
const STEP_EVERY := 0.32       # seconds between footstep sounds (faster boots = quicker steps)
const R_IDLE := 0
const R_RAISE := 1
const R_HOLSTER := 2

@export var speed := 170.0
@export var reach := 70.0
var bag: Array[String] = []   # crop ids, e.g. ["tomato", "corn"]
var max_bag := 4
var speed_mul := 1.0
var seed_id := "tomato"
var frozen := false           # true while a shop is open
var bounds := Rect2()         # set by level.gd
var art: Sprite2D
var walk_time := 0.0
var step_timer := 0.0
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
	if frozen:
		return
	# while the rifle comes up you stand your ground
	var dir := Vector2.ZERO
	if rstate != R_RAISE:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector2(dir.x, dir.y * 0.6) * speed * speed_mul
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
		step_timer -= delta * speed_mul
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
	if frozen:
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
	if event.is_action_pressed("plant"):
		var plot = _nearest("plots")
		if plot:
			plot.plant(seed_id)
	elif event.is_action_pressed("interact"):
		_interact()

# F: take the rifle out, fire, put it away. Only when it has reloaded and isn't already out.
func _start_fire():
	if not has_rifle or rstate != R_IDLE:
		return
	if reload_left > 0.0:
		message.emit("Reloading... %ds" % ceili(reload_left))
		return
	rstate = R_RAISE
	rtime = 0.0

func _step_rifle(delta: float):
	if rstate == R_RAISE:
		rtime += delta
		if rtime >= float(WEAPONS[weapon]["raise"]):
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
	else:
		up = 1.0 - smoothstep(0.0, 1.0, rtime / float(WEAPONS[weapon]["holster"]))
		kick = maxf(0.0, 1.0 - rtime / 0.14) * 0.3
	var w: Dictionary = WEAPONS[weapon]
	var hip: Vector2 = w["hip"]
	var aim: Vector2 = w["aim"]
	hip.x *= side
	aim.x *= side
	rifle_art.position = hip.lerp(aim, up) + Vector2(0.0, bob)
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
	for sh in shells:
		_draw_shell(sh, px)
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
		for id in bag:
			value += int(Game.CROPS[id].value)
		GameLog.add("GAME", "delivered %d crops for %d coins" % [bag.size(), value])
		Sfx.play("coin_multi" if bag.size() >= 3 else "coin_sell")
		bag.clear()
		delivered.emit(value)
		bag_changed.emit()
		message.emit("+%d delivered!" % value)
		return
	if _nearest("grocer"):
		grocer_requested.emit()
		return
	var plot = _nearest("plots")
	if plot == null:
		return
	if plot.is_ready():
		if bag.size() >= max_bag:
			message.emit("Bag full! Deliver to the bin")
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
