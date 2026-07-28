extends Resource
class_name WaitConsentInteractionData

const VALID_MODES: Array[StringName] = [
	&"BREATH_WAIT",
	&"CONSENT",
]

@export var interaction_id: StringName = &""
@export var chapter_id: StringName = &""
@export var mode: StringName = &"BREATH_WAIT"
@export_multiline var prompt: String = ""
@export_multiline var context_text: String = ""
@export var primary_label: String = ""
@export var secondary_label: String = ""
@export_multiline var completion_text: String = ""
@export_multiline var decline_text: String = ""
@export_range(1, 20, 1) var breath_target: int = 1
@export_range(0.05, 10.0, 0.05) var breath_phase_seconds: float = 0.8
@export var decline_is_valid: bool = true


static func from_dictionary(
	data: Dictionary
) -> WaitConsentInteractionData:
	var model := WaitConsentInteractionData.new()
	model.interaction_id = StringName(data.get("id", ""))
	model.chapter_id = StringName(data.get("chapter_id", ""))
	model.mode = StringName(data.get("mode", ""))
	model.prompt = str(data.get("prompt", "")).strip_edges()
	model.context_text = str(
		data.get("context_text", "")
	).strip_edges()
	model.primary_label = str(
		data.get("primary_label", "")
	).strip_edges()
	model.secondary_label = str(
		data.get("secondary_label", "")
	).strip_edges()
	model.completion_text = str(
		data.get("completion_text", "")
	).strip_edges()
	model.decline_text = str(
		data.get("decline_text", "")
	).strip_edges()
	model.breath_target = int(data.get("breath_target", 1))
	model.breath_phase_seconds = float(
		data.get("breath_phase_seconds", 0.8)
	)
	model.decline_is_valid = bool(
		data.get("decline_is_valid", true)
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if interaction_id == &"" or chapter_id == &"":
		errors.append("等待/同意交互缺少 ID 或章节引用")
	if mode not in VALID_MODES:
		errors.append("%s 使用未知交互模式 %s" % [interaction_id, mode])
	if prompt.is_empty() or context_text.is_empty():
		errors.append("%s 缺少提示或上下文文字" % interaction_id)
	if primary_label.is_empty() or completion_text.is_empty():
		errors.append("%s 缺少主操作或完成文字" % interaction_id)
	if mode == &"BREATH_WAIT":
		if secondary_label.is_empty():
			errors.append("%s 缺少催促操作文字" % interaction_id)
		if breath_target < 1 or breath_target > 20:
			errors.append("%s 的呼吸目标无效" % interaction_id)
		if (
			breath_phase_seconds < 0.05
			or breath_phase_seconds > 10.0
		):
			errors.append("%s 的呼吸阶段时长无效" % interaction_id)
	if mode == &"CONSENT":
		if secondary_label.is_empty() or decline_text.is_empty():
			errors.append("%s 缺少拒绝操作或拒绝结果文字" % interaction_id)
		if not decline_is_valid:
			errors.append("%s 必须把拒绝视为有效结果" % interaction_id)
	return errors


func to_interaction_dictionary() -> Dictionary:
	return {
		"interaction_id": interaction_id,
		"chapter_id": chapter_id,
		"mode": mode,
		"prompt": prompt,
		"context_text": context_text,
		"primary_label": primary_label,
		"secondary_label": secondary_label,
		"completion_text": completion_text,
		"decline_text": decline_text,
		"breath_target": breath_target,
		"breath_phase_seconds": breath_phase_seconds,
		"decline_is_valid": decline_is_valid,
	}
