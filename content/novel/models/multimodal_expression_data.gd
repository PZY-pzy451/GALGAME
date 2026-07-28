extends Resource
class_name MultimodalExpressionData

const VALID_MODES: Array[StringName] = [
	&"AUDIO_SELECT",
	&"INPUT",
	&"SORT",
	&"GESTURE",
	&"EVIDENCE",
]

@export var expression_id: StringName = &""
@export var chapter_id: StringName = &""
@export var mode: StringName = &"AUDIO_SELECT"
@export_multiline var prompt: String = ""
@export_multiline var target_text: String = ""
@export var audio_key: StringName = &""
@export var options: Array[Dictionary] = []
@export var sort_tokens: PackedStringArray = []
@export_range(1, 8, 1) var min_selections: int = 1
@export_range(1, 8, 1) var max_selections: int = 1


static func from_dictionary(
	data: Dictionary
) -> MultimodalExpressionData:
	var model := MultimodalExpressionData.new()
	model.expression_id = StringName(data.get("id", ""))
	model.chapter_id = StringName(data.get("chapter_id", ""))
	model.mode = StringName(data.get("mode", ""))
	model.prompt = str(data.get("prompt", "")).strip_edges()
	model.target_text = str(
		data.get("target_text", "")
	).strip_edges()
	model.audio_key = StringName(data.get("audio_key", ""))
	model.options = _option_dictionaries(
		data.get("options", [])
	)
	model.sort_tokens = _packed_strings(
		data.get("sort_tokens", [])
	)
	model.min_selections = int(
		data.get("min_selections", 1)
	)
	model.max_selections = int(
		data.get("max_selections", 1)
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if expression_id == &"" or chapter_id == &"":
		errors.append("表达配置缺少 ID 或章节引用")
	if mode not in VALID_MODES:
		errors.append("%s 使用未知表达模式 %s" % [expression_id, mode])
	if prompt.is_empty() or target_text.is_empty():
		errors.append("%s 缺少提示或目标文字" % expression_id)
	if mode == &"AUDIO_SELECT" and audio_key == &"":
		errors.append("%s 音频选择缺少 audio_key" % expression_id)
	if mode in [&"AUDIO_SELECT", &"GESTURE", &"EVIDENCE"]:
		_validate_options(errors)
	if mode == &"SORT":
		if sort_tokens.size() < 2:
			errors.append("%s 排序至少需要两个 Token" % expression_id)
		_validate_unique_strings("排序 Token", sort_tokens, errors)
	if mode == &"GESTURE":
		for option: Dictionary in options:
			if str(option.get("icon", "")).strip_edges().is_empty():
				errors.append(
					"%s 的手势选项缺少图标" % expression_id
				)
	if mode == &"EVIDENCE":
		for option: Dictionary in options:
			if str(
				option.get("evidence_type", "")
			).strip_edges().is_empty():
				errors.append(
					"%s 的证据选项缺少类型" % expression_id
				)
		if (
			min_selections < 1
			or max_selections < min_selections
			or max_selections > options.size()
		):
			errors.append("%s 的证据数量范围无效" % expression_id)
	return errors


func to_question_dictionary() -> Dictionary:
	return {
		"expression_id": expression_id,
		"chapter_id": chapter_id,
		"mode": mode,
		"prompt": prompt,
		"target_text": target_text,
		"audio_key": audio_key,
		"options": options.duplicate(true),
		"sort_tokens": Array(sort_tokens),
		"min_selections": min_selections,
		"max_selections": max_selections,
	}


func _validate_options(errors: Array[String]) -> void:
	if options.size() < 2:
		errors.append("%s 至少需要两个选项" % expression_id)
	var seen_ids: Dictionary = {}
	for option: Dictionary in options:
		var option_id := StringName(option.get("id", &""))
		var text := str(option.get("text", "")).strip_edges()
		if option_id == &"" or text.is_empty():
			errors.append("%s 存在缺少 ID 或文字的选项" % expression_id)
		if seen_ids.has(option_id):
			errors.append(
				"%s 重复选项 ID %s"
				% [expression_id, option_id]
			)
		seen_ids[option_id] = true


func _validate_unique_strings(
	label: String,
	values: PackedStringArray,
	errors: Array[String]
) -> void:
	var seen: Dictionary = {}
	for value: String in values:
		if value.is_empty():
			errors.append("%s 的%s不能为空" % [expression_id, label])
		elif seen.has(value):
			errors.append(
				"%s 重复%s %s" % [expression_id, label, value]
			)
		seen[value] = true


static func _option_dictionaries(
	value: Variant
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(
					(entry as Dictionary).duplicate(true)
				)
	return result


static func _packed_strings(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry).strip_edges())
	return result
