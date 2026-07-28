extends RefCounted
class_name LocationPlaceholderViewModel

var state: StringName
var status_message: String
var location: Dictionary
var selected_chapter_id: StringName
var input_locked: bool


func _init(
	p_state: StringName = &"LOADING",
	p_status_message: String = "正在抵达地点…",
	p_location: Dictionary = {},
	p_selected_chapter_id: StringName = &"",
	p_input_locked: bool = false
) -> void:
	state = p_state
	status_message = p_status_message
	location = p_location.duplicate(true)
	selected_chapter_id = p_selected_chapter_id
	input_locked = p_input_locked
