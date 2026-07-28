extends Control

const EXPECTED_CHAPTER_IDS: Array[StringName] = [
	&"C01",
	&"C02",
	&"C03",
	&"C04",
	&"C05",
	&"C06",
	&"C07",
	&"C08",
	&"C09",
	&"C10B",
	&"C11",
	&"C12",
	&"C13",
	&"C14",
	&"C15",
	&"C16",
]

var failures: Array[String] = []


func _ready() -> void:
	var loader := NovelContentLoader.new()
	var payload := loader.load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N10 遭遇数据加载失败：%s" % [
			payload.get("errors", []),
		]
	)
	var chapters := _chapters(payload.get("chapters", []))
	var encounters := _encounters(
		payload.get("encounters", [])
	)
	_check_complete_framework(chapters, encounters)
	_check_key_encounters(encounters)
	_check_c01_runtime_phase_alignment(encounters)
	_check_rejected_documents(loader)
	_check_framework_view_models()
	await _check_rendered_frameworks()
	_finish(encounters.size())


func _check_complete_framework(
	chapters: Array[ChapterContentData],
	encounters: Array[EncounterData]
) -> void:
	_expect(encounters.size() == 16, "遭遇数量不是 16")
	var actual_chapter_ids: Array[StringName] = []
	var encounter_by_chapter: Dictionary = {}
	for encounter: EncounterData in encounters:
		actual_chapter_ids.append(encounter.chapter_id)
		encounter_by_chapter[encounter.chapter_id] = encounter
		_expect(
			not encounter.goal.is_empty()
			and not encounter.mechanics.is_empty()
			and not encounter.phases.is_empty()
			and not encounter.resolution_rule.is_empty()
			and not encounter.settlement_requests.is_empty(),
			"%s 缺少目标、阶段、机制或结算"
			% encounter.encounter_id
		)
		_expect(
			encounter.phases.size() == 3,
			"%s 没有配置三个有序框架阶段"
			% encounter.encounter_id
		)
		var phase_ids: Dictionary = {}
		for phase: EncounterPhaseData in encounter.phases:
			_expect(
				not phase_ids.has(phase.phase_id),
				"%s 阶段 ID 重复：%s"
				% [encounter.encounter_id, phase.phase_id]
			)
			phase_ids[phase.phase_id] = true
			_expect(
				not phase.display_name.is_empty()
				and not phase.objective.is_empty()
				and not phase.presentation_requests.is_empty()
				and not phase.completion_condition.is_empty(),
				"%s/%s 阶段配置不完整"
				% [encounter.encounter_id, phase.phase_id]
			)
	_expect(
		actual_chapter_ids == EXPECTED_CHAPTER_IDS,
		"遭遇章节顺序或 C10A 空缺错误：%s"
		% [actual_chapter_ids]
	)
	for chapter: ChapterContentData in chapters:
		var expected_count := (
			1
			if chapter.chapter_id in EXPECTED_CHAPTER_IDS
			else 0
		)
		_expect(
			chapter.encounters.size() == expected_count,
			"%s 遭遇挂接数量应为 %d，实际为 %d"
			% [
				chapter.chapter_id,
				expected_count,
				chapter.encounters.size(),
			]
		)
		if expected_count == 1:
			_expect(
				encounter_by_chapter.get(chapter.chapter_id)
				== chapter.encounters[0],
				"%s 没有挂接同一 EncounterData 实例"
				% chapter.chapter_id
			)


func _check_key_encounters(
	encounters: Array[EncounterData]
) -> void:
	var enc02 := _find_encounter(encounters, &"ENC-02")
	_expect(
		enc02 != null
		and enc02.chapter_id == &"C02"
		and _phase_names(enc02)
		== PackedStringArray(
			["恢复声音", "过量声浪", "修缮承担"]
		)
		and enc02.flattened_presentation_requests().has(
			"展示阿芽撞开澪与巨人挡石"
		)
		and enc02.resolution_rule
		== "Boss是时机与后果，不是恶意"
		and enc02.settlement_requests.has("不显示击杀结果"),
		"ENC-02 没有完整保留声音、山崩、修缮与非击杀结算"
	)
	var enc08 := _find_encounter(encounters, &"ENC-08")
	_expect(
		enc08 != null
		and enc08.settlement_requests.has("同时显示救下一人")
		and enc08.settlement_requests.has("同时显示失去结晶"),
		"ENC-08 结算没有并列救援与结晶损失"
	)
	var enc09 := _find_encounter(encounters, &"ENC-09")
	_expect(
		enc09 != null
		and enc09.resolution_rule.contains("平局")
		and enc09.settlement_requests.has(
			"不显示排名或重复发声评价"
		),
		"ENC-09 没有禁止排名或重复发声评价"
	)
	var enc11 := _find_encounter(encounters, &"ENC-11")
	var silence_phase := (
		_find_phase(enc11, &"complete_silence")
		if enc11 != null
		else null
	)
	_expect(
		silence_phase != null
		and silence_phase.presentation_requests.has(
			"关闭文字与标准音"
		)
		and silence_phase.presentation_requests.has(
			"保留吸气铠甲尾尖与肚鸣特征"
		),
		"ENC-11 没有配置完全静音阶段的可访问演出请求"
	)
	var enc14 := _find_encounter(encounters, &"ENC-14")
	_expect(
		enc14 != null
		and enc14.resolution_rule == "无战斗伤害计分"
		and enc14.settlement_requests.has("不显示流利度总分"),
		"ENC-14 没有禁止伤害计分与流利度总分"
	)


func _check_c01_runtime_phase_alignment(
	encounters: Array[EncounterData]
) -> void:
	var enc01 := _find_encounter(encounters, &"ENC-01")
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(
			"res://content/novel/data/c01_battle.json"
		)
	)
	_expect(
		parse_error == OK and parser.data is Dictionary,
		"C01 运行战斗配置无法读取"
	)
	if parse_error != OK or not parser.data is Dictionary:
		return
	var battle := parser.data as Dictionary
	var runtime_phase_ids: Array[StringName] = []
	var questions_value: Variant = battle.get("questions", [])
	if questions_value is Array:
		for question_value: Variant in questions_value:
			if question_value is Dictionary:
				runtime_phase_ids.append(
					StringName(
						(question_value as Dictionary).get(
							"phase_id",
							""
						)
					)
				)
	var framework_phase_ids: Array[StringName] = []
	if enc01 != null:
		for phase: EncounterPhaseData in enc01.phases:
			framework_phase_ids.append(phase.phase_id)
	_expect(
		enc01 != null
		and StringName(battle.get("encounter_id", &""))
		== enc01.encounter_id
		and runtime_phase_ids == framework_phase_ids,
		"ENC-01 框架阶段没有与现有听音/字形/回应运行配置对齐"
	)


func _check_rejected_documents(
	loader: NovelContentLoader
) -> void:
	_expect(
		not loader.validate_document(
			&"encounters",
			[["ENC-INVALID"]]
		).is_empty(),
		"旧数组式或字段不足的遭遇未被拒绝"
	)
	var duplicate_phases := _valid_encounter_row()
	duplicate_phases["phases"] = [
		_valid_phase_row("phase_a"),
		_valid_phase_row("phase_a"),
	]
	_expect(
		not loader.validate_document(
			&"encounters",
			[duplicate_phases]
		).is_empty(),
		"重复阶段 ID 未被拒绝"
	)
	var empty_presentation := _valid_encounter_row()
	empty_presentation["phases"] = [
		{
			"phase_id": "phase_a",
			"name": "测试阶段",
			"objective": "测试目标",
			"presentation_requests": [],
			"completion_condition": "测试完成",
		},
	]
	_expect(
		not loader.validate_document(
			&"encounters",
			[empty_presentation]
		).is_empty(),
		"空演出请求未被拒绝"
	)
	var empty_settlement := _valid_encounter_row()
	empty_settlement["settlement_requests"] = []
	_expect(
		not loader.validate_document(
			&"encounters",
			[empty_settlement]
		).is_empty(),
		"空结算演出请求未被拒绝"
	)


func _check_framework_view_models() -> void:
	var c02_controller := ChapterFrameworkController.new(
		{"chapter_id": &"C02"},
		&"C02"
	)
	var c02 := c02_controller.current_view_model.chapter
	_expect(
		c02_controller.current_view_model.state == &"NORMAL"
		and bool(c02.get("encounter_configured", false))
		and c02.get("encounter_id", &"") == &"ENC-02"
		and PackedStringArray(
			c02.get(
				"encounter_phase_labels",
				PackedStringArray()
			)
		) == PackedStringArray(
			["01 恢复声音", "02 过量声浪", "03 修缮承担"]
		)
		and c02.get("mock_encounter_state", &"")
		== &"CONFIGURED",
		"C02 Controller 没有发布完整遭遇 ViewModel"
	)
	var c10a_controller := ChapterFrameworkController.new(
		{"chapter_id": &"C10A"},
		&"C10A"
	)
	var c10a := c10a_controller.current_view_model.chapter
	_expect(
		c10a_controller.current_view_model.state == &"NORMAL"
		and not bool(
			c10a.get("encounter_configured", true)
		)
		and c10a.get("encounter_name", "")
		== "无独立遭遇配置"
		and c10a.get("mock_encounter_state", &"")
		== &"NOT_APPLICABLE",
		"C10A 没有保持无独立遭遇和 NOT_APPLICABLE"
	)


func _check_rendered_frameworks() -> void:
	var c02_scene := load(
		"res://features/story/scenes/seion/c02.tscn"
	) as PackedScene
	var c02_screen := (
		c02_scene.instantiate() as ChapterFrameworkScreen
	)
	add_child(c02_screen)
	await _settle()
	var c02_text := c02_screen.view.encounter_label.text
	_expect(
		c02_screen.view.encounter_label is Label
		and c02_text.contains("ENC-02")
		and c02_text.contains("恢复声音")
		and c02_text.contains("过量声浪")
		and c02_text.contains("修缮承担")
		and c02_text.contains("演出请求")
		and c02_text.contains("Boss是时机与后果")
		and c02_text.contains("不显示击杀结果"),
		"C02 页面没有用真实 Label 渲染遭遇框架"
	)
	_expect(
		not c02_screen.view.next_button.disabled
		and c02_screen.view.next_button.is_visible_in_tree(),
		"C02 遭遇文本导致下一章按钮不可用"
	)
	c02_screen.queue_free()
	await get_tree().process_frame

	var c10a_scene := load(
		"res://features/story/scenes/seion/c10a.tscn"
	) as PackedScene
	var c10a_screen := (
		c10a_scene.instantiate() as ChapterFrameworkScreen
	)
	add_child(c10a_screen)
	await _settle()
	_expect(
		c10a_screen.view.encounter_label.text.contains(
			"无独立 encounters.json 配置"
		)
		and c10a_screen.view.mock_state_label.text.contains(
			"遭遇 NOT_APPLICABLE"
		),
		"C10A 页面没有渲染无独立遭遇状态"
	)
	c10a_screen.queue_free()
	await get_tree().process_frame


func _valid_encounter_row() -> Dictionary:
	return {
		"id": "ENC-TEST",
		"name": "测试遭遇",
		"chapter_id": "C02",
		"goal": "测试遭遇目标",
		"mechanics": "测试机制",
		"phases": [_valid_phase_row("phase_a")],
		"resolution_rule": "测试结算规则",
		"settlement_requests": ["测试结算演出"],
	}


func _valid_phase_row(phase_id: String) -> Dictionary:
	return {
		"phase_id": phase_id,
		"name": "测试阶段",
		"objective": "测试阶段目标",
		"presentation_requests": ["测试阶段演出"],
		"completion_condition": "测试完成条件",
	}


func _phase_names(
	encounter: EncounterData
) -> PackedStringArray:
	var result := PackedStringArray()
	if encounter == null:
		return result
	for phase: EncounterPhaseData in encounter.phases:
		result.append(phase.display_name)
	return result


func _find_encounter(
	encounters: Array[EncounterData],
	encounter_id: StringName
) -> EncounterData:
	for encounter: EncounterData in encounters:
		if encounter.encounter_id == encounter_id:
			return encounter
	return null


func _find_phase(
	encounter: EncounterData,
	phase_id: StringName
) -> EncounterPhaseData:
	if encounter == null:
		return null
	for phase: EncounterPhaseData in encounter.phases:
		if phase.phase_id == phase_id:
			return phase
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


func _encounters(
	value: Variant
) -> Array[EncounterData]:
	var result: Array[EncounterData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is EncounterData:
				result.append(entry as EncounterData)
	return result


func _settle() -> void:
	for _frame: int in range(5):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish(encounter_count: int) -> void:
	if failures.is_empty():
		print(
			"N10_ENCOUNTER_DATA_FRAMEWORK_OK: "
			+ "%d encounters, 48 phases" % encounter_count
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
