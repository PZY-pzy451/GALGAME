extends RefCounted
class_name SilentModeViewState

var state: StringName
var mode_id: StringName
var signatures: Array[Dictionary]
var active_signature_id: StringName
var round_index: int
var total_rounds: int
var selected_signature_id: StringName
var recognized_character_ids: Array[StringName]
var wrong_attempts: int
var input_locked: bool
var choice_enabled: bool
var replay_enabled: bool
var retry_available: bool
var completed: bool
var error_state: bool


func _init(
	p_state: StringName = &"LOADING",
	p_mode_id: StringName = &"",
	p_signatures: Array[Dictionary] = [],
	p_active_signature_id: StringName = &"",
	p_round_index: int = 0,
	p_total_rounds: int = 0,
	p_selected_signature_id: StringName = &"",
	p_recognized_character_ids: Array[StringName] = [],
	p_wrong_attempts: int = 0,
	p_input_locked: bool = true,
	p_choice_enabled: bool = false,
	p_replay_enabled: bool = false,
	p_retry_available: bool = false,
	p_completed: bool = false,
	p_error_state: bool = false
) -> void:
	state = p_state
	mode_id = p_mode_id
	signatures = p_signatures.duplicate(true)
	active_signature_id = p_active_signature_id
	round_index = p_round_index
	total_rounds = p_total_rounds
	selected_signature_id = p_selected_signature_id
	recognized_character_ids = (
		p_recognized_character_ids.duplicate()
	)
	wrong_attempts = p_wrong_attempts
	input_locked = p_input_locked
	choice_enabled = p_choice_enabled
	replay_enabled = p_replay_enabled
	retry_available = p_retry_available
	completed = p_completed
	error_state = p_error_state
