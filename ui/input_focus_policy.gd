extends RefCounted
class_name InputFocusPolicy

const POINTER_MOUSE_ID := -2


static func is_focus_candidate(control: Control) -> bool:
	if control == null or not is_instance_valid(control):
		return false
	if control.focus_mode == Control.FOCUS_NONE:
		return false
	if not control.is_visible_in_tree():
		return false
	if control is BaseButton and (control as BaseButton).disabled:
		return false
	return true


static func focusable_descendants(root: Node) -> Array[Control]:
	var result: Array[Control] = []
	if root == null:
		return result
	var candidates := root.find_children("*", "Control", true, false)
	for node: Node in candidates:
		var control := node as Control
		if is_focus_candidate(control):
			result.append(control)
	return result


static func first_focusable(root: Node) -> Control:
	var candidates := focusable_descendants(root)
	return candidates[0] if not candidates.is_empty() else null


static func link_focus_cycle(root: Node) -> Array[Control]:
	var candidates := focusable_descendants(root)
	if candidates.is_empty():
		return candidates
	for index: int in range(candidates.size()):
		var control := candidates[index]
		var previous := candidates[posmod(index - 1, candidates.size())]
		var next := candidates[(index + 1) % candidates.size()]
		control.focus_previous = control.get_path_to(previous)
		control.focus_next = control.get_path_to(next)
		control.focus_neighbor_top = control.get_path_to(previous)
		control.focus_neighbor_bottom = control.get_path_to(next)
	return candidates


static func is_back_event(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause"):
		return true
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return (
			key_event.pressed
			and not key_event.echo
			and (
				key_event.keycode == KEY_BACK
				or key_event.physical_keycode == KEY_BACK
			)
		)
	return false


static func pointer_id(event: InputEvent) -> int:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			return POINTER_MOUSE_ID
	elif event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).index
	return -1


static func is_primary_pointer_event(event: InputEvent) -> bool:
	return pointer_id(event) != -1


static func is_pointer_pressed(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return false
