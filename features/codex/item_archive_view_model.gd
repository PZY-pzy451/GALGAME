extends RefCounted
class_name ItemArchiveViewModel

var state: StringName
var status_message: String
var entries: Array[Dictionary]
var selected_item_id: StringName
var selected_entry: Dictionary
var input_locked: bool


func _init(
	state_value: StringName = &"LOADING",
	status_message_value: String = "正在展开众声录…",
	entries_value: Array[Dictionary] = [],
	selected_item_id_value: StringName = &"",
	selected_entry_value: Dictionary = {},
	input_locked_value: bool = false
) -> void:
	state = state_value
	status_message = status_message_value
	entries = entries_value.duplicate(true)
	selected_item_id = selected_item_id_value
	selected_entry = selected_entry_value.duplicate(true)
	input_locked = input_locked_value
