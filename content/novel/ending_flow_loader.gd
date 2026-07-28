extends RefCounted
class_name EndingFlowLoader

const DATA_PATH := "res://content/novel/data/ending_flow.json"
const EXPECTED_FLOW_ID: StringName = &"N16_ENDING"
const EXPECTED_CHAPTER_IDS: Array[StringName] = [
	&"P00",
	&"C01",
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
	&"C12",
	&"C13",
	&"C14",
	&"C15",
	&"C16",
	&"E00",
]
const EXPECTED_RESET_KEYS: Array[StringName] = [
	&"story_progress",
	&"choice_flags",
	&"safe_checkpoint",
	&"display_summary",
]
const EXPECTED_PRESERVE_KEYS: Array[StringName] = [
	&"learning_progress",
	&"relationship_state",
	&"failure_record_state",
	&"ending_state",
]


func load_flow() -> Dictionary:
	var errors: Array[String] = []
	var document := _read_document(errors)
	var flow: EndingFlowData
	if not document.is_empty():
		for error: String in EndingFlowData.document_key_errors(
			document
		):
			errors.append(error)
		flow = EndingFlowData.from_dictionary(document)
		for error: String in flow.validation_errors():
			errors.append(error)
	var novel_payload := NovelContentLoader.new().load_all()
	if not bool(novel_payload.get("ok", false)):
		for error: Variant in novel_payload.get("errors", []):
			errors.append("小说内容：%s" % error)
	var chapters := _chapters(
		novel_payload.get("chapters", [])
	)
	var items := _items(novel_payload.get("items", []))
	if flow != null:
		_validate_exact_flow(flow, chapters, items, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"flow": flow,
	}


func validate_document(value: Variant) -> Array[String]:
	if not value is Dictionary:
		return ["结局配置 JSON 根节点必须是对象"]
	var errors: Array[String] = []
	var document := value as Dictionary
	for error: String in EndingFlowData.document_key_errors(
		document
	):
		errors.append(error)
	var flow := EndingFlowData.from_dictionary(document)
	for error: String in flow.validation_errors():
		errors.append(error)
	var novel_payload := NovelContentLoader.new().load_all()
	_validate_exact_flow(
		flow,
		_chapters(novel_payload.get("chapters", [])),
		_items(novel_payload.get("items", [])),
		errors
	)
	return errors


func _read_document(errors: Array[String]) -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		errors.append("结局配置不存在：%s" % DATA_PATH)
		return {}
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(DATA_PATH)
	)
	if parse_error != OK:
		errors.append(
			"结局配置 JSON 解析失败（第 %d 行）：%s"
			% [
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return {}
	if not parser.data is Dictionary:
		errors.append("结局配置 JSON 根节点必须是对象")
		return {}
	return parser.data as Dictionary


func _validate_exact_flow(
	flow: EndingFlowData,
	chapters: Array[ChapterContentData],
	items: Array[ItemData],
	errors: Array[String]
) -> void:
	if flow.flow_id != EXPECTED_FLOW_ID:
		errors.append("结局配置 ID 必须为 %s" % EXPECTED_FLOW_ID)
	if (
		flow.c16_chapter_id != &"C16"
		or flow.epilogue_chapter_id != &"E00"
	):
		errors.append("结局章节必须严格映射 C16 与 E00")
	if (
		flow.required_failure_record_ids
		!= FailureRecordState.RECORD_IDS
	):
		errors.append("结局必须按固定顺序读取五件失败记录")
	if flow.replay_chapter_ids != EXPECTED_CHAPTER_IDS:
		errors.append("章节回看顺序必须覆盖 P00–E00 共 19 章")
	if flow.reset_state_keys != EXPECTED_RESET_KEYS:
		errors.append("二周目只能重置剧情运行区块")
	if flow.preserve_state_keys != EXPECTED_PRESERVE_KEYS:
		errors.append("二周目必须保留学习、关系、失败记录与结局状态")
	if flow.close_book_label != "暂时合上书":
		errors.append("尾声最终按钮必须为“暂时合上书”")
	var c16 := _find_chapter(chapters, &"C16")
	var epilogue := _find_chapter(chapters, &"E00")
	if c16 == null or epilogue == null:
		errors.append("结局配置引用的 C16 或 E00 不存在")
		return
	if not _chapter_contains(
		c16,
		"空白标签交还每个说话者，白书改名众声录"
	):
		errors.append("C16 缺少空白标签与众声录正史来源")
	if not _chapter_contains(
		epilogue,
		"解锁章节回看、自由复习和二周目"
	):
		errors.append("E00 缺少三类结局解锁正史来源")
	if "二周目只重置叙事旗标" not in epilogue.chapter_choices:
		errors.append("E00 缺少二周目重置边界")
	_validate_item(
		items,
		flow.codex_item_id,
		"白书→众声录",
		"章节回看",
		errors
	)
	_validate_item(
		items,
		flow.blank_label_item_id,
		"空白标签",
		"不改学习答案",
		errors
	)
	_validate_item(
		items,
		flow.next_visit_item_id,
		"给下次来的糖",
		"标题菜单尾声装饰",
		errors
	)


func _validate_item(
	items: Array[ItemData],
	item_id: StringName,
	expected_name: String,
	gameplay_marker: String,
	errors: Array[String]
) -> void:
	var item := _find_item(items, item_id)
	if item == null:
		errors.append("结局关键物品不存在：%s" % item_id)
		return
	if (
		item.display_name != expected_name
		or not item.gameplay_function.contains(gameplay_marker)
	):
		errors.append("%s 与结局正史功能不一致" % item_id)
	if item.sellable or item.dismantlable or item.extractable:
		errors.append("%s 违反永久不可交易规则" % item_id)


func _chapter_contains(
	chapter: ChapterContentData,
	marker: String
) -> bool:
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
