extends Node
# Mouse and arrow keys take turns. While the mouse is moving, the keyboard highlight is
# switched off (only the button under the mouse is lit). The moment an arrow key or Enter
# is pressed, the highlight comes back on the button you were last on.
# Add one to a menu screen: `default_focus` is called when there is nothing to restore.

var default_focus := Callable()
var last_focus: Control = null

func _input(event):
	var vp := get_viewport()
	if event is InputEventMouseMotion:
		var fo := vp.gui_get_focus_owner()
		if fo != null and not fo.get_global_rect().grow(14.0).has_point(event.position):
			last_focus = fo
			fo.release_focus()
	elif event is InputEventKey and event.pressed and _is_nav(event):
		if vp.gui_get_focus_owner() == null:
			vp.set_input_as_handled()   # this press only brings the highlight back
			if last_focus != null and is_instance_valid(last_focus) \
					and last_focus.is_visible_in_tree() \
					and last_focus.focus_mode != Control.FOCUS_NONE:
				last_focus.grab_focus()
			elif default_focus.is_valid():
				default_focus.call()

func _is_nav(event: InputEvent) -> bool:
	for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
		if event.is_action_pressed(a):
			return true
	return false
