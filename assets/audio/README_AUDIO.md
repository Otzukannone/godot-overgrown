# Overgrown audio

All sounds are played through the `Sfx` autoload (`scripts/sfx.gd`). Tune or silence any
soundbite in its `SOUNDS` table (`db`, `pitch`, `cooldown`) – set `db` to -80 to mute one.
Buses `SFX`, `UI` and `Ambience` are created at startup.

## Where each sound plays
| Sound | Trigger |
|---|---|
| ui_hover | button focus / mouse hover (all buttons, automatic), merchant card hover / arrows |
| ui_click | any button press (automatic), dialogue advance, B to merchant |
| ui_back | back buttons, Esc / cancel on every screen |
| level_confirm | pick a level in level select |
| no_money | locked level, not enough coins (merchant + grocer), sold out / refused grocer item |
| level_start | player gets control after the intro (or on retry) |
| level_complete / game_over | timer runs out: target reached / missed |
| ambience loops | per level theme: green=normal, island=beach birds, desert=desert, winter=normal (*), battle=battlefield |
| dig_1..3 | planting a seed, pulling up an unripe crop |
| plant_seed | planting (0.12 s after the dig) |
| crop_ready | a crop finishes growing (max once per 0.15 s) |
| harvest_pop / harvest_crunch | harvesting: tomato = pop, corn and melon = crunch |
| water | rain starts (forecast, Pawang, cloud seeding, storm) |
| bucket_fill / splash | fill the bucket at the well (E) / swing it with Q, the moment the water leaves (both reuse water.wav) |
| mortar_whistle | Battleground: a mortar shell is launched at the field (starts 0.85 s before it lands) |
| mortar_boom / mortar_far | Battleground: a shell lands in the field / bursts far away in the background (same file, far one is quieter) |
| footstep_grass_1..3 | walking, every 0.32 s (faster with boots) |
| tool_swap | switching seed with 1 / 2 / 3 |
| coin_sell / coin_multi | delivering to the bin: 1-2 crops / 3+ crops |
| item_purchase | buying at the merchant or grocer |
| shop_open / shop_close | entering / leaving the merchant, opening / closing the grocer |

(*) the pack has no snow ambience yet.

## In the pack but not used
- `till_soil.wav` – there is no tilling action in the game
- `plant_grow.wav` – the pack's note says it is too loud for every crop growth; `crop_ready` is used instead

## Not from the pack
`battle/mortar_whistle.wav` and `battle/mortar_boom.wav` are simple synthesized placeholders (a falling tone, and a low thump with a muffled noise burst). Swap in better ones any time under the same file names, or change the files in the `mortar_*` entries of `scripts/sfx.gd`. Like the rest of the pack, `assets/audio/**/*.wav` is git-ignored.

## No sound yet (not in the pack)
Rifle / revolver shot, birds (arrive / scared / eating), crop eaten, lightning, dialogue blips,
snow / winter ambience, footsteps on sand / snow.

## In-game console (scripts/game_log.gd, autoload `GameLog`)
- `~` or `F3` shows / hides it, `F4` switches between everything and sounds only.
- Every sound played through `Sfx` is logged (name + which wav variant); repeats such as
  footsteps collapse into `x12`. It also logs scene changes, planting / harvesting, deliveries,
  weather, birds, purchases, dialogue and the on-screen toasts.
- Add your own lines anywhere with `GameLog.add("CATEGORY", "text")`.
