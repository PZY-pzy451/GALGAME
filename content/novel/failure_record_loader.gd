extends RefCounted
class_name FailureRecordLoader

const DATA_PATH := (
	"res://content/novel/data/failure_records.json"
)
const C16_ID: StringName = &"C16"
const EXPECTED_IDS: Array[StringName] = (
	FailureRecordState.RECORD_IDS
)
const EXPECTED_NAMES: PackedStringArray = [
	"失败计划",
	"错误歌词",
	"零分笑话",
	"画反地图",
	"失败照片",
]
const EXPECTED_C16_MARKERS: PackedStringArray = [
	"失败计划",
	"错误歌词",
	"零分笑话",
	"画反地图",
	"失败合照",
]
const EXPECTED_SOURCES: Array[StringName] = [
	&"C04",
	&"C10B",
	&"C14",
	&"C08",
	&"C14",
]
const EXPECTED_ITEMS: Array[StringName] = [
	&"ITM-PLAN",
	&"ITM-LYRICS",
	&"",
	&"ITM-MAP",
	&"ITM-PHOTO",
]


func load_all() -> Dictionary:
	var errors: Array[String] = []
	var rows := _read_rows(errors)
	var records := _models(rows, errors)
	var novel_payload := NovelContentLoader.new().load_all()
	if not bool(novel_payload.get("ok", false)):
		for error: Variant in novel_payload.get("errors", []):
			errors.append("小说内容：%s" % error)
	var chapters := _chapters(
		novel_payload.get("chapters", [])
	)
	var items := _items(novel_payload.get("items", []))
	_validate_exact_records(records, errors)
	_validate_source_links(records, chapters, items, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"records": records,
		"chapters": chapters,
		"items": items,
	}


func validate_document(value: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not value is Array:
		return ["失败记录 JSON 根节点必须是数组"]
	var records := _models(value as Array, errors)
	var novel_payload := NovelContentLoader.new().load_all()
	var chapters := _chapters(
		novel_payload.get("chapters", [])
	)
	var items := _items(novel_payload.get("items", []))
	_validate_exact_records(records, errors)
	_validate_source_links(records, chapters, items, errors)
	return errors


func find_record(
	records: Array[FailureRecordData],
	record_id: StringName
) -> FailureRecordData:
	for record: FailureRecordData in records:
		if record.record_id == record_id:
			return record
	return null


func records_for_source(
	records: Array[FailureRecordData],
	chapter_id: StringName
) -> Array[FailureRecordData]:
	var result: Array[FailureRecordData] = []
	for record: FailureRecordData in records:
		if record.source_chapter_id == chapter_id:
			result.append(record)
	return result


func _read_rows(errors: Array[String]) -> Array:
	if not FileAccess.file_exists(DATA_PATH):
		errors.append("失败记录数据不存在：%s" % DATA_PATH)
		return []
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"失败记录 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return []
	if not parser.data is Array:
		errors.append("失败记录 JSON 根节点必须是数组")
		return []
	return parser.data as Array


func _models(
	rows: Array,
	errors: Array[String]
) -> Array[FailureRecordData]:
	var result: Array[FailureRecordData] = []
	var seen: Dictionary = {}
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("失败记录第 %d 项必须是对象" % index)
			continue
		var model := FailureRecordData.from_dictionary(
			rows[index] as Dictionary
		)
		for error: String in model.validation_errors():
			errors.append("失败记录第 %d 项：%s" % [index, error])
		if seen.has(model.record_id):
			errors.append("失败记录 ID 重复：%s" % model.record_id)
		seen[model.record_id] = true
		result.append(model)
	return result


func _validate_exact_records(
	records: Array[FailureRecordData],
	errors: Array[String]
) -> void:
	var actual_ids: Array[StringName] = []
	var actual_orders: Array[int] = []
	for record: FailureRecordData in records:
		actual_ids.append(record.record_id)
		actual_orders.append(record.c16_order)
	if actual_ids != EXPECTED_IDS:
		errors.append(
			"失败记录顺序必须为 %s，实际为 %s"
			% [EXPECTED_IDS, actual_ids]
		)
	for index: int in range(records.size()):
		if index >= EXPECTED_IDS.size():
			break
		var record := records[index]
		if (
			record.display_name != EXPECTED_NAMES[index]
			or record.source_chapter_id
			!= EXPECTED_SOURCES[index]
			or record.source_item_id
			!= EXPECTED_ITEMS[index]
			or record.c16_marker
			!= EXPECTED_C16_MARKERS[index]
			or record.c16_order != index
		):
			errors.append(
				"%s 与 N15 正史映射不一致"
				% record.record_id
			)
	if actual_orders.size() == EXPECTED_IDS.size():
		var seen_orders: Dictionary = {}
		for order: int in actual_orders:
			if seen_orders.has(order):
				errors.append("C16 失败记录读取顺序重复：%d" % order)
			seen_orders[order] = true


func _validate_source_links(
	records: Array[FailureRecordData],
	chapters: Array[ChapterContentData],
	items: Array[ItemData],
	errors: Array[String]
) -> void:
	var c16 := _find_chapter(chapters, C16_ID)
	if c16 == null:
		errors.append("失败记录缺少 C16 终局章节")
		return
	for record: FailureRecordData in records:
		var source := _find_chapter(
			chapters,
			record.source_chapter_id
		)
		if source == null:
			errors.append(
				"%s 的来源章节不存在：%s"
				% [record.record_id, record.source_chapter_id]
			)
			continue
		if not _chapter_contains(source, record.source_marker):
			errors.append(
				"%s 的来源标记未出现在 %s 正史数据中"
				% [record.record_id, record.source_chapter_id]
			)
		if record.c16_marker not in c16.story_item_names:
			errors.append(
				"C16 没有读取失败记录：%s"
				% record.display_name
			)
		if record.source_item_id == &"":
			continue
		var item := _find_item(items, record.source_item_id)
		if item == null:
			errors.append(
				"%s 的关联物品不存在：%s"
				% [record.record_id, record.source_item_id]
			)
			continue
		if record.source_chapter_id not in item.related_chapter_ids:
			errors.append(
				"%s 的物品没有关联来源章节 %s"
				% [record.record_id, record.source_chapter_id]
			)
		if item.sellable or item.dismantlable or item.extractable:
			errors.append(
				"%s 的关联物品违反不可交易规则"
				% record.record_id
			)


func _chapter_contains(
	chapter: ChapterContentData,
	marker: String
) -> bool:
	if (
		chapter.core.contains(marker)
		or chapter.goal.contains(marker)
		or marker in chapter.story_item_names
		or marker in chapter.chapter_choices
		or marker in chapter.rewards
	):
		return true
	for node: StoryNodeData in chapter.story_nodes:
		if node.text_key.contains(marker):
			return true
	return false


func _find_chapter(
	chapters: Array[ChapterContentData],
	chapter_id: StringName
) -> ChapterContentData:
	for chapter: ChapterContentData in chapters:
		if chapter.chapter_id == chapter_id:
			return chapter
	return null


func _find_item(
	items: Array[ItemData],
	item_id: StringName
) -> ItemData:
	for item: ItemData in items:
		if item.item_id == item_id:
			return item
	return null


func _chapters(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result


func _items(value: Variant) -> Array[ItemData]:
	var result: Array[ItemData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ItemData:
				result.append(entry as ItemData)
	return result
