extends RefCounted
class_name VocabularyViewModel

var state: StringName
var status_message: String
var filters: Array[Dictionary]
var active_filter: StringName
var search_query: String
var words: Array[Dictionary]
var selected_word_id: StringName
var selected_word: Dictionary
var voice_playing: bool
var voice_key: StringName
var voice_slow: bool
var review_summary: Dictionary
var input_locked: bool


func _init(
	state_value: StringName = &"NORMAL",
	status_message_value: String = "",
	filters_value: Array[Dictionary] = [],
	active_filter_value: StringName = &"all",
	search_query_value: String = "",
	words_value: Array[Dictionary] = [],
	selected_word_id_value: StringName = &"",
	selected_word_value: Dictionary = {},
	voice_playing_value: bool = false,
	voice_key_value: StringName = &"",
	voice_slow_value: bool = false,
	review_summary_value: Dictionary = {},
	input_locked_value: bool = false
) -> void:
	state = state_value
	status_message = status_message_value
	filters = filters_value.duplicate(true)
	active_filter = active_filter_value
	search_query = search_query_value
	words = words_value.duplicate(true)
	selected_word_id = selected_word_id_value
	selected_word = selected_word_value.duplicate(true)
	voice_playing = voice_playing_value
	voice_key = voice_key_value
	voice_slow = voice_slow_value
	review_summary = review_summary_value.duplicate(true)
	input_locked = input_locked_value
