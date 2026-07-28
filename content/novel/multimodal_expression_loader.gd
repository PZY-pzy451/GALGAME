extends RefCounted
class_name MultimodalExpressionLoader

const DATA_PATH := (
	"res://content/novel/data/multimodal_expressions.json"
)


func load_all() -> Dictionary:
	var errors: Array[String] = []
	var rows := _read_rows(errors)
	var expressions := _models(rows, errors)
	_validate_modes(expressions, errors)
	_validate_chapters(expressions, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"expressions": expressions,
	}


func validate_document(value: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not value is Array:
		return ["多模态表达 JSON 根节点必须是数组"]
	var expressions := _models(value as Array, errors)
	_validate_modes(expressions, errors)
	_validate_chapters(expressions, errors)
	return errors


func find_expression(
	expressions: Array[MultimodalExpressionData],
	expression_id: StringName
) -> MultimodalExpressionData:
	for expression: MultimodalExpressionData in expressions:
		if expression.expression_id == expression_id:
			return expression
	return null


func _read_rows(errors: Array[String]) -> Array:
	if not FileAccess.file_exists(DATA_PATH):
		errors.append("多模态表达数据不存在：%s" % DATA_PATH)
		return []
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"多模态表达 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return []
	if not parser.data is Array:
		errors.append("多模态表达 JSON 根节点必须是数组")
		return []
	return parser.data as Array


func _models(
	rows: Array,
	errors: Array[String]
) -> Array[MultimodalExpressionData]:
	var result: Array[MultimodalExpressionData] = []
	var seen_ids: Dictionary = {}
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("多模态表达第 %d 项必须是对象" % index)
			continue
		var row := rows[index] as Dictionary
		var options_value: Variant = row.get("options", [])
		if options_value is Array:
			for option_index: int in range(options_value.size()):
				if not options_value[option_index] is Dictionary:
					errors.append(
						"多模态表达第 %d 项的选项第 %d 项必须是对象"
						% [index, option_index]
					)
		else:
			errors.append(
				"多模态表达第 %d 项的 options 必须是数组"
				% index
			)
		if not row.get("sort_tokens", []) is Array:
			errors.append(
				"多模态表达第 %d 项的 sort_tokens 必须是数组"
				% index
			)
		var model := MultimodalExpressionData.from_dictionary(row)
		for error: String in model.validation_errors():
			errors.append(
				"多模态表达第 %d 项：%s" % [index, error]
			)
		if seen_ids.has(model.expression_id):
			errors.append(
				"多模态表达 ID 重复：%s" % model.expression_id
			)
		seen_ids[model.expression_id] = true
		result.append(model)
	return result


func _validate_modes(
	expressions: Array[MultimodalExpressionData],
	errors: Array[String]
) -> void:
	var modes: Dictionary = {}
	for expression: MultimodalExpressionData in expressions:
		modes[expression.mode] = true
	for mode: StringName in MultimodalExpressionData.VALID_MODES:
		if not modes.has(mode):
			errors.append("多模态表达缺少模式：%s" % mode)


func _validate_chapters(
	expressions: Array[MultimodalExpressionData],
	errors: Array[String]
) -> void:
	var novel_payload := NovelContentLoader.new().load_all()
	if not bool(novel_payload.get("ok", false)):
		errors.append("小说内容加载失败，无法校验表达章节")
		return
	var chapter_ids: Dictionary = {}
	var chapters_value: Variant = novel_payload.get("chapters", [])
	if chapters_value is Array:
		for entry: Variant in chapters_value:
			if entry is ChapterContentData:
				var chapter := entry as ChapterContentData
				chapter_ids[chapter.chapter_id] = true
	for expression: MultimodalExpressionData in expressions:
		if not chapter_ids.has(expression.chapter_id):
			errors.append(
				"%s 引用了未知章节 %s"
				% [expression.expression_id, expression.chapter_id]
			)
