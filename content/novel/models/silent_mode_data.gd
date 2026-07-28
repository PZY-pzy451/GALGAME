extends Resource
class_name SilentModeData

@export var mode_id: StringName = &""
@export var chapter_id: StringName = &""
@export var encounter_id: StringName = &""
@export var phase_id: StringName = &""
@export var text_enabled: bool = false
@export var standard_audio_enabled: bool = false
@export var signatures: Array[SilentSignatureData] = []
@export var round_order: Array[StringName] = []
@export_range(0.05, 2.0, 0.05) var feedback_seconds: float = 0.25


static func from_dictionary(data: Dictionary) -> SilentModeData:
	var model := SilentModeData.new()
	model.mode_id = StringName(data.get("id", ""))
	model.chapter_id = StringName(data.get("chapter_id", ""))
	model.encounter_id = StringName(data.get("encounter_id", ""))
	model.phase_id = StringName(data.get("phase_id", ""))
	model.text_enabled = bool(data.get("text_enabled", false))
	model.standard_audio_enabled = bool(
		data.get("standard_audio_enabled", false)
	)
	var signatures_value: Variant = data.get("signatures", [])
	if signatures_value is Array:
		for entry: Variant in signatures_value:
			if entry is Dictionary:
				model.signatures.append(
					SilentSignatureData.from_dictionary(
						entry as Dictionary
					)
				)
	var rounds_value: Variant = data.get("round_order", [])
	if rounds_value is Array:
		for entry: Variant in rounds_value:
			model.round_order.append(StringName(entry))
	model.feedback_seconds = float(
		data.get("feedback_seconds", 0.25)
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if (
		mode_id == &""
		or chapter_id == &""
		or encounter_id == &""
		or phase_id == &""
	):
		errors.append("完全静音模式缺少稳定引用")
	if text_enabled or standard_audio_enabled:
		errors.append("完全静音模式必须关闭文字与标准音")
	if signatures.size() != 4 or round_order.size() != 4:
		errors.append("完全静音模式必须配置四种同伴特征")
	var signature_ids: Array[StringName] = []
	var character_ids: Array[StringName] = []
	for signature: SilentSignatureData in signatures:
		for error: String in signature.validation_errors():
			errors.append("%s：%s" % [mode_id, error])
		if signature.signature_id in signature_ids:
			errors.append("完全静音特征 ID 重复：%s" % signature.signature_id)
		if signature.character_id in character_ids:
			errors.append("完全静音角色重复：%s" % signature.character_id)
		signature_ids.append(signature.signature_id)
		character_ids.append(signature.character_id)
	var seen_rounds: Array[StringName] = []
	for signature_id: StringName in round_order:
		if signature_id not in signature_ids:
			errors.append("静音轮次引用未知特征：%s" % signature_id)
		elif signature_id in seen_rounds:
			errors.append("静音轮次重复特征：%s" % signature_id)
		seen_rounds.append(signature_id)
	if feedback_seconds < 0.05 or feedback_seconds > 2.0:
		errors.append("完全静音反馈时长越界")
	return errors


func signature(
	signature_id: StringName
) -> SilentSignatureData:
	for entry: SilentSignatureData in signatures:
		if entry.signature_id == signature_id:
			return entry
	return null


func to_dictionary() -> Dictionary:
	var signature_views: Array[Dictionary] = []
	for entry: SilentSignatureData in signatures:
		signature_views.append(entry.to_dictionary())
	return {
		"mode_id": mode_id,
		"chapter_id": chapter_id,
		"encounter_id": encounter_id,
		"phase_id": phase_id,
		"text_enabled": text_enabled,
		"standard_audio_enabled": standard_audio_enabled,
		"signatures": signature_views,
		"round_order": round_order.duplicate(),
		"feedback_seconds": feedback_seconds,
	}
