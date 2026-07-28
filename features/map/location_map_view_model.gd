extends RefCounted
class_name LocationMapViewModel

var state: StringName
var status_message: String
var entries: Array[Dictionary]
var selected_location_id: StringName
var selected_entry: Dictionary
var input_locked: bool


func _init(
	p_state: StringName = &"LOADING",
	p_status_message: String = "正在展开地点地图…",
	p_entries: Array[Dictionary] = [],
	p_selected_location_id: StringName = &"",
	p_selected_entry: Dictionary = {},
	p_input_locked: bool = false
) -> void:
	state = p_state
	status_message = p_status_message
	entries = p_entries.duplicate(true)
	selected_location_id = p_selected_location_id
	selected_entry = p_selected_entry.duplicate(true)
	input_locked = p_input_locked
