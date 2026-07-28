extends Control

var failures: Array[String] = []


func _ready() -> void:
	var loader := NovelContentLoader.new()
	var payload := loader.load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N09 学习映射加载失败：%s" % [
			payload.get("errors", []),
		]
	)
	var chapters := _chapters(payload.get("chapters", []))
	var learning_units := _learning_units(
		payload.get("learning_units", [])
	)
	_check_complete_mapping(chapters, learning_units)
	_check_key_units(learning_units)
	_check_rejected_mapping(loader)
	_check_framework_view_model()
	await _check_rendered_framework()
	_finish(learning_units.size())


func _check_complete_mapping(
	chapters: Array[ChapterContentData],
	learning_units: Array[LearningUnitData]
) -> void:
	_expect(chapters.size() == 19, "章节数量不是 19")
	_expect(learning_units.size() == 19, "学习单元数量不是 19")
	var chapter_order: Dictionary = {}
	for index: int in range(chapters.size()):
		var chapter := chapters[index]
		chapter_order[chapter.chapter_id] = index
		_expect(
			chapter.learning_units.size() == 1,
			"%s 没有且仅有一个学习单元" % chapter.chapter_id
		)
	var unit_by_id: Dictionary = {}
	for unit: LearningUnitData in learning_units:
		unit_by_id[unit.unit_id] = unit
		_expect(
			unit.unit_id == StringName(
				"%s_LEARN" % unit.chapter_id
			),
			"%s 的学习单元 ID 不稳定" % unit.chapter_id
		)
		_expect(
			not unit.kana.is_empty()
			and not unit.vocabulary_ids.is_empty()
			and not unit.allowed_question_modes.is_empty()
			and not unit.review_direction.is_empty(),
			"%s 缺少假名、词汇、题型或复习方向"
			% unit.unit_id
		)
		for mode: StringName in unit.allowed_question_modes:
			_expect(
				mode in LearningUnitData.VALID_QUESTION_MODES,
				"%s 使用未知题型 %s" % [unit.unit_id, mode]
			)
	for unit: LearningUnitData in learning_units:
		for review_unit_id: StringName in unit.review_unit_ids:
			var review_unit := (
				unit_by_id.get(review_unit_id)
				as LearningUnitData
			)
			_expect(
				review_unit != null,
				"%s 引用了未知复习单元 %s"
				% [unit.unit_id, review_unit_id]
			)
			if review_unit == null:
				continue
			_expect(
				int(chapter_order.get(review_unit.chapter_id, -1))
				< int(chapter_order.get(unit.chapter_id, -1)),
				"%s 的复习来源 %s 不是更早章节"
				% [unit.unit_id, review_unit_id]
			)


func _check_key_units(
	learning_units: Array[LearningUnitData]
) -> void:
	var c02 := _find_unit(learning_units, &"C02_LEARN")
	_expect(
		c02 != null
		and c02.kana == PackedStringArray(
			["い", "う", "え", "お"]
		)
		and c02.allowed_question_modes
		== [&"SELECT", &"SORT", &"INPUT"]
		and c02.review_unit_ids == [&"C01_LEARN"]
		and c02.review_direction.contains("五元音"),
		"C02 没有配置四个新元音、三种题型与 C01 复习"
	)
	var c10a := _find_unit(learning_units, &"C10A_LEARN")
	var c10b := _find_unit(learning_units, &"C10B_LEARN")
	_expect(
		c10a != null
		and c10b != null
		and c10a.kana == PackedStringArray(["や", "ゆ", "よ"])
		and c10b.kana
		== PackedStringArray(["ら", "り", "る", "れ", "ろ"])
		and c10b.review_unit_ids == [&"C10A_LEARN"],
		"C10A や行与 C10B ら行没有独立映射"
	)
	var c11 := _find_unit(learning_units, &"C11_LEARN")
	var expected_reviews: Array[StringName] = [
		&"C02_LEARN",
		&"C04_LEARN",
		&"C05_LEARN",
		&"C06_LEARN",
		&"C07_LEARN",
		&"C08_LEARN",
		&"C09_LEARN",
		&"C10A_LEARN",
		&"C10B_LEARN",
	]
	_expect(
		c11 != null
		and c11.kana == PackedStringArray(["わ", "を", "ん"])
		and c11.allowed_question_modes
		== [&"SELECT", &"SORT", &"INPUT"]
		and c11.review_unit_ids == expected_reviews
		and c11.review_direction.contains("句子级提取"),
		"C11 没有配置清音综合复习闭环"
	)


func _check_rejected_mapping(
	loader: NovelContentLoader
) -> void:
	var invalid_mode := _valid_learning_row("C02")
	invalid_mode["question_modes"] = ["SELECT", "VOICE"]
	_expect(
		not loader.validate_document(
			&"learning",
			[invalid_mode]
		).is_empty(),
		"未知题型未被拒绝"
	)
	var missing_kana := _valid_learning_row("C02")
	missing_kana["kana"] = []
	_expect(
		not loader.validate_document(
			&"learning",
			[missing_kana]
		).is_empty(),
		"空假名映射未被拒绝"
	)
	var missing_review_direction := _valid_learning_row("C02")
	missing_review_direction["review_direction"] = ""
	_expect(
		not loader.validate_document(
			&"learning",
			[missing_review_direction]
		).is_empty(),
		"空复习方向未被拒绝"
	)
	var self_review := _valid_learning_row("C02")
	self_review["review_from"] = ["C02_LEARN"]
	_expect(
		not loader.validate_document(
			&"learning",
			[self_review]
		).is_empty(),
		"学习单元自我复习未被拒绝"
	)


func _check_framework_view_model() -> void:
	var controller := ChapterFrameworkController.new(
		{"chapter_id": &"C02"},
		&"C02"
	)
	var chapter := controller.current_view_model.chapter
	_expect(
		controller.current_view_model.state == &"NORMAL"
		and chapter.get("learning_unit_id", &"")
		== &"C02_LEARN"
		and PackedStringArray(
			chapter.get("learning_kana", PackedStringArray())
		) == PackedStringArray(["い", "う", "え", "お"])
		and PackedStringArray(
			chapter.get(
				"learning_question_labels",
				PackedStringArray()
			)
		) == PackedStringArray(["选择", "排序", "输入"])
		and chapter.get("learning_review_ids", [])
		== [&"C01_LEARN"]
		and chapter.get("mock_learning_state", &"")
		== &"CONFIGURED",
		"C02 Controller 没有发布完整学习 ViewModel"
	)


func _check_rendered_framework() -> void:
	var scene := load(
		"res://features/story/scenes/seion/c02.tscn"
	) as PackedScene
	var screen := scene.instantiate() as ChapterFrameworkScreen
	add_child(screen)
	await _settle()
	var learning_text := screen.view.learning_label.text
	_expect(
		screen.view.learning_label is Label
		and learning_text.contains("C02_LEARN")
		and learning_text.contains("い・う・え・お")
		and learning_text.contains("选择 / 排序 / 输入")
		and learning_text.contains("C01_LEARN")
		and learning_text.contains("五元音"),
		"C02 页面没有用真实 Label 渲染学习单元映射"
	)
	screen.queue_free()
	await get_tree().process_frame


func _valid_learning_row(chapter_id: String) -> Dictionary:
	return {
		"chapter_id": chapter_id,
		"focus": "测试学习重点",
		"kana": ["あ"],
		"vocabulary": ["あさ"],
		"question_modes": ["SELECT"],
		"review_direction": "测试复习方向",
		"review_from": [],
		"emotional_safety": "normal",
	}


func _find_unit(
	learning_units: Array[LearningUnitData],
	unit_id: StringName
) -> LearningUnitData:
	for unit: LearningUnitData in learning_units:
		if unit.unit_id == unit_id:
			return unit
	return null


func _chapters(
	value: Variant
) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result


func _learning_units(
	value: Variant
) -> Array[LearningUnitData]:
	var result: Array[LearningUnitData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is LearningUnitData:
				result.append(entry as LearningUnitData)
	return result


func _settle() -> void:
	for _frame: int in range(5):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish(unit_count: int) -> void:
	if failures.is_empty():
		print(
			"N09_LEARNING_UNIT_MAPPING_OK: "
			+ "%d units, 3 question modes" % unit_count
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
