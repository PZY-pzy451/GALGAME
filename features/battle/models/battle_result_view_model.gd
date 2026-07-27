extends RefCounted
class_name BattleResultViewModel

var title: String
var subtitle: String
var learning_summary: Array[Dictionary]
var battle_summary: Array[Dictionary]
var focus_words: Array[Dictionary]
var save_state: StringName
var save_message: String
var input_locked: bool


func _init(
	title_value: String = "声音回应了你",
	subtitle_value: String = "",
	learning_summary_value: Array[Dictionary] = [],
	battle_summary_value: Array[Dictionary] = [],
	focus_words_value: Array[Dictionary] = [],
	save_state_value: StringName = &"SAVED",
	save_message_value: String = "✓ 已安全保存",
	input_locked_value: bool = false
) -> void:
	title = title_value
	subtitle = subtitle_value
	learning_summary = learning_summary_value.duplicate(true)
	battle_summary = battle_summary_value.duplicate(true)
	focus_words = focus_words_value.duplicate(true)
	save_state = save_state_value
	save_message = save_message_value
	input_locked = input_locked_value
