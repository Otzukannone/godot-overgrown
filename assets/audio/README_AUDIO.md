# FarmingRush audio

All one-shot sounds and stage ambience are routed through the `Sfx` autoload (`scripts/sfx.gd`).
The project keeps its existing WAV effects and adds compressed OGG ambience and new effects.
Godot imports the OGG files automatically when the project is opened.

## Compressed OGG additions

| Asset | In-game use |
|---|---|
| `ambient/rain_light_stage_loop.ogg` | Light-rain ambience |
| `ambient/rain_heavy_stage_loop.ogg` | Heavy rain (non-island themes) |
| `ambient/flood_stage_loop.ogg` | Island heavy-rain ambience |
| `ambient/thunderstorm_stage_loop.ogg` | Storm ambience outside Battleground |
| `ambient/blizzard_stage_loop.ogg` | Winter / snow ambience |
| `ambient/drylands_wildwest_stage_loop.ogg` | Dry Lands and Wild West ambience |
| `ambient/battlefield_loop.ogg` | Battleground ambience |
| `weather/thunder_close.ogg` | Close thunder after a lightning flash |
| `weather/thunder_mid.ogg` | Medium-distance thunder after a lightning flash |
| `weather/thunder_distant.ogg` | Distant thunder after a lightning flash |
| `ambient/game_start_soft.ogg` | Level start / player control begins |
| `merchant/coin_clink_1.ogg` | Small crop delivery |
| `merchant/cash_register_sell.ogg` | Larger crop delivery |

The near-identical `coin_clink_2` variant from the source pack is intentionally not copied; one coin sound is sufficient.

## Existing WAV assets

The existing WAV files remain in place for UI, farming, player movement, mortar effects, and other established actions. They are not removed or renamed. This keeps unrelated calls and existing audio import settings intact.

## Ambience behavior

`Sfx.play_ambience(theme_id, weather_id)` starts the appropriate looping track and changes tracks when the level weather changes. OGG streams are explicitly configured to loop. The stage ambience fades out when the level ends.

Lightning in storm weather triggers one of three thunder clips after a distance-based delay. The visual flash appears first; the thunder follows shortly afterwards.
