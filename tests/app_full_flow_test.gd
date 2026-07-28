extends Control

const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")
const TEST_SAVE_PATH := "user://app_full_flow_test.json"
const RETRY_SAVE_PATH := "user://app_full_flow_retry/save.json"

var failures: Array[String] = []
var steps: Array[String] = []
var app: Control


func _ready() -> void:
	_prepare_test_storage()
	app = APP_SCENE.instantiate()
	add_child(app)

	if not await _wait_for(func() -> bool: return app.current_route == &"main_menu" and not app.transition_running, "启动进入主菜单"):
		return _finish()

	# Persistent CommonOverlayLayer must not block real pointer events.
	await _click_named(app.current_screen, "SettingsButton")
	await _wait_for(func() -> bool: return app.overlay.is_modal_open(), "主菜单打开设置")
	await _click_named(app.overlay, "ModalCloseButton")
	await _wait_for(func() -> bool: return not app.overlay.is_modal_open(), "关闭设置")

	await _click_named(app.current_screen, "NewGameButton")
	if not await _wait_route(&"home", "开启新旅途进入首页"):
		return _finish()
	_check(SaveService.has_save(), "开启新旅途后没有生成存档")

	# Data-driven codex: open from home and inspect a real item entry.
	await _click_named(app.current_screen, "CodexTabButton")
	if not await _wait_for(
		func() -> bool:
			return (
				app.overlay.active_modal_kind() == &"item_archive"
				and app.overlay.item_archive_view != null
				and app.overlay.item_archive_view
				.item_buttons.size() == 36
			),
		"首页打开众声录关键物品档案"
	):
		return _finish()
	_check(
		app.overlay.item_archive_view.name_label.text
		== "白书→众声录"
		and app.overlay.item_archive_view
		.trade_rule_label.text
		== "不可出售 · 不可分解 · 不可抽取",
		"众声录默认档案或不可交易规则没有渲染"
	)
	await _click_named(app.overlay, "ItemButton_ITM_PHONE")
	_check(
		app.overlay.item_archive_view.name_label.text
		== "手机发声软件"
		and app.overlay.item_archive_view.scenes_label.text
		.contains("P00"),
		"众声录真实物品选择没有刷新来源场景"
	)
	await _click_named(app.overlay, "ModalCloseButton")
	if not await _wait_for(
		func() -> bool:
			return not app.overlay.is_modal_open(),
		"关闭众声录"
	):
		return _finish()

	# Data-driven multi-entry map and concrete location placeholder scene.
	await _click_named(app.current_screen, "LocationMapTabButton")
	if not await _wait_for(
		func() -> bool:
			return (
				app.overlay.active_modal_kind() == &"location_map"
				and app.overlay.location_map_view != null
				and app.overlay.location_map_view
				.location_buttons.size() == 16
			),
		"首页打开地点与章节地图"
	):
		return _finish()
	await _click_named(
		app.overlay,
		"LocationButton_LOC_LIBRARY"
	)
	_check(
		app.overlay.location_map_view.name_label.text
		== "旧图书馆"
		and app.overlay.location_map_view
		.chapter_buttons.size() == 3,
		"地点地图没有刷新旧图书馆多入口"
	)
	await _click_named(
		app.overlay,
		"ChapterEntry_LOC_LIBRARY_E00"
	)
	if not await _wait_route(
		&"location",
		"地图进入旧图书馆尾声占位场景"
	):
		return _finish()
	_check(
		app.current_screen is LocationPlaceholderScreen
		and app.current_screen.controller
			.current_view_model.location.get("id", &"")
			== &"LOC-LIBRARY"
		and app.current_screen.controller
			.current_view_model.selected_chapter_id
			== &"E00"
		and app.current_screen.view.location_name_label.text
			== "旧图书馆",
		"地点占位场景没有保留地图选择"
	)
	await _click_named(
		app.current_screen,
		"LocationBackButton"
	)
	if not await _wait_route(
		&"home",
		"地点占位场景返回首页"
	):
		return _finish()

	# Side path: vocabulary detail, voice, and router back stack.
	await _click_named(app.current_screen, "OpenVocabularyButton")
	if not await _wait_route(&"vocabulary", "首页进入单词书"):
		return _finish()
	await _click_named(app.current_screen, "PlayNormalButton")
	_check(not AudioService._timer.is_stopped(), "单词书正常发音未启动")
	AudioService.stop_voice()
	await _click_named(app.current_screen, "BackButton")
	if not await _wait_route(&"home", "单词书返回首页"):
		return _finish()

	# Main story path.
	await _click_named(app.current_screen, "ContinueStoryButton")
	if not await _wait_route(&"chapter", "首页进入章节选择"):
		return _finish()
	await _click_named(app.current_screen, "ChapterButton2")
	_check(
		app.current_screen.controller.current_view_model
			.selected_chapter.get("id", &"")
		== &"C02"
		and app.current_screen.view.chapter_title_label.text
			.contains("没有嘴的巨人"),
		"章节目录没有选中 V7 C02 框架"
	)
	await _click_named(app.current_screen, "EnterChapterButton")
	if not await _wait_route(
		&"seion_chapter",
		"章节目录进入 C02 清音篇框架"
	):
		return _finish()
	_check(
		app.current_screen is ChapterFrameworkScreen
		and app.current_screen.chapter_id == &"C02"
		and app.current_screen.view.title_label.text
			== "第二章 没有嘴的巨人"
		and app.current_screen.view.learning_label.text
			.contains("C02_LEARN")
		and app.current_screen.view.learning_label.text
			.contains("い・う・え・お")
		and app.current_screen.view.learning_label.text
			.contains("选择 / 排序 / 输入")
		and app.current_screen.view.learning_label.text
			.contains("C01_LEARN")
		and app.current_screen.view.encounter_label.text
			.contains("ENC-02")
		and app.current_screen.view.encounter_label.text
			.contains("恢复声音")
		and app.current_screen.view.encounter_label.text
			.contains("过量声浪")
		and app.current_screen.view.encounter_label.text
			.contains("不显示击杀结果")
		and app.current_screen.view.mock_state_label.text
			.contains("遭遇 CONFIGURED · 学习 CONFIGURED"),
		"C02 框架没有渲染真实章节、学习与遭遇配置"
	)
	await _click_named(
		app.current_screen,
		"FrameworkNextButton"
	)
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"seion_chapter"
				and not app.transition_running
				and app.current_screen is ChapterFrameworkScreen
				and app.current_screen.chapter_id == &"C03"
			),
		"C02 框架导航到 C03",
		3000
	):
		return _finish()
	_check(
		app.current_screen.view.title_label.text
		== "第三章 同一张脸的城"
		and app.current_screen.view.learning_label.text
			.contains("か・き・く")
		and app.current_screen.view.learning_label.text
			.contains("C02_LEARN")
		and app.current_screen.view.encounter_label.text
			.contains("ENC-03")
		and app.current_screen.view.encounter_label.text
			.contains("多人复核"),
		"C03 框架没有保持相邻章节、学习及遭遇数据"
	)
	await _click_named(
		app.current_screen,
		"FrameworkCatalogButton"
	)
	if not await _wait_route(
		&"chapter",
		"C03 框架返回章节目录"
	):
		return _finish()
	_check(
		app.current_screen.controller.current_view_model
			.selected_chapter.get("id", &"")
		== &"C03",
		"返回章节目录没有恢复 C03 索引"
	)
	await _click_named(app.current_screen, "ChapterButton0")
	await _click_named(app.current_screen, "EnterChapterButton")
	if not await _wait_route(&"narrative", "章节进入剧情"):
		return _finish()

	if not await _complete_p00_prologue():
		return _finish()
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"c01_story"
				and not app.transition_running
				and app.current_screen.controller
				is ChapterOneController
				and app.current_screen.controller.current_node_id
				== &"C01_FOREST_LANDING"
			),
		"序章保存后进入 C01 静默森林",
		5000
	):
		return _finish()
	var prologue_save := SaveService.summary()
	_check(
		str(prologue_save.get("chapter", "")) == "第一章 · 第一声"
		and str(prologue_save.get("safe_node", "")) == "c01_story",
		"序章完成后没有写入 C01 安全节点"
	)
	var prologue_story_state := SaveService.story_progress()
	var prologue_learning_state := SaveService.learning_progress()
	var prologue_units: Dictionary = prologue_learning_state.get(
		"units",
		{}
	)
	_check(
		prologue_story_state.get("chapter_id", "") == "P00"
		and prologue_story_state.get("node_id", "")
		== "P00_ENTER_WORD_WORLD"
		and SaveService.choice_flags().get(
			"prologue_completed",
			false
		)
		and prologue_units.has("P00_LEARN"),
		"序章没有分别保存剧情节点、选择旗标和学习进度"
	)
	if not await _complete_c01_prebattle():
		return _finish()
	if not await _wait_route(
		&"battle",
		"C01 手势剧情进入噤声雾团战斗",
		5000
	):
		return _finish()

	# Pause overlay receives input and returns to the same battle.
	await _click_named(app.current_screen, "PauseButton")
	await _wait_for(func() -> bool: return app.current_screen.pause_overlay.visible, "打开战斗暂停")
	await _click_named(app.current_screen.pause_overlay, "ResumeButton")
	await _wait_for(func() -> bool: return not app.current_screen.pause_overlay.visible, "继续战斗")

	# Real pointer click on custom ActionItemView, then the incorrect-answer branch.
	await _click_named(app.current_screen, "ActionItem_listen")
	_check(app.current_screen.queued_items[0] == &"listen", "凝神聆听未进入槽位 A")
	_check(not app.current_screen.confirm_button.disabled, "行动队列有效但确认按钮未启用")
	await _click_named(app.current_screen, "ConfirmActionsButton")
	await _wait_for(func() -> bool: return app.current_screen.phase == "QUESTION" and app.current_screen.question_overlay.visible, "进入题目阶段")
	await _click_named(app.current_screen.question_overlay, "AnswerIButton")
	await _wait_for(func() -> bool: return app.current_screen.phase == "FEEDBACK" and app.current_screen.feedback_overlay.visible, "错误答案进入反馈", 3000)
	_check(app.current_screen.feedback_overlay.replay_button.visible, "错误反馈没有开放再听一次")
	await _click_named(app.current_screen.feedback_overlay, "ReplayFeedbackButton")
	_check(not AudioService._timer.is_stopped(), "错误反馈重播未启动")
	AudioService.stop_voice()
	await _click_named(app.current_screen.feedback_overlay, "ContinueFeedbackButton")
	await _wait_for(func() -> bool: return app.current_screen.phase == "TURN_END" and not app.current_screen.end_turn_button.disabled, "反馈结束开放回合结束")
	await _click_named(app.current_screen, "EndTurnButton")
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"battle"
				and app.current_screen.phase == "PLANNING"
				and app.current_screen.turn == 2
			),
		"敌人未被击败时进入第二回合"
	):
		return _finish()
	_check(
		app.current_screen.enemy_hp == 66
		and app.current_screen.queued_items.all(
			func(value: StringName) -> bool: return value == &""
		)
		and app.current_screen.energy_label.text.begins_with("3 / 3"),
		"第二回合没有保留敌人生命并重置行动资源"
	)

	var later_rounds: Array[Dictionary] = [
		{
			"expected_hp": 33,
			"item_id": &"trace_shape",
			"input_mode": false,
		},
		{
			"expected_hp": 0,
			"item_id": &"respond",
			"input_mode": true,
		},
	]
	for round_data: Dictionary in later_rounds:
		var expected_hp := int(
			round_data.get("expected_hp", 0)
		)
		var item_id := StringName(
			round_data.get("item_id", &"")
		)
		await _click_named(
			app.current_screen,
			"ActionItem_%s" % item_id
		)
		await _click_named(app.current_screen, "ConfirmActionsButton")
		await _wait_for(
			func() -> bool:
				return (
					app.current_screen.phase == "QUESTION"
					and app.current_screen.question_overlay.visible
				),
			"后续回合进入题目阶段"
		)
		if bool(round_data.get("input_mode", false)):
			_check(
				not app.current_screen.question_overlay.normal_button.visible,
				"无提示提取阶段仍显示标准音按钮"
			)
			app.current_screen.question_overlay.controller.set_input_text(
				"あ"
			)
			await _click_named(
				app.current_screen.question_overlay,
				"SubmitTextAnswerButton"
			)
		else:
			await _click_named(
				app.current_screen.question_overlay,
				"AnswerAButton"
			)
		await _wait_for(
			func() -> bool:
				return (
					app.current_screen.phase == "FEEDBACK"
					and app.current_screen.feedback_overlay.visible
				),
			"后续回合进入反馈阶段",
			3000
		)
		await _click_named(
			app.current_screen.feedback_overlay,
			"ContinueFeedbackButton"
		)
		await _wait_for(
			func() -> bool:
				return (
					app.current_screen.phase == "TURN_END"
					and app.current_screen.enemy_hp == expected_hp
				),
			"后续回合伤害结算"
		)
		await _click_named(app.current_screen, "EndTurnButton")
		if expected_hp > 0:
			if not await _wait_for(
				func() -> bool:
					return (
						app.current_route == &"battle"
						and app.current_screen.phase == "PLANNING"
						and app.current_screen.turn == 3
					),
				"敌人剩余生命时继续第三回合"
			):
				return _finish()
	if not await _wait_route(&"result", "敌人生命归零后进入结算", 5000):
		return _finish()

	# Force one real disk-write failure. The result screen must stay put,
	# unlock safely, then continue only after CommonOverlay retry succeeds.
	SaveService.configure_storage_path(RETRY_SAVE_PATH)
	await _click_named(app.current_screen, "ContinueStoryButton")
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"result"
				and app.overlay.is_modal_open()
				and SaveService.current_status == SaveService.STATUS_ERROR
			),
		"结算保存失败后留在原页",
		5000
	):
		return _finish()
	_check(
		app.current_screen.controller.current_view_model.save_state
		== &"ERROR",
		"保存失败后结算页没有进入 ERROR 状态"
	)
	_check(
		SaveService.has_pending_retry(),
		"保存失败后没有保留可重试快照"
	)
	var retry_directory := ProjectSettings.globalize_path(
		RETRY_SAVE_PATH.get_base_dir()
	)
	var make_directory_error := DirAccess.make_dir_recursive_absolute(
		retry_directory
	)
	_check(
		make_directory_error == OK,
		"无法创建保存重试目录：%s" % make_directory_error
	)
	var observed_modal_actions: Array[StringName] = []
	app.overlay.modal_action.connect(
		func(action: StringName) -> void:
			observed_modal_actions.append(action)
	)
	var modal_error := app.overlay.find_child(
		"ModalErrorState",
		true,
		false
	) as V6StatePanel
	_check(modal_error != null, "错误模态缺少 ModalErrorState")
	var retry_button := (
		modal_error.retry_button()
		if modal_error != null
		else null
	)
	var observed_retry_presses := {"value": 0}
	if retry_button != null:
		retry_button.pressed.connect(
			func() -> void: observed_retry_presses.value += 1
		)
		await get_tree().create_timer(
			DesignTokens.MOTION_PANEL + 0.05
		).timeout
		await _click_control(retry_button, "RetryButton")
	await get_tree().process_frame
	_check(
		observed_modal_actions == [&"retry_save"],
		"真实点击未发出 retry_save：%s"
		% [observed_modal_actions]
	)
	_check(
		observed_retry_presses.value == 1,
		"RetryButton pressed 次数错误：%s"
		% observed_retry_presses.value
	)
	if not await _wait_route(&"narrative", "保存重试后继续剧情", 5000):
		failures.append(
			"重试诊断：route=%s save=%s pending_save=%s app_busy=%s modal=%s"
			% [
				app.current_route,
				SaveService.current_status,
				SaveService.has_pending_retry(),
				app.save_navigation_running,
				app.overlay.is_modal_open(),
			]
		)
		return _finish()
	_check(
		not SaveService.has_pending_retry()
		and SaveService.current_status == SaveService.STATUS_SUCCESS,
		"保存重试成功后仍残留失败状态"
	)
	var battle_story_state := SaveService.story_progress()
	var battle_learning_state := SaveService.learning_progress()
	var battle_units: Dictionary = battle_learning_state.get(
		"units",
		{}
	)
	var c01_learning: Dictionary = battle_units.get(
		"C01_LEARN",
		{}
	)
	_check(
		battle_story_state.get("node_id", "")
		== "C01_AFTER_BATTLE"
		and int(c01_learning.get("completed_steps", 0)) == 3
		and SaveService.safe_checkpoint().get(
			"story_node_id",
			""
		) == "C01_AFTER_BATTLE",
		"C01 战后没有分别保存剧情、学习与安全节点"
	)
	_check(app.current_screen.after_battle, "结算后的剧情未收到 after_battle ViewModel")
	if not await _complete_c01_postbattle():
		return _finish()
	await _wait_route(&"home", "战后剧情返回首页", 5000)
	var completed_units: Dictionary = SaveService.learning_progress().get(
		"units",
		{}
	)
	var completed_relationships := SaveService.relationship_state()
	_check(
		SaveService.story_progress().get("node_id", "")
		== "C01_COMPLETE"
		and SaveService.choice_flags().get("c01_completed", false)
		and completed_units.has("C01_LEARN")
		and SaveService.safe_checkpoint().get("route", "") == "home"
		and int(SaveService.summary().get("progress", 0)) == 100,
		"C01 完成保存覆盖了既有学习状态或没有切回首页安全点"
	)
	_check(
		RelationshipState.permanent_bond(
			completed_relationships,
			&"CHR-AME"
		) == 1
		and RelationshipState.event_count(
			completed_relationships,
			&"CHR-AME"
		) == 1,
		"C01 圆糖支持事件没有随完整流程唯一写入关系状态"
	)
	_finish()


func _click_named(scope: Node, node_name: String) -> void:
	var control := scope.find_child(node_name, true, false) as Control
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
	if hovered != control and (hovered == null or not control.is_ancestor_of(hovered)):
		failures.append("鼠标未命中 %s；实际悬停：%s；坐标：%s" % [label, hovered.name if hovered != null else "<none>", center])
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
	steps.append("点击 " + label)


func _complete_p00_prologue() -> bool:
	var narrative: Variant = app.current_screen
	_check(
		narrative.controller is PrologueController,
		"章节入口没有使用 P00 数据控制器"
	)
	if not narrative.controller is PrologueController:
		return false
	await _advance_p00_dialogue(&"P00_CLASSROOM_READING")
	await _show_p00_choices("课堂朗读方式")
	await _click_named(narrative, "UsePhoneVoiceButton")
	await _advance_p00_dialogue(&"P00_WAIT_SIGNAL")
	await _show_p00_choices("两下敲击")
	await _click_named(narrative, "TapDeskButton")
	await _click_named(narrative, "TapDeskButton")
	await _show_p00_choices("便签阅读许可")
	await _click_named(narrative, "KeepUnfinishedButton")
	await _advance_p00_dialogue(&"P00_LIBRARY_CLUES")
	await _show_p00_choices("旧图书馆现实线索")
	await _click_named(narrative, "PhoneMessageButton")
	await _click_named(narrative, "VoiceNotebookButton")
	await _click_named(narrative, "VoiceWaveformButton")
	await _click_named(narrative, "AdvanceButton")
	await _show_p00_choices("白书问答")
	await _click_named(narrative, "WaitForMioButton")
	await _advance_p00_dialogue(&"P00_ENTER_DECISION")
	await _show_p00_choices("进入言界决定")
	await _click_named(narrative, "EnterDecisionButton")
	await _show_p00_choices("进入言界最终确认")
	await _click_named(narrative, "EnterWordWorldButton")
	return true


func _complete_c01_prebattle() -> bool:
	var chapter: Variant = app.current_screen
	_check(
		chapter.controller is ChapterOneController,
		"C01 静默森林没有使用第一章控制器"
	)
	if not chapter.controller is ChapterOneController:
		return false
	await _advance_data_story(&"C01_AME_GESTURE")
	await _show_data_story_choices("阿芽口型与手势")
	await _click_named(chapter, "SignalBeforeHelpButton")
	await _show_data_story_choices("C01 战斗入口")
	await _click_named(chapter, "StartC01BattleButton")
	return true


func _complete_c01_postbattle() -> bool:
	var chapter: Variant = app.current_screen
	_check(
		chapter.controller is ChapterOneController
		and chapter.controller.current_node_id
		== &"C01_AFTER_BATTLE",
		"C01 结算后没有恢复到母亲回头节点"
	)
	if not chapter.controller is ChapterOneController:
		return false
	await _advance_data_story(&"C01_MIO_FIRST_VOICE")
	await _advance_data_story(&"C01_WHITE_BOOK_BONSAI")
	await _advance_data_story(&"C01_NAME_FRAME")
	await _show_data_story_choices("嫩芽姓名框")
	await _click_named(chapter, "LeaveNameBlankButton")
	await _show_data_story_choices("姓名确认伦理")
	await _click_named(chapter, "AmeConfirmsNameButton")
	await _show_data_story_choices("火堆与圆糖")
	await _click_named(chapter, "ShareRoundCandyButton")
	await _advance_data_story(&"C01_COMPLETE")
	await _show_data_story_choices("第一章完成")
	await _click_named(chapter, "CompleteC01Button")
	return true


func _advance_data_story(expected_node: StringName) -> void:
	var chapter: Variant = app.current_screen
	if chapter.controller.current_view_model.is_typing:
		await _click_named(chapter, "AdvanceButton")
	await _click_named(chapter, "AdvanceButton")
	_check(
		chapter.controller.current_node_id == expected_node,
		"数据剧情没有推进到 %s" % expected_node
	)


func _show_data_story_choices(label: String) -> void:
	var chapter: Variant = app.current_screen
	if chapter.controller.current_view_model.is_typing:
		await _click_named(chapter, "AdvanceButton")
	await _wait_for(
		func() -> bool:
			return (
				app.current_route in [&"narrative", &"c01_story"]
				and chapter.controller.current_view_model.choices_visible
				and chapter.choice_container.visible
			),
		"显示" + label
	)


func _advance_p00_dialogue(expected_node: StringName) -> void:
	var narrative: Variant = app.current_screen
	if narrative.controller.current_view_model.is_typing:
		await _click_named(narrative, "AdvanceButton")
	await _click_named(narrative, "AdvanceButton")
	_check(
		narrative.controller.current_node_id == expected_node,
		"P00 没有推进到 %s" % expected_node
	)


func _show_p00_choices(label: String) -> void:
	var narrative: Variant = app.current_screen
	if narrative.controller.current_view_model.is_typing:
		await _click_named(narrative, "AdvanceButton")
	await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"narrative"
				and narrative.controller.current_view_model.choices_visible
				and narrative.choice_container.visible
			),
		"P00 显示" + label
	)


func _wait_route(route: StringName, label: String, timeout_ms: int = 4000) -> bool:
	return await _wait_for(func() -> bool: return app.current_route == route and not app.transition_running, label, timeout_ms)


func _wait_for(predicate: Callable, label: String, timeout_ms: int = 2000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			steps.append("通过 " + label)
			return true
		await get_tree().process_frame
	failures.append("等待超时：" + label)
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	_restore_default_storage()
	if failures.is_empty():
		var success_label := (
			"C18_VERTICAL_SLICE_OK"
			if name == "C18VerticalSliceTest"
			else "APP_FULL_FLOW_OK"
		)
		print("%s: %d verified steps" % [success_label, steps.size()])
		for step in steps:
			print("  - " + step)
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)


func _prepare_test_storage() -> void:
	_cleanup_test_storage()
	SaveService.configure_storage_path(TEST_SAVE_PATH)
	SaveService.load_save()


func _restore_default_storage() -> void:
	_cleanup_test_storage()
	SaveService.reset_storage_path()
	SaveService.load_save()


func _cleanup_test_storage() -> void:
	for base_path: String in [TEST_SAVE_PATH, RETRY_SAVE_PATH]:
		for suffix: String in ["", ".bak", ".tmp", ".corrupt"]:
			var path := base_path + suffix
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(
					ProjectSettings.globalize_path(path)
				)
	var retry_directory := ProjectSettings.globalize_path(
		RETRY_SAVE_PATH.get_base_dir()
	)
	if DirAccess.dir_exists_absolute(retry_directory):
		DirAccess.remove_absolute(retry_directory)
