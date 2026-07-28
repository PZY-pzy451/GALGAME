extends RefCounted
class_name NarrativeViewModel

var line_index: int
var speaker: String
var dialogue_text: String
var visible_characters: int
var total_characters: int
var is_typing: bool
var choices_visible: bool
var choices: Array[Dictionary]
var input_locked: bool
var after_battle: bool
var background_key: StringName
var active_portrait: StringName
var chapter_id: StringName
var source_trace_visible: bool
var source_trace_text: String
var story_mode: StringName
var story_node_id: StringName
var stage_title: String
var choice_prompt: String
var interaction_status: String
var scene_label: String
var artifact_text: String


func _init(
	line_index_value: int = 0,
	speaker_value: String = "",
	dialogue_text_value: String = "",
	visible_characters_value: int = 0,
	choices_visible_value: bool = false,
	choices_value: Array[Dictionary] = [],
	input_locked_value: bool = false,
	after_battle_value: bool = false,
	background_key_value: StringName = &"wind_tower",
	active_portrait_value: StringName = &"left",
	chapter_id_value: StringName = &"P00",
	source_trace_visible_value: bool = false,
	source_trace_text_value: String = "",
	story_mode_value: StringName = &"legacy",
	story_node_id_value: StringName = &"",
	stage_title_value: String = "",
	choice_prompt_value: String = "",
	interaction_status_value: String = "",
	scene_label_value: String = "",
	artifact_text_value: String = ""
) -> void:
	line_index = line_index_value
	speaker = speaker_value
	dialogue_text = dialogue_text_value
	total_characters = dialogue_text.length()
	visible_characters = clampi(
		visible_characters_value,
		0,
		total_characters
	)
	is_typing = (
		visible_characters < total_characters
		and not choices_visible_value
		and not input_locked_value
	)
	choices_visible = choices_visible_value
	choices = choices_value.duplicate(true)
	input_locked = input_locked_value
	after_battle = after_battle_value
	background_key = background_key_value
	active_portrait = active_portrait_value
	chapter_id = chapter_id_value
	source_trace_visible = source_trace_visible_value
	source_trace_text = source_trace_text_value
	story_mode = story_mode_value
	story_node_id = story_node_id_value
	stage_title = stage_title_value
	choice_prompt = choice_prompt_value
	interaction_status = interaction_status_value
	scene_label = scene_label_value
	artifact_text = artifact_text_value
