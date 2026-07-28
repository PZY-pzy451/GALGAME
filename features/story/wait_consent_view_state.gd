extends RefCounted
class_name WaitConsentViewState

var state: StringName
var interaction_id: StringName
var chapter_id: StringName
var mode: StringName
var prompt: String
var context_text: String
var primary_label: String
var secondary_label: String
var result_text: String
var completed_breaths: int
var breath_target: int
var breath_phase: StringName
var interruptions: int
var outcome: StringName
var input_locked: bool
var primary_enabled: bool
var secondary_enabled: bool
var retry_available: bool
var completed: bool
var error_message: String


func _init(
	p_state: StringName = &"LOADING",
	p_interaction_id: StringName = &"",
	p_chapter_id: StringName = &"",
	p_mode: StringName = &"",
	p_prompt: String = "",
	p_context_text: String = "",
	p_primary_label: String = "",
	p_secondary_label: String = "",
	p_result_text: String = "",
	p_completed_breaths: int = 0,
	p_breath_target: int = 0,
	p_breath_phase: StringName = &"READY",
	p_interruptions: int = 0,
	p_outcome: StringName = &"",
	p_input_locked: bool = true,
	p_primary_enabled: bool = false,
	p_secondary_enabled: bool = false,
	p_retry_available: bool = false,
	p_completed: bool = false,
	p_error_message: String = ""
) -> void:
	state = p_state
	interaction_id = p_interaction_id
	chapter_id = p_chapter_id
	mode = p_mode
	prompt = p_prompt
	context_text = p_context_text
	primary_label = p_primary_label
	secondary_label = p_secondary_label
	result_text = p_result_text
	completed_breaths = p_completed_breaths
	breath_target = p_breath_target
	breath_phase = p_breath_phase
	interruptions = p_interruptions
	outcome = p_outcome
	input_locked = p_input_locked
	primary_enabled = p_primary_enabled
	secondary_enabled = p_secondary_enabled
	retry_available = p_retry_available
	completed = p_completed
	error_message = p_error_message
