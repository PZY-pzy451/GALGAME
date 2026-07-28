extends Resource
class_name LearningUnitData

@export var unit_id: StringName = &""
@export var chapter_id: StringName = &""
@export_multiline var focus: String = ""
@export var kana: PackedStringArray = []
@export var vocabulary_ids: PackedStringArray = []
@export var allowed_question_modes: PackedStringArray = []
@export var emotional_safety_tag: StringName = &"normal"
@export var first_seen_story_node: StringName = &""


static func from_dictionary(data: Dictionary) -> LearningUnitData:
	var model := LearningUnitData.new()
	model.chapter_id = StringName(data.get("chapter_id", ""))
	model.unit_id = StringName("%s_LEARN" % model.chapter_id)
	model.focus = str(data.get("focus", "")).strip_edges()
	var vocabulary_value: Variant = data.get("vocabulary", [])
	if vocabulary_value is Array:
		for entry: Variant in vocabulary_value:
			model.vocabulary_ids.append(str(entry))
	model.emotional_safety_tag = StringName(
		data.get("emotional_safety", "normal")
	)
	model.first_seen_story_node = StringName(
		"%s_000" % model.chapter_id
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if unit_id == &"" or chapter_id == &"":
		errors.append("学习单元缺少 ID 或章节引用")
	if focus.is_empty():
		errors.append("%s 缺少学习重点" % unit_id)
	if vocabulary_ids.is_empty():
		errors.append("%s 缺少词汇映射" % unit_id)
	if emotional_safety_tag not in [&"normal", &"high"]:
		errors.append("%s 的情绪安全标签无效" % unit_id)
	return errors
