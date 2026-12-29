extends Node

const PIXEL_FX := preload("res://scripts/pixel_fx.gd")
const UI_FONT := "res://fonts/Jersey15.ttf"
const SLOT_COUNT := 3
const PAN_EXTRA := 200.0   # extra sky above the map that the camera can look up at
# No field may be bigger than this, whatever a level asks for.
const MAX_COLS := 18   # plots across (left to right)
const MAX_ROWS := 6    # plots deep (top to bottom)
const START_MONEY := 30

# Fixed level-clear payouts by achieved star tier: [1 star, 2 stars, 3 stars].
# A stage's first successful clear pays its full 3-star payout. Replays receive
# the 1-star base payout, plus one-time differences for newly achieved star tiers.
const LEVEL_PAYOUTS := [
	[100, 150, 200],
	[150, 225, 300],
	[200, 300, 400],
	[250, 375, 500],
	[300, 450, 600],
	[400, 600, 800],
]

# Fixed side-objective bonus by stage (level 1 through 6).
const OBJECTIVE_BONUSES := [50, 55, 60, 65, 70, 75]
const OPTIONS_PATH := "user://options.json"
# Options are grouped into left-hand categories and right-hand setting rows.
# Types: toggle = ON/OFF, choice = cycle the listed values, slider = 0..100 percent.
const OPTION_CATEGORIES := [
	{"key": "video", "title": "VIDEO", "description": "Display, rendering, and visual effects."},
	{"key": "audio", "title": "AUDIO", "description": "Adjust the volume of each sound group."},
	{"key": "accessibility", "title": "ACCESSIBILITY", "description": "Reduce visual motion and intense screen flashes."},
]
const OPTION_DEFS := [
	{"key": "fullscreen", "title": "Fullscreen", "type": "toggle", "category": "video"},
	{"key": "vsync", "title": "VSync", "type": "toggle", "category": "video"},
	{"key": "pixel", "title": "Pixel filter", "type": "choice", "category": "video",
		"choices": [0, 3, 4, 2], "labels": ["OFF", "3 PX", "4 PX", "2 PX"]},
	{"key": "weather_fx", "title": "Weather effects", "type": "toggle", "category": "video"},
	{"key": "master_volume", "title": "Master volume", "type": "slider", "category": "audio"},
	{"key": "sfx_volume", "title": "Sound effects", "type": "slider", "category": "audio"},
	{"key": "ambience_volume", "title": "Ambience volume", "type": "slider", "category": "audio"},
	{"key": "ui_volume", "title": "Interface volume", "type": "slider", "category": "audio"},
	{"key": "ui_hover_sound", "title": "UI hover sounds", "type": "toggle", "category": "audio"},
	{"key": "shake", "title": "Screen shake", "type": "toggle", "category": "accessibility"},
	{"key": "flash", "title": "Lightning flash", "type": "toggle", "category": "accessibility"},
]

# "theme" picks colors and the animated backdrop (see THEMES).
# "weather" is how the level starts; "weather_plan" changes it as the match goes on:
# [[seconds_played, "weather"], ...]. Weathers: sunny, clear, cloudy, light_rain, rain,
# storm, dry, snow. "grow" = seconds a tomato needs at normal speed.
# "watering": true -> a well and a bucket: E at the well fills it, Q splashes the crops.
# Field shape: "cols" x "rows" (never bigger than MAX_COLS x MAX_ROWS).
#   "scatter": 0.35 + "seed": 7  -> that share of the cells is left empty, in groups
#                                  (blocks of plots with open ground between them)
#   "layout": ["##..##", ".####."] -> draw the field yourself: # = plot, . = empty
# "ambience": "drylands" -> a different stage loop than the theme's (Sfx.AMBIENCE key)
# "vista_crows": true -> a murder of crows circles in the background sky
# "vista_train": true -> a distant train on a track, a posse chasing it, a lone rider now and then
# Suggested objective (level 3 on, see roll_objective): a random "deliver N of these crops" goal,
# rolled each time a level starts from the seeds the player has bought. Briefed in the intro.
const LEVELS := [
	{"name": "Overgrown Lands", "theme": "green", "weather": "sunny",
		"weather_plan": [[0, "sunny"], [70, "cloudy"], [110, "sunny"]],
		"time": 150.0, "target": 240, "grow": 12.0, "cols": 3, "rows": 3},
	{"name": "Island", "theme": "island", "weather": "cloudy",
		"weather_plan": [[0, "cloudy"], [50, "light_rain"], [120, "rain"]],
		"time": 210.0, "target": 320, "grow": 15.0,
		# small groups of plots with a one-plot lane between them, all close to the bin
		"layout": [
			"##.###.###",
			"##.###.###",
			"..........",
			"###.##.###",
			"##......##",
		],
		"hostiles": {"kind": "gull", "first": 16.0, "every": 15.0, "flock": 3}},
	{"name": "Dry Lands", "theme": "desert", "weather": "dry", "watering": true,
		"ambience": "drylands", "vista_crows": true,   # desert wind loop; crows circling in the sky
		"weather_plan": [[0, "sunny"], [45, "dry"]],
		"time": 240.0, "target": 427, "grow": 18.0,
		"layout": [
			"###.##.###",
			"###.##.###",
			"..........",
			"##.###.##.",
			"##.###.##.",
		]},
	# the same desert, but crows and a revolver, and a bigger field
	{"name": "Wild West", "theme": "desert", "weather": "dry", "watering": true,
		"vista_train": true,   # distant train + riders in the backdrop
		"weather_plan": [[0, "sunny"], [40, "dry"]],
		"time": 270.0, "target": 853, "grow": 18.5,
		# thin at the top, heavy at the bottom (the bin is below the field)
		"layout": [
			"...##..##...",
			".##..##..##.",
			"###.###.####",
			"###.###.####",
			".##..##..##.",
		],
		"hostiles": {"kind": "crow", "weapon": "revolver", "first": 18.0, "every": 12.0,
			"flock": 3}},
	{"name": "Frostbite Valley", "theme": "winter", "weather": "snow",
		"weather_plan": [[0, "cloudy"], [35, "snow"]],
		"time": 300.0, "target": 1707, "grow": 19.0, "cols": 14, "rows": 6,
		"scatter": 0.35, "seed": 11},
	{"name": "Battleground", "theme": "battle", "weather": "storm",
		"weather_plan": [[0, "cloudy"], [90, "storm"]],
		"time": 355.0, "target": 2133, "grow": 20.0,
		"layout": [
			"..................",   # blank top strip: room for a new mechanic
			"#####.#####.######",
			"#####.#####.######",
			"#####.#####.######",
			"#####.#####.######",
		],
		# mortar shells drop from the top right (see scripts/mortars.gd):
		# "first" = seconds until the first one, "every" = seconds between shells (+-25%),
		# "field" = share of the shells that land in the field (the rest burst in the background),
		# "close" = chance that a field shell lands near the player (it can hit: thrown + stunned)
		"mortars": {"first": 22.0, "every": 9.0, "field": 0.3, "close": 0.15}},
]

# ground = grass/sand color, rim = path around each plot, soil = the plow,
# sky = top of the sky (backup color), tint = a colour wash over the whole screen
const THEMES := {
	"green": {"ground": Color("3f9b3a"), "rim": Color("8b5a2b"), "soil": Color("3a1a0a"),
		"sky": Color("3d9bff"), "tint": Color(0, 0, 0, 0)},
	"island": {"ground": Color("52b043"), "rim": Color("e3c785"), "soil": Color("3b1c0e"),
		"sky": Color("49b4ff"), "tint": Color(0, 0, 0, 0)},
	"desert": {"ground": Color("e0a95a"), "rim": Color("d2a05a"), "soil": Color("8a4a22"),
		"sky": Color("f0b868"), "tint": Color(1.0, 0.7, 0.3, 0.06)},
	"winter": {"ground": Color("e6eff7"), "rim": Color("9db4c8"), "soil": Color("4a3a33"),
		"sky": Color("8fb8e0"), "tint": Color(0.7, 0.85, 1.0, 0.06)},
	"battle": {"ground": Color("3d4a2a"), "rim": Color("6b3a1a"), "soil": Color("2a140c"),
		"sky": Color("2b0d0a"), "tint": Color(0.25, 0.05, 0.0, 0.2)},
}

# Talking before ("intro") and after ("win" / "fail") each level, keyed by level number.
const DIALOGUE := {
	0: {"name": "Old Farmer", "shirt": Color("d97706"), "bearded": true,
		"intro": [
			"The valley used to feed the whole town.",
			"Now the fields are overgrown and the grocers are empty.",
			"Press Space to plant, E to harvest, then carry the crops to the gray drop-off pad.",
			"Hit the coin target before time runs out. You gotta help me get the crops running again!",
		],
		"win": ["You did it! The first crops are back.",
			"Thank you, friend. The town will not forget this."],
		"fail": ["Not enough this time...", "Don't give up. Plant faster and try again!"]},
	1: {"name": "Island Fisher", "shirt": Color("0e9aa7"), "bearded": true,
		"intro": [
			"Welcome to the island! It rains here almost every day.",
			"Crops grow fast in the wet, and the market is hungry.",
			"Visit the merchant for a bigger bag and better seeds.",
		],
		"gear": [
			"One more thing... the seagulls here love to pick at the crops.",
			"Take my old rifle. Don't worry, it only fires blanks! It just scares them off.",
			"Press F to fire. The bang carries far, so aim the way you face. Reloading takes 5 seconds.",
			"Or just run up to them. Gulls fly off when you get close!",
		],
		"win": ["What a harvest! The whole island is cheering.", "Thank you, farmer!"],
		"fail": ["The tide took your time away...", "The market will wait. Try again!"]},
	2: {"name": "Desert Trader", "shirt": Color("b45309"), "bearded": false,
		"intro": [
			"Welcome to the Dry Lands. Not a cloud in sight, and the soil is parched.",
			"Crops barely grow in dry soil, so water the plots: stand on the blue pad and press E to fill your bucket.",
			"Then press Q to swing it. One splash soaks four or five plots in front of you!",
			"The grocer also sells rain, if you can spare the coins.",
		],
		"win": ["A full bin, and the crops are green!", "Thank you. You made the desert bloom."],
		"fail": ["The sun won this round...", "Try again, and keep that bucket busy."]},
	3: {"name": "Sheriff", "shirt": Color("7c4a21"), "bearded": true,
		"intro": [
			"Welcome to the Wild West, partner. Same sun, same dust, bigger field.",
			"You know the drill: fill your bucket at the well (E) and swing it over the plots (Q).",
			"The grocer sells rain too, if you can spare the coins.",
		],
		"gear_item": "revolver",
		"gear": [
			"And watch the sky. The crows out here will strip your crops bare.",
			"Take my old revolver. Don't worry, it only fires blanks! It just scares them off.",
			"Press F to draw and fire. You stand still while you draw, then it goes back in the holster.",
			"Or just run up to them. Crows fly off when you get close!",
		],
		"win": ["Rain and a full bin. Beautiful!", "Thank you. You tamed the Wild West."],
		"fail": ["The sun won this round...", "Try again, and watch those crows."]},
	4: {"name": "Snow Keeper", "shirt": Color("2563a8"), "bearded": true,
		"intro": [
			"Welcome to Frostbite Valley. Everything grows slowly in the cold.",
			"Ripe crops collect snow. Two piles or more and you have to shake it off first: press E.",
			"Pick them early, and keep your boots moving!",
		],
		"win": ["The valley is green under the snow!", "Thank you. Warm soup is on me."],
		"fail": ["The frost won this time...", "Shake the snow off sooner, and try again."]},
	5: {"name": "Sergeant", "shirt": Color("4d5a3a"), "bearded": false,
		"intro": [
			"The front line has passed, but the town still needs food.",
			"Storms turn the plots to mud and slow you down while you walk on them. The sky will not stay quiet.",
			"Keep your head down and keep planting. This is the last stand of the harvest!",
		],
		"win": ["You kept the town fed under fire.", "Thank you. You are a hero of the harvest."],
		"fail": ["We lost ground today...", "Regroup, soldier. We try again."]},
}

# grow = how many times longer than a tomato; value = coins when delivered
const CROPS := {
	"tomato": {"name": "Tomato", "grow": 1.0, "value": 10, "color": Color(0.9, 0.15, 0.15),
		"art_size": Vector2(28, 36), "rot": 80.0},
	"corn": {"name": "Corn", "grow": 1.7, "value": 25, "color": Color(0.98, 0.8, 0.08),
		"art_size": Vector2(24, 50), "rot": 48.0},
	"melon": {"name": "Melon", "grow": 2.5, "value": 50, "color": Color(0.09, 0.64, 0.29),
		"art_size": Vector2(40, 30), "rot": 30.0},
}
# "rot" = seconds a ripe crop can stand before it rots (tomato slow, corn medium, melon fast)
# how fast crops grow in each weather, and the colour wash over the screen
const WEATHER_GROW := {
	"sunny": 1.15, "clear": 1.0, "cloudy": 0.9, "light_rain": 1.15,
	"rain": 1.3, "storm": 1.2, "dry": 0.6, "snow": 0.5,
}
# Bucket (levels with "watering": true). The soil is dry there: a plot nobody has watered grows
# at only PARCHED_GROW of its normal speed. One swing (Q) = one splash = up to SPLASH_PLOTS
# dry plots in the splash area in front of the player. The bucket holds BUCKET_BASE splashes
# per fill (+1 per "Bigger Bucket" upgrade, so 5 at most). A watered plot grows at WATER_GROW
# speed (instead of the weather's, if that is slower) for WATER_TIME seconds, then dries again.
const BUCKET_BASE := 3
const SPLASH_PLOTS := 5
const PARCHED_GROW := 0.4
const WATER_TIME := 38.0
const WATER_GROW := 1.4
const WEATHER_TINT := {
	"sunny": Color(1.0, 0.95, 0.7, 0.06), "cloudy": Color(0.5, 0.55, 0.62, 0.18),
	"light_rain": Color(0.3, 0.4, 0.6, 0.12), "rain": Color(0.15, 0.25, 0.5, 0.22),
	"storm": Color(0.1, 0.15, 0.3, 0.30), "dry": Color(1.0, 0.8, 0.3, 0.10),
	"snow": Color(0.8, 0.9, 1.0, 0.14),
}

# Merchant: permanent upgrades (kind "level" = one-shot boost for the next level only)
const SHOP := [
	{"id": "bag", "name": "Bigger Bag (+1 slot)", "base": 70, "limit": 3},
	{"id": "boots", "name": "Fast Boots (+6% speed)", "base": 60, "limit": 3},
	{"id": "fert", "name": "Fertilizer (+6% growth)", "base": 80, "limit": 3},
	{"id": "bucket", "name": "Bigger Bucket (+1 splash per fill)", "base": 90, "limit": 2},
	{"id": "corn", "name": "Corn Seeds (key 2)", "base": 100, "limit": 1},
	{"id": "melon", "name": "Melon Seeds (key 3)", "base": 250, "limit": 1},
	{"id": "drink", "name": "Energy Drink (+12% speed, next level)", "base": 35, "limit": 1,
		"kind": "level"},
	{"id": "time", "name": "Head Start (+20s, next level)", "base": 50, "limit": 1,
		"kind": "level"},
]

# Grocer: bought during a level, lasts for that level only
const GROCER := [
	{"id": "pawang", "name": "Call the Pawang (40% rain)", "price": 25},
	{"id": "air", "name": "Air Support: Cloud Seeding (rain)", "price": 70},
	{"id": "shoes", "name": "Sprint Tonic (+15% speed)", "price": 40, "once": true},
	{"id": "fert", "name": "Miracle Mix (+25% growth)", "price": 50, "once": true},
	{"id": "bag", "name": "Big Basket (+2 bag slots)", "price": 35, "once": true},
	{"id": "time", "name": "Extra Time (+20s)", "price": 60, "once": true},
]

var current_level := 0
var return_scene := ""       # set when the merchant is opened from the end menu
var return_end := {}         # that end menu's result, so it can be shown again
var end_kind_back := "win"
var skip_intro_once := false   # set when a level is restarted with R
const PROLOGUE_SCENE := "res://scenes/prologue.tscn"
var after_prologue := "res://scenes/level_select.tscn"   # where a story sequence returns
var story_kind := "prologue"   # "prologue" or "epilogue"; both reuse the framed story scene
var prologue_seen := false     # stored per save slot; first-time intro only
var epilogue_seen := false     # stored per save slot; final story only plays once automatically
var current_slot := -1   # -1 = no save slot (running a level directly with F6)
var money := 0
var stars := {}          # {"0": 3, "1": 1}  level index (as text) -> stars
var payout_stars := {}    # highest star tier whose one-time upgrade bonus has been paid per level
var upgrades := {"bag": 0, "boots": 0, "fert": 0, "bucket": 0, "corn": 0, "melon": 0}
var boosts := {"drink": false, "time": false}   # bought for the next level
var seed_id := "tomato"
var options := {"fullscreen": false, "vsync": true, "pixel": 0, "flash": true,
	"shake": true, "weather_fx": true, "master_volume": 100, "sfx_volume": 100,
	"ambience_volume": 100, "ui_volume": 100, "ui_hover_sound": true}
var pixel_fx: Node   # the blocky-look layer, so changing "pixel" can refresh it at once

func _ready():
	load_options()
	apply_options()
	pixel_fx = PIXEL_FX.new()
	add_child(pixel_fx)   # blocky look for everything
	_use_pixel_font()

# One pixel font for every label and button, drawn without smoothing.
func _use_pixel_font():
	if not ResourceLoader.exists(UI_FONT):
		return   # font file not added yet: keep Godot's default
	var font := load(UI_FONT) as FontFile
	if font == null:
		return
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.hinting = TextServer.HINTING_NONE
	ThemeDB.fallback_font = font
	# The fallback alone is not enough (Godot's built-in theme keeps its own font), so also give the
	# whole window a theme whose default font is the pixel font. Every Label, Button and
	# RichTextLabel in the game inherits it.
	var theme := Theme.new()
	theme.default_font = font
	get_tree().root.theme = theme

func stars_for(score: int, target: int) -> int:
	if score >= target * 1.5:
		return 3
	if score >= target * 1.25:
		return 2
	if score >= target:
		return 1
	return 0

# ---------- suggested objectives ----------
const OBJECTIVE_FROM_LEVEL := 2   # level 3 on (levels 1 and 2 have none)
const OBJECTIVE_MIN := 10
const OBJECTIVE_MAX := 25
var last_objective := {}          # {"level": i, "goal": {...}}: kept on a retry so it does not change

func unlocked_seeds() -> Array:
	var list := ["tomato"]
	for id in ["corn", "melon"]:
		if int(upgrades.get(id, 0)) >= 1:
			list.append(id)
	return list

# A random goal {crop: amount}, 10-25 crops in total, from the seeds bought so far. Nothing is
# suggested before the player has bought a seed (only the free tomato), or on levels 1 and 2.
# With more seeds: one crop for the whole amount, or the amount split between tomato and one other.
func roll_objective(level_index: int) -> Dictionary:
	if level_index < OBJECTIVE_FROM_LEVEL:
		return {}
	var seeds := unlocked_seeds()
	if seeds.size() < 2:
		return {}
	var n := randi_range(OBJECTIVE_MIN, OBJECTIVE_MAX)
	var goal := {}
	if randi() % 2 == 0:
		goal[str(seeds.pick_random())] = n
	else:
		var others := seeds.filter(func(s): return s != "tomato")
		var tomatoes := randi_range(int(ceil(n * 0.25)), int(floor(n * 0.75)))
		goal["tomato"] = tomatoes
		goal[str(others.pick_random())] = n - tomatoes
	return goal

func crop_plural(id: String) -> String:
	return {"tomato": "tomatoes", "corn": "corn", "melon": "melons"}.get(id, id)

# How each character asks for the suggested objective ({goal} = "14 tomatoes and 6 corn"),
# keyed by level index. One of the two is picked at random.
const OBJECTIVE_ASK := {
	2: ["It would be best if you could get me {goal}. I'll pay a little extra for them.",
		"If you can bring {goal}, I will really appreciate it. There is a bonus in it for you."],
	3: ["Tell you what, partner: bring in {goal} and the town pays you something extra.",
		"If you can round up {goal} on top of your quota, I will throw in a bonus."],
	4: ["I will throw in some more coins if you can get me {goal}.",
		"The soup needs {goal}. Bring them over and I will make it worth your while."],
	5: ["Orders from above: deliver {goal}. Get it done and there is a bonus waiting.",
		"If you can get {goal} to the bin, soldier, the town will pay extra."],
}
func objective_briefing(level_index: int, goal: Dictionary) -> String:
	var asks: Array = OBJECTIVE_ASK.get(level_index, ["Suggested objective: deliver {goal}."])
	return str(asks.pick_random()).replace("{goal}", objective_text(goal, true))

# Side-objective rewards are fixed by stage, not calculated from crop sale value.
func objective_reward(level_index: int) -> int:
	if level_index < 0 or level_index >= OBJECTIVE_BONUSES.size():
		return 0
	return int(OBJECTIVE_BONUSES[level_index])

func level_payout(level_index: int, star_tier: int) -> int:
	if level_index < 0 or level_index >= LEVEL_PAYOUTS.size():
		return 0
	var tier := clampi(star_tier, 1, 3)
	return int(LEVEL_PAYOUTS[level_index][tier - 1])

# Returns the one-time difference between the highest newly achieved star tier
# and the highest star tier whose bonus has already been paid.
func level_star_upgrade_bonus(level_index: int, already_paid_stars: int, newly_earned_stars: int) -> int:
	if level_index < 0 or level_index >= LEVEL_PAYOUTS.size():
		return 0
	var previous := clampi(already_paid_stars, 0, 3)
	var earned := clampi(newly_earned_stars, 0, 3)
	var bonus := 0
	for tier in range(maxi(2, previous + 1), earned + 1):
		bonus += level_payout(level_index, tier) - level_payout(level_index, tier - 1)
	return bonus

# "14 tomatoes and 6 corn". With `colored`, the plant names get a BBCode blue (dialogue only).
const OBJECTIVE_BLUE := "#1d4ed8"
func objective_text(goal: Dictionary, colored := false) -> String:
	var parts: Array = []
	for id in goal:
		var name := crop_plural(str(id))
		if colored:
			name = "[color=%s]%s[/color]" % [OBJECTIVE_BLUE, name]
		parts.append("%d %s" % [int(goal[id]), name])
	return " and ".join(parts)

# ---------- save slots ----------
func slot_path(n: int) -> String:
	return "user://save_slot_%d.json" % n

# Returns the saved data of a slot, or an empty Dictionary if the slot is empty.
func read_slot(n: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(n)):
		return {}
	var f := FileAccess.open(slot_path(n), FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		return data
	return {}

func has_slot(n: int) -> bool:
	return not read_slot(n).is_empty()

func any_save() -> bool:
	for n in SLOT_COUNT:
		if has_slot(n):
			return true
	return false

func new_game(n: int):
	current_slot = n
	money = START_MONEY
	stars = {}
	payout_stars = {}
	upgrades = {"bag": 0, "boots": 0, "fert": 0, "bucket": 0, "corn": 0, "melon": 0}
	boosts = {"drink": false, "time": false}
	seed_id = "tomato"
	prologue_seen = false
	epilogue_seen = false
	story_kind = "prologue"
	save_game()

func load_slot(n: int) -> bool:
	var d := read_slot(n)
	if d.is_empty():
		return false
	current_slot = n
	money = int(d.get("money", 0))
	var s = d.get("stars", {})
	stars = s if s is Dictionary else {}
	# New economy migration: old saves already banked crop-sale coins for all
	# stars recorded before this system existed. Treat those tiers as claimed.
	# New saves persist payout_stars explicitly so higher-star bonuses are paid once.
	var paid = d.get("payout_stars", null)
	payout_stars = {}
	if paid is Dictionary:
		for k in paid:
			payout_stars[str(k)] = clampi(int(paid[k]), 0, 3)
	else:
		for k in stars:
			payout_stars[str(k)] = clampi(int(stars[k]), 0, 3)
	var u = d.get("upgrades", {})
	for k in upgrades:
		upgrades[k] = int(u.get(k, 0)) if u is Dictionary else 0
	var b = d.get("boosts", {})
	for k in boosts:
		boosts[k] = bool(b.get(k, false)) if b is Dictionary else false
	seed_id = str(d.get("seed", "tomato"))
	# Older save files predate story flags; they were created by a version where
	# every new game already showed the prologue, so treat the old intro as seen.
	prologue_seen = bool(d.get("prologue_seen", true))
	epilogue_seen = bool(d.get("epilogue_seen",
		int(stars.get(str(LEVELS.size() - 1), 0)) > 0))
	story_kind = "prologue"
	return true

func delete_slot(n: int):
	if FileAccess.file_exists(slot_path(n)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(n)))
	if current_slot == n:
		current_slot = -1

func save_game():
	if current_slot < 0:
		return
	var f := FileAccess.open(slot_path(current_slot), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"money": money, "stars": stars,
			"payout_stars": payout_stars,
			"upgrades": upgrades, "boosts": boosts, "seed": seed_id,
			"prologue_seen": prologue_seen, "epilogue_seen": epilogue_seen}))

# helpers for the slot cards
func cleared_levels(d: Dictionary) -> int:
	var count := 0
	for v in d.get("stars", {}).values():
		if int(v) > 0:
			count += 1
	return count

func total_stars(d: Dictionary) -> int:
	var total := 0
	for v in d.get("stars", {}).values():
		total += int(v)
	return total

# ---------- levels ----------
func unlocked(i: int) -> bool:
	return i == 0 or int(stars.get(str(i - 1), 0)) > 0

func first_open_level() -> int:
	var s := 0
	while s < LEVELS.size() - 1 and int(stars.get(str(s), 0)) > 0:
		s += 1
	return s

func final_level_cleared() -> bool:
	return int(stars.get(str(LEVELS.size() - 1), 0)) > 0

# ---------- options ----------
func load_options():
	if not FileAccess.file_exists(OPTIONS_PATH):
		return
	var f := FileAccess.open(OPTIONS_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for k in data:
			options[k] = data[k]

func save_options():
	var f := FileAccess.open(OPTIONS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(options))

func apply_options():
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if options.get("fullscreen", false) \
		else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED \
		if options.get("vsync", true) else DisplayServer.VSYNC_DISABLED)
	if pixel_fx != null and is_instance_valid(pixel_fx):
		pixel_fx.apply()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("apply_volume_options"):
		sfx.apply_volume_options()

# What the Options screen shows for one row, e.g. "Fullscreen: ON" or "Master volume: 80%".
func option_text(def: Dictionary) -> String:
	var shown := ""
	if def.type == "choice":
		var vals: Array = def["choices"]
		var i: int = vals.find(int(options.get(def.key, vals[0])))
		shown = str(def["labels"][maxi(i, 0)])
	elif def.type == "slider":
		shown = "%d%%" % int(options.get(def.key, 100))
	else:
		shown = "ON" if options.get(def.key, false) else "OFF"
	return "%s:  %s" % [def.title, shown]

# Steps a toggle/choice setting (dir = 1 next / -1 previous), then saves and applies it.
func cycle_option(key: String, dir := 1):
	for def in OPTION_DEFS:
		if def.key != key:
			continue
		if def.type == "choice":
			var vals: Array = def["choices"]
			var i := maxi(vals.find(int(options.get(key, vals[0]))), 0)
			options[key] = vals[wrapi(i + dir, 0, vals.size())]
		elif def.type == "toggle":
			options[key] = not bool(options.get(key, false))
		else:
			return
		save_options()
		apply_options()
		return

# Slider values are stored as integer percentages so the options file stays human-readable.
func set_option_slider(key: String, value: float):
	var next_value := clampi(roundi(value / 5.0) * 5, 0, 100)
	if int(options.get(key, 100)) == next_value:
		return
	options[key] = next_value
	save_options()
	apply_options()

# ---------- merchant ----------
func shop_owned(item: Dictionary) -> int:
	if item.get("kind", "") == "level":
		return 1 if boosts.get(item.id, false) else 0
	return int(upgrades.get(item.id, 0))

func shop_cost(item: Dictionary) -> int:
	if item.get("kind", "") == "level":
		return int(item.base)
	return roundi(item.base * (1.0 + shop_owned(item) * 0.8))

# Buys SHOP[i] and returns the message to show.
func buy_shop(i: int) -> String:
	var item: Dictionary = SHOP[i]
	if shop_owned(item) >= int(item.limit):
		return "Already ready for the next level" if item.get("kind", "") == "level" \
			else "Sold out!"
	var cost := shop_cost(item)
	if money < cost:
		return "Not enough coins"
	money -= cost
	if item.get("kind", "") == "level":
		boosts[item.id] = true
	else:
		upgrades[item.id] = int(upgrades[item.id]) + 1
	save_game()
	return "Bought: " + str(item.name)

# Called when a level starts: hands over the one-shot boosts and clears them.
func take_boosts() -> Dictionary:
	var taken := boosts.duplicate()
	boosts = {"drink": false, "time": false}
	if seed_id != "tomato" and int(upgrades.get(seed_id, 0)) < 1:
		seed_id = "tomato"
	save_game()
	return taken

# "sunny > cloudy > sunny": what the level select shows for a level
func forecast(data: Dictionary) -> String:
	var names: Array[String] = []
	for step in data.get("weather_plan", [[0, data.get("weather", "clear")]]):
		var n := str(step[1]).replace("_", " ").to_upper()
		if names.is_empty() or names[-1] != n:
			names.append(n)
	return " > ".join(names)
