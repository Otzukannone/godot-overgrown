extends Node
# Autoload "Sfx": every sound effect and the level ambience go through here.
#
#   Sfx.play("harvest_pop")            one-shot (random variant + a little pitch wobble)
#   Sfx.play("plant_seed", 0.12)       same, but starts 0.12s later
#   Sfx.play_ambience("island")        looping stage ambience by theme id (fades in)
#   Sfx.stop_ambience()                fades out
#
# Don't like a soundbite? Everything is tuned in the SOUNDS table below:
#   files    = one or more audio files in assets/audio/ (several = a random one each time)
#   db       = volume of this sound (negative = quieter)
#   pitch    = random pitch wobble, 0.06 = +-6%  (0 = always the same)
#   bus      = "SFX" or "UI" (own volume sliders later)
#   cooldown = minimum seconds between two plays (stops machine-gunning)
# To silence one for good: set "db" to -80 (or delete its Sfx.play(...) call).
#
# Other scripts can listen to `played` (the in-game console uses it).

signal played(id: String, file: String)
signal ambience_changed(key: String)

const DIR := "res://assets/audio/"
const POOL_SIZE := 14
const BUS_SFX := "SFX"
const BUS_UI := "UI"
const BUS_AMBIENCE := "Ambience"

const SOUNDS := {
	# ---- ui ----
	"ui_hover": {"files": ["ui/ui_hover.wav"], "db": -10.0, "pitch": 0.03, "bus": "UI",
		"cooldown": 0.07},
	"ui_click": {"files": ["ui/ui_click.wav"], "db": -8.0, "pitch": 0.03, "bus": "UI",
		"cooldown": 0.05},
	"ui_back": {"files": ["ui/ui_back.wav"], "db": -8.0, "pitch": 0.03, "bus": "UI",
		"cooldown": 0.05},
	"level_confirm": {"files": ["ui/level_confirm.wav"], "db": -6.0, "pitch": 0.0, "bus": "UI"},

	# ---- level flow ----
	"level_start": {"files": ["ambient/game_start_soft.ogg"], "db": -10.0, "pitch": 0.0, "bus": "SFX"},
	"level_complete": {"files": ["ambient/level_complete.wav"], "db": -2.0, "pitch": 0.0,
		"bus": "SFX"},
	"game_over": {"files": ["ambient/game_over.wav"], "db": -4.0, "pitch": 0.0, "bus": "SFX"},

	# ---- farming ----
	"dig": {"files": ["farming/dig_1.wav", "farming/dig_2.wav", "farming/dig_3.wav"],
		"db": -4.0, "pitch": 0.06, "bus": "SFX"},
	"plant_seed": {"files": ["farming/plant_seed.wav"], "db": -3.0, "pitch": 0.06, "bus": "SFX"},
	"crop_ready": {"files": ["farming/crop_ready.wav"], "db": -9.0, "pitch": 0.05, "bus": "SFX",
		"cooldown": 0.15},
	"harvest_pop": {"files": ["farming/harvest_pop.wav"], "db": -8.0, "pitch": 0.06, "bus": "SFX"},
	"harvest_crunch": {"files": ["farming/harvest_crunch.wav"], "db": 0.0, "pitch": 0.06,
		"bus": "SFX"},
	"water": {"files": ["farming/water.wav"], "db": -2.0, "pitch": 0.0, "bus": "SFX"},
	# shaking the snow off a plant: the crunch, quieter and lower
	"snow_shake": {"files": ["farming/harvest_crunch.wav"], "db": -9.0, "pitch": 0.2, "bus": "SFX"},
	# the bucket reuses the water sound: filling it is lower and quieter, the splash is the wet one
	"bucket_fill": {"files": ["farming/water.wav"], "db": -9.0, "pitch": 0.12, "bus": "SFX"},
	"splash": {"files": ["farming/water.wav"], "db": -2.0, "pitch": 0.06, "bus": "SFX"},
	# in the pack but NOT used anywhere yet (see README_AUDIO.md): "till_soil", "plant_grow"
	"till_soil": {"files": ["farming/till_soil.wav"], "db": -4.0, "pitch": 0.05, "bus": "SFX"},
	"plant_grow": {"files": ["farming/plant_grow.wav"], "db": -12.0, "pitch": 0.05, "bus": "SFX",
		"cooldown": 0.3},

	# ---- player ----
	"footstep": {"files": ["player/footstep_grass_1.wav", "player/footstep_grass_2.wav",
		"player/footstep_grass_3.wav"], "db": -4.0, "pitch": 0.08, "bus": "SFX"},
	"tool_swap": {"files": ["player/tool_swap.wav"], "db": -10.0, "pitch": 0.0, "bus": "SFX"},

	# ---- player weapons ----
	# The cocking action plays immediately when F is pressed. The actual weapon report
	# plays after the player's existing raise animation finishes.
	"weapon_cock": {"files": ["weapons/weapon_cock.ogg"], "db": -1.5, "pitch": 0.015,
		"bus": "SFX", "cooldown": 0.12},
	"rifle_fire": {"files": ["weapons/rifle_12g_fire.ogg"], "db": 0.0, "pitch": 0.0,
		"bus": "SFX", "cooldown": 0.08},
	"revolver_fire": {"files": ["weapons/revolver_fire.ogg"], "db": 0.0, "pitch": 0.0,
		"bus": "SFX", "cooldown": 0.08},

	# ---- battleground: a mortar shell whistles in, then bursts (far = out in the background) ----
	"mortar_whistle": {"files": ["battle/mortar_whistle.wav"], "db": -8.0, "pitch": 0.05,
		"bus": "SFX"},
	"mortar_whistle_far": {"files": ["battle/mortar_whistle.wav"], "db": -19.0, "pitch": 0.07,
		"bus": "SFX"},
	"mortar_boom": {"files": ["battle/mortar_boom.wav"], "db": -2.0, "pitch": 0.08, "bus": "SFX"},
	"mortar_far": {"files": ["battle/mortar_boom.wav"], "db": -13.0, "pitch": 0.12, "bus": "SFX"},
	"thunder_close": {"files": ["weather/thunder_close.ogg"], "db": -5.0, "pitch": 0.02, "bus": "SFX", "cooldown": 1.0},
	"thunder_mid": {"files": ["weather/thunder_mid.ogg"], "db": -8.0, "pitch": 0.02, "bus": "SFX", "cooldown": 1.0},
	"thunder_distant": {"files": ["weather/thunder_distant.ogg"], "db": -12.0, "pitch": 0.02, "bus": "SFX", "cooldown": 1.0},

	# ---- wildlife: seagulls and crows ----
	# Each bird alternates A/B locally; the clips are intentionally short ambient calls.
	"seagull_call_a": {"files": ["birds/seagull_chirp_a.ogg"], "db": -10.0,
		"pitch": 0.015, "bus": "SFX", "cooldown": 0.35},
	"seagull_call_b": {"files": ["birds/seagull_chirp_b.ogg"], "db": -10.0,
		"pitch": 0.015, "bus": "SFX", "cooldown": 0.35},
	"seagull_scared_off": {"files": ["birds/seagull_scared_off.ogg"], "db": -8.0,
		"pitch": 0.0, "bus": "SFX"},
	"crow_call_a": {"files": ["birds/crow_call_a.ogg"], "db": -10.0,
		"pitch": 0.015, "bus": "SFX", "cooldown": 0.35},
	"crow_call_b": {"files": ["birds/crow_call_b.ogg"], "db": -10.0,
		"pitch": 0.015, "bus": "SFX", "cooldown": 0.35},
	"crow_scared_off": {"files": ["birds/crow_scared_off.ogg"], "db": -8.0,
		"pitch": 0.0, "bus": "SFX"},

	# ---- merchant / grocer / bin ----
	"coin_sell": {"files": ["merchant/coin_clink_1.ogg"], "db": -8.0, "pitch": 0.04, "bus": "SFX"},
	"coin_multi": {"files": ["merchant/cash_register_sell.ogg"], "db": -7.0, "pitch": 0.02, "bus": "SFX"},
	"item_purchase": {"files": ["merchant/item_purchase.wav"], "db": -5.0, "pitch": 0.0,
		"bus": "SFX"},
	"no_money": {"files": ["merchant/no_money.wav"], "db": -10.0, "pitch": 0.0, "bus": "SFX",
		"cooldown": 0.2},
	"shop_open": {"files": ["merchant/shop_open.wav"], "db": -4.0, "pitch": 0.0, "bus": "SFX"},
	"shop_close": {"files": ["merchant/shop_close.wav"], "db": -4.0, "pitch": 0.0, "bus": "SFX"},
}

# Looping stage ambience per level theme. Weather-specific loops override the base
# theme when appropriate. The island's heavy rain uses the flood loop.
const AMBIENCE := {
	"green": {"file": "ambient/ambience_normal_stage_loop.wav", "db": -8.0},
	"island": {"file": "ambient/ambient_beach_birds_stage_loop.wav", "db": -8.0},
	"desert": {"file": "ambient/drylands_wildwest_stage_loop.ogg", "db": -6.0},
	# Dry Lands only (level key "ambience"): the plain desert loop from the first pack, no music
	"drylands": {"file": "ambient/ambient_desert_stage_loop.wav", "db": -4.0},
	"winter": {"file": "ambient/blizzard_stage_loop.ogg", "db": -10.0},
	"battle": {"file": "ambient/battlefield_loop.ogg", "db": -8.0},
}

const WEATHER_AMBIENCE := {
	"light_rain": {"file": "ambient/rain_light_stage_loop.ogg", "db": -8.0},
	"rain": {"file": "ambient/rain_heavy_stage_loop.ogg", "db": -8.0},
	"storm": {"file": "ambient/thunderstorm_stage_loop.ogg", "db": -9.0},
	"snow": {"file": "ambient/blizzard_stage_loop.ogg", "db": -10.0},
	"dry": {"file": "ambient/drylands_wildwest_stage_loop.ogg", "db": -6.0},
}

var enabled := true            # flip to mute every sound effect (the ambience too)
var _streams := {}             # file -> AudioStream
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_file := {}           # id -> the variant played last (so it doesn't repeat)
var _last_time := {}           # id -> msec of the last play (cooldowns)
var _amb: AudioStreamPlayer
var _amb_tween: Tween
var _amb_key := ""
var _hush_until := 0   # msec: no hover sounds before this time

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.bus = BUS_AMBIENCE
	add_child(_amb)
	apply_volume_options()
	get_tree().node_added.connect(_on_node_added)

func _make_buses():
	for bus_name in [BUS_SFX, BUS_UI, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


# Apply the four independent volume sliders from the saved Options menu.
func apply_volume_options() -> void:
	_set_bus_percent("Master", "master_volume")
	_set_bus_percent(BUS_SFX, "sfx_volume")
	_set_bus_percent(BUS_AMBIENCE, "ambience_volume")
	_set_bus_percent(BUS_UI, "ui_volume")

func _set_bus_percent(bus_name: String, option_key: String) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	var volume := clampf(float(Game.options.get(option_key, 100)) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(bus_index, -80.0 if volume <= 0.0 else linear_to_db(volume))

# ---------- one-shots ----------
func play(id: String, delay := 0.0) -> void:
	if not enabled:
		return
	# The hover cue can be disabled independently without affecting click feedback.
	if id == "ui_hover" and not bool(Game.options.get("ui_hover_sound", true)):
		return
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(play.bind(id))
		return
	var def: Dictionary = SOUNDS.get(id, {})
	if def.is_empty():
		push_warning("Sfx: unknown sound '%s'" % id)
		return
	var now := Time.get_ticks_msec()
	var cooldown := float(def.get("cooldown", 0.0))
	if cooldown > 0.0 and now - int(_last_time.get(id, -100000)) < int(cooldown * 1000.0):
		return
	var file := _pick_file(id, def.files)
	var stream := _load(file)
	if stream == null:
		return
	_last_time[id] = now
	var p := _free_player()
	p.stream = stream
	p.bus = str(def.get("bus", BUS_SFX))
	p.volume_db = float(def.get("db", 0.0))
	var wobble := float(def.get("pitch", 0.0))
	p.pitch_scale = 1.0 + randf_range(-wobble, wobble)
	p.play()
	played.emit(id, file)

# a random variant, never the same one twice in a row
func _pick_file(id: String, files: Array) -> String:
	if files.size() == 1:
		return str(files[0])
	var choice := str(files.pick_random())
	while choice == str(_last_file.get(id, "")):
		choice = str(files.pick_random())
	_last_file[id] = choice
	return choice

func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	_next = (_next + 1) % POOL_SIZE   # all busy: cut the oldest in rotation
	return _pool[_next]

func _load(file: String) -> AudioStream:
	if _streams.has(file):
		return _streams[file]
	var path := DIR + file
	if not ResourceLoader.exists(path):
		push_warning("Sfx: missing audio file " + path)
		_streams[file] = null
		return null
	var s := load(path) as AudioStream
	_streams[file] = s
	return s

# Warm the wildlife clips before the first flock arrives so the warning call is
# not held up by loading an OGG file on its first play.
func preload_bird_audio() -> void:
	for id in ["seagull_call_a", "seagull_call_b", "seagull_scared_off",
			"crow_call_a", "crow_call_b", "crow_scared_off"]:
		var def: Dictionary = SOUNDS.get(id, {})
		for file in def.get("files", []):
			_load(str(file))

# ---------- ambience ----------
func play_ambience(theme_id: String, weather_id: String = "") -> void:
	var def: Dictionary = AMBIENCE.get(theme_id, AMBIENCE["green"])
	# Weather loops replace the base loop when relevant. The battlefield starts with
	# its war ambience, then transitions into the storm loop when the weather turns.
	if theme_id == "island" and weather_id == "rain":
		def = {"file": "ambient/flood_stage_loop.ogg", "db": -8.0}
	elif WEATHER_AMBIENCE.has(weather_id) and not (theme_id == "drylands" and weather_id == "dry"):
		def = WEATHER_AMBIENCE[weather_id]
	var file := str(def["file"])
	# Key by the actual file, not the weather label, so a weather update that keeps
	# the same track does not restart the ambience from the beginning.
	var key := file
	var stream := _load(file)
	if stream == null or not enabled:
		return
	if _amb_key == key and _amb.playing:
		return
	if _amb_tween:
		_amb_tween.kill()
	if _amb_key != key or not _amb.playing:
		var looped := stream.duplicate()
		if looped is AudioStreamWAV:
			looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
			looped.loop_begin = 0
			looped.loop_end = _wav_frames(looped)
		elif looped is AudioStreamOggVorbis:
			looped.loop = true
			looped.loop_offset = 0.0
		_amb.stream = looped if looped != null else stream
		_amb.volume_db = -40.0
		_amb.play()
	_amb_key = key
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb, "volume_db", float(def["db"]), 1.5)
	ambience_changed.emit("%s / %s" % [theme_id, weather_id if weather_id != "" else "default"])

func stop_ambience(fade := 0.8) -> void:
	if not _amb.playing:
		return
	if _amb_tween:
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb, "volume_db", -50.0, fade)
	_amb_tween.tween_callback(_amb.stop)
	_amb_key = ""
	ambience_changed.emit("")

# Length in sample frames. Godot imports WAVs compressed (QOA), so the byte size of `data`
# is NOT the sample count: go through the length in seconds instead.
func _wav_frames(wav: AudioStreamWAV) -> int:
	return int(round(wav.get_length() * float(wav.mix_rate)))

# ---------- every Button gets hover / click sounds automatically ----------
# A button can pick its own click sound with  button.set_meta("sfx", "ui_back")
# (or "" for none, when its handler plays a sound itself).
func _on_node_added(node: Node) -> void:
	if not (node is Button):
		return
	var b := node as Button
	b.set_meta("sfx_born", Time.get_ticks_msec())
	b.focus_entered.connect(_button_hover.bind(b))
	b.mouse_entered.connect(_button_hover.bind(b))
	b.pressed.connect(_button_click.bind(b))

# A menu that opens grabs focus on its first button: call this so that does not "hover".
func hush_hover(seconds := 0.4) -> void:
	_hush_until = Time.get_ticks_msec() + int(seconds * 1000.0)

func _button_hover(b: Button) -> void:
	if b.disabled:
		return
	var now := Time.get_ticks_msec()
	if now < _hush_until:
		return
	# a screen that just opened grabs focus by itself: stay quiet for that
	if now - int(b.get_meta("sfx_born", 0)) < 400:
		return
	# the click that just moved us somewhere should not be followed by a hover
	if now - int(_last_time.get("ui_click", -100000)) < 200 \
			or now - int(_last_time.get("ui_back", -100000)) < 200:
		return
	play("ui_hover")

func _button_click(b: Button) -> void:
	var id := str(b.get_meta("sfx", "ui_click"))
	if id != "":
		play(id)
