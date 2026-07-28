extends Resource
class_name SilentSignatureData

const VALID_VISUAL_PATTERNS: Array[StringName] = [
	&"BREATH_RING",
	&"ARMOR_PLATES",
	&"TAIL_CURVE",
	&"STOMACH_RIPPLE",
]

@export var signature_id: StringName = &""
@export var character_id: StringName = &""
@export var visual_pattern: StringName = &""
@export var haptic_pattern_ms: PackedInt32Array = []
@export_range(0.05, 1.0, 0.05) var haptic_amplitude: float = 0.5


static func from_dictionary(data: Dictionary) -> SilentSignatureData:
	var model := SilentSignatureData.new()
	model.signature_id = StringName(data.get("signature_id", ""))
	model.character_id = StringName(data.get("character_id", ""))
	model.visual_pattern = StringName(data.get("visual_pattern", ""))
	var pattern_value: Variant = data.get("haptic_pattern_ms", [])
	if pattern_value is Array:
		for entry: Variant in pattern_value:
			model.haptic_pattern_ms.append(int(entry))
	model.haptic_amplitude = float(
		data.get("haptic_amplitude", 0.5)
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if signature_id == &"" or character_id == &"":
		errors.append("静音特征缺少特征或角色 ID")
	if visual_pattern not in VALID_VISUAL_PATTERNS:
		errors.append("%s 使用未知视觉特征 %s" % [signature_id, visual_pattern])
	if (
		haptic_pattern_ms.is_empty()
		or haptic_pattern_ms.size() % 2 == 0
	):
		errors.append("%s 的振动序列必须为非空奇数段" % signature_id)
	for duration_ms: int in haptic_pattern_ms:
		if duration_ms < 20 or duration_ms > 1000:
			errors.append("%s 的振动时长越界" % signature_id)
			break
	if haptic_amplitude < 0.05 or haptic_amplitude > 1.0:
		errors.append("%s 的振动强度越界" % signature_id)
	return errors


func to_dictionary() -> Dictionary:
	return {
		"signature_id": signature_id,
		"character_id": character_id,
		"visual_pattern": visual_pattern,
		"haptic_pattern_ms": Array(haptic_pattern_ms),
		"haptic_amplitude": haptic_amplitude,
	}
