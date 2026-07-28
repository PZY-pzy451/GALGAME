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
var selected_evidence_ids: Array[StringName]
var min_selections: int
var max_selections: int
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
	selected_evidence_ids_value: Array[StringName] = [],
	min_selections_value: int = 1,
	max_selections_value: int = 1,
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
	selected_evidence_ids = (
		selected_evidence_ids_value.duplicate()
	)
	min_selections = min_selections_value
	max_selections = max_selections_value
	assist_used = assist_used_value
	voice_playing = voice_playing_value
	voice_slow = voice_slow_value
	submitted = submitted_value
	submit_enabled = submit_enabled_value
