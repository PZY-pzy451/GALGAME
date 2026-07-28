extends RefCounted
class_name VoicedChapterFrameworkLoader

const DATA_PATH := (
	"res://content/novel/data/voiced_chapter_framework.json"
)
const EXPECTED_IDS: Array[StringName] = [
	&"C12",
	&"C13",
	&"C14",
	&"C15",
	&"C16",
	&"E00",
]
const EXPECTED_PREVIOUS_ID: StringName = &"C11"
const EXPECTED_STAGES: Dictionary = {
	&"C12": &"G",
	&"C13": &"Z",
	&"C14": &"D",
	&"C15": &"B_P",
	&"C16": &"COMPREHENSIVE",
	&"E00": &"SENTENCE_REVIEW",
}
const EXPECTED_SYSTEM_STATES: Dictionary = {
	&"C12": &"THREATENED",
	&"C13": &"THREATENED",
	&"C14": &"DELETING",
	&"C15": &"DELETING",
	&"C16": &"DELETING",
	&"E00": &"RESTORED",
}


func load_all() -> Dictionary:
	var errors: Array[String] = []
	var rows := _read_rows(errors)
	var frameworks := _models(rows, errors)
	_validate_sequence(frameworks, errors)
	var novel_payload := NovelContentLoader.new().load_all()
	if not bool(novel_payload.get("ok", false)):
		var novel_errors: Variant = novel_payload.get("errors", [])
		if novel_errors is Array:
			for error: Variant in novel_errors:
				errors.append("小说内容：%s" % error)
	var chapters := _chapters(novel_payload.get("chapters", []))
	_validate_chapter_links(frameworks, chapters, errors)
	_validate_deletion_progression(frameworks, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"frameworks": frameworks,
		"chapters": chapters,
	}


func validate_document(value: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not value is Array:
		return ["众声篇框架 JSON 根节点必须是数组"]
	var frameworks := _models(value as Array, errors, false)
	_validate_sequence(frameworks, errors)
	var novel_payload := NovelContentLoader.new().load_all()
	var chapters := _chapters(novel_payload.get("chapters", []))
	_validate_chapter_links(frameworks, chapters, errors)
	_validate_deletion_progression(frameworks, errors)
	return errors


func find_framework(
	frameworks: Array[VoicedChapterFrameworkData],
	chapter_id: StringName
) -> VoicedChapterFrameworkData:
	for framework: VoicedChapterFrameworkData in frameworks:
		if framework.chapter_id == chapter_id:
			return framework
	return null


func find_chapter(
	chapters: Array[ChapterContentData],
	chapter_id: StringName
) -> ChapterContentData:
	for chapter: ChapterContentData in chapters:
		if chapter.chapter_id == chapter_id:
			return chapter
	return null


func navigation_payload(
	framework: ChapterFrameworkData,
	replace_current: bool = false
) -> Dictionary:
	if framework == null:
		return {}
	return {
		"chapter_id": framework.chapter_id,
		"scene_path": framework.scene_path,
		"replace": replace_current,
		"allow_same_route": replace_current,
	}


func _read_rows(errors: Array[String]) -> Array:
	if not FileAccess.file_exists(DATA_PATH):
		errors.append("众声篇框架数据不存在：%s" % DATA_PATH)
		return []
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"众声篇框架 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return []
	if not parser.data is Array:
		errors.append("众声篇框架 JSON 根节点必须是数组")
		return []
	return parser.data as Array


func _models(
	rows: Array,
	errors: Array[String],
	check_scenes: bool = true
) -> Array[VoicedChapterFrameworkData]:
	var result: Array[VoicedChapterFrameworkData] = []
	var seen: Dictionary = {}
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("众声篇框架第 %d 项必须是对象" % index)
			continue
		var row := rows[index] as Dictionary
		_reject_record_fields(row, index, errors)
		var model := VoicedChapterFrameworkData.from_dictionary(row)
		for error: String in model.validation_errors():
			errors.append("众声篇框架第 %d 项：%s" % [index, error])
		if seen.has(model.chapter_id):
			errors.append("众声篇框架 ID 重复：%s" % model.chapter_id)
		seen[model.chapter_id] = true
		if (
			check_scenes
			and not ResourceLoader.exists(
				model.scene_path,
				"PackedScene"
			)
		):
			errors.append(
				"%s 的 PackedScene 不存在：%s"
				% [model.chapter_id, model.scene_path]
			)
		result.append(model)
	return result


func _reject_record_fields(
	row: Dictionary,
	index: int,
	errors: Array[String]
) -> void:
	var deletion_value: Variant = row.get(
		"white_bell_deletion",
		{}
	)
	if not deletion_value is Dictionary:
		errors.append("众声篇框架第 %d 项的白钟状态必须是对象" % index)
		return
	var deletion := deletion_value as Dictionary
	for field: StringName in (
		GlobalDeletionState.FORBIDDEN_RECORD_FIELDS
	):
		if deletion.has(field):
			errors.append(
				"N14 白钟状态不得提前配置 N15 失败记录字段 %s"
				% field
			)


func _validate_sequence(
	frameworks: Array[VoicedChapterFrameworkData],
	errors: Array[String]
) -> void:
	var actual_ids: Array[StringName] = []
	for framework: VoicedChapterFrameworkData in frameworks:
		actual_ids.append(framework.chapter_id)
	if actual_ids != EXPECTED_IDS:
		errors.append(
			"众声篇框架顺序必须为 %s，实际为 %s"
			% [EXPECTED_IDS, actual_ids]
		)
	for index: int in range(frameworks.size()):
		var expected_previous: StringName = (
			EXPECTED_PREVIOUS_ID
			if index == 0
			else EXPECTED_IDS[index - 1]
		)
		var expected_next: StringName = (
			EXPECTED_IDS[index + 1]
			if index + 1 < EXPECTED_IDS.size()
			else &""
		)
		var framework := frameworks[index]
		if framework.previous_chapter_id != expected_previous:
			errors.append(
				"%s 的上一章应为 %s"
				% [framework.chapter_id, expected_previous]
			)
		if framework.next_chapter_id != expected_next:
			errors.append(
				"%s 的下一章应为 %s"
				% [framework.chapter_id, expected_next]
			)
		if framework.voicing_stage != StringName(
			EXPECTED_STAGES.get(framework.chapter_id, &"")
		):
			errors.append(
				"%s 的浊音阶段与章节顺序不符"
				% framework.chapter_id
			)
		if (
			framework.deletion_state != null
			and framework.deletion_state.system_state
			!= StringName(
				EXPECTED_SYSTEM_STATES.get(
					framework.chapter_id,
					&""
				)
			)
		):
			errors.append(
				"%s 的白钟系统状态与章节不符"
				% framework.chapter_id
			)


func _validate_chapter_links(
	frameworks: Array[VoicedChapterFrameworkData],
	chapters: Array[ChapterContentData],
	errors: Array[String]
) -> void:
	for framework: VoicedChapterFrameworkData in frameworks:
		var chapter := find_chapter(
			chapters,
			framework.chapter_id
		)
		if chapter == null:
			errors.append(
				"%s 没有对应的小说章节数据"
				% framework.chapter_id
			)
			continue
		if chapter.release_arc != &"众声篇":
			errors.append(
				"%s 不属于众声篇" % framework.chapter_id
			)
		if chapter.learning_units.size() != 1:
			errors.append(
				"%s 必须且只能挂接一个学习单元"
				% framework.chapter_id
			)
		else:
			var learning := (
				chapter.learning_units[0] as LearningUnitData
			)
			if framework.voiced_kana != learning.kana:
				errors.append(
					"%s 的浊音数据与学习单元不一致"
					% framework.chapter_id
				)
		if chapter.encounters.size() > 1:
			errors.append(
				"%s 关联了多个独立遭遇" % framework.chapter_id
			)
			continue
		var expected_encounter_state: StringName = (
			&"CONFIGURED"
			if chapter.encounters.size() == 1
			else &"NOT_APPLICABLE"
		)
		if (
			framework.mock_encounter_state
			!= expected_encounter_state
		):
			errors.append(
				"%s 的遭遇状态应为 %s"
				% [
					framework.chapter_id,
					expected_encounter_state,
				]
			)


func _validate_deletion_progression(
	frameworks: Array[VoicedChapterFrameworkData],
	errors: Array[String]
) -> void:
	var previous_deleted_count := 0
	var previously_deleted: Dictionary = {}
	for framework: VoicedChapterFrameworkData in frameworks:
		var state := framework.deletion_state
		if state == null:
			continue
		if framework.chapter_id == &"E00":
			for target_id: StringName in GlobalDeletionState.TARGET_IDS:
				if state.status(target_id) != &"RESTORED":
					errors.append("E00 必须恢复全部白钟删除类别")
			continue
		var deleted_count := 0
		for target_id: StringName in GlobalDeletionState.TARGET_IDS:
			if state.is_deleted(target_id):
				deleted_count += 1
				previously_deleted[target_id] = true
			elif previously_deleted.has(target_id):
				errors.append(
					"%s 在终局前不得无来源恢复白钟删除类别 %s"
					% [framework.chapter_id, target_id]
				)
		if deleted_count < previous_deleted_count:
			errors.append(
				"%s 在终局前不得无来源恢复白钟删除类别"
				% framework.chapter_id
			)
		previous_deleted_count = deleted_count
	var c16 := find_framework(frameworks, &"C16")
	if c16 != null and c16.deletion_state != null:
		for target_id: StringName in GlobalDeletionState.TARGET_IDS:
			if not c16.deletion_state.is_deleted(target_id):
				errors.append("C16 起点必须显示全部五类已删除")


func _chapters(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result
