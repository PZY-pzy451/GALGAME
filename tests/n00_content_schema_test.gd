extends Node

var failures: Array[String] = []


func _ready() -> void:
	var loader := NovelContentLoader.new()
	var payload := loader.load_all()
	var errors: Array = payload.get("errors", [])
	_expect(
		bool(payload.get("ok", false)),
		"V7 内容加载失败：%s" % [errors]
	)
	var chapters := _chapters(payload.get("chapters", []))
	var characters := _characters(payload.get("characters", []))
	var items := _items(payload.get("items", []))
	var learning := _learning(payload.get("learning_units", []))
	var encounters := _encounters(payload.get("encounters", []))
	var locations := _locations(payload.get("locations", []))
	_expect(chapters.size() == 19, "章节数量不是 19")
	_expect(characters.size() == 13, "角色数量不是 13")
	_expect(items.size() == 36, "物品数量不是 36")
	_expect(learning.size() == 19, "学习映射数量不是 19")
	_expect(encounters.size() == 16, "遭遇数量不是 16")
	_expect(locations.size() == 16, "地点数量不是 16")
	_check_chapters(chapters)
	_check_cross_references(chapters, learning, encounters)
	_check_learning_mapping(chapters, learning)
	_check_location_references(chapters, locations)
	_check_item_guardrails(items)
	_check_rejected_documents(loader)
	_finish(
		chapters.size(),
		characters.size(),
		items.size(),
		learning.size(),
		encounters.size(),
		locations.size()
	)


func _check_chapters(chapters: Array[ChapterContentData]) -> void:
	var ids: Dictionary = {}
	var story_node_count := 0
	for chapter: ChapterContentData in chapters:
		_expect(
			not ids.has(chapter.chapter_id),
			"章节 ID 重复：%s" % chapter.chapter_id
		)
		ids[chapter.chapter_id] = true
		_expect(
			not chapter.story_nodes.is_empty(),
			"%s 没有数据驱动剧情节点" % chapter.chapter_id
		)
		_expect(
			not chapter.completion_flags.is_empty(),
			"%s 没有完成旗标" % chapter.chapter_id
		)
		for index: int in range(chapter.story_nodes.size()):
			var node := chapter.story_nodes[index]
			story_node_count += 1
			_expect(
				node.node_id
				== StringName(
					"%s_%03d" % [chapter.chapter_id, index]
				),
				"%s 的节点 ID 不稳定" % chapter.chapter_id
			)
			if index + 1 < chapter.story_nodes.size():
				_expect(
					node.next_node_id
					== chapter.story_nodes[index + 1].node_id,
					"%s 的剧情节点链断裂" % chapter.chapter_id
				)
	_expect(ids.has(&"P00") and ids.has(&"E00"), "缺少序章或尾声")
	_expect(
		ids.has(&"C10A") and ids.has(&"C10B"),
		"C10 没有按祠堂段/龙宫段拆分"
	)
	_expect(story_node_count == 189, "剧情流程节点总数不是 189")


func _check_cross_references(
	chapters: Array[ChapterContentData],
	learning: Array[LearningUnitData],
	encounters: Array[EncounterData]
) -> void:
	var chapter_ids: Dictionary = {}
	for chapter: ChapterContentData in chapters:
		chapter_ids[chapter.chapter_id] = true
	for unit: LearningUnitData in learning:
		_expect(
			chapter_ids.has(unit.chapter_id),
			"%s 引用了未知章节" % unit.unit_id
		)
	for encounter: EncounterData in encounters:
		_expect(
			chapter_ids.has(encounter.chapter_id),
			"%s 引用了未知章节" % encounter.encounter_id
		)


func _check_item_guardrails(items: Array[ItemData]) -> void:
	for item: ItemData in items:
		_expect(
			not item.sellable
			and not item.dismantlable
			and not item.extractable,
			"%s 违反不可出售/分解/抽取规则" % item.item_id
		)


func _check_learning_mapping(
	chapters: Array[ChapterContentData],
	learning: Array[LearningUnitData]
) -> void:
	var unit_count_by_chapter: Dictionary = {}
	for unit: LearningUnitData in learning:
		unit_count_by_chapter[unit.chapter_id] = int(
			unit_count_by_chapter.get(unit.chapter_id, 0)
		) + 1
		_expect(
			not unit.kana.is_empty()
			and not unit.vocabulary_ids.is_empty()
			and not unit.allowed_question_modes.is_empty()
			and not unit.review_direction.is_empty(),
			"%s 的完整学习映射缺失" % unit.unit_id
		)
	for chapter: ChapterContentData in chapters:
		_expect(
			int(unit_count_by_chapter.get(chapter.chapter_id, 0))
			== 1
			and chapter.learning_units.size() == 1,
			"%s 没有且仅有一个学习单元" % chapter.chapter_id
		)


func _check_location_references(
	chapters: Array[ChapterContentData],
	locations: Array[LocationData]
) -> void:
	var chapter_ids: Dictionary = {}
	for chapter: ChapterContentData in chapters:
		chapter_ids[chapter.chapter_id] = true
		_expect(
			not chapter.location_ids.is_empty(),
			"%s 没有关联地点" % chapter.chapter_id
		)
	for location: LocationData in locations:
		_expect(
			not location.chapter_ids.is_empty(),
			"%s 没有关联章节" % location.location_id
		)
		for chapter_id: StringName in location.chapter_ids:
			_expect(
				chapter_ids.has(chapter_id),
				"%s 引用了未知章节 %s"
				% [location.location_id, chapter_id]
			)


func _check_rejected_documents(loader: NovelContentLoader) -> void:
	_expect(
		not loader.validate_json_text(&"chapters", "{").is_empty(),
		"损坏 JSON 未被拒绝"
	)
	_expect(
		not loader.validate_document(
			&"chapters",
			[{"id": "", "flow": []}]
		).is_empty(),
		"缺少必填字段的章节未被拒绝"
	)
	_expect(
		not loader.validate_document(
			&"items",
			[["ITM-INVALID"]]
		).is_empty(),
		"字段不足的物品未被拒绝"
	)
	_expect(
		not loader.validate_document(
			&"locations",
			[["LOC-INVALID"]]
		).is_empty(),
		"字段不足的地点未被拒绝"
	)
	_expect(
		not loader.validate_document(
			&"learning",
			[
				{
					"chapter_id": "C02",
					"focus": "测试",
					"kana": [],
					"vocabulary": ["いえ"],
					"question_modes": ["VOICE"],
					"review_direction": "",
					"review_from": [],
					"emotional_safety": "normal",
				},
			]
		).is_empty(),
		"不完整或未知题型的学习映射未被拒绝"
	)
	_expect(
		not loader.validate_document(
			&"encounters",
			[
				{
					"id": "ENC-INVALID",
					"name": "无阶段遭遇",
					"chapter_id": "C02",
					"goal": "",
					"mechanics": "",
					"phases": [],
					"resolution_rule": "",
					"settlement_requests": [],
				},
			]
		).is_empty(),
		"缺少目标、阶段、演出和结算的遭遇未被拒绝"
	)


func _chapters(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result


func _characters(value: Variant) -> Array[CharacterData]:
	var result: Array[CharacterData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is CharacterData:
				result.append(entry as CharacterData)
	return result


func _items(value: Variant) -> Array[ItemData]:
	var result: Array[ItemData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ItemData:
				result.append(entry as ItemData)
	return result


func _learning(value: Variant) -> Array[LearningUnitData]:
	var result: Array[LearningUnitData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is LearningUnitData:
				result.append(entry as LearningUnitData)
	return result


func _encounters(value: Variant) -> Array[EncounterData]:
	var result: Array[EncounterData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is EncounterData:
				result.append(entry as EncounterData)
	return result


func _locations(value: Variant) -> Array[LocationData]:
	var result: Array[LocationData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is LocationData:
				result.append(entry as LocationData)
	return result


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish(
	chapter_count: int,
	character_count: int,
	item_count: int,
	learning_count: int,
	encounter_count: int,
	location_count: int
) -> void:
	if failures.is_empty():
		print(
			"N00_CONTENT_SCHEMA_OK: "
			+ "%d chapters, %d characters, %d items, "
			% [chapter_count, character_count, item_count]
			+ "%d learning units, %d encounters"
			% [learning_count, encounter_count]
			+ ", %d locations" % location_count
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
