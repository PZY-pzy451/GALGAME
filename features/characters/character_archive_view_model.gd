extends RefCounted
class_name CharacterArchiveViewModel

var state: StringName
var status_message: String
var profiles: Array[Dictionary]
var selected_character_id: StringName
var selected_profile: Dictionary
var input_locked: bool


func _init(
	state_value: StringName = &"LOADING",
	status_message_value: String = "正在读取角色档案…",
	profiles_value: Array[Dictionary] = [],
	selected_character_id_value: StringName = &"",
	selected_profile_value: Dictionary = {},
	input_locked_value: bool = false
) -> void:
	state = state_value
	status_message = status_message_value
	profiles = profiles_value.duplicate(true)
	selected_character_id = selected_character_id_value
	selected_profile = selected_profile_value.duplicate(true)
	input_locked = input_locked_value
