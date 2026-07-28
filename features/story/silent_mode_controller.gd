extends RefCounted
class_name SilentModeController

signal view_state_changed(view_state: SilentModeViewState)
signal haptic_pulse_requested(
	signature_id: StringName,
	duration_ms: int,
	amplitude: float
)
signal mode_completed(result: Dictionary)

const VALID_STATES: Array[StringName] = [
	&"LOADING",
	&"PLAYING_CUE",
	&"AWAITING_CHOICE",
	&"FEEDBACK",
	&"COMPLETED",
	&"ERROR",
]
const FORBIDDEN_FIELDS: Array[StringName] = [
	&"prompt",
	&"text",
	&"label",
	&"audio_key",
	&"standard_audio_key",
]

var current_view_state := SilentModeViewState.new()
var last_configuration_errors: Array[String] = []

var _candidate: Dictionary = {}
var _mode: Dictionary = {}
var _state: StringName = &"LOADING"
var _round_index: int = 0
var _active_signature_id: StringName = &""
var _selected_signature_id: StringName = &""
var _recognized_character_ids: Array[StringName] = []
var _wrong_attempts: int = 0
var _pattern_step: int = 0
var _step_elapsed: float = 0.0
var _feedback_elapsed: float = 0.0
var _completion_emitted: bool = false


func present(mode: Dictionary) -> bool:
	_candidate = mode.duplicate(true)
	_mode.clear()
	_reset_progress()
	_state = &"LOADING"
	_publish()
	last_configuration_errors = configuration_errors(_candidate)
	if not last_configuration_errors.is_empty():
		_state = &"ERROR"
		_publish()
		return false
	_mode = _candidate.duplicate(true)
	_begin_cue()
	return true


func retry() -> bool:
	if _state != &"ERROR" or _candidate.is_empty():
		return false
	return present(_candidate)


func request_replay() -> bool:
	if _state != &"AWAITING_CHOICE":
		return false
	_begin_cue()
	return true


func select_signature(signature_id: StringName) -> bool:
	if _state != &"AWAITING_CHOICE":
		return false
	if _signature(signature_id).is_empty():
		return false
	_selected_signature_id = signature_id
	if signature_id != _active_signature_id:
		_wrong_attempts += 1
		_begin_cue()
		return false
	var active := _signature(_active_signature_id)
	var character_id := StringName(
		active.get("character_id", &"")
	)
	if character_id not in _recognized_character_ids:
		_recognized_character_ids.append(character_id)
	_state = &"FEEDBACK"
	_feedback_elapsed = 0.0
	_publish()
	return true


func tick(delta: float) -> void:
	var safe_delta := maxf(delta, 0.0)
	if _state == &"PLAYING_CUE":
		_tick_cue(safe_delta)
	elif _state == &"FEEDBACK":
		_feedback_elapsed += safe_delta
		if _feedback_elapsed >= float(
			_mode.get("feedback_seconds", 0.25)
		):
			_advance_round()


func is_input_locked() -> bool:
	return _state in [
		&"LOADING",
		&"PLAYING_CUE",
		&"FEEDBACK",
		&"COMPLETED",
	]


func _reset_progress() -> void:
	_round_index = 0
	_active_signature_id = &""
	_selected_signature_id = &""
	_recognized_character_ids.clear()
	_wrong_attempts = 0
	_pattern_step = 0
	_step_elapsed = 0.0
	_feedback_elapsed = 0.0
	_completion_emitted = false


func _begin_cue() -> void:
	var rounds := _round_order()
	if _round_index < 0 or _round_index >= rounds.size():
		_complete()
		return
	_active_signature_id = rounds[_round_index]
	_selected_signature_id = &""
	_pattern_step = 0
	_step_elapsed = 0.0
	_state = &"PLAYING_CUE"
	_publish()
	_emit_pulse_for_step()


func _tick_cue(delta: float) -> void:
	var pattern := _active_pattern()
	if pattern.is_empty():
		_state = &"ERROR"
		_publish()
		return
	_step_elapsed += delta
	while _state == &"PLAYING_CUE":
		var duration_seconds := (
			float(int(pattern[_pattern_step])) / 1000.0
		)
		if _step_elapsed < duration_seconds:
			break
		_step_elapsed -= duration_seconds
		_pattern_step += 1
		if _pattern_step >= pattern.size():
			_state = &"AWAITING_CHOICE"
			_publish()
			break
		_emit_pulse_for_step()


func _emit_pulse_for_step() -> void:
	if _pattern_step % 2 != 0:
		return
	var signature := _signature(_active_signature_id)
	var pattern_value: Variant = signature.get(
		"haptic_pattern_ms",
		[]
	)
	if not pattern_value is Array:
		return
	var pattern := pattern_value as Array
	if _pattern_step >= pattern.size():
		return
	haptic_pulse_requested.emit(
		_active_signature_id,
		int(pattern[_pattern_step]),
		float(signature.get("haptic_amplitude", 0.5))
	)


func _advance_round() -> void:
	_round_index += 1
	if _round_index >= _round_order().size():
		_complete()
		return
	_begin_cue()


func _complete() -> void:
	if _completion_emitted:
		return
	_state = &"COMPLETED"
	_completion_emitted = true
	_publish()
	mode_completed.emit(
		{
			"mode_id": _mode_id(),
			"chapter_id": StringName(
				_mode.get("chapter_id", &"")
			),
			"encounter_id": StringName(
				_mode.get("encounter_id", &"")
			),
			"phase_id": StringName(
				_mode.get("phase_id", &"")
			),
			"outcome": &"RECOGNIZED",
			"recognized_character_ids": (
				_recognized_character_ids.duplicate()
			),
			"wrong_attempts": _wrong_attempts,
			"accessible_channels": [
				&"HAPTIC",
				&"CHARACTER_VISUAL",
			],
			"text_enabled": false,
			"standard_audio_enabled": false,
			"valid_completion": true,
		}
	)


func _mode_id() -> StringName:
	return StringName(
		_mode.get("mode_id", _mode.get("id", &""))
	)


func _round_order() -> Array[StringName]:
	var result: Array[StringName] = []
	var value: Variant = _mode.get(
		"round_order",
		_candidate.get("round_order", [])
	)
	if value is Array:
		for entry: Variant in value:
			result.append(StringName(entry))
	return result


func _signatures() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var value: Variant = _mode.get(
		"signatures",
		_candidate.get("signatures", [])
	)
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func _signature(signature_id: StringName) -> Dictionary:
	for signature: Dictionary in _signatures():
		if StringName(
			signature.get("signature_id", &"")
		) == signature_id:
			return signature
	return {}


func _active_pattern() -> Array:
	var signature := _signature(_active_signature_id)
	var value: Variant = signature.get("haptic_pattern_ms", [])
	return value as Array if value is Array else []


func _publish() -> void:
	var signatures := _signatures()
	var round_count := _round_order().size()
	current_view_state = SilentModeViewState.new(
		_state,
		_mode_id(),
		signatures,
		_active_signature_id,
		_round_index,
		round_count,
		_selected_signature_id,
		_recognized_character_ids,
		_wrong_attempts,
		is_input_locked(),
		_state == &"AWAITING_CHOICE",
		_state == &"AWAITING_CHOICE",
		_state == &"ERROR",
		_state == &"COMPLETED",
		_state == &"ERROR"
	)
	view_state_changed.emit(current_view_state)


static func configuration_errors(mode: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for field: StringName in FORBIDDEN_FIELDS:
		if mode.has(field):
			errors.append("完全静音配置不得包含文字或标准音字段 %s" % field)
	var mode_id := StringName(
		mode.get("mode_id", mode.get("id", &""))
	)
	if (
		mode_id == &""
		or StringName(mode.get("chapter_id", &"")) == &""
		or StringName(mode.get("encounter_id", &"")) == &""
		or StringName(mode.get("phase_id", &"")) == &""
	):
		errors.append("完全静音配置缺少稳定引用")
	if (
		bool(mode.get("text_enabled", true))
		or bool(mode.get("standard_audio_enabled", true))
	):
		errors.append("完全静音配置必须关闭文字与标准音")
	var signatures_value: Variant = mode.get("signatures", [])
	var signature_ids: Array[StringName] = []
	var character_ids: Array[StringName] = []
	if not signatures_value is Array:
		errors.append("完全静音 signatures 必须是数组")
	else:
		var signatures := signatures_value as Array
		if signatures.size() != 4:
			errors.append("完全静音必须配置四种同伴特征")
		for entry: Variant in signatures:
			if not entry is Dictionary:
				errors.append("完全静音特征必须是对象")
				continue
			var signature := entry as Dictionary
			for field: StringName in FORBIDDEN_FIELDS:
				if signature.has(field):
					errors.append(
						"完全静音特征不得包含文字或标准音字段 %s"
						% field
					)
			var model := SilentSignatureData.from_dictionary(
				signature
			)
			for error: String in model.validation_errors():
				errors.append(error)
			if model.signature_id in signature_ids:
				errors.append("完全静音特征 ID 重复")
			if model.character_id in character_ids:
				errors.append("完全静音角色重复")
			signature_ids.append(model.signature_id)
			character_ids.append(model.character_id)
	var rounds_value: Variant = mode.get("round_order", [])
	if not rounds_value is Array:
		errors.append("完全静音 round_order 必须是数组")
	else:
		var rounds := rounds_value as Array
		if rounds.size() != 4:
			errors.append("完全静音必须配置四轮辨认")
		var seen: Array[StringName] = []
		for entry: Variant in rounds:
			var signature_id := StringName(entry)
			if (
				signature_id not in signature_ids
				or signature_id in seen
			):
				errors.append("完全静音轮次引用无效或重复")
			seen.append(signature_id)
	var feedback_seconds := float(
		mode.get("feedback_seconds", 0.25)
	)
	if feedback_seconds < 0.05 or feedback_seconds > 2.0:
		errors.append("完全静音反馈时长越界")
	return errors
