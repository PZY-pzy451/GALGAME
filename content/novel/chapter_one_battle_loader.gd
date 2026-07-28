extends RefCounted
class_name ChapterOneBattleLoader

const CONFIG_PATH := "res://content/novel/data/c01_battle.json"
const REQUIRED_PHASES: PackedStringArray = [
	"listen",
	"shape",
	"recall",
]


func load_config() -> Dictionary:
	if not FileAccess.file_exists(CONFIG_PATH):
		return _payload({}, ["C01 战斗配置不存在：%s" % CONFIG_PATH])
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(CONFIG_PATH)
	)
	if parse_error != OK:
		return _payload(
			{},
			[
				"C01 战斗 JSON 解析失败（第 %d 行）：%s"
				% [
					parser.get_error_line(),
					parser.get_error_message(),
				],
			]
		)
	return validate_document(parser.data)


func validate_document(value: Variant) -> Dictionary:
	var errors: Array[String] = []
	if not value is Dictionary:
		return _payload({}, ["C01 战斗配置根节点必须是对象"])
	var document := (value as Dictionary).duplicate(true)
	if StringName(document.get("chapter_id", &"")) != &"C01":
		errors.append("C01 战斗配置 chapter_id 必须是 C01")
	if StringName(document.get("encounter_id", &"")) != &"ENC-01":
		errors.append("C01 战斗配置 encounter_id 必须是 ENC-01")
	if not document.get("mock", null) is Dictionary:
		errors.append("C01 战斗配置缺少 mock")
	var action_items := _typed_dictionaries(
		document.get("action_items", [])
	)
	if action_items.is_empty():
		errors.append("C01 战斗配置缺少通用行动项")
	var action_ids: Dictionary = {}
	for item: Dictionary in action_items:
		var model := ActionItemViewModel.from_dictionary(item)
		if model.item_id == &"":
			errors.append("C01 战斗行动项缺少 item_id")
		elif action_ids.has(model.item_id):
			errors.append(
				"C01 战斗行动项 ID 重复：%s" % model.item_id
			)
		action_ids[model.item_id] = true
		if model.display_name.strip_edges().is_empty():
			errors.append(
				"C01 战斗行动项缺少名称：%s" % model.item_id
			)
	var questions := _typed_dictionaries(
		document.get("questions", [])
	)
	if questions.size() != 3:
		errors.append("C01 战斗必须恰好包含三阶段题目")
	var phase_ids: Dictionary = {}
	for question: Dictionary in questions:
		var phase_id := StringName(question.get("phase_id", &""))
		phase_ids[phase_id] = true
		var mode := StringName(question.get("mode", &""))
		if mode not in [&"SELECT", &"INPUT"]:
			errors.append("%s 的题目模式无效" % phase_id)
		if str(question.get("correct_answer", "")).is_empty():
			errors.append("%s 缺少正确答案" % phase_id)
		if int(question.get("damage", 0)) <= 0:
			errors.append("%s 缺少有效伤害值" % phase_id)
	for required_phase: String in REQUIRED_PHASES:
		if not phase_ids.has(StringName(required_phase)):
			errors.append("C01 战斗缺少 %s 阶段" % required_phase)
	if not document.get("result", null) is Dictionary:
		errors.append("C01 战斗配置缺少 result")
	document["action_items"] = action_items
	document["questions"] = questions
	return _payload(document, errors)


func _payload(
	document: Dictionary,
	errors: Array[String]
) -> Dictionary:
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"data": document,
	}


func _typed_dictionaries(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(
					(entry as Dictionary).duplicate(true)
				)
	return result
