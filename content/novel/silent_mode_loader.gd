extends RefCounted
class_name SilentModeLoader

const DATA_PATH := "res://content/novel/data/silent_mode.json"
const EXPECTED_MAPPING: Dictionary = {
	&"breath": &"CHR-MIO",
	&"armor": &"CHR-REN",
	&"tail_tip": &"CHR-KITSUNE",
	&"stomach": &"CHR-MARU",
}
const FORBIDDEN_FIELDS: Array[StringName] = [
	&"prompt",
	&"text",
	&"label",
	&"audio_key",
	&"standard_audio_key",
]


func load_mode() -> Dictionary:
	var errors: Array[String] = []
	var document := _read_document(errors)
	var mode := _model(document, errors)
	_validate_source_links(mode, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"mode": mode,
	}


func validate_document(value: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not value is Dictionary:
		return ["完全静音配置根节点必须是对象"]
	var mode := _model(value as Dictionary, errors)
	_validate_source_links(mode, errors)
	return errors


func _read_document(errors: Array[String]) -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		errors.append("完全静音配置不存在：%s" % DATA_PATH)
		return {}
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"完全静音 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return {}
	if not parser.data is Dictionary:
		errors.append("完全静音配置根节点必须是对象")
		return {}
	return parser.data as Dictionary


func _model(
	document: Dictionary,
	errors: Array[String]
) -> SilentModeData:
	for field: StringName in FORBIDDEN_FIELDS:
		if document.has(field):
			errors.append("完全静音配置不得包含文字/标准音字段 %s" % field)
	var signatures_value: Variant = document.get("signatures", [])
	if not signatures_value is Array:
		errors.append("完全静音 signatures 必须是数组")
	elif signatures_value is Array:
		for index: int in range(signatures_value.size()):
			if not signatures_value[index] is Dictionary:
				errors.append("完全静音第 %d 个特征必须是对象" % index)
	var rounds_value: Variant = document.get("round_order", [])
	if not rounds_value is Array:
		errors.append("完全静音 round_order 必须是数组")
	var mode := SilentModeData.from_dictionary(document)
	for error: String in mode.validation_errors():
		errors.append(error)
	if (
		mode.mode_id != &"SILENT-C11-COMPANION-RECOGNITION"
		or mode.chapter_id != &"C11"
		or mode.encounter_id != &"ENC-11"
		or mode.phase_id != &"complete_silence"
	):
		errors.append("完全静音配置必须挂接 C11/ENC-11/complete_silence")
	for signature_id: StringName in EXPECTED_MAPPING:
		var signature := mode.signature(signature_id)
		if (
			signature == null
			or signature.character_id
			!= StringName(EXPECTED_MAPPING[signature_id])
		):
			errors.append("完全静音角色特征映射错误：%s" % signature_id)
	return mode


func _validate_source_links(
	mode: SilentModeData,
	errors: Array[String]
) -> void:
	if mode == null:
		return
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		errors.append("小说内容加载失败，无法校验完全静音引用")
		return
	var chapter_found := false
	var encounter_found := false
	var character_ids: Dictionary = {}
	for chapter: ChapterContentData in payload.get("chapters", []):
		if chapter.chapter_id == mode.chapter_id:
			chapter_found = true
	for encounter: EncounterData in payload.get("encounters", []):
		if encounter.encounter_id != mode.encounter_id:
			continue
		encounter_found = encounter.chapter_id == mode.chapter_id
		var phase_found := false
		for phase: EncounterPhaseData in encounter.phases:
			if phase.phase_id == mode.phase_id:
				phase_found = (
					phase.presentation_requests.has(
						"关闭文字与标准音"
					)
					and phase.presentation_requests.has(
						"保留吸气铠甲尾尖与肚鸣特征"
					)
				)
		if not phase_found:
			errors.append("ENC-11 缺少完全静音正史阶段")
	for character: CharacterData in payload.get("characters", []):
		character_ids[character.character_id] = true
	if not chapter_found or not encounter_found:
		errors.append("完全静音章节或遭遇引用无效")
	for signature: SilentSignatureData in mode.signatures:
		if not character_ids.has(signature.character_id):
			errors.append(
				"完全静音特征引用未知角色 %s"
				% signature.character_id
			)
