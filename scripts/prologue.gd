extends Control
# The prologue: a few pixel-art stills with narration in the dialogue panel. Plays on a
# new game and can be replayed from the level select. When it ends (or Esc skips it) it
# goes to Game.after_prologue. The epilogue can reuse this by swapping SLIDES.

const ART := preload("res://scripts/prologue_art.gd")
const DIALOGUE := preload("res://scripts/dialogue.gd")

# one entry per still: the art id (prologue_art.gd) and the narration lines
const SLIDES := [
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

var art: Control
var shot: TextureRect
var dialogue

func _ready():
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
	Sfx.play_ambience("drylands", "dry")   # a thin desolate wind under the narration
	for s in SLIDES:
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
	_leave()

func _leave() -> void:
	Sfx.stop_ambience(0.5)
	get_tree().change_scene_to_file(Game.after_prologue)
