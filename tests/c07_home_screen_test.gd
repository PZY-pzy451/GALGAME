extends Control

const HOME_SCENE := preload(
	"res://features/home/home_screen.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"PlayerSummaryPanel": Rect2(32.0, 24.0, 520.0, 96.0),
	"HomeTopActions": Rect2(1452.0, 24.0, 420.0, 72.0),
	"MainStoryCard": Rect2(106.0, 178.0, 680.0, 590.0),
	"TodayReviewCard": Rect2(838.0, 178.0, 440.0, 276.0),
	"VocabularyCard": Rect2(1324.0, 178.0, 440.0, 276.0),
	"CharacterCompanionPanel": Rect2(838.0, 498.0, 926.0, 330.0),
	"QuickStatusBar": Rect2(838.0, 850.0, 926.0, 76.0),
	"BottomNavigation": Rect2(0.0, 968.0, 1920.0, 112.0),
	"SaveStatusPanel": Rect2(1510.0, 114.0, 320.0, 42.0),
}

var failures: Array[String] = []
var routes: Array[Dictionary] = []
var overlays: Array[StringName] = []
var retry_count: int = 0
var screen: Control

var _original_data: Dictionary
var _original_status: StringName
var _original_error: String


func _ready() -> void:
	_store_save_runtime()
	_prepare_mock_save()
	screen = HOME_SCENE.instantiate()
	screen.navigate_requested.connect(_on_navigation_requested)
	screen.overlay_requested.connect(_on_overlay_requested)
	screen.retry_requested.connect(func() -> void: retry_count += 1)
	add_child(screen)
	await _settle()

	_check_required_layout()
	_check_mock_rendering()
	await _check_save_status_and_retry()
	await _check_overlay_actions()
	await _check_primary_navigation_lock()
	_finish()


func _check_required_layout() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := screen.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少首页节点：%s" % node_name)
		if control == null:
			continue
		var expected: Rect2 = EXPECTED_RECTS[node_name]
		var actual := control.get_global_rect()
		var error := maxf(
			actual.position.distance_to(expected.position),
			actual.size.distance_to(expected.size)
		)
		_expect(
			error <= 8.0,
			"%s 坐标误差 %.2fpx，期望 %s，实际 %s"
			% [node_name, error, expected, actual]
		)


func _check_mock_rendering() -> void:
	var view: HomeView = screen.view
	_expect(view != null, "HomeScreen 没有创建 HomeView")
	_expect(screen.controller is HomeController, "首页缺少 Controller")
	_expect(
		screen.controller.current_view_model is HomeViewModel,
		"首页缺少 HomeViewModel"
	)
	if view == null:
		return
	_expect(
		view.player_name_label.text == "旅者",
		"玩家 Mock 没有完整渲染"
	)
	_expect(
		view.story_title_label.text == "回声正在苏醒"
		and view.story_progress.value == 34.0
		and view.story_next_label.text.contains("风铃广场"),
		"主线 Mock 没有完整渲染"
	)
	_expect(
		view.review_due_label.text == "6"
		and view.review_time_label.text.contains("4 分钟"),
		"复习 Mock 没有完整渲染"
	)
	_expect(
		view.vocabulary_count_label.text == "18"
		and view.vocabulary_recent_label.text.contains("あ")
		and view.vocabulary_recent_label.text.contains("いえ"),
		"单词书 Mock 没有完整渲染"
	)
	_expect(
		view.companion_line_label.text.contains("名字不完整")
		and view.companion_goal_label.text.contains("环境线索"),
		"陪伴区域没有渲染 characters.json 的阿芽数据"
	)
	_expect(
		view.status_labels.size() == 3
		and view.status_labels[0].text.contains("自动存档")
		and view.status_labels[1].text.contains("语音就绪")
		and view.status_labels[2].text.contains("离线可用"),
		"系统状态没有完整渲染"
	)
	_expect(
		view.continue_story_button.size.y >= 72.0
		and view.continue_story_button.text.contains("继续主线"),
		"主 CTA 不够清晰"
	)
	_expect(
		get_viewport().gui_get_focus_owner()
		== view.continue_story_button,
		"首页默认焦点没有落在主 CTA"
	)
	_expect(
		view.save_status_label.visible
		and view.save_status_label.text.contains("已保存"),
		"首页没有显示当前保存状态"
	)


func _check_save_status_and_retry() -> void:
	SaveService.last_error_message = "测试写入故障"
	SaveService.current_status = SaveService.STATUS_ERROR
	SaveService.save_status_changed.emit(
		SaveService.STATUS_ERROR
	)
	await get_tree().process_frame
	var view: HomeView = screen.view
	_expect(
		view.save_status_label.text.begins_with("!")
		and view.save_status_label.text.contains("保存失败"),
		"保存错误没有图标和文字双重提示"
	)
	_expect(
		view.save_retry_button.visible
		and not view.save_retry_button.disabled,
		"保存错误没有开放可聚焦重试入口"
	)
	await _click_control(
		view.save_retry_button,
		"SaveRetryButton"
	)
	_expect(retry_count == 1, "保存重试 Signal 次数错误")

	SaveService.last_error_message = ""
	SaveService.current_status = SaveService.STATUS_SUCCESS
	SaveService.save_status_changed.emit(
		SaveService.STATUS_SUCCESS
	)
	await get_tree().process_frame
	_expect(
		not view.save_retry_button.visible
		and view.save_status_label.text == "✓ 已保存",
		"保存成功后错误重试入口没有关闭"
	)


func _check_overlay_actions() -> void:
	var view: HomeView = screen.view
	await _click_control(view.profile_button, "ProfileButton")
	_expect(
		not overlays.is_empty() and overlays.back() == &"profile",
		"玩家摘要没有请求档案覆盖层"
	)
	await _click_control(view.companion_button, "CompanionButton")
	_expect(
		overlays.back() == &"character_archive",
		"陪伴区域没有请求数据驱动角色档案"
	)
	await _click_control(view.status_button, "StatusDetailButton")
	_expect(
		overlays.back() == &"status",
		"系统状态条没有请求状态详情"
	)
	var codex_button := view.tab_buttons.get(&"codex") as V6Button
	await _click_control(codex_button, "CodexTabButton")
	_expect(
		overlays.back() == &"item_archive",
		"底部导航没有请求众声录关键物品档案"
	)
	var map_button := view.tab_buttons.get(&"map") as V6Button
	await _click_control(map_button, "LocationMapTabButton")
	_expect(
		overlays.back() == &"location_map",
		"底部导航没有请求地点与章节地图"
	)


func _check_primary_navigation_lock() -> void:
	var view: HomeView = screen.view
	view.continue_story_button.grab_focus()
	await _press_direction(&"ui_right")
	_expect(
		get_viewport().gui_get_focus_owner() == view.review_button,
		"主 CTA 向右没有进入复习入口"
	)
	await _press_direction(&"ui_right")
	_expect(
		get_viewport().gui_get_focus_owner()
		== view.vocabulary_button,
		"复习入口向右没有进入单词书"
	)

	await _click_control(
		view.continue_story_button,
		"ContinueStoryButton"
	)
	_expect(routes.size() == 1, "主 CTA 没有唯一发出导航请求")
	if not routes.is_empty():
		_expect(
			StringName(routes[0].get("route", &"")) == &"chapter",
			"主 CTA 目标不是章节选择"
		)
		var payload: Dictionary = routes[0].get("payload", {})
		_expect(
			StringName(payload.get("source", &"")) == &"home",
			"主 CTA 缺少来源 Payload"
		)
	_expect(
		screen.controller.is_locked()
		and view.input_lock.visible,
		"导航请求后没有立即启用首页局部输入锁"
	)
	screen.controller.request_continue_story()
	_expect(routes.size() == 1, "局部锁没有拒绝重复主 CTA")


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


func _press_direction(action: StringName) -> void:
	var pressed := InputEventAction.new()
	pressed.action = action
	pressed.pressed = true
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventAction.new()
	released.action = action
	released.pressed = false
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	routes.append({
		"route": route,
		"payload": payload.duplicate(true),
	})


func _on_overlay_requested(
	kind: StringName,
	_payload: Dictionary
) -> void:
	overlays.append(kind)


func _store_save_runtime() -> void:
	_original_data = SaveService.data.duplicate(true)
	_original_status = SaveService.current_status
	_original_error = SaveService.last_error_message


func _prepare_mock_save() -> void:
	SaveService.data = {
		"chapter": "第一章 · 风铃镇",
		"progress": 34,
		"learned": 18,
		"updated_at": "刚刚",
		"safe_node": "home",
	}
	SaveService.current_status = SaveService.STATUS_SUCCESS
	SaveService.last_error_message = ""


func _restore_save_runtime() -> void:
	SaveService.data = _original_data.duplicate(true)
	SaveService.current_status = _original_status
	SaveService.last_error_message = _original_error


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	_restore_save_runtime()
	if failures.is_empty():
		print("C07_HOME_SCREEN_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
