extends RefCounted
class_name QuestionViewState

var mode: StringName
var prompt: String
var target_text: String
var audio_key: StringName
var options: Array[Dictionary]
var selected_option: StringName
var input_text: String
var sort_tokens: Array[String]
var assist_used: bool
var voice_playing: bool
var voice_slow: bool
var submitted: bool
var submit_enabled: bool


func _init(
	mode_value: StringName = &"SELECT",
	prompt_value: String = "",
	target_text_value: String = "",
	audio_key_value: StringName = &"",
	options_value: Array[Dictionary] = [],
	selected_option_value: StringName = &"",
	input_text_value: String = "",
	sort_tokens_value: Array[String] = [],
	assist_used_value: bool = false,
	voice_playing_value: bool = false,
	voice_slow_value: bool = false,
	submitted_value: bool = false,
	submit_enabled_value: bool = false
) -> void:
	mode = mode_value
	prompt = prompt_value
	target_text = target_text_value
	audio_key = audio_key_value
	options = options_value.duplicate(true)
	selected_option = selected_option_value
	input_text = input_text_value
	sort_tokens = sort_tokens_value.duplicate()
	assist_used = assist_used_value
	voice_playing = voice_playing_value
	voice_slow = voice_slow_value
	submitted = submitted_value
	submit_enabled = submit_enabled_value
