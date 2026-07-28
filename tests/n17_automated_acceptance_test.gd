extends Control

const V7_MANIFEST_PATH := "res://tests/v7_test_manifest.json"
const EXPECTED_TEST_IDS: Array[StringName] = [
	&"N00",
	&"N01",
	&"N02",
	&"N03",
	&"N04",
	&"N05",
	&"N06",
	&"N07",
	&"N08",
	&"N09",
	&"N10",
	&"N11",
	&"N12",
	&"N13",
	&"N14",
	&"N15",
	&"N16",
	&"N17",
]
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
const EXPECTED_ACCEPTANCE_RULES: Array[StringName] = [
	&"chapter_mapping",
	&"non_tradable_records",
	&"protected_relationship",
	&"single_answer_submission",
]
const EXPECTED_ANSWER_MODES: Array[StringName] = [
	&"SELECT",
	&"AUDIO_SELECT",
	&"INPUT",
	&"SORT",
	&"GESTURE",
	&"EVIDENCE",
]

var failures: Array[String] = []


func _ready() -> void:
	var manifest := _load_manifest()
	_check_manifest(manifest)
	var content_payload := NovelContentLoader.new().load_all()
	_expect(
		bool(content_payload.get("ok", false)),
		"N17 小说内容加载失败：%s"
		% [content_payload.get("errors", [])]
	)
	var chapters := _chapters(
		content_payload.get("chapters", [])
	)
	var characters := _characters(
		content_payload.get("characters", [])
	)
	var items := _items(content_payload.get("items", []))
	_check_chapter_mapping(chapters)
	var protected_record_count := _check_non_tradable_records(items)
	_check_protected_relationships(characters)
	var answer_mode_count := _check_single_answer_submissions()
	_finish(
		chapters.size(),
		protected_record_count,
		RelationshipState.PROTECTED_EVENT_TYPES.size(),
		answer_mode_count
	)


func _load_manifest() -> Dictionary:
	if not FileAccess.file_exists(V7_MANIFEST_PATH):
		failures.append("缺少 V7 自动测试清单")
		return {}
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(V7_MANIFEST_PATH)
	)
	if not parsed is Dictionary:
		failures.append("V7 自动测试清单不是有效 JSON 对象")
		return {}
	return parsed as Dictionary


func _check_manifest(manifest: Dictionary) -> void:
	if manifest.is_empty():
		return
	_expect(
		int(manifest.get("schema_version", 0)) == 1
		and str(manifest.get("godot_version", "")) == "4.7.1",
		"V7 自动测试清单版本错误"
	)
	var actual_ids: Array[StringName] = []
	var seen_scenes: Dictionary = {}
	var entries_value: Variant = manifest.get(
		"headless_tests",
		[]
	)
	_expect(entries_value is Array, "V7 自动测试项必须是数组")
	if entries_value is Array:
		for entry_value: Variant in entries_value:
			if not entry_value is Dictionary:
				failures.append("V7 自动测试项必须是对象")
				continue
			var entry := entry_value as Dictionary
			var test_id := StringName(entry.get("id", &""))
			var scene_path := str(entry.get("scene", ""))
			actual_ids.append(test_id)
			_expect(
				not seen_scenes.has(scene_path),
				"V7 自动测试场景重复：%s" % scene_path
			)
			seen_scenes[scene_path] = true
			_expect(
				ResourceLoader.exists(scene_path, "PackedScene"),
				"V7 自动测试场景不存在：%s" % scene_path
			)
	_expect(
		actual_ids == EXPECTED_TEST_IDS,
		"V7 自动测试必须严格覆盖 N00–N17：%s"
		% [actual_ids]
	)
	var rules_value: Variant = manifest.get(
		"acceptance_rules",
		{}
	)
	_expect(rules_value is Dictionary, "V7 验收覆盖表必须是对象")
	if not rules_value is Dictionary:
		return
	var rules := rules_value as Dictionary
	var actual_rule_ids: Array[StringName] = []
	for rule_key: Variant in rules:
		actual_rule_ids.append(StringName(rule_key))
	actual_rule_ids.sort()
	var expected_rule_ids := EXPECTED_ACCEPTANCE_RULES.duplicate()
	expected_rule_ids.sort()
	_expect(
		actual_rule_ids == expected_rule_ids,
		"V7 验收覆盖表必须严格包含四条 N17 规则"
	)
	for rule_id: StringName in EXPECTED_ACCEPTANCE_RULES:
		var coverage_value: Variant = rules.get(str(rule_id), [])
		_expect(
			coverage_value is Array
			and "N17" in (coverage_value as Array),
			"%s 没有由 N17 自动审计覆盖" % rule_id
		)


func _check_chapter_mapping(
	chapters: Array[ChapterContentData]
) -> void:
	_expect(
		chapters.size() == EXPECTED_CHAPTER_IDS.size(),
		"章节数量不是 19"
	)
	var chapter_ids: Array[StringName] = []
	for chapter: ChapterContentData in chapters:
		chapter_ids.append(chapter.chapter_id)
	_expect(
		chapter_ids == EXPECTED_CHAPTER_IDS,
		"章节顺序或 ID 与 P00–E00 交付映射不一致：%s"
		% [chapter_ids]
	)
	var payload := SourceTraceabilityLoader.new().load_all(
		chapters
	)
	_expect(
		bool(payload.get("ok", false)),
		"章节来源映射校验失败：%s"
		% [payload.get("errors", [])]
	)
	var traces := _traces(payload.get("traces", []))
	var trace_ids: Array[StringName] = []
	var seen: Dictionary = {}
	for trace: SourceTraceData in traces:
		trace_ids.append(trace.game_id)
		_expect(
			not seen.has(trace.game_id),
			"章节来源映射重复：%s" % trace.game_id
		)
		seen[trace.game_id] = true
	_expect(
		traces.size() == EXPECTED_CHAPTER_IDS.size()
		and trace_ids == EXPECTED_CHAPTER_IDS,
		"小说来源必须一对一映射 19 个游戏章节：%s"
		% [trace_ids]
	)


func _check_non_tradable_records(
	items: Array[ItemData]
) -> int:
	_expect(items.size() == 36, "关键物品数量不是 36")
	for item: ItemData in items:
		_expect(
			not item.sellable
			and not item.dismantlable
			and not item.extractable,
			"%s 违反不可出售/分解/抽取规则"
			% item.item_id
		)
	var failure_payload := FailureRecordLoader.new().load_all()
	_expect(
		bool(failure_payload.get("ok", false)),
		"失败记录加载失败：%s"
		% [failure_payload.get("errors", [])]
	)
	var records := _failure_records(
		failure_payload.get("records", [])
	)
	_expect(records.size() == 5, "永久失败记录数量不是 5")
	for record: FailureRecordData in records:
		_expect(
			record.permanent
			and not record.sellable
			and not record.dismantlable
			and not record.extractable,
			"%s 不是永久且不可交易的失败记录"
			% record.record_id
		)
	return items.size() + records.size()


func _check_protected_relationships(
	characters: Array[CharacterData]
) -> void:
	_expect(characters.size() == 13, "关系审计角色数量不是 13")
	var known_ids: Array[StringName] = []
	for character: CharacterData in characters:
		known_ids.append(character.character_id)
	var state := RelationshipState.empty_state()
	for character_id: StringName in known_ids:
		var base_event_id := "N17_BASE_%s" % character_id
		state = RelationshipState.apply_events(
			state,
			[
				_relationship_event(
					base_event_id,
					character_id,
					&"support",
					7
				),
			],
			known_ids
		)
		_expect(
			not state.is_empty(),
			"%s 无法建立永久关系基线" % character_id
		)
		var events: Array[Dictionary] = []
		for event_type: StringName in (
			RelationshipState.PROTECTED_EVENT_TYPES
		):
			events.append(
				_relationship_event(
					"N17_%s_%s"
					% [
						str(event_type).to_upper(),
						character_id,
					],
					character_id,
					event_type,
					-999
				)
			)
		state = RelationshipState.apply_events(
			state,
			events,
			known_ids
		)
		_expect(
			RelationshipState.permanent_bond(
				state,
				character_id
			) == 7,
			"%s 的拒绝/休息/暂不原谅/答错降低了永久关系"
			% character_id
		)
		var character_state := (
			RelationshipState.character_state(
				state,
				character_id
			)
		)
		_expect(
			int(
				character_state.get(
					"boundary_event_count",
					0
				)
			) == RelationshipState.PROTECTED_EVENT_TYPES.size()
			and RelationshipState.event_count(
				state,
				character_id
			) == (
				RelationshipState.PROTECTED_EVENT_TYPES.size()
				+ 1
			),
			"%s 的受保护边界事件没有完整留痕"
			% character_id
		)
		var repeated := RelationshipState.apply_events(
			state,
			[events.front()],
			known_ids
		)
		_expect(
			RelationshipState.permanent_bond(
				repeated,
				character_id
			) == 7
			and RelationshipState.event_count(
				repeated,
				character_id
			) == RelationshipState.event_count(
				state,
				character_id
			),
			"%s 的关系事件重复应用不幂等" % character_id
		)


func _check_single_answer_submissions() -> int:
	var questions: Array[Dictionary] = []
	var default_question: Dictionary = (
		QuestionController.DEFAULT_QUESTION.duplicate(true)
	)
	default_question["expression_id"] = &"N17-SELECT"
	default_question["chapter_id"] = &"P00"
	questions.append(default_question)
	var payload := MultimodalExpressionLoader.new().load_all()
	_expect(
		bool(payload.get("ok", false)),
		"多模态表达加载失败：%s"
		% [payload.get("errors", [])]
	)
	for expression: MultimodalExpressionData in _expressions(
		payload.get("expressions", [])
	):
		questions.append(expression.to_question_dictionary())
	var actual_modes: Array[StringName] = []
	for question: Dictionary in questions:
		var controller := QuestionController.new(question)
		var emitted_answers: Array[Dictionary] = []
		controller.answer_submitted.connect(
			func(answer: Dictionary) -> void:
				emitted_answers.append(answer.duplicate(true))
		)
		var mode := controller.current_view_state.mode
		actual_modes.append(mode)
		_expect(
			_prepare_answer(controller, question),
			"%s 模式无法形成有效答案" % mode
		)
		var first_submit := controller.submit()
		var second_submit := controller.submit()
		_attempt_mutation_after_submit(controller, question)
		_expect(
			first_submit
			and not second_submit
			and emitted_answers.size() == 1,
			"%s 模式没有保持单次 Signal 提交"
			% mode
		)
		_expect(
			controller.current_view_state.submitted
			and not controller.current_view_state.submit_enabled,
			"%s 模式提交后没有保持输入锁" % mode
		)
		if emitted_answers.size() == 1:
			var answer: Dictionary = emitted_answers.front()
			_expect(
				answer.get("mode", &"") == mode
				and not answer.has("correct")
				and not answer.has("score")
				and not answer.has("damage")
				and not answer.has("relationship_delta"),
				"%s 模式答案载荷越过内容边界"
				% mode
			)
		controller.dispose()
	_expect(
		actual_modes == EXPECTED_ANSWER_MODES,
		"答题模式覆盖不完整或顺序错误：%s"
		% [actual_modes]
	)
	return actual_modes.size()


func _prepare_answer(
	controller: QuestionController,
	question: Dictionary
) -> bool:
	var mode := controller.current_view_state.mode
	match mode:
		&"INPUT":
			controller.set_input_text("みお")
			return controller.current_view_state.submit_enabled
		&"SORT":
			return controller.current_view_state.submit_enabled
		&"EVIDENCE":
			var options_value: Variant = question.get("options", [])
			if not options_value is Array:
				return false
			var minimum := int(
				question.get("min_selections", 1)
			)
			for option_index: int in range(minimum):
				var option := (
					options_value[option_index] as Dictionary
				)
				if not controller.toggle_evidence(
					StringName(option.get("id", &""))
				):
					return false
			return controller.current_view_state.submit_enabled
		_:
			var options_value: Variant = question.get("options", [])
			if (
				not options_value is Array
				or (options_value as Array).is_empty()
			):
				return false
			var option := (
				(options_value as Array).front()
				as Dictionary
			)
			return controller.select_option(
				StringName(option.get("id", &""))
			)


func _attempt_mutation_after_submit(
	controller: QuestionController,
	question: Dictionary
) -> void:
	var mode := controller.current_view_state.mode
	match mode:
		&"INPUT":
			controller.set_input_text("重复输入")
		&"SORT":
			_expect(
				not controller.move_sort_token(0, 1),
				"SORT 提交后仍可改变答案"
			)
		&"EVIDENCE":
			var options := question.get("options", []) as Array
			var option := options.front() as Dictionary
			_expect(
				not controller.toggle_evidence(
					StringName(option.get("id", &""))
				),
				"EVIDENCE 提交后仍可改变答案"
			)
		_:
			var options := question.get("options", []) as Array
			var option := options.front() as Dictionary
			_expect(
				not controller.select_and_submit(
					StringName(option.get("id", &""))
				),
				"%s 提交后仍可再次选择答案" % mode
			)


func _relationship_event(
	event_id: String,
	character_id: StringName,
	event_type: StringName,
	permanent_delta: int
) -> Dictionary:
	return {
		"event_id": event_id,
		"character_id": str(character_id),
		"event_type": str(event_type),
		"permanent_delta": permanent_delta,
		"source_chapter_id": "C01",
		"description": "N17 自动验收关系边界。",
	}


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


func _traces(value: Variant) -> Array[SourceTraceData]:
	var result: Array[SourceTraceData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is SourceTraceData:
				result.append(entry as SourceTraceData)
	return result


func _failure_records(
	value: Variant
) -> Array[FailureRecordData]:
	var result: Array[FailureRecordData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is FailureRecordData:
				result.append(entry as FailureRecordData)
	return result


func _expressions(
	value: Variant
) -> Array[MultimodalExpressionData]:
	var result: Array[MultimodalExpressionData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is MultimodalExpressionData:
				result.append(
					entry as MultimodalExpressionData
				)
	return result


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish(
	mapping_count: int,
	protected_record_count: int,
	boundary_count: int,
	answer_mode_count: int
) -> void:
	if failures.is_empty():
		print(
			"N17_AUTOMATED_ACCEPTANCE_OK: "
			+ "%d mappings, %d protected records, "
			% [mapping_count, protected_record_count]
			+ "%d boundaries, %d single-submit modes"
			% [boundary_count, answer_mode_count]
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
