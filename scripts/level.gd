extends Node2D

const PLOT_SCENE := preload("res://scenes/plot.tscn")
const CAMERA_SCRIPT := preload("res://scripts/camera.gd")
const COIN_PER_TOMATO := 10
const HORIZON := 290.0       # where the backdrop ends and the ground starts
const FIELD_TOP := 380.0     # where the field starts on screen
const SIDE_MARGIN := 380.0   # grass left and right of the field
const CLIFF_GAP := 230.0     # field edge to the cliff edge (the path runs between)
const SOIL_COLOR := Color("5d3719")
const UI := preload("res://scripts/ui_kit.gd")
const GROCER_UI := preload("res://scripts/grocer_ui.gd")
const VISTA_FX := preload("res://scripts/vista_fx.gd")
const WEATHER_FX := preload("res://scripts/weather_fx.gd")
const DIALOGUE_UI := preload("res://scripts/dialogue.gd")
const HUD_KIT := preload("res://scripts/hud.gd")
const END_MENU := preload("res://scripts/end_menu.gd")
const PAUSE_MENU := preload("res://scripts/pause_menu.gd")
const PAUSE_SETTINGS := preload("res://scripts/pause_settings.gd")
const FENCE_FX := preload("res://scripts/fence_fx.gd")
const TERRAIN_FX := preload("res://scripts/terrain_fx.gd")
const GULL := preload("res://scripts/hostile.gd")
const GUN_HUD := preload("res://scripts/gun_hud.gd")
const BIRD_WARNING := preload("res://scripts/bird_warning.gd")
const STALL := preload("res://scripts/stall.gd")
const STALL_DROP := 65.0      # the stalls stand a bit lower so they do not hide the crops
const MORTARS := preload("res://scripts/mortars.gd")

@export var time_limit := 60.0
@export var target_coins := 80
@export var cols := 3
@export var rows := 3
@export var plot_spacing := 100.0

var coins := 0  # crop-value score for this run; it is not wallet money
var time_left := 0.0
var running := true
var world := Rect2()

var base_weather := "clear"
var rain_timer := 0.0
var plot_cells := {}          # grid cells that hold a plot (mud/snow only slows you there)
var ground_slow := 1.0       # weather slowdown on the plots
var objective := {}          # suggested objective {crop: amount}, empty = none
var obj_have := {}           # {crop: delivered so far}
var played := 0.0            # seconds of match played, drives the weather plan
var plan: Array = []
var lb := {}                  # grocer items bought during this level
var ab := {}                  # one-shot boosts from the merchant
var shopping := false         # true while the grocer list is open
var grocer_ui: Control
var hud
var toast_label: Label
var toast_time := 0.0
var tint: ColorRect
var theme_id := "green"
var ambience_id := "green"   # which stage loop (Sfx.AMBIENCE): the theme's, unless the level says "ambience"
var theme := {}
var fx
var flash_rect: ColorRect
var flash := 0.0
var bolt_timer := 8.0
var last_weather := ""
var talking := false          # true while a dialogue is open
var talk_kind := ""
var dialogue: Control
var end_menu: Control
var pause_menu: Control
var pause_settings: Control
var cam
var hostile_cfg := {}         # from the level data, e.g. seagulls on the island
var hostile_timer := 0.0
var hostile_audio_indices := {"gull": 0, "crow": 0}  # alternates arrival calls per species
var claimed := {}             # plots a bird is already after
var gear_shown := false       # the rifle cutscene has played
var fence_x := 0.0            # where the fence starts (at the cliff)
var cells := {}               # which grid cells hold a plot: Vector2i -> true
var end_kind := "win"
var end_result := {}
var watering := false         # dry map: plots start dry, bucket + well (from the level data)

func _ready():
	var data = Game.LEVELS[Game.current_level]
	time_limit = data.time
	target_coins = data.target
	var layout: Array = data.get("layout", [])
	if layout.is_empty():
		cols = int(data.get("cols", cols))
		rows = int(data.get("rows", rows))
	else:
		rows = layout.size()
		cols = 1
		for line in layout:
			cols = maxi(cols, str(line).length())
	cols = clampi(cols, 1, Game.MAX_COLS)
	rows = clampi(rows, 1, Game.MAX_ROWS)
	cells = _plot_cells(data, layout)
	watering = bool(data.get("watering", false))
	theme_id = str(data.get("theme", "green"))
	theme = Game.THEMES[theme_id]
	ambience_id = str(data.get("ambience", theme_id))
	$Player.set_character(theme_id)
	_build_world()  # must run before the plots are added
	# Plots sit on a flat square grid; FieldPlane squashes and slants it.
	for row in rows:
		for col in cols:
			if not cells.has(Vector2i(col, row)):
				continue   # a gap in a scattered field
			var plot = PLOT_SCENE.instantiate()
			plot.grow_time = data.grow
			plot.crop_parent = self
			plot.level = self
			plot.rim_color = theme.rim
			plot.body_color = theme.soil
			plot.position = Vector2(col, row) * plot_spacing
			$FieldPlane/Plots.add_child(plot)
			plot_cells[Vector2i(col, row)] = true

	_add_camera()

	$Player.delivered.connect(_on_delivered)
	$Player.delivered_crops.connect(_on_crops_delivered)
	# a retry (R / pause menu) keeps the goal it had; a fresh start rolls a new one
	var kept: Dictionary = Game.last_objective
	if Game.skip_intro_once and int(kept.get("level", -1)) == Game.current_level:
		objective = kept.goal
	else:
		objective = Game.roll_objective(Game.current_level)
	Game.last_objective = {"level": Game.current_level, "goal": objective}
	for id in objective:
		obj_have[id] = 0
	if not objective.is_empty():
		GameLog.add("GAME", "suggested objective: %s" % Game.objective_text(objective))
	time_left = time_limit
	$HUD/MessageLabel.visible = false
	_setup_systems(data)
	_update_hud()

func _build_world():
	var screen := get_viewport_rect().size
	# the field on the flat grid, including half a plot around the edge
	var flat := Rect2(Vector2.ONE * -plot_spacing / 2.0, Vector2(cols, rows) * plot_spacing)
	# the same field after FieldPlane has squashed and slanted it
	var to_level: Transform2D = $FieldPlane.transform * $FieldPlane/Plots.transform
	var field: Rect2 = to_level * flat
	var spawn_y := FIELD_TOP + field.size.y + 70.0

	world.size.x = maxf(screen.x, field.size.x + SIDE_MARGIN * 2.0)
	world.size.y = maxf(screen.y, spawn_y + 135.0)

	# move the field: centred sideways, starting at FIELD_TOP
	var target := Vector2((world.size.x - field.size.x) / 2.0, FIELD_TOP)
	var shift := target - field.position
	$FieldPlane.position += shift

	# stretch the backgrounds to cover the whole map
	$Vista.size.x = world.size.x
	$DistantBG.size.x = world.size.x
	var ground := get_node_or_null("Ground") as ColorRect
	if ground == null:  # no Ground in the scene, so make one
		ground = ColorRect.new()
		ground.color = theme.ground
		ground.position.y = HORIZON
		ground.z_index = -11
		add_child(ground)
	ground.size = Vector2(world.size.x, world.size.y - ground.position.y)
	var plane_ground := get_node_or_null("FieldPlane/Ground") as ColorRect
	if plane_ground:
		plane_ground.visible = false   # the level-wide ground above replaces it

	# player and bin go just below the middle of the last row
	var bottom_middle: Vector2 = to_level * Vector2(flat.get_center().x, flat.end.y) + shift
	$Player.position = Vector2(bottom_middle.x, spawn_y)
	# the drop off is a stall one plot big: walk up to it, press E
	var bin_spot: Vector2 = $Player.position + Vector2(350, STALL_DROP)
	var bin: Node2D = $Bin
	bin.position = bin_spot
	_make_stall("drop", bin_spot)

	# cliff on the left and a dirt path in from the top left, drawn flat on the plane
	var plots: Node2D = $FieldPlane/Plots
	var terrain = TERRAIN_FX.new()
	terrain.theme_id = theme_id
	terrain.ground = Color(theme.ground)
	var xe := -plot_spacing * 0.5 - CLIFF_GAP                  # cliff edge (flat x)
	var y_top: float = plots.to_local(Vector2(0, HORIZON)).y
	var y_bot: float = plots.to_local(Vector2(0, world.size.y + 60.0)).y
	var x_far := xe - 3000.0
	terrain.cliff = PackedVector2Array([
		Vector2(xe, y_top), Vector2(xe, y_bot), Vector2(x_far, y_bot), Vector2(x_far, y_top)])
	var y_path: float = plots.to_local(Vector2(0, HORIZON + 62.0)).y
	var x_path := -plot_spacing * 0.5 - 52.0
	terrain.path_pts = PackedVector2Array([
		Vector2(xe + 4.0, y_path), Vector2(x_path, y_path),
		Vector2(x_path, (rows - 0.5) * plot_spacing + 10.0)])
	plots.add_child(terrain)
	plots.move_child(terrain, 0)

	# the screen x of the cliff edge at the top and the bottom (it slants like the plots)
	var sx_top: float = (plots.get_global_transform() * Vector2(xe, y_top)).x
	var sx_bot: float = (plots.get_global_transform() * Vector2(xe, y_bot)).x
	var left := maxf(sx_top, sx_bot) + 40.0
	_make_grocer(Vector2(maxf($Player.position.x - 300.0, left + 10.0), spawn_y + STALL_DROP))
	if watering:
		_make_well($Player.position + Vector2(175, 0))
	# the fence starts at the cliff
	fence_x = sx_top

	# player walks from the cliff edge to the right end, horizon to the bottom
	$Player.bounds = Rect2(left, HORIZON + 14.0, world.size.x - left - 14.0,
			world.size.y - HORIZON - 28.0)

# the lighter soil under the plots, sized from cols and rows
func _add_soil():
	# draw order: grass at the back, then soil, then plots
	var ground := get_node_or_null("Ground") as CanvasItem
	if ground:
		ground.z_index = -10
	$FieldPlane.z_index = 0

	var soil := Polygon2D.new()
	var start := Vector2.ONE * -plot_spacing * 0.6
	var end := start + Vector2(cols, rows) * plot_spacing + Vector2.ONE * plot_spacing * 0.2
	soil.polygon = PackedVector2Array([
		start, Vector2(end.x, start.y), end, Vector2(start.x, end.y)])
	soil.color = SOIL_COLOR
	soil.z_index = -1
	$FieldPlane/Plots.add_child(soil)
	print("soil added: ", cols, "x", rows)

func _add_camera():
	cam = Camera2D.new()
	cam.set_script(CAMERA_SCRIPT)
	add_child(cam)
	cam.setup($Player, world)

func _process(delta):
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 2.0)
	if flash_rect:
		flash_rect.color.a = flash * 0.6 if Game.options.get("flash", true) else 0.0
	if toast_time > 0.0:
		toast_time -= delta
		toast_label.modulate.a = clampf(toast_time / 0.5, 0.0, 1.0)
	if not running or shopping or talking:
		return
	if rain_timer > 0.0:
		rain_timer = maxf(0.0, rain_timer - delta)
	played += delta
	_apply_plan()
	var now := weather()
	if now != last_weather:
		last_weather = now
		_refresh_stats()   # mud in a storm changes your speed
		Sfx.play_ambience(ambience_id, now)
	if now == "storm":
		bolt_timer -= delta
		if bolt_timer <= 0.0:
			flash = 1.0
			bolt_timer = randf_range(6.0, 14.0)
			_play_storm_thunder()
	if not hostile_cfg.is_empty():
		hostile_timer -= delta
		if hostile_timer <= 0.0:
			hostile_timer = _spawn_hostiles()
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	_update_hud()


# Thunder is heard after the lightning flash. The chosen clip conveys how far away
# the strike is; each OGG is a long rumble rather than a short click.
func _play_storm_thunder():
	var roll := randf()
	if roll < 0.18:
		Sfx.play("thunder_close", randf_range(0.12, 0.28))
	elif roll < 0.62:
		Sfx.play("thunder_mid", randf_range(0.45, 0.85))
	else:
		Sfx.play("thunder_distant", randf_range(1.0, 1.65))

# A flock of gulls heads for planted plots. Returns the seconds until the next flock.
func _spawn_hostiles() -> float:
	var options: Array = []
	for plot in get_tree().get_nodes_in_group("plots"):
		if plot.has_crop() and not claimed.has(plot):
			options.append(plot)
	if options.is_empty():
		return 3.0   # nothing planted yet, try again soon
	options.shuffle()
	var count := mini(randi_range(1, int(hostile_cfg.get("flock", 2))), options.size())
	var bird_kind := str(hostile_cfg.get("kind", "gull"))
	for i in count:
		var target = options[i]
		claimed[target] = true
		var gull = GULL.new()
		gull.setup(self, target, bird_kind)
		add_child(gull)
		var side := -1.0 if randf() < 0.5 else 1.0
		gull.global_position = target.global_position + Vector2(
			side * randf_range(800.0, 1000.0), -randf_range(380.0, 520.0))
		_play_bird_arrival_call(bird_kind, i)
	show_toast("%s! Press F to scare them off" %
		("Crows" if bird_kind == "crow" else "Seagulls"))
	return float(hostile_cfg.get("every", 16.0)) * randf_range(0.8, 1.2)

# A bird calls while it is still off-screen and flying toward the field. There are
# no routine calls after it arrives; the only later bird sound is its scared-off cue.
func _play_bird_arrival_call(bird_kind: String, flock_index: int) -> void:
	var species := "crow" if bird_kind == "crow" else "gull"
	var audio_prefix := "crow" if species == "crow" else "seagull"
	var call_index := int(hostile_audio_indices.get(species, 0))
	var variant := "a" if call_index % 2 == 0 else "b"
	hostile_audio_indices[species] = call_index + 1
	# A small stagger lets each member of a flock be heard separately, but both
	# warnings still happen well before the birds reach the visible play area.
	Sfx.play("%s_call_%s" % [audio_prefix, variant], float(flock_index) * 0.45)

func _on_delivered(value):
	coins += value
	_update_hud()

# counts = {"corn": 3, ...} what the bag held at the bin
func _on_crops_delivered(counts: Dictionary):
	if objective.is_empty():
		return
	var was_done := _objective_done()
	for id in objective:
		obj_have[id] = int(obj_have[id]) + int(counts.get(id, 0))
	if not was_done and _objective_done():
		var reward := Game.objective_reward(Game.current_level)
		show_toast("Objective complete! +%d coins on level clear" % reward)
		Sfx.play("coin_multi")
	_update_hud()

func _objective_done() -> bool:
	for id in objective:
		if int(obj_have[id]) < int(objective[id]):
			return false
	return not objective.is_empty()

# "Tomatoes 3/8  Corn 2/6" for the HUD
func _objective_line() -> String:
	var parts: Array = []
	for id in objective:
		parts.append("%s %d/%d" % [Game.crop_plural(str(id)).capitalize(),
			mini(int(obj_have[id]), int(objective[id])), int(objective[id])])
	return "  ".join(parts)

func _finish():
	running = false
	Sfx.stop_ambience(1.0)
	$Player.set_physics_process(false)
	$Player.set_process_unhandled_input(false)
	$HUD/MessageLabel.visible = false

	var cleared := coins >= target_coins
	var earned := Game.stars_for(coins, target_coins)
	var key := str(Game.current_level)
	var before := int(Game.stars.get(key, 0))
	var paid_before := int(Game.payout_stars.get(key, 0))
	Game.stars[key] = max(earned, before)

	# Crop value is the score only. The first successful clear pays the full
	# stage completion payout (the 3-star amount), even if fewer than 3 stars
	# were earned. Successful replays pay the 1-star base plus any unclaimed
	# higher-star increments. Side-objective money is a separate clear bonus.
	var first_clear := cleared and before == 0
	var base_payout := 0
	var star_bonus := 0
	var objective_bonus := 0
	var banked := 0
	if cleared:
		if first_clear:
			base_payout = Game.level_payout(Game.current_level, 3)
		else:
			base_payout = Game.level_payout(Game.current_level, 1)
			star_bonus = Game.level_star_upgrade_bonus(Game.current_level, paid_before, earned)
		objective_bonus = Game.objective_reward(Game.current_level) if _objective_done() else 0
		banked = base_payout + star_bonus + objective_bonus
		Game.money += banked
		Game.payout_stars[key] = maxi(paid_before, earned)
	Game.save_game()

	end_kind = "win" if cleared else "fail"
	end_result = {
		"cleared": cleared, "stars": earned, "coins": coins, "target": target_coins,
		"objective_text": _objective_line(), "objective_done": _objective_done(),
		"objective_reward": objective_bonus,
		"first_clear": first_clear, "base_payout": base_payout, "star_bonus": star_bonus,
		"banked": banked, "has_next": Game.current_level < Game.LEVELS.size() - 1,
		"has_dialogue": false,
	}
	# the end dialogue plays by itself only the first time you clear a level
	if cleared and before == 0:
		_start_talk(end_kind)
	else:
		_show_end_menu()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel") and not shopping and not talking:
		if running:
			_open_pause()   # Esc in a match: pause menu (select level / retry / finish)
		else:
			get_tree().change_scene_to_file("res://scenes/level_select.tscn")
	elif not running and event.is_action_pressed("restart"):
		Game.skip_intro_once = true
		get_tree().reload_current_scene()

func _update_hud():
	$HUD/CoinLabel.text = "Score: %d / %d" % [coins, target_coins]
	$HUD/TimeLabel.text = "Time: %d" % int(ceil(time_left))
	if hud == null:
		return
	var p = $Player
	hud.set_time(time_left)
	hud.set_coins(coins, target_coins)
	hud.set_bag(p.bag.size(), p.max_bag)
	hud.set_seed(p.seed_id)
	hud.set_bucket(p.water_enabled, p.water_left, p.water_cap)
	var w := weather()
	var weather_text := w.replace("_", " ").to_upper()
	if rain_timer > 0.0 and w == "rain":
		weather_text += "  %ds" % int(ceil(rain_timer))
	hud.set_weather(weather_text)
	hud.set_objective(_objective_line(), _objective_done())
	var goal: Color = Game.WEATHER_TINT.get(w, Color(0, 0, 0, 0))
	tint.color = tint.color.lerp(goal, 0.08)   # fades between weathers
	fx.mode = w

# ---------- merchant upgrades, weather, grocer ----------
func _setup_systems(data: Dictionary):
	base_weather = str(data.get("weather", "clear"))
	plan = data.get("weather_plan", [])
	_apply_plan()
	ab = Game.take_boosts()
	if ab.get("time", false):
		time_left += 20.0
	var p = $Player
	p.seed_id = Game.seed_id
	p.message.connect(show_toast)
	p.bag_changed.connect(_update_hud)
	p.grocer_requested.connect(_open_grocer)
	p.water_changed.connect(_update_hud)
	p.water_enabled = watering
	p.shot_fired.connect(func(power: float): cam.shake(12.0 * power, 0.3))
	hostile_cfg = data.get("hostiles", {})
	if not hostile_cfg.is_empty():
		# Load the bird clips before the first flock so its warning call starts promptly.
		Sfx.preload_bird_audio()
		p.set_rifle(true, str(hostile_cfg.get("weapon", "rifle")))
		hostile_timer = float(hostile_cfg.get("first", 15.0))
	var mortar_cfg: Dictionary = data.get("mortars", {})
	if not mortar_cfg.is_empty():
		var mortars = MORTARS.new()   # shells from the top right (the Battleground)
		mortars.setup(self, mortar_cfg)
		add_child(mortars)

	var tint_layer := CanvasLayer.new()
	tint_layer.layer = 0
	add_child(tint_layer)
	var theme_tint := ColorRect.new()
	theme_tint.color = theme.tint
	theme_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint_layer.add_child(theme_tint)
	theme_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint = ColorRect.new()
	tint.color = Color(0, 0, 0, 0)   # starts clear (a new ColorRect is white!)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint_layer.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx = WEATHER_FX.new()
	fx.ambient = "embers" if theme_id == "battle" else ""
	fx.visible = bool(Game.options.get("weather_fx", true))   # Options: weather effects
	tint_layer.add_child(fx)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint_layer.add_child(flash_rect)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	var talk_layer := CanvasLayer.new()
	talk_layer.layer = 10
	add_child(talk_layer)
	dialogue = DIALOGUE_UI.new()
	dialogue.finished.connect(_on_dialogue_finished)
	talk_layer.add_child(dialogue)
	end_menu = END_MENU.new()
	end_menu.retry.connect(_on_retry)
	end_menu.next_level.connect(_on_next_level)
	end_menu.select_level.connect(_on_select_level)
	end_menu.play_dialogue.connect(_on_replay_dialogue)
	end_menu.open_shop.connect(_on_open_shop)
	talk_layer.add_child(end_menu)
	pause_menu = PAUSE_MENU.new()
	pause_menu.select_level.connect(_on_select_level)
	pause_menu.retry.connect(_on_retry)
	pause_menu.finish.connect(_on_pause_finish)
	pause_menu.resume.connect(_close_pause)
	pause_menu.settings.connect(_on_pause_settings)
	talk_layer.add_child(pause_menu)
	if not Game.return_end.is_empty():
		_restore_end_menu.call_deferred()
	elif Game.skip_intro_once:
		Game.skip_intro_once = false
		if not objective.is_empty():   # no intro on a retry, so remind them here
			show_toast.call_deferred("Suggested objective: %s (+%d on clear)" %
				[Game.objective_text(objective), Game.objective_reward(Game.current_level)])
		Sfx.play("level_start")
	else:
		_start_talk.call_deferred("intro")

	$HUD/CoinLabel.visible = false
	$HUD/TimeLabel.visible = false
	hud = HUD_KIT.new()
	$HUD.add_child(hud)
	if not hostile_cfg.is_empty():
		var gun := GUN_HUD.new()
		gun.player = $Player
		$HUD.add_child(gun)
		var warning := BIRD_WARNING.new()   # a "!" on the screen edge for birds still on their way
		warning.level = self
		$HUD.add_child(warning)
	toast_label = UI.label("", 32, Color.WHITE, 8)
	UI.place(toast_label, 240, 560, 800, 50)
	toast_label.modulate.a = 0.0
	$HUD.add_child(toast_label)

	grocer_ui = GROCER_UI.new()
	grocer_ui.level = self
	grocer_ui.closed.connect(_close_grocer)
	$HUD.add_child(grocer_ui)
	_refresh_stats()
	Sfx.play_ambience(ambience_id, weather())

func weather() -> String:
	if base_weather == "storm" or base_weather == "snow":
		return base_weather
	if rain_timer > 0.0:
		return "rain"
	return base_weather

# The level's forecast: the last step whose start time has passed is the weather now.
func _apply_plan():
	for step in plan:
		if played >= float(step[0]):
			base_weather = str(step[1])

# Replaces the grey placeholder bands with the animated sky for this theme.
func _build_backdrop():
	$Vista.color = theme.sky
	$Vista.position.y = -Game.PAN_EXTRA
	$Vista.size.y = HORIZON + Game.PAN_EXTRA
	$DistantBG.visible = false
	for k in ["back", "front"]:
		var v = VISTA_FX.new()
		v.theme_id = theme_id
		v.crows = bool(Game.LEVELS[Game.current_level].get("vista_crows", false))
		v.train = bool(Game.LEVELS[Game.current_level].get("vista_train", false))
		v.layer = k
		v.z_index = -29 if k == "back" else -19
		v.position = Vector2(0, -Game.PAN_EXTRA)
		v.size = Vector2(world.size.x, HORIZON + 10.0 + Game.PAN_EXTRA)
		add_child(v)
	# the fence along the back of the main plow
	var fence = FENCE_FX.new()
	fence.theme_id = theme_id
	fence.z_index = -10
	fence.position = Vector2(fence_x, HORIZON - 44.0)
	fence.size = Vector2(world.size.x - fence_x, 80.0)
	add_child(fence)

# Which cells get a plot. "layout" wins; otherwise "scatter" removes a share at random.
func _plot_cells(data: Dictionary, layout: Array) -> Dictionary:
	var result := {}
	if not layout.is_empty():
		for r in layout.size():
			var line := str(layout[r])
			for c in line.length():
				if line[c] == "#":
					result[Vector2i(c, r)] = true
	else:
		var scatter := float(data.get("scatter", 0.0))
		if scatter <= 0.0:
			for r in rows:
				for c in cols:
					result[Vector2i(c, r)] = true
		else:
			result = _grouped_cells(int(data.get("seed", 1)), scatter)
	if result.is_empty():
		result[Vector2i(0, 0)] = true
	return result

# Plots in blocks (groups) with open ground between them. "scatter" is the share of
# cells left empty. Blocks are 1-5 wide and 1-3 deep and never touch each other.
func _grouped_cells(seed_value: int, scatter: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var wanted := int(round(cols * rows * (1.0 - scatter)))
	var best := {}
	for attempt in 12:
		var result := {}
		for _try in 300:
			if result.size() >= wanted:
				break
			var w := rng.randi_range(1, mini(cols, 5))
			var h := rng.randi_range(1, mini(rows, 3))
			var x0 := rng.randi_range(0, cols - w)
			var y0 := rng.randi_range(0, rows - h)
			var free := true
			for yy in range(y0 - 1, y0 + h + 1):
				for xx in range(x0 - 1, x0 + w + 1):
					if result.has(Vector2i(xx, yy)):
						free = false
			if free:
				for yy in range(y0, y0 + h):
					for xx in range(x0, x0 + w):
						result[Vector2i(xx, yy)] = true
		if result.size() > best.size():
			best = result
		if best.size() >= wanted:
			break
	return best

# How fast crops grow right now (upgrades x weather x grocer mix).
# `wet` = the plot was splashed with the bucket. On a dry map a plot that was not is parched.
func grow_mul(wet := false) -> float:
	var m := 1.0 + 0.06 * int(Game.upgrades.get("fert", 0))
	var w := weather()
	var factor := float(Game.WEATHER_GROW.get(w, 1.0))
	if wet:
		factor = maxf(factor, Game.WATER_GROW)   # a splash from the bucket beats a dry sky
	elif watering:
		factor *= Game.PARCHED_GROW              # dry soil: barely anything grows
	m *= factor
	if lb.get("fert", false):
		m *= 1.25
	return m

func ground_mul_at(world_pos: Vector2) -> float:
	if ground_slow >= 1.0:
		return 1.0
	var local: Vector2 = $FieldPlane/Plots.to_local(world_pos)
	var cell := Vector2i(roundi(local.x / plot_spacing), roundi(local.y / plot_spacing))
	return ground_slow if plot_cells.has(cell) else 1.0

func _refresh_stats():
	var m := 1.0 + 0.06 * int(Game.upgrades.get("boots", 0))
	if ab.get("drink", false):
		m *= 1.12
	if lb.get("shoes", false):
		m *= 1.15
	ground_slow = 1.0
	if weather() == "storm":
		ground_slow = 0.8   # mud, on the plots only
	elif weather() == "snow":
		ground_slow = 0.9   # snow drifts, on the plots only
	$Player.speed_mul = m
	$Player.ground_mul = Callable(self, "ground_mul_at")
	$Player.water_cap = Game.BUCKET_BASE + int(Game.upgrades.get("bucket", 0))
	$Player.water_left = mini($Player.water_left, $Player.water_cap)
	$Player.max_bag = 4 + int(Game.upgrades.get("bag", 0)) + (2 if lb.get("bag", false) else 0)
	_update_hud()

func show_toast(text: String):
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_time = 2.2

func wallet() -> int:
	return Game.money

func _open_grocer():
	if not running or shopping or talking:
		return
	shopping = true
	$Player.frozen = true
	# Pause the complete scene tree so crops cannot grow, ripen, rot, or accumulate snow.
	# GrocerUI uses PROCESS_MODE_ALWAYS so it remains interactive on top of the pause.
	get_tree().paused = true
	grocer_ui.open()

func _close_grocer():
	shopping = false
	$Player.frozen = false
	get_tree().paused = false

# Which GROCER entries this level sells: the rain items, except in the snow.
func grocer_indices() -> Array:
	var snowy := base_weather == "snow"
	for step in plan:
		if str(step[1]) == "snow":
			snowy = true
	var list: Array = []
	for i in Game.GROCER.size():
		var id: String = Game.GROCER[i].id
		# Rain support is disabled for this build; its definitions remain in Game.GROCER.
		if id == "pawang" or id == "air":
			continue
		if snowy and (id == "pawang" or id == "air"):
			continue
		list.append(i)
	return list

func grocer_status(i: int) -> String:
	var item: Dictionary = Game.GROCER[i]
	if item.get("once", false) and lb.get(item.id, false):
		return "ACTIVE"
	return "%d coins" % int(item.price)

# Buys GROCER[i] and returns the message to show in the list.
func buy_grocer(i: int) -> String:
	var item: Dictionary = Game.GROCER[i]
	var id: String = item.id
	# Retained for future reconfiguration, but disabled in the current build.
	if id == "pawang" or id == "air":
		return "Rain support is temporarily unavailable"
	if item.get("once", false) and lb.get(id, false):
		return "Already active this level"
	if Game.money < int(item.price):
		return "Not enough coins"
	var msg := "Bought: " + str(item.name)
	if id == "pawang" or id == "air":
		if weather() == "rain" or weather() == "storm":
			return "It is already raining!"
		Game.money -= int(item.price)
		if id == "air" or randf() < 0.4:
			rain_timer = 20.0
			msg = "Rain incoming! (20s)"
		else:
			msg = "The Pawang failed... sky stays dry."
	else:
		Game.money -= int(item.price)
		lb[id] = true
		if id == "time":
			time_left += 20.0
	Game.save_game()
	_refresh_stats()
	return msg

# The grocer's stall. The pad node is only the spot the player interacts with.
func _make_grocer(spot: Vector2):
	var pad := Node2D.new()
	pad.add_to_group("grocer")
	pad.position = spot
	add_child(pad)
	_make_stall("grocer", spot)

# The building itself (art and collision), see stall.gd.
func _make_stall(kind: String, spot: Vector2):
	var stall = STALL.new()
	stall.kind = kind
	stall.position = spot + Vector2(0, STALL.SORT_Y)
	add_child(stall)

# A blue pad with a water mark: stand on it and press E to fill the bucket.
func _make_well(spot: Vector2):
	var pad := Node2D.new()
	pad.add_to_group("well")
	var rim := ColorRect.new()
	rim.color = Color(0.08, 0.22, 0.42)
	rim.position = Vector2(-60, -60)
	rim.size = Vector2(120, 120)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(rim)
	var body := ColorRect.new()
	body.color = Color(0.25, 0.58, 0.95)
	body.position = Vector2(-40, -40)
	body.size = Vector2(80, 80)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(body)
	for i in 3:   # three light ripples
		var ripple := ColorRect.new()
		ripple.color = Color(0.72, 0.89, 1.0)
		ripple.position = Vector2(-26 + i * 6, -22 + i * 22)
		ripple.size = Vector2(40, 6)
		ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(ripple)
	$FieldPlane.add_child(pad)
	pad.position = $FieldPlane.to_local(spot)
	_make_sign("WELL", spot)

# Standing text above a pad so you can tell what it is.
func _make_sign(text: String, spot: Vector2):
	var sign_label := UI.label(text, 24, Color.WHITE, 6)
	UI.place(sign_label, spot.x - 80.0, spot.y - 56.0, 160, 32)
	add_child(sign_label)


# ---------- dialogue and end menu ----------
# kind is "intro", "win" or "fail". The camera looks up at the sky while people talk.
func _start_talk(kind: String):
	var d: Dictionary = Game.DIALOGUE.get(Game.current_level, {})
	var lines: Array = d.get(kind, []).duplicate()
	if kind == "intro" and not objective.is_empty():
		lines.append(Game.objective_briefing(Game.current_level, objective))
	talk_kind = kind
	if lines.is_empty():
		_after_talk()
		return
	talking = true
	$Player.frozen = true
	if kind == "intro":
		await get_tree().create_timer(0.5).timeout   # a moment of the normal view first
	$HUD.visible = false
	cam.look_up(true)
	await get_tree().create_timer(0.5).timeout
	dialogue.play(d, lines, theme_id)

func _on_dialogue_finished():
	# the island's intro is followed by a short rifle cutscene
	var d: Dictionary = Game.DIALOGUE.get(Game.current_level, {})
	if talk_kind == "intro" and d.has("gear") and not gear_shown:
		gear_shown = true
		dialogue.play(d, d.gear, theme_id, str(d.get("gear_item", "rifle")))
		return
	cam.look_up(false)
	await get_tree().create_timer(0.7).timeout
	talking = false
	$HUD.visible = true
	_after_talk()

func _after_talk():
	if talk_kind == "intro":
		Sfx.play("level_start")
		$Player.frozen = false
		if gear_shown:
			show_toast("Ready! Press F to fire")
	else:
		# The first successful clear of Level 6 flows straight into the epilogue.
		# The story flag is saved when the sequence finishes (or is skipped).
		if talk_kind == "win" and Game.current_level == Game.LEVELS.size() - 1 and not Game.epilogue_seen:
			Game.story_kind = "epilogue"
			Game.after_prologue = "res://scenes/level_select.tscn"
			get_tree().change_scene_to_file(Game.PROLOGUE_SCENE)
			return
		_show_end_menu()

func _show_end_menu():
	var d: Dictionary = Game.DIALOGUE.get(Game.current_level, {})
	var lines: Array = d.get(end_kind, [])
	end_result["has_dialogue"] = not lines.is_empty()
	end_menu.open(end_result)

func _on_replay_dialogue():
	end_menu.close()
	_start_talk(end_kind)

func _on_retry():
	get_tree().paused = false
	Game.skip_intro_once = true
	get_tree().reload_current_scene()

# ---------- pause menu ----------
# The whole tree is paused while it is open, so the clock, plants, birds and weather all stop.
func _open_pause():
	get_tree().paused = true
	pause_menu.open()

func _close_pause():
	pause_menu.close()
	get_tree().paused = false

func _on_pause_settings():
	if pause_settings != null and is_instance_valid(pause_settings):
		return
	pause_menu.close()
	pause_settings = PAUSE_SETTINGS.new()
	pause_settings.closed.connect(_on_pause_settings_closed)
	pause_menu.get_parent().add_child(pause_settings)

func _on_pause_settings_closed():
	if pause_settings != null and is_instance_valid(pause_settings):
		pause_settings.queue_free()
	pause_settings = null
	if pause_menu != null and is_instance_valid(pause_menu):
		pause_menu.open()
		pause_menu.focus_settings()

# Finish: end the match now, scored on the coins delivered so far (same result screen).
func _on_pause_finish():
	_close_pause()
	_finish()

# never leave the game paused behind us when the level scene goes away
func _exit_tree():
	Sfx.stop_ambience(0.25)
	if is_inside_tree():
		get_tree().paused = false

func _on_next_level():
	Game.current_level += 1
	get_tree().reload_current_scene()

func _on_select_level():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/level_select.tscn")

func _on_open_shop():
	Game.return_scene = scene_file_path
	Game.return_end = end_result.duplicate()
	Game.end_kind_back = end_kind
	get_tree().change_scene_to_file("res://scenes/merchant.tscn")

# back from the merchant: show the same end menu again (coins and stars were already saved)
func _restore_end_menu():
	end_result = Game.return_end
	end_kind = Game.end_kind_back
	Game.return_end = {}
	running = false
	coins = int(end_result.get("coins", 0))
	$Player.set_physics_process(false)
	$Player.set_process_unhandled_input(false)
	$HUD/MessageLabel.visible = false
	_show_end_menu()
