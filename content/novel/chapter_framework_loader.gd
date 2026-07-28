extends RefCounted
class_name ChapterFrameworkLoader

const DATA_PATH := (
	"res://content/novel/data/seion_chapter_framework.json"
)
const EXPECTED_IDS: Array[StringName] = [
	&"C02",
	&"C03",
	&"C04",
	&"C05",
	&"C06",
	&"C07",
	&"C08",
	&"C09",
	&"C10A",
	&"C10B",
	&"C11",
]
const NEXT_ARC_ID: StringName = &"C12"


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
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"frameworks": frameworks,
		"chapters": chapters,
	}


func find_framework(
	frameworks: Array[ChapterFrameworkData],
	chapter_id: StringName
) -> ChapterFrameworkData:
	for framework: ChapterFrameworkData in frameworks:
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
		errors.append("清音篇框架数据不存在：%s" % DATA_PATH)
		return []
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"清音篇框架 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return []
	if not parser.data is Array:
		errors.append("清音篇框架 JSON 根节点必须是数组")
		return []
	return parser.data as Array


func _models(
	rows: Array,
	errors: Array[String]
) -> Array[ChapterFrameworkData]:
	var result: Array[ChapterFrameworkData] = []
	var seen: Dictionary = {}
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("清音篇框架第 %d 项必须是对象" % index)
			continue
		var model := ChapterFrameworkData.from_dictionary(
			rows[index] as Dictionary
		)
		for error: String in model.validation_errors():
			errors.append("清音篇框架第 %d 项：%s" % [index, error])
		if seen.has(model.chapter_id):
			errors.append("清音篇框架 ID 重复：%s" % model.chapter_id)
		seen[model.chapter_id] = true
		if not ResourceLoader.exists(model.scene_path, "PackedScene"):
			errors.append(
				"%s 的 PackedScene 不存在：%s"
				% [model.chapter_id, model.scene_path]
			)
		result.append(model)
	return result


func _validate_sequence(
	frameworks: Array[ChapterFrameworkData],
	errors: Array[String]
) -> void:
	var actual_ids: Array[StringName] = []
	for framework: ChapterFrameworkData in frameworks:
		actual_ids.append(framework.chapter_id)
	if actual_ids != EXPECTED_IDS:
		errors.append(
			"清音篇框架顺序必须为 %s，实际为 %s"
			% [EXPECTED_IDS, actual_ids]
		)
	for index: int in range(frameworks.size()):
		var expected_previous: StringName = (
			EXPECTED_IDS[index - 1] if index > 0 else &""
		)
		var expected_next: StringName = (
			EXPECTED_IDS[index + 1]
			if index + 1 < EXPECTED_IDS.size()
			else NEXT_ARC_ID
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


func _validate_chapter_links(
	frameworks: Array[ChapterFrameworkData],
	chapters: Array[ChapterContentData],
	errors: Array[String]
) -> void:
	for framework: ChapterFrameworkData in frameworks:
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
		if chapter.release_arc != &"清音篇":
			errors.append(
				"%s 不属于清音篇" % framework.chapter_id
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


func _chapters(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result
