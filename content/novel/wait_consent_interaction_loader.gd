extends RefCounted
class_name WaitConsentInteractionLoader

const DATA_PATH := (
	"res://content/novel/data/wait_consent_interactions.json"
)
const EXPECTED_IDS: Array[StringName] = [
	&"CONSENT-P00-UNFINISHED-NOTE",
	&"WAIT-C07-TEN-BREATHS",
]
const FORBIDDEN_TIMER_FIELDS: Array[StringName] = [
	&"countdown_seconds",
	&"deadline_seconds",
	&"auto_complete_seconds",
]


func load_all() -> Dictionary:
	var errors: Array[String] = []
	var rows := _read_rows(errors)
	var interactions := _models(rows, errors)
	_validate_examples(interactions, errors)
	_validate_chapters(interactions, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"interactions": interactions,
	}


func validate_document(value: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not value is Array:
		return ["等待/同意交互 JSON 根节点必须是数组"]
	var interactions := _models(value as Array, errors)
	_validate_examples(interactions, errors)
	_validate_chapters(interactions, errors)
	return errors


func find_interaction(
	interactions: Array[WaitConsentInteractionData],
	interaction_id: StringName
) -> WaitConsentInteractionData:
	for interaction: WaitConsentInteractionData in interactions:
		if interaction.interaction_id == interaction_id:
			return interaction
	return null


func find_for_chapter(
	interactions: Array[WaitConsentInteractionData],
	chapter_id: StringName
) -> Array[WaitConsentInteractionData]:
	var result: Array[WaitConsentInteractionData] = []
	for interaction: WaitConsentInteractionData in interactions:
		if interaction.chapter_id == chapter_id:
			result.append(interaction)
	return result


func _read_rows(errors: Array[String]) -> Array:
	if not FileAccess.file_exists(DATA_PATH):
		errors.append("等待/同意交互数据不存在：%s" % DATA_PATH)
		return []
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"等待/同意交互 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return []
	if not parser.data is Array:
		errors.append("等待/同意交互 JSON 根节点必须是数组")
		return []
	return parser.data as Array


func _models(
	rows: Array,
	errors: Array[String]
) -> Array[WaitConsentInteractionData]:
	var result: Array[WaitConsentInteractionData] = []
	var seen_ids: Dictionary = {}
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("等待/同意交互第 %d 项必须是对象" % index)
			continue
		var row := rows[index] as Dictionary
		for field: StringName in FORBIDDEN_TIMER_FIELDS:
			if row.has(field):
				errors.append(
					"等待/同意交互第 %d 项不得配置倒计时字段 %s"
					% [index, field]
				)
		var model := WaitConsentInteractionData.from_dictionary(row)
		for error: String in model.validation_errors():
			errors.append(
				"等待/同意交互第 %d 项：%s" % [index, error]
			)
		if seen_ids.has(model.interaction_id):
			errors.append(
				"等待/同意交互 ID 重复：%s"
				% model.interaction_id
			)
		seen_ids[model.interaction_id] = true
		result.append(model)
	return result


func _validate_examples(
	interactions: Array[WaitConsentInteractionData],
	errors: Array[String]
) -> void:
	var ids: Array[StringName] = []
	var modes: Dictionary = {}
	for interaction: WaitConsentInteractionData in interactions:
		ids.append(interaction.interaction_id)
		modes[interaction.mode] = true
	for expected_id: StringName in EXPECTED_IDS:
		if expected_id not in ids:
			errors.append("等待/同意交互缺少配置：%s" % expected_id)
	for mode: StringName in WaitConsentInteractionData.VALID_MODES:
		if not modes.has(mode):
			errors.append("等待/同意交互缺少模式：%s" % mode)
	var breath := find_interaction(
		interactions,
		&"WAIT-C07-TEN-BREATHS"
	)
	if breath != null and (
		breath.chapter_id != &"C07"
		or breath.mode != &"BREATH_WAIT"
		or breath.breath_target != 10
	):
		errors.append("C07 等待交互必须记录十次完整呼吸")
	var consent := find_interaction(
		interactions,
		&"CONSENT-P00-UNFINISHED-NOTE"
	)
	if consent != null and (
		consent.chapter_id != &"P00"
		or consent.mode != &"CONSENT"
		or not consent.decline_is_valid
	):
		errors.append("P00 许可交互必须把拒绝视为有效结果")


func _validate_chapters(
	interactions: Array[WaitConsentInteractionData],
	errors: Array[String]
) -> void:
	var novel_payload := NovelContentLoader.new().load_all()
	if not bool(novel_payload.get("ok", false)):
		errors.append("小说内容加载失败，无法校验等待/同意章节")
		return
	var chapter_ids: Dictionary = {}
	var chapters_value: Variant = novel_payload.get("chapters", [])
	if chapters_value is Array:
		for entry: Variant in chapters_value:
			if entry is ChapterContentData:
				var chapter := entry as ChapterContentData
				chapter_ids[chapter.chapter_id] = true
	for interaction: WaitConsentInteractionData in interactions:
		if not chapter_ids.has(interaction.chapter_id):
			errors.append(
				"%s 引用了未知章节 %s"
				% [interaction.interaction_id, interaction.chapter_id]
			)
