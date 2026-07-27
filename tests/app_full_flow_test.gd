extends Control

const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")
const TEST_SAVE_PATH := "user://app_full_flow_test.json"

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
	await _click_named(app.current_screen, "EnterChapterButton")
	if not await _wait_route(&"narrative", "章节进入剧情"):
		return _finish()

	for index in range(4):
		if app.current_screen.controller.current_view_model.is_typing:
			await _click_named(app.current_screen, "AdvanceButton")
		await _click_named(app.current_screen, "AdvanceButton")
		steps.append("剧情推进 %d/4" % (index + 1))
	_check(app.current_screen.choice_container.visible, "剧情结束时没有显示选择")
	await _click_named(app.current_screen, "ChoiceListenButton")
	if not await _wait_route(&"battle", "剧情选择进入战斗", 5000):
		return _finish()

	# Pause overlay receives input and returns to the same battle.
	await _click_named(app.current_screen, "PauseButton")
	await _wait_for(func() -> bool: return app.current_screen.pause_overlay.visible, "打开战斗暂停")
	await _click_named(app.current_screen.pause_overlay, "ResumeButton")
	await _wait_for(func() -> bool: return not app.current_screen.pause_overlay.visible, "继续战斗")

	# Real pointer click on custom ActionItemView, then the incorrect-answer branch.
	await _click_named(app.current_screen, "ActionItem_echo_step")
	_check(app.current_screen.queued_items[0] == &"echo_step", "行动项点击后未进入槽位 A")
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
	if not await _wait_route(&"result", "战斗进入结算", 5000):
		return _finish()

	await _click_named(app.current_screen, "ContinueStoryButton")
	if not await _wait_route(&"narrative", "结算继续剧情", 5000):
		return _finish()
	_check(app.current_screen.after_battle, "结算后的剧情未收到 after_battle ViewModel")
	if app.current_screen.controller.current_view_model.is_typing:
		await _click_named(app.current_screen, "AdvanceButton")
	await _click_named(app.current_screen, "AdvanceButton")
	await _wait_route(&"home", "战后剧情返回首页", 5000)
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
		print("APP_FULL_FLOW_OK: %d verified steps" % steps.size())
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
	for suffix: String in ["", ".bak", ".tmp", ".corrupt"]:
		var path := TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
