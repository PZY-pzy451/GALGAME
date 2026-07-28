extends Control

const QUESTION_SCENE := preload(
	"res://features/battle/ui/question_overlay.tscn"
)

var failures: Array[String] = []
var payloads: Array[Dictionary] = []
var expressions: Array[MultimodalExpressionData] = []
var overlay: QuestionOverlay


func _ready() -> void:
	AudioService.stop_voice()
	_check_loader_and_models()
	_check_controller_rejections()
	overlay = QUESTION_SCENE.instantiate() as QuestionOverlay
	overlay.answer_payload_submitted.connect(
		func(answer: Dictionary) -> void:
			payloads.append(answer.duplicate(true))
	)
	overlay.play_audio_requested.connect(
		func(audio_key: StringName, slow: bool) -> void:
			AudioService.play_voice(audio_key, slow)
	)
	add_child(overlay)
	await _settle()
	await _check_audio_select()
	await _check_text_input()
	await _check_sort()
	await _check_gesture()
	await _check_evidence_combination()
	_check_structured_payload_guardrails()
	AudioService.stop_voice()
	_finish()


func _check_loader_and_models() -> void:
	var loader := MultimodalExpressionLoader.new()
	var payload := loader.load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N11 多模态表达加载失败：%s"
		% [payload.get("errors", [])]
	)
	expressions = _expressions(
		payload.get("expressions", [])
	)
	_expect(expressions.size() == 5, "多模态示例数量不是 5")
	var modes: Array[StringName] = []
	for expression: MultimodalExpressionData in expressions:
		modes.append(expression.mode)
		_expect(
			expression.validation_errors().is_empty(),
			"%s 表达数据未通过模型校验"
			% expression.expression_id
		)
		_expect(
			QuestionController.question_errors(
				expression.to_question_dictionary()
			).is_empty(),
			"%s 未通过 QuestionController 配置校验"
			% expression.expression_id
		)
	_expect(
		modes == MultimodalExpressionData.VALID_MODES,
		"五种表达模式顺序错误：%s" % [modes]
	)
	var gesture := _expression(&"EXP-C01-RESCUE-GESTURE")
	_expect(
		gesture != null
		and gesture.options.size() == 3
		and str(gesture.options[1].get("icon", "")) == "✋"
		and str(gesture.options[1].get("text", ""))
		== "先等一下",
		"手势示例没有真实图标与说明"
	)
	var evidence := _expression(&"EXP-C14-EVIDENCE-STACK")
	_expect(
		evidence != null
		and evidence.options.size() == 5
		and evidence.min_selections == 3
		and evidence.max_selections == 5,
		"证据组合没有五类证据或 3–5 项范围"
	)
	_check_rejected_expression_documents(loader)


func _check_rejected_expression_documents(
	loader: MultimodalExpressionLoader
) -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(
			MultimodalExpressionLoader.DATA_PATH
		)
	)
	_expect(
		parse_error == OK and parser.data is Array,
		"无法读取多模态表达异常测试基线"
	)
	if parse_error != OK or not parser.data is Array:
		return
	var missing_icon := (parser.data as Array).duplicate(true)
	(
		(
			missing_icon[3] as Dictionary
		).get("options", []) as Array
	)[0].erase("icon")
	_expect(
		_errors_contain(
			loader.validate_document(missing_icon),
			"手势选项缺少图标"
		),
		"缺少手势图标的数据未被拒绝"
	)
	var invalid_range := (parser.data as Array).duplicate(true)
	(invalid_range[4] as Dictionary)["min_selections"] = 6
	_expect(
		_errors_contain(
			loader.validate_document(invalid_range),
			"证据数量范围无效"
		),
		"非法证据数量范围未被拒绝"
	)
	var duplicate_id := (parser.data as Array).duplicate(true)
	(duplicate_id[1] as Dictionary)["id"] = (
		duplicate_id[0] as Dictionary
	).get("id", "")
	_expect(
		_errors_contain(
			loader.validate_document(duplicate_id),
			"ID 重复"
		),
		"重复表达 ID 未被拒绝"
	)
	var invalid_options_type := (
		(parser.data as Array).duplicate(true)
	)
	(invalid_options_type[1] as Dictionary)["options"] = "invalid"
	_expect(
		_errors_contain(
			loader.validate_document(invalid_options_type),
			"options 必须是数组"
		),
		"错误 options 字段类型未被拒绝"
	)
	var unknown_chapter := (parser.data as Array).duplicate(true)
	(unknown_chapter[0] as Dictionary)["chapter_id"] = "UNKNOWN"
	_expect(
		_errors_contain(
			loader.validate_document(unknown_chapter),
			"引用了未知章节"
		),
		"未知章节引用未被拒绝"
	)


func _check_controller_rejections() -> void:
	var controller := QuestionController.new()
	_expect(
		not controller.reset(
			{
				"mode": &"VOICE_SCORE",
				"prompt": "非法模式",
				"target_text": "不得回退为有效题目",
			}
		)
		and not controller.last_configuration_errors.is_empty(),
		"Controller 没有拒绝未知表达模式"
	)
	var duplicate_options := _question(
		&"EXP-C01-RESCUE-GESTURE"
	)
	duplicate_options["options"] = [
		{"id": &"same", "icon": "◇", "text": "一"},
		{"id": &"same", "icon": "○", "text": "二"},
	]
	_expect(
		not controller.reset(duplicate_options)
		and not controller.last_configuration_errors.is_empty(),
		"Controller 没有拒绝重复选项 ID"
	)
	var duplicate_sort := _question(
		&"EXP-C10B-LYRIC-SORT"
	)
	duplicate_sort["sort_tokens"] = ["か", "か"]
	_expect(
		not controller.reset(duplicate_sort)
		and _errors_contain(
			controller.last_configuration_errors,
			"Token 重复"
		),
		"Controller 没有拒绝重复排序 Token"
	)
	var missing_evidence_type := _question(
		&"EXP-C14-EVIDENCE-STACK"
	)
	(
		missing_evidence_type.get("options", []) as Array
	)[0].erase("evidence_type")
	_expect(
		not controller.reset(missing_evidence_type)
		and _errors_contain(
			controller.last_configuration_errors,
			"缺少 evidence_type"
		),
		"Controller 没有拒绝缺少类型的证据"
	)
	var limited_evidence := _question(
		&"EXP-C14-EVIDENCE-STACK"
	)
	limited_evidence["min_selections"] = 1
	limited_evidence["max_selections"] = 2
	_expect(
		controller.reset(limited_evidence)
		and controller.toggle_evidence(&"voice")
		and controller.toggle_evidence(&"text")
		and not controller.toggle_evidence(&"gesture")
		and not controller.toggle_evidence(&"unknown"),
		"Controller 没有限制最大证据数或拒绝未知证据"
	)
	controller.dispose()


func _check_audio_select() -> void:
	var question := _question(&"EXP-C02-AUDIO-VOWEL")
	_expect(
		overlay.present_question(question),
		"音频选择配置被 Controller 拒绝"
	)
	await _settle()
	_expect(
		overlay.controller.current_view_state.mode
		== &"AUDIO_SELECT"
		and overlay.selection_grid.visible
		and overlay.normal_button.visible
		and overlay.slow_button.visible,
		"音频选择没有渲染选择区和双音频入口"
	)
	await _click_control(
		overlay.normal_button,
		"PlayNormalButton"
	)
	_expect(
		AudioService._active_key == &"c02_river_u"
		and overlay.slow_button.disabled,
		"音频选择没有使用单实例互斥播放"
	)
	AudioService.stop_voice()
	await get_tree().process_frame
	var answer_u := overlay.find_child(
		"AnswerUButton",
		true,
		false
	) as Control
	await _click_control(answer_u, "AnswerUButton")
	_expect(
		payloads.size() == 1
		and payloads[0].get("mode", &"")
		== &"AUDIO_SELECT"
		and payloads[0].get("value", &"") == &"u",
		"音频选择没有唯一提交结构化选项"
	)


func _check_text_input() -> void:
	_expect(
		overlay.present_question(
			_question(&"EXP-C09-NAME-TEXT")
		),
		"文本表达配置被 Controller 拒绝"
	)
	await get_tree().process_frame
	_expect(
		overlay.text_input.visible
		and not overlay.normal_button.visible
		and overlay.text_submit_button.disabled,
		"文本表达模板或音频状态错误"
	)
	overlay.text_input.text = "みお"
	overlay.text_input.text_changed.emit("みお")
	await get_tree().process_frame
	await _click_control(
		overlay.text_submit_button,
		"SubmitTextAnswerButton"
	)
	_expect(
		payloads.size() == 2
		and payloads[1].get("mode", &"") == &"INPUT"
		and payloads[1].get("value", "") == "みお",
		"文本表达没有提交本人确认的结构化文字"
	)


func _check_sort() -> void:
	_expect(
		overlay.present_question(
			_question(&"EXP-C10B-LYRIC-SORT")
		),
		"排序表达配置被 Controller 拒绝"
	)
	await get_tree().process_frame
	_expect(
		overlay.sort_row.visible
		and overlay.sort_buttons.size() == 3
		and overlay.sort_buttons[0].text == "る",
		"排序表达没有渲染三个 Token"
	)
	await _click_control(overlay.sort_buttons[0], "SortToken0")
	await get_tree().process_frame
	await _click_control(
		overlay.sort_submit_button,
		"SubmitSortAnswerButton"
	)
	_expect(
		payloads.size() == 3
		and payloads[2].get("mode", &"") == &"SORT"
		and (payloads[2].get("value", []) as Array).size() == 3,
		"排序表达没有唯一提交 Token 数组"
	)


func _check_gesture() -> void:
	_expect(
		overlay.present_question(
			_question(&"EXP-C01-RESCUE-GESTURE")
		),
		"手势表达配置被 Controller 拒绝"
	)
	await _settle()
	var wait_button := overlay.find_child(
		"GestureWaitButton",
		true,
		false
	) as Button
	_expect(
		overlay.gesture_grid.visible
		and wait_button != null
		and wait_button.text.contains("✋")
		and wait_button.text.contains("先等一下"),
		"手势模式没有使用真实按钮文字渲染图标与说明"
	)
	await _click_control(wait_button, "GestureWaitButton")
	_expect(
		payloads.size() == 4
		and payloads[3].get("mode", &"") == &"GESTURE"
		and payloads[3].get("value", &"") == &"wait",
		"手势图标没有唯一提交稳定选项 ID"
	)


func _check_evidence_combination() -> void:
	_expect(
		overlay.present_question(
			_question(&"EXP-C14-EVIDENCE-STACK")
		),
		"证据组合配置被 Controller 拒绝"
	)
	await _settle()
	_expect(
		overlay.evidence_grid.visible
		and overlay.evidence_buttons.size() == 5
		and overlay.evidence_submit_button.disabled
		and overlay.evidence_state_label.text.contains(
			"允许 3–5 项"
		),
		"证据组合没有渲染五类证据与数量门控"
	)
	var voice_button := overlay.find_child(
		"EvidenceVoiceButton",
		true,
		false
	) as Button
	var text_button := overlay.find_child(
		"EvidenceTextButton",
		true,
		false
	) as Button
	var gesture_button := overlay.find_child(
		"EvidenceGestureButton",
		true,
		false
	) as Button
	_expect(
		voice_button != null
		and voice_button.text.contains("[声音]")
		and text_button != null
		and text_button.text.contains("[文字]")
		and gesture_button != null
		and gesture_button.text.contains("[手势]"),
		"证据按钮没有用真实文字显示证据类型"
	)
	await _click_control(voice_button, "EvidenceVoiceButton")
	await _click_control(text_button, "EvidenceTextButton")
	await _click_control(gesture_button, "EvidenceGestureButton")
	_expect(
		not overlay.evidence_submit_button.disabled
		and overlay.evidence_state_label.text.contains("已选 3 项"),
		"达到最小证据数后没有开放提交"
	)
	await _click_control(gesture_button, "EvidenceGestureButton")
	_expect(
		overlay.evidence_submit_button.disabled
		and overlay.evidence_state_label.text.contains("已选 2 项"),
		"取消证据后没有重新关闭提交"
	)
	await _click_control(gesture_button, "EvidenceGestureButton")
	await _click_control(
		overlay.evidence_submit_button,
		"SubmitEvidenceAnswerButton"
	)
	var evidence_value: Variant = (
		payloads[4].get("value", [])
		if payloads.size() >= 5
		else []
	)
	_expect(
		payloads.size() == 5
		and payloads[4].get("mode", &"") == &"EVIDENCE"
		and evidence_value is Array
		and (evidence_value as Array).size() == 3
		and &"voice" in (evidence_value as Array)
		and &"text" in (evidence_value as Array)
		and &"gesture" in (evidence_value as Array),
		"证据组合没有唯一提交三个稳定证据 ID"
	)
	overlay.controller.submit()
	_expect(payloads.size() == 5, "证据组合重复提交未被锁定")


func _check_structured_payload_guardrails() -> void:
	for payload: Dictionary in payloads:
		_expect(
			not payload.has("correct")
			and not payload.has("score")
			and not payload.has("damage")
			and not payload.has("rank")
			and not payload.has("relationship_delta"),
			"多模态表达载荷混入评分、伤害、排名或关系变化"
		)


func _question(expression_id: StringName) -> Dictionary:
	var expression := _expression(expression_id)
	return (
		expression.to_question_dictionary()
		if expression != null
		else {}
	)


func _expression(
	expression_id: StringName
) -> MultimodalExpressionData:
	for expression: MultimodalExpressionData in expressions:
		if expression.expression_id == expression_id:
			return expression
	return null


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


func _errors_contain(
	errors: Array[String],
	fragment: String
) -> bool:
	for error: String in errors:
		if error.contains(fragment):
			return true
	return false


func _click_control(control: Control, label: String) -> void:
	if control == null:
		failures.append("找不到可点击控件：%s" % label)
		return
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != control and (
		hovered == null or not control.is_ancestor_of(hovered)
	):
		failures.append(
			"鼠标未命中 %s；实际悬停：%s"
			% [
				label,
				hovered.name if hovered != null else "<none>",
			]
		)
		return
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.pressed = true
	pressed.position = center
	pressed.global_position = center
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.pressed = false
	released.position = center
	released.global_position = center
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _settle() -> void:
	for _frame: int in range(4):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N11_MULTIMODAL_EXPRESSION_OK: "
			+ "5 modes, 5 structured submissions"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
