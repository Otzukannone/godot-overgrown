extends Node2D
# A seagull (or a crow, on the dry lands). It flies to a planted plot, lands and eats the crop in a few seconds.
# A blank rifle shot (F, facing it) shoos it away before it finishes. level.gd spawns these.

enum State { FLY_IN, EAT, FLEE }

const PIXEL_ART := preload("res://scripts/pixel_art.gd")
const FLY_SPEED := 200.0
const FLEE_SPEED := 430.0
const EAT_TIME := 4.5
const SCARE_DIST := 90.0     # walk this close and a bird flies off by itself

var level
var kind := "gull"
var plot
var state := State.FLY_IN
var eat_left := EAT_TIME
var flee_dir := Vector2.RIGHT
var t := 0.0
var feathers: Array = []   # each: [position, velocity, life left]
var art: Sprite2D

func setup(level_node, target_plot, bird_kind := "gull"):
	level = level_node
	plot = target_plot
	kind = bird_kind

func _ready():
	add_to_group("hostile")
	z_index = 30
	art = Sprite2D.new()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * PIXEL_ART.PX
	art.texture = PIXEL_ART.gull(0, kind)
	add_child(art)

func _exit_tree():
	if is_instance_valid(level) and plot != null:
		level.claimed.erase(plot)

# still flying in towards its plot (the screen-edge "!" warning follows these)
func is_incoming() -> bool:
	return state == State.FLY_IN

func is_shootable() -> bool:
	return state != State.FLEE

# Scared off by a shot from `from_pos`: it flaps away, upward and away from the shooter.
func shoo(from_pos: Vector2):
	if state == State.FLEE:
		return
	GameLog.add("BIRD", "%s scared off" % kind)
	# The departure cue is for a bird the player can actually see. A bird shot
	# while still off-screen has already made its warning call before approaching.
	if is_on_screen():
		Sfx.play("crow_scared_off" if kind == "crow" else "seagull_scared_off")
	var away := global_position - from_pos
	_flee(Vector2(signf(away.x) if absf(away.x) > 1.0 else 1.0, -0.55))
	for i in 7:
		feathers.append([Vector2(randf_range(-12, 12), randf_range(-14, 4)),
			Vector2(randf_range(-70, 70), randf_range(-100, -20)), 0.8])

func _flee(dir: Vector2):
	state = State.FLEE
	flee_dir = dir.normalized()
	z_index = 30

func _set_frame(frame: int):
	art.texture = PIXEL_ART.gull(frame, kind)
	var px: float = PIXEL_ART.PX
	art.position = Vector2(0, -art.texture.get_height() * px / 2.0)

# True only while at least part of the bird sprite overlaps the actual viewport.
# The player weapon uses this to avoid frightening birds that are still approaching off-screen.
func is_on_screen() -> bool:
	var viewport := get_viewport()
	if viewport == null or not is_instance_valid(art) or art.texture == null:
		return false
	var sprite_rect: Rect2 = art.get_rect()
	var canvas_xform: Transform2D = art.get_global_transform_with_canvas()
	var p0: Vector2 = canvas_xform * sprite_rect.position
	var p1: Vector2 = canvas_xform * Vector2(sprite_rect.end.x, sprite_rect.position.y)
	var p2: Vector2 = canvas_xform * sprite_rect.end
	var p3: Vector2 = canvas_xform * Vector2(sprite_rect.position.x, sprite_rect.end.y)
	var min_x := minf(minf(p0.x, p1.x), minf(p2.x, p3.x))
	var max_x := maxf(maxf(p0.x, p1.x), maxf(p2.x, p3.x))
	var min_y := minf(minf(p0.y, p1.y), minf(p2.y, p3.y))
	var max_y := maxf(maxf(p0.y, p1.y), maxf(p2.y, p3.y))
	var screen_bounds := Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))
	return screen_bounds.intersects(viewport.get_visible_rect())

func _process(delta):
	if is_instance_valid(level) and (not level.running or level.shopping or level.talking):
		return
	t += delta
	_age_feathers(delta)
	if state != State.FLEE and is_instance_valid(level):
		var hero: Node2D = level.get_node("Player")
		if global_position.distance_to(hero.global_position) < SCARE_DIST:
			shoo(hero.global_position)
	match state:
		State.FLY_IN:
			_fly_in(delta)
		State.EAT:
			_eat(delta)
		State.FLEE:
			_flee_step(delta)
	queue_redraw()

func _fly_in(delta: float):
	var target: Vector2 = plot.global_position
	var to := target - global_position
	art.flip_h = to.x < 0.0
	_set_frame(int(t * 9.0) % 2)
	art.position.y += roundf(sin(t * 5.0)) * PIXEL_ART.PX
	if to.length() <= FLY_SPEED * delta:
		global_position = target
		if plot.has_crop():
			state = State.EAT
			z_index = 0
		else:
			_flee(Vector2(1.0 if randf() < 0.5 else -1.0, -0.6))
		return
	global_position += to.normalized() * FLY_SPEED * delta

func _eat(delta: float):
	eat_left -= delta
	_set_frame(2 + int(t * 3.0) % 2)
	if not plot.has_crop():     # you harvested it first
		_flee(Vector2(1.0 if randf() < 0.5 else -1.0, -0.6))
		return
	if eat_left <= 0.0:
		plot.eat()
		level.show_toast("A %s ate a crop!" % kind)
		_flee(Vector2(1.0 if randf() < 0.5 else -1.0, -0.6))

func _flee_step(delta: float):
	art.flip_h = flee_dir.x < 0.0
	_set_frame(int(t * 14.0) % 2)
	global_position += flee_dir * FLEE_SPEED * delta
	var w: float = level.world.size.x if is_instance_valid(level) else 2000.0
	if global_position.x < -300.0 or global_position.x > w + 300.0 \
			or global_position.y < -Game.PAN_EXTRA - 200.0:
		queue_free()

func _age_feathers(delta: float):
	for f in feathers:
		f[0] += f[1] * delta
		f[1].y += 160.0 * delta
		f[2] -= delta
	feathers = feathers.filter(func(f): return f[2] > 0.0)

func _draw():
	var px: float = PIXEL_ART.PX
	for f in feathers:
		var p: Vector2 = f[0]
		draw_rect(Rect2(roundf(p.x / px) * px, roundf(p.y / px) * px, px, px), Color.WHITE)
	if state == State.EAT and int(t * 4.0) % 2 == 0:   # a blinking warning above its head
		draw_rect(Rect2(-3, -92, 6, 16), Color("e23b2e"))
		draw_rect(Rect2(-3, -70, 6, 6), Color("e23b2e"))
