extends RefCounted
class_name WaitConsentController

signal view_state_changed(view_state: WaitConsentViewState)
signal interaction_completed(result: Dictionary)

const VALID_STATES: Array[StringName] = [
	&"LOADING",
	&"READY",
	&"INHALE",
	&"EXHALE",
	&"COMPLETED",
	&"ERROR",
]
const FORBIDDEN_TIMER_FIELDS: Array[StringName] = [
	&"countdown_seconds",
	&"deadline_seconds",
	&"auto_complete_seconds",
]

var current_view_state := WaitConsentViewState.new()
var last_configuration_errors: Array[String] = []

var _candidate: Dictionary = {}
var _interaction: Dictionary = {}
var _state: StringName = &"LOADING"
var _completed_breaths: int = 0
var _breath_phase: StringName = &"READY"
var _phase_elapsed: float = 0.0
var _interruptions: int = 0
var _outcome: StringName = &""
var _result_text: String = ""
var _completion_emitted: bool = false


func present(interaction: Dictionary) -> bool:
	_candidate = interaction.duplicate(true)
	_interaction.clear()
	_state = &"LOADING"
	_completed_breaths = 0
	_breath_phase = &"READY"
	_phase_elapsed = 0.0
	_interruptions = 0
	_outcome = &""
	_result_text = ""
	_completion_emitted = false
	_publish()
	last_configuration_errors = configuration_errors(_candidate)
	if not last_configuration_errors.is_empty():
		_interaction.clear()
		_state = &"ERROR"
		_publish()
		return false
	_interaction = _candidate.duplicate(true)
	_state = &"READY"
	_publish()
	return true


func retry() -> bool:
	if _state != &"ERROR" or _candidate.is_empty():
		return false
	return present(_candidate)


func request_primary() -> bool:
	if _state != &"READY":
		return false
	match _mode():
		&"BREATH_WAIT":
			_state = &"INHALE"
			_breath_phase = &"INHALE"
			_phase_elapsed = 0.0
			_publish()
			return true
		&"CONSENT":
			_complete(&"GRANTED")
			return true
	return false


func request_secondary() -> bool:
	if _state != &"READY":
		return false
	match _mode():
		&"BREATH_WAIT":
			if _completed_breaths <= 0:
				return false
			_completed_breaths = 0
			_interruptions += 1
			_breath_phase = &"READY"
			_result_text = ""
			_publish()
			return true
		&"CONSENT":
			_complete(&"DECLINED")
			return true
	return false


func tick(delta: float) -> void:
	if _state not in [&"INHALE", &"EXHALE"]:
		return
	_phase_elapsed += maxf(delta, 0.0)
	var duration := float(
		_interaction.get("breath_phase_seconds", 0.8)
	)
	if _phase_elapsed < duration:
		return
	_phase_elapsed = 0.0
	if _state == &"INHALE":
		_state = &"EXHALE"
		_breath_phase = &"EXHALE"
		_publish()
		return
	_completed_breaths += 1
	_breath_phase = &"READY"
	if _completed_breaths >= _breath_target():
		_complete(&"WAITED")
		return
	_state = &"READY"
	_result_text = ""
	_publish()


func is_input_locked() -> bool:
	return _state in [
		&"LOADING",
		&"INHALE",
		&"EXHALE",
		&"COMPLETED",
	]


func _complete(outcome: StringName) -> void:
	if _completion_emitted:
		return
	_outcome = outcome
	_state = &"COMPLETED"
	_breath_phase = &"READY"
	_result_text = (
		str(_interaction.get("decline_text", ""))
		if outcome == &"DECLINED"
		else str(_interaction.get("completion_text", ""))
	)
	_completion_emitted = true
	_publish()
	interaction_completed.emit(_completion_payload())


func _completion_payload() -> Dictionary:
	var result := {
		"interaction_id": StringName(
			_interaction.get("interaction_id", &"")
		),
		"chapter_id": StringName(
			_interaction.get("chapter_id", &"")
		),
		"mode": _mode(),
		"outcome": _outcome,
		"valid_completion": true,
	}
	if _mode() == &"BREATH_WAIT":
		result["completed_breaths"] = _completed_breaths
		result["interruptions"] = _interruptions
	elif _mode() == &"CONSENT":
		result["consent_granted"] = _outcome == &"GRANTED"
		result["refusal_valid"] = _outcome == &"DECLINED"
	return result


func _mode() -> StringName:
	return StringName(_interaction.get("mode", &""))


func _breath_target() -> int:
	return int(_interaction.get("breath_target", 0))


func _publish() -> void:
	var source := (
		_candidate
		if _interaction.is_empty()
		else _interaction
	)
	var primary_enabled := _state == &"READY"
	var secondary_enabled := _state == &"READY"
	if StringName(source.get("mode", &"")) == &"BREATH_WAIT":
		secondary_enabled = (
			secondary_enabled and _completed_breaths > 0
		)
	current_view_state = WaitConsentViewState.new(
		_state,
		StringName(source.get("interaction_id", &"")),
		StringName(source.get("chapter_id", &"")),
		StringName(source.get("mode", &"")),
		str(source.get("prompt", "")),
		str(source.get("context_text", "")),
		str(source.get("primary_label", "")),
		str(source.get("secondary_label", "")),
		_result_text,
		_completed_breaths,
		int(source.get("breath_target", 0)),
		_breath_phase,
		_interruptions,
		_outcome,
		is_input_locked(),
		primary_enabled,
		secondary_enabled,
		_state == &"ERROR",
		_state == &"COMPLETED",
		_error_message()
	)
	view_state_changed.emit(current_view_state)


func _error_message() -> String:
	if _state != &"ERROR":
		return ""
	if last_configuration_errors.is_empty():
		return "等待/同意交互读取失败"
	return last_configuration_errors[0]


static func configuration_errors(
	interaction: Dictionary
) -> Array[String]:
	var errors: Array[String] = []
	for field: StringName in FORBIDDEN_TIMER_FIELDS:
		if interaction.has(field):
			errors.append("等待交互不得配置倒计时字段 %s" % field)
	var interaction_id := StringName(
		interaction.get("interaction_id", &"")
	)
	var chapter_id := StringName(
		interaction.get("chapter_id", &"")
	)
	var mode := StringName(interaction.get("mode", &""))
	if interaction_id == &"" or chapter_id == &"":
		errors.append("等待/同意交互缺少 ID 或章节")
	if mode not in WaitConsentInteractionData.VALID_MODES:
		errors.append("未知等待/同意模式：%s" % mode)
	if str(interaction.get("prompt", "")).strip_edges().is_empty():
		errors.append("等待/同意交互缺少 prompt")
	if str(
		interaction.get("context_text", "")
	).strip_edges().is_empty():
		errors.append("等待/同意交互缺少 context_text")
	if str(
		interaction.get("primary_label", "")
	).strip_edges().is_empty():
		errors.append("等待/同意交互缺少 primary_label")
	if str(
		interaction.get("completion_text", "")
	).strip_edges().is_empty():
		errors.append("等待/同意交互缺少 completion_text")
	if mode == &"BREATH_WAIT":
		var target := int(interaction.get("breath_target", 0))
		var duration := float(
			interaction.get("breath_phase_seconds", 0.0)
		)
		if target < 1 or target > 20:
			errors.append("BREATH_WAIT 呼吸目标无效")
		if duration < 0.05 or duration > 10.0:
			errors.append("BREATH_WAIT 呼吸阶段时长无效")
		if str(
			interaction.get("secondary_label", "")
		).strip_edges().is_empty():
			errors.append("BREATH_WAIT 缺少催促操作")
	if mode == &"CONSENT":
		if str(
			interaction.get("secondary_label", "")
		).strip_edges().is_empty():
			errors.append("CONSENT 缺少拒绝操作")
		if str(
			interaction.get("decline_text", "")
		).strip_edges().is_empty():
			errors.append("CONSENT 缺少拒绝结果")
		if not bool(interaction.get("decline_is_valid", false)):
			errors.append("CONSENT 必须把拒绝视为有效结果")
	return errors
