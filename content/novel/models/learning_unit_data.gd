extends Resource
class_name LearningUnitData

const VALID_QUESTION_MODES: Array[StringName] = [
	&"SELECT",
	&"INPUT",
	&"SORT",
]

@export var unit_id: StringName = &""
@export var chapter_id: StringName = &""
@export_multiline var focus: String = ""
@export var kana: PackedStringArray = []
@export var vocabulary_ids: PackedStringArray = []
@export var allowed_question_modes: Array[StringName] = []
@export_multiline var review_direction: String = ""
@export var review_unit_ids: Array[StringName] = []
@export var emotional_safety_tag: StringName = &"normal"
@export var first_seen_story_node: StringName = &""


static func from_dictionary(data: Dictionary) -> LearningUnitData:
	var model := LearningUnitData.new()
	model.chapter_id = StringName(data.get("chapter_id", ""))
	model.unit_id = StringName("%s_LEARN" % model.chapter_id)
	model.focus = str(data.get("focus", "")).strip_edges()
	model.kana = _packed_strings(data.get("kana", []))
	model.vocabulary_ids = _packed_strings(
		data.get("vocabulary", [])
	)
	model.allowed_question_modes = _string_names(
		data.get("question_modes", [])
	)
	model.review_direction = str(
		data.get("review_direction", "")
	).strip_edges()
	model.review_unit_ids = _string_names(
		data.get("review_from", [])
	)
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
	if kana.is_empty():
		errors.append("%s 缺少假名映射" % unit_id)
	if vocabulary_ids.is_empty():
		errors.append("%s 缺少词汇映射" % unit_id)
	if allowed_question_modes.is_empty():
		errors.append("%s 缺少允许题型" % unit_id)
	if review_direction.is_empty():
		errors.append("%s 缺少复习方向" % unit_id)
	if emotional_safety_tag not in [&"normal", &"high"]:
		errors.append("%s 的情绪安全标签无效" % unit_id)
	_validate_unique_strings("假名", kana, errors)
	_validate_unique_strings("词汇", vocabulary_ids, errors)
	var seen_modes: Dictionary = {}
	for mode: StringName in allowed_question_modes:
		if mode not in VALID_QUESTION_MODES:
			errors.append("%s 使用未知题型 %s" % [unit_id, mode])
		if seen_modes.has(mode):
			errors.append("%s 重复配置题型 %s" % [unit_id, mode])
		seen_modes[mode] = true
	var seen_reviews: Dictionary = {}
	for review_unit_id: StringName in review_unit_ids:
		if review_unit_id == unit_id:
			errors.append("%s 不能复习自身" % unit_id)
		if seen_reviews.has(review_unit_id):
			errors.append(
				"%s 重复引用复习单元 %s"
				% [unit_id, review_unit_id]
			)
		seen_reviews[review_unit_id] = true
	return errors


static func _packed_strings(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry).strip_edges())
	return result


static func _string_names(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if value is Array:
		for entry: Variant in value:
			result.append(StringName(str(entry).strip_edges()))
	return result


func _validate_unique_strings(
	label: String,
	values: PackedStringArray,
	errors: Array[String]
) -> void:
	var seen: Dictionary = {}
	for value: String in values:
		if value.is_empty():
			errors.append("%s 的%s不能是空字符串" % [unit_id, label])
		elif seen.has(value):
			errors.append("%s 重复配置%s %s" % [unit_id, label, value])
		seen[value] = true
