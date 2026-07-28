extends Control

const NARRATIVE_SCENE := preload(
	"res://features/narrative/narrative_screen.tscn"
)
const BATTLE_SCENE := preload(
	"res://features/battle/scenes/battle_screen.tscn"
)
const RESULT_SCENE := preload(
	"res://features/battle/ui/battle_result_screen.tscn"
)

var failures: Array[String] = []
var routes: Array[Dictionary] = []
var narrative: Control
var battle: Control
var result_screen: Control
var prebattle_payload: Dictionary = {}
var result_payload: Dictionary = {}
var postbattle_payload: Dictionary = {}


func _ready() -> void:
	_check_data_documents()
	await _check_prebattle_story()
	await _check_three_phase_battle()
	await _check_c01_result()
	await _check_postbattle_story()
	_finish()


func _check_data_documents() -> void:
	var story_payload := ChapterOneStoryLoader.new().load_story()
	var story_nodes := _story_nodes(
		story_payload.get("nodes", [])
	)
	_expect(
		bool(story_payload.get("ok", false)),
		"C01 剧情数据加载失败：%s"
		% [story_payload.get("errors", [])]
	)
	_expect(story_nodes.size() == 11, "C01 剧情节点数量不是 11")
	var story_ids: Dictionary = {}
	for node: StoryNodeData in story_nodes:
		story_ids[node.node_id] = true
	for required_id: StringName in [
		&"C01_FOREST_LANDING",
		&"C01_BATTLE_READY",
		&"C01_AFTER_BATTLE",
		&"C01_NAME_FRAME",
		&"C01_CAMPFIRE",
		&"C01_COMPLETE",
	]:
		_expect(
			story_ids.has(required_id),
			"C01 缺少剧情节点 %s" % required_id
		)
	var battle_payload := ChapterOneBattleLoader.new().load_config()
	_expect(
		bool(battle_payload.get("ok", false)),
		"C01 战斗数据加载失败：%s"
		% [battle_payload.get("errors", [])]
	)
	var config: Dictionary = battle_payload.get("data", {})
	var questions := _typed_dictionaries(
		config.get("questions", [])
	)
	_expect(
		questions.size() == 3
		and StringName(questions[0].get("phase_id", &""))
		== &"listen"
		and StringName(questions[1].get("phase_id", &""))
		== &"shape"
		and StringName(questions[2].get("phase_id", &""))
		== &"recall",
		"C01 战斗不是听音、字形、无提示回应三阶段"
	)
	_expect(
		questions[2].get("audio_key", "unexpected") == ""
		and StringName(questions[2].get("mode", &""))
		== &"INPUT",
		"C01 最终提取仍提供了标准音提示"
	)


func _check_prebattle_story() -> void:
	narrative = NARRATIVE_SCENE.instantiate()
	narrative.set_meta(
		"route_payload",
		{
			"chapter_id": &"C01",
			"story_node_id": &"C01_FOREST_LANDING",
			"developer_mode": false,
		}
	)
	narrative.navigate_requested.connect(_on_navigation_requested)
	add_child(narrative)
	await _settle()
	_expect(
		narrative.controller is ChapterOneController,
		"C01 没有使用第一章数据控制器"
	)
	_expect(
		narrative.controller.current_node_id
		== &"C01_FOREST_LANDING"
		and "心跳" in narrative.dialogue_text.text,
		"C01 没有从只保留心跳的静默森林开始"
	)
	await _advance_story(&"C01_AME_GESTURE")
	await _show_story_choices()
	await _click_named(narrative, "ObserveBeforeHelpButton")
	_expect(
		narrative.controller.current_node_id
		== &"C01_BATTLE_READY"
		and narrative.controller.story_flags.get(
			"ame_rescue_style",
			""
		) == "observe",
		"阿芽口型/手势观察方式没有记录"
	)
	await _show_story_choices()
	await _click_named(narrative, "StartC01BattleButton")
	_expect(routes.size() == 1, "C01 战前没有唯一请求战斗导航")
	if not routes.is_empty():
		prebattle_payload = _dictionary_value(
			routes[0].get("payload", {})
		)
		_expect(
			StringName(routes[0].get("route", &""))
			== &"battle"
			and StringName(
				prebattle_payload.get("chapter_id", &"")
			) == &"C01"
			and StringName(
				prebattle_payload.get("encounter_id", &"")
			) == &"ENC-01",
			"C01 战前导航没有携带 ENC-01"
		)
	await _release_screen(narrative)
	routes.clear()


func _check_three_phase_battle() -> void:
	battle = BATTLE_SCENE.instantiate()
	battle.set_meta("route_payload", prebattle_payload)
	battle.navigate_requested.connect(_on_navigation_requested)
	add_child(battle)
	await _settle()
	_expect(
		battle.is_c01_battle
		and battle.enemy_name_label.text == "噤声气泡与黑雾"
		and battle.player_name_label.text.begins_with("白音澪"),
		"C01 战斗没有应用章节数据"
	)
	_expect(
		battle.card_views.size() == 4
		and battle.card_views.has(&"listen")
		and battle.card_views.has(&"trace_shape")
		and battle.card_views.has(&"respond")
		and battle.card_views.has(&"gesture"),
		"C01 没有使用四个 ActionItemViewModel 通用行动项"
	)

	await _select_action_and_open_question(&"listen")
	_expect(
		battle.current_question.get("phase_id", "") == "listen"
		and battle.question_overlay.normal_button.visible,
		"C01 第一阶段不是听音识别"
	)
	await _click_named(
		battle.question_overlay,
		"AnswerIButton"
	)
	await _wait_for(
		func() -> bool:
			return (
				battle.phase == "FEEDBACK"
				and battle.feedback_overlay.visible
			),
		"C01 错误听音进入反馈"
	)
	_expect(
		not battle.current_answer_correct
		and battle.feedback_overlay.result_title.text
		== "无害的错位魔法"
		and battle.feedback_overlay.correct_answer_label.text
		.ends_with("あ"),
		"C01 错误答案没有形成无害错位魔法与纠音"
	)
	_expect(
		not battle.question_overlay.controller.select_and_submit(
			&"a"
		),
		"C01 同一道题允许重复提交"
	)
	await _complete_feedback_and_turn(66, false)

	await _select_action_and_open_question(&"trace_shape")
	_expect(
		battle.current_question.get("phase_id", "") == "shape"
		and not battle.question_overlay.normal_button.visible
		and not battle.question_overlay.slow_button.visible,
		"C01 第二阶段不是无语音的字形选择"
	)
	await _click_named(
		battle.question_overlay,
		"AnswerAButton"
	)
	await _wait_for(
		func() -> bool:
			return (
				battle.phase == "FEEDBACK"
				and battle.feedback_overlay.visible
			),
		"C01 正确字形进入反馈"
	)
	_expect(
		battle.current_answer_correct,
		"C01 字形「あ」没有判定正确"
	)
	await _complete_feedback_and_turn(33, false)

	await _select_action_and_open_question(&"respond")
	_expect(
		battle.current_question.get("phase_id", "") == "recall"
		and battle.question_overlay.controller.current_view_state.mode
		== &"INPUT"
		and not battle.question_overlay.normal_button.visible,
		"C01 第三阶段不是无提示输入"
	)
	battle.question_overlay.controller.set_input_text("あ")
	await _click_named(
		battle.question_overlay,
		"SubmitTextAnswerButton"
	)
	await _wait_for(
		func() -> bool:
			return (
				battle.phase == "FEEDBACK"
				and battle.feedback_overlay.visible
			),
		"C01 无提示「あ」进入反馈"
	)
	_expect(
		battle.current_answer_correct,
		"C01 无提示输入「あ」没有判定正确"
	)
	await _complete_feedback_and_turn(0, true)
	_expect(routes.size() == 1, "C01 敌人归零后没有唯一进入结算")
	if not routes.is_empty():
		result_payload = _dictionary_value(
			routes[0].get("payload", {})
		)
		_expect(
			StringName(routes[0].get("route", &""))
			== &"result"
			and StringName(
				result_payload.get("story_node_id", &"")
			) == &"C01_AFTER_BATTLE",
			"C01 结算没有携带战后剧情节点"
		)
	await _release_screen(battle)
	routes.clear()


func _check_c01_result() -> void:
	result_screen = RESULT_SCENE.instantiate()
	result_screen.set_meta("route_payload", result_payload)
	result_screen.navigate_requested.connect(
		_on_navigation_requested
	)
	add_child(result_screen)
	await _settle()
	_expect(
		result_screen.result_view_model.title
		== "第一声回应了你"
		and result_screen.result_view_model.learning_summary.size()
		== 4
		and result_screen.result_view_model.focus_words[0].get(
			"kana",
			""
		) == "あ",
		"C01 结算没有显示三阶段与「あ」学习摘要"
	)
	await _click_named(result_screen, "ContinueStoryButton")
	_expect(routes.size() == 1, "C01 结算没有唯一继续剧情")
	if not routes.is_empty():
		postbattle_payload = _dictionary_value(
			routes[0].get("payload", {})
		)
		_expect(
			StringName(routes[0].get("route", &""))
			== &"narrative"
			and bool(
				postbattle_payload.get("save_result", false)
			)
			and StringName(
				postbattle_payload.get("chapter_id", &"")
			) == &"C01"
			and StringName(
				postbattle_payload.get("story_node_id", &"")
			) == &"C01_AFTER_BATTLE",
			"C01 结算没有返回第一章战后节点"
		)
	await _release_screen(result_screen)
	routes.clear()


func _check_postbattle_story() -> void:
	narrative = NARRATIVE_SCENE.instantiate()
	narrative.set_meta("route_payload", postbattle_payload)
	narrative.navigate_requested.connect(_on_navigation_requested)
	add_child(narrative)
	await _settle()
	_expect(
		narrative.controller is ChapterOneController
		and narrative.controller.current_node_id
		== &"C01_AFTER_BATTLE",
		"C01 结算后没有恢复到母亲回头节点"
	)
	await _advance_story(&"C01_MIO_FIRST_VOICE")
	await _advance_story(&"C01_WHITE_BOOK_BONSAI")
	await _advance_story(&"C01_NAME_FRAME")
	await _show_story_choices()
	_expect(
		narrative.view.story_artifact_panel.visible
		and "姓名：＿＿" in (
			narrative.view.story_artifact_label.text
		),
		"C01 姓名框没有使用真实 Godot 文本节点显示"
	)
	var choice_ids: Array[StringName] = []
	for choice: Dictionary in (
		narrative.controller.current_view_model.choices
	):
		choice_ids.append(
			StringName(choice.get("id", &""))
		)
	_expect(
		choice_ids == [
			&"leave_name_blank",
			&"draw_sprout",
			&"write_temporary_name",
		],
		"C01 姓名框提供了替他人填写姓名的动作"
	)
	await _click_named(narrative, "DrawSproutButton")
	await _show_story_choices()
	await _click_named(narrative, "MioFillsNameButton")
	_expect(
		narrative.controller.current_node_id
		== &"C01_NAME_ETHIC"
		and "不扣分" in (
			narrative.controller.current_view_model.interaction_status
		),
		"C01 姓名伦理错误回答没有无惩罚重试"
	)
	await _click_named(narrative, "AmeConfirmsNameButton")
	_expect(
		bool(
			narrative.controller.story_flags.get(
				"name_ethic_understood",
				false
			)
		),
		"C01 没有记录名字应由阿芽确认"
	)
	await _show_story_choices()
	_expect(
		narrative.view.story_artifact_panel.visible
		and "火堆" in narrative.view.story_artifact_label.text,
		"C01 火堆没有使用真实 Godot 文本节点显示"
	)
	await _click_named(narrative, "DeclineRoundCandyButton")
	_expect(
		narrative.controller.story_flags.get(
			"round_candy_response",
			""
		) == "declined"
		and not narrative.controller.story_flags.has(
			"permanent_relationship_loss"
		),
		"C01 拒绝圆糖错误扣除了永久关系"
	)
	await _advance_story(&"C01_COMPLETE")
	await _show_story_choices()
	await _click_named(narrative, "CompleteC01Button")
	_expect(
		routes.size() == 1
		and StringName(routes[0].get("route", &""))
		== &"home",
		"C01 火堆结束没有唯一返回首页"
	)
	if not routes.is_empty():
		var route_payload: Dictionary = routes[0].get("payload", {})
		var chapter_update: Dictionary = route_payload.get(
			"chapter_state_update",
			{}
		)
		var relationship_events: Array = chapter_update.get(
			"relationship_events",
			[]
		)
		_expect(
			relationship_events.size() == 1
			and StringName(
				relationship_events[0].get(
					"event_type",
					&""
				)
			) == &"refusal"
			and int(
				relationship_events[0].get(
					"permanent_delta",
					-1
				)
			) == 0,
			"C01 拒绝圆糖没有生成零扣减关系事件"
		)


func _select_action_and_open_question(
	item_id: StringName
) -> void:
	await _click_named(
		battle,
		"ActionItem_%s" % item_id
	)
	await _click_named(battle, "ConfirmActionsButton")
	await _wait_for(
		func() -> bool:
			return (
				battle.phase == "QUESTION"
				and battle.question_overlay.visible
			),
		"C01 打开 %s 题目" % item_id
	)


func _complete_feedback_and_turn(
	expected_hp: int,
	expect_result: bool
) -> void:
	await _click_named(
		battle.feedback_overlay,
		"ContinueFeedbackButton"
	)
	await _wait_for(
		func() -> bool:
			return (
				battle.phase == "TURN_END"
				and battle.enemy_hp == expected_hp
			),
		"C01 反馈结算到敌方生命 %d" % expected_hp
	)
	var routes_before := routes.size()
	await _click_named(battle, "EndTurnButton")
	if expect_result:
		await _wait_for(
			func() -> bool:
				return routes.size() == routes_before + 1,
			"C01 敌人归零进入结算"
		)
	else:
		await _wait_for(
			func() -> bool:
				return (
					battle.phase == "PLANNING"
					and battle.enemy_hp == expected_hp
				),
			"C01 敌人存活进入下一回合"
		)
		_expect(
			routes.size() == routes_before,
			"C01 敌人仍有生命时提前进入结算"
		)


func _advance_story(expected_node: StringName) -> void:
	if narrative.controller.current_view_model.is_typing:
		await _click_named(narrative, "AdvanceButton")
	await _click_named(narrative, "AdvanceButton")
	_expect(
		narrative.controller.current_node_id == expected_node,
		"C01 没有推进到 %s" % expected_node
	)


func _show_story_choices() -> void:
	if narrative.controller.current_view_model.is_typing:
		await _click_named(narrative, "AdvanceButton")
	await _wait_for(
		func() -> bool:
			return (
				narrative.controller.current_view_model.choices_visible
				and narrative.choice_container.visible
			),
		"C01 显示剧情选项"
	)


func _click_named(scope: Node, node_name: String) -> void:
	var control := scope.find_child(
		node_name,
		true,
		false
	) as Control
	if control == null:
		failures.append("找不到可点击控件：" + node_name)
		return
	await _click_control(control, node_name)


func _click_control(control: Control, label: String) -> void:
	if not control.is_visible_in_tree():
		failures.append("控件不可见：" + label)
		return
	if control is BaseButton and control.disabled:
		failures.append("控件被禁用：" + label)
		return
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var hovered := get_viewport().gui_get_hovered_control()
	if (
		hovered != control
		and (
			hovered == null
			or not control.is_ancestor_of(hovered)
		)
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


func _wait_for(
	predicate: Callable,
	label: String,
	timeout_ms: int = 3000
) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	failures.append("等待超时：" + label)
	return false


func _settle() -> void:
	for _frame: int in range(4):
		await get_tree().process_frame


func _release_screen(screen: Control) -> void:
	remove_child(screen)
	screen.queue_free()
	await _settle()


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	routes.append(
		{
			"route": route,
			"payload": payload.duplicate(true),
		}
	)


func _story_nodes(value: Variant) -> Array[StoryNodeData]:
	var result_nodes: Array[StoryNodeData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is StoryNodeData:
				result_nodes.append(entry as StoryNodeData)
	return result_nodes


func _typed_dictionaries(value: Variant) -> Array[Dictionary]:
	var values: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				values.append(
					(entry as Dictionary).duplicate(true)
				)
	return values


func _dictionary_value(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N03_CHAPTER_ONE_SLICE_OK: "
			+ "11 story nodes, 3 battle phases, name frame and campfire"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
