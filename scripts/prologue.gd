extends Control
# The prologue: a few pixel-art stills with narration in the dialogue panel. Plays on a
# new game and can be replayed from the level select. When it ends (or Esc skips it) it
# goes to Game.after_prologue. The epilogue can reuse this by swapping SLIDES.

const ART := preload("res://scripts/prologue_art.gd")
const DIALOGUE := preload("res://scripts/dialogue.gd")

# One entry per still: the art id (prologue_art.gd) and its narration lines.
const PROLOGUE_SLIDES := [
	{"art": "city", "lines": [
		"The city ran out of food slowly, then all at once.",
		"The dairy shut its shutters first. Soon the queues outside the ration hatch were longer than the shelves were full.",
	]},
	{"art": "lab", "lines": [
		"In a lab above the empty streets, a few scientists kept one light burning.",
		"Under it grew a single seedling, bred to grow fast and never stop. They called it Overgrown.",
	]},
	{"art": "farm", "lines": [
		"The last farm still standing was Old Elm, out past the city wall.",
		"The old farmer took the crate and said he'd give it soil, water, and every bit of stubbornness he had left.",
	]},
]

# The epilogue picks up after the Battleground and closes the farmer's story.
const EPILOGUE_SLIDES := [
	{"art": "epilogue_review", "lines": [
		"When the last storm passed, the front line finally fell quiet. The harvest had made it through.",
		"Back at the lab, the team compared every report: the island rain, the dry fields, the western valley, the snow, and the crops grown under fire.",
	]},
	{"art": "epilogue_handover", "lines": [
		"The scientists returned to Old Elm with more than a crate of seeds. They brought the results, the tools, and a plan the whole town could use.",
		"The old farmer listened, then handed the first new seedlings to the people who had come to help.",
	]},
	{"art": "epilogue_harvest", "lines": [
		"Soon, neighboring farms began planting again. One plot became a field; one field became a market full of food.",
		"The work was shared now. No single farmer, scientist, or soldier had to carry it alone.",
	]},
	{"art": "epilogue_sunrise", "lines": [
		"At sunrise, the farmer stood above the fields and watched the town wake up to a different kind of morning.",
		"Overgrown had started as one stubborn seedling. It became a future the whole town could grow for itself.",
	]},
]

var art: Control
var shot: TextureRect
var dialogue
var story_kind := "prologue"

func _ready():
	story_kind = Game.story_kind
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# the still is drawn on a 320x180 grid and scaled x4 with nearest filtering
	var view := SubViewport.new()
	view.size = Vector2i(ART.W, ART.H)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	art = ART.new()
	art.size = Vector2(ART.W, ART.H)
	view.add_child(art)
	shot = TextureRect.new()
	shot.texture = view.get_texture()
	shot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_SCALE
	shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shot.modulate.a = 0.0
	shot.add_child(view)
	add_child(shot)

	dialogue = DIALOGUE.new()
	add_child(dialogue)
	_run()

func _run() -> void:
	# Keep the quiet opening ambience for the prologue; the epilogue uses the calmer
	# farm atmosphere so the final sequence feels like a return home.
	if story_kind == "epilogue":
		Sfx.play_ambience("green")
	else:
		Sfx.play_ambience("drylands", "dry")
	var slides: Array = EPILOGUE_SLIDES if story_kind == "epilogue" else PROLOGUE_SLIDES
	for s in slides:
		art.slide = s.art
		art.queue_redraw()
		await get_tree().process_frame
		create_tween().tween_property(shot, "modulate:a", 1.0, 0.8)
		await get_tree().create_timer(0.5).timeout
		dialogue.play_narration(s.lines)
		await dialogue.finished
		if dialogue.cancelled:
			break
		var tw := create_tween()
		tw.tween_property(shot, "modulate:a", 0.0, 0.6)
		await tw.finished
	# Mark the sequence seen even if the player skips it with Esc. If the game
	# closes before this point, the save flag remains false and it resumes next load.
	if story_kind == "epilogue":
		Game.epilogue_seen = true
	else:
		Game.prologue_seen = true
	Game.save_game()
	_leave()

func _leave() -> void:
	Sfx.stop_ambience(0.5)
	Game.story_kind = "prologue"
	get_tree().change_scene_to_file(Game.after_prologue)
