extends Control

const MAIN_MENU_SCENE := preload(
	"res://app/main_menu/main_menu.tscn"
)
const LAYOUT_TOLERANCE: float = 8.0

var failures: Array[String] = []
var menu: ScreenBase
var original_save_data: Dictionary
var controller_navigation_count: int = 0
var overlay_request_count: int = 0
var last_overlay_kind: StringName = &""
var last_overlay_payload: Dictionary = {}


func _ready() -> void:
	original_save_data = SaveService.data.duplicate(true)
	SaveService.data = {}

	menu = MAIN_MENU_SCENE.instantiate() as ScreenBase
	add_child(menu)
	menu.overlay_requested.connect(_on_overlay_requested)
	await get_tree().process_frame
	await get_tree().process_frame

	_check_without_save()
	_check_reference_layout()
	_check_accessibility()
	await _check_save_snapshot_sync()
	await _check_kana_preview()
	_check_controller_validation()
	_check_local_lock()
	_finish()


func _check_without_save() -> void:
	var view: MainMenuView = menu.view
	_expect(
		view.current_view_model == menu.controller.current_view_model,
		"View 没有渲染 Controller 发布的同一份 ViewModel"
	)
	_expect(
		not view.current_view_model.has_valid_save,
		"无存档初始状态错误"
	)
	_expect(
		view.continue_button.disabled,
		"无有效存档时继续按钮必须禁用"
	)
	_expect(
		not view.recent_echo_panel.visible,
		"无有效存档时不应显示最近回声"
	)
	_expect(
		view.version_label.text == AppVersionInfo.footer_text(),
		"主菜单版本没有使用统一版本来源"
	)


func _check_reference_layout() -> void:
	var expected_rects: Dictionary = {
		"BrandPanel": Rect2(118.0, 105.0, 780.0, 63.0),
		"TitleArea": Rect2(118.0, 185.0, 720.0, 180.0),
		"NewGameButton": Rect2(118.0, 441.0, 400.0, 72.0),
		"ContinueGameButton": Rect2(118.0, 528.0, 400.0, 72.0),
		"SettingsButton": Rect2(118.0, 615.0, 400.0, 72.0),
		"HelpButton": Rect2(118.0, 702.0, 400.0, 72.0),
		"WorldPreviewPanel": Rect2(1112.0, 285.0, 690.0, 540.0),
		"KanaPreviewRow": Rect2(1185.0, 304.0, 545.0, 112.0),
		"SystemActions": Rect2(1704.0, 36.0, 156.0, 75.0),
		"MainMenuVersionLabel": Rect2(48.0, 1018.0, 720.0, 28.0),
	}
	for node_name: String in expected_rects:
		var control := menu.find_child(node_name, true, false) as Control
		_expect(control != null, "主菜单缺少规范控件：%s" % node_name)
		if control == null:
			continue
		_expect_rect_close(
			control.get_global_rect(),
			expected_rects[node_name],
			node_name
		)


func _check_accessibility() -> void:
	var view: MainMenuView = menu.view
	var buttons := view.find_children("*", "Button", true, false)
	for node: Node in buttons:
		var button := node as Button
		_expect(
			button.focus_mode == Control.FOCUS_ALL,
			"%s 不支持键盘或手柄焦点" % button.name
		)
		_expect(
			button.size.x >= DesignTokens.TOUCH_MINIMUM.x
			and button.size.y >= DesignTokens.TOUCH_MINIMUM.y,
			"%s 的实际交互区小于 64×64" % button.name
		)

	_expect(
		view.system_tooltip.show_delay_seconds >= 0.3,
		"系统按钮 Tooltip 延迟不得短于 300ms"
	)
	_expect(
		view.announcement_button.has_meta(&"v6_tooltip_message"),
		"公告按钮缺少 Tooltip"
	)
	_expect(
		view.help_button.has_meta(&"v6_tooltip_message"),
		"帮助按钮缺少 Tooltip"
	)


func _check_save_snapshot_sync() -> void:
	SaveService.data = {
		"chapter": "第一章·风铃镇",
		"progress": 34,
		"learned": 18,
		"updated_at": "刚刚",
	}
	SaveService.save_state_changed.emit(true, SaveService.summary())
	await get_tree().process_frame
	await get_tree().process_frame

	var view: MainMenuView = menu.view
	_expect(
		view.current_view_model == menu.controller.current_view_model,
		"存档变化后 View 与 Controller 的 ViewModel 不同源"
	)
	_expect(
		not view.continue_button.disabled,
		"有效存档没有启用继续按钮"
	)
	_expect(
		view.recent_echo_panel.visible,
		"有效存档没有显示最近回声"
	)
	_expect(
		view.recent_echo_chapter.text == "第一章·风铃镇",
		"最近回声章节与存档摘要不同源"
	)
	_expect(
		view.recent_echo_detail.text
		== "进度 34%  ·  已学习 18 词  ·  刚刚",
		"最近回声详情与存档摘要不同源"
	)
	_expect_rect_close(
		view.recent_echo_panel.get_global_rect(),
		Rect2(1272.0, 800.0, 550.0, 210.0),
		"SaveSummaryCard"
	)
	await _click_control(view.recent_echo_button, "SaveSummaryButton")
	_expect(
		overlay_request_count == 1
		and last_overlay_kind == &"message"
		and str(last_overlay_payload.get("body", "")).contains(
			"第一章·风铃镇"
		),
		"最近回声卡没有通过 Controller 发出同源详情"
	)
	var focus_target := view.new_game_button.get_node_or_null(
		view.new_game_button.focus_neighbor_bottom
	)
	_expect(
		focus_target == view.continue_button,
		"有效存档时向下焦点没有进入继续按钮"
	)

	SaveService.data = {}
	SaveService.save_state_changed.emit(false, {})
	await get_tree().process_frame
	_expect(
		view.continue_button.disabled and not view.recent_echo_panel.visible,
		"清除存档后继续按钮与最近回声没有同步更新"
	)

	SaveService.data = {
		"chapter": "第一章·风铃镇",
		"progress": 0.34,
		"learned": 18,
		"updated_at": "刚刚",
	}
	SaveService.save_state_changed.emit(true, SaveService.summary())
	await get_tree().process_frame
	_expect(
		int(view.current_view_model.recent_echo.get("progress", 0)) == 34,
		"0-1 范围的 Mock 进度没有规范化为百分比"
	)


func _check_kana_preview() -> void:
	var view: MainMenuView = menu.view
	await _click_control(
		view.kana_buttons[2],
		"KanaPreviewButton_2"
	)
	_expect(
		menu.controller.current_view_model.selected_kana_index == 2,
		"假名预览点击没有经过 Controller 更新 ViewModel"
	)
	_expect(
		view.kana_buttons[2].button_pressed,
		"选中的假名预览缺少持久选中状态"
	)


func _check_controller_validation() -> void:
	controller_navigation_count = 0
	var unavailable := MainMenuController.new(false, {})
	unavailable.navigation_requested.connect(_on_controller_navigation)
	unavailable.request_continue()
	_expect(
		controller_navigation_count == 0 and not unavailable.is_locked(),
		"Controller 没有拒绝无存档的继续请求"
	)

	var available := MainMenuController.new(
		true,
		{
			"chapter": "第一章·风铃镇",
			"progress": 34,
			"learned": 18,
			"updated_at": "刚刚",
		}
	)
	available.navigation_requested.connect(_on_controller_navigation)
	available.request_continue()
	available.request_continue()
	_expect(
		controller_navigation_count == 1,
		"Controller 没有阻止重复继续请求"
	)
	_expect(available.is_locked(), "合法继续请求后没有进入局部锁")


func _check_local_lock() -> void:
	var view: MainMenuView = menu.view
	menu.controller.request_new_journey()
	_expect(menu.controller.is_locked(), "新旅途请求没有锁定 Controller")
	_expect(view.input_lock.visible, "新旅途请求没有显示局部输入锁")
	_expect(
		view.new_game_button.disabled
		and view.continue_button.disabled
		and view.settings_button.disabled,
		"局部锁期间仍有主操作处于可用状态"
	)


func _click_control(control: Control, label: String) -> void:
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
			% [label, hovered.name if hovered != null else "<none>"]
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


func _expect_rect_close(
	actual: Rect2,
	expected: Rect2,
	label: String
) -> void:
	var maximum_error := maxf(
		actual.position.distance_to(expected.position),
		actual.size.distance_to(expected.size)
	)
	_expect(
		maximum_error <= LAYOUT_TOLERANCE,
		"%s 坐标误差 %.2fpx 超过 %.0fpx；实际 %s，期望 %s"
		% [
			label,
			maximum_error,
			LAYOUT_TOLERANCE,
			actual,
			expected,
		]
	)


func _on_controller_navigation(
	_route: StringName,
	_payload: Dictionary
) -> void:
	controller_navigation_count += 1


func _on_overlay_requested(
	kind: StringName,
	payload: Dictionary
) -> void:
	overlay_request_count += 1
	last_overlay_kind = kind
	last_overlay_payload = payload.duplicate(true)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	SaveService.data = original_save_data
	if failures.is_empty():
		print("C04_MAIN_MENU_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
