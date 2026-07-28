extends Control

const CHAPTER_SCENE := preload(
	"res://features/story/chapter_select_screen.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"TopNavigationBar": Rect2(0.0, 0.0, 1920.0, 96.0),
	"ChapterList": Rect2(48.0, 126.0, 520.0, 858.0),
	"ChapterPreview": Rect2(606.0, 126.0, 1266.0, 548.0),
	"ChapterInfoPanel": Rect2(606.0, 696.0, 1266.0, 288.0),
	"EnterChapterButton": Rect2(1450.0, 858.0, 356.0, 78.0),
}

var failures: Array[String] = []
var routes: Array[Dictionary] = []
var overlays: Array[Dictionary] = []
var screen: Control


func _ready() -> void:
	screen = CHAPTER_SCENE.instantiate()
	screen.navigate_requested.connect(_on_navigation_requested)
	screen.overlay_requested.connect(_on_overlay_requested)
	add_child(screen)
	await _settle()

	_check_layout()
	await _check_framework_selection()
	await _check_unlocked_enter_and_lock()
	await _check_scrollable_list()
	_finish()


func _check_layout() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := screen.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少章节节点：%s" % node_name)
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
	_expect(screen.view is ChapterSelectView, "章节页面缺少 View")
	_expect(
		screen.controller is ChapterSelectController,
		"章节页面缺少 Controller"
	)
	_expect(
		screen.controller.current_view_model
		is ChapterSelectViewModel,
		"章节页面缺少 ViewModel"
	)


func _check_scrollable_list() -> void:
	var view: ChapterSelectView = screen.view
	_expect(
		view.chapter_buttons.size() == 13,
		"V7 章节目录没有完整渲染 13 条入口"
	)
	var bar := view.chapter_list.get_v_scroll_bar()
	_expect(
		bar.max_value > bar.page,
		"章节内容没有超过列表视口，无法滚动"
	)
	view.chapter_list.scroll_vertical = int(bar.max_value)
	await get_tree().process_frame
	_expect(
		view.chapter_list.scroll_vertical > 0,
		"章节列表没有响应滚动位置"
	)
	view.chapter_list.scroll_vertical = 0
	await get_tree().process_frame


func _check_framework_selection() -> void:
	var view: ChapterSelectView = screen.view
	var framework_button := view.chapter_buttons[2]
	_expect(
		not framework_button.disabled
		and framework_button.text.contains("◇")
		and framework_button.text.contains("框架预览"),
		"框架章节没有保留可选状态或非颜色标识"
	)
	await _click_control(framework_button, "ChapterButton2")
	_expect(
		screen.controller.current_view_model.selected_index == 2,
		"点击 C02 框架没有刷新选中状态"
	)
	_expect(
		view.chapter_title_label.text.contains("没有嘴的巨人")
		and view.preview_region_label.text.contains("起音村河谷")
		and view.preview_glyphs_label.text.contains("い・う・え・お"),
		"C02 选中没有同源刷新真实预览和信息"
	)
	_expect(
		not view.lock_reason_label.visible,
		"框架预览错误显示解锁原因"
	)
	_expect(
		not view.enter_button.disabled
		and view.enter_button.text.contains("预览章节框架"),
		"框架章节没有开放预览按钮"
	)
	var controller := ChapterSelectController.new({}, 2)
	var framework_routes: Array[Dictionary] = []
	controller.navigation_requested.connect(
		func(
			route: StringName,
			payload: Dictionary
		) -> void:
			framework_routes.append(
				{
					"route": route,
					"payload": payload.duplicate(true),
				}
			)
	)
	controller.request_enter_selected()
	controller.request_enter_selected()
	_expect(
		framework_routes.size() == 1
		and framework_routes[0].get("route", &"")
		== &"seion_chapter"
		and (
			framework_routes[0].get("payload", {})
			as Dictionary
		).get("chapter_id", &"") == &"C02",
		"Controller 没有唯一发出 C02 框架导航"
	)
	_expect(overlays.is_empty(), "框架预览错误弹出锁定提示")


func _check_unlocked_enter_and_lock() -> void:
	var view: ChapterSelectView = screen.view
	await _click_control(view.chapter_buttons[0], "ChapterButton0")
	_expect(
		screen.controller.current_view_model.selected_index == 0
		and not view.enter_button.disabled,
		"返回已开放章节后进入按钮没有恢复"
	)
	_expect(
		not view.lock_reason_label.visible,
		"已开放章节仍显示锁定原因"
	)
	view.chapter_buttons[0].grab_focus()
	await _press_direction(&"ui_right")
	_expect(
		get_viewport().gui_get_focus_owner() == view.enter_button,
		"章节卡向右没有进入主操作"
	)

	await _click_control(view.enter_button, "EnterChapterButton")
	_expect(routes.size() == 1, "进入章节没有唯一发出导航")
	if not routes.is_empty():
		_expect(
			StringName(routes[0].get("route", &""))
			== &"narrative",
			"进入章节目标不是 Narrative"
		)
		var payload: Dictionary = routes[0].get("payload", {})
		_expect(
			StringName(payload.get("chapter_id", &""))
			== &"P00"
			and int(payload.get("chapter_index", -1)) == 0
			and int(payload.get("narrative_index", -1)) == 0,
			"进入章节 Payload 不完整"
		)
	_expect(
		screen.controller.is_locked()
		and view.input_lock.visible,
		"进入章节后没有立即锁定输入"
	)
	screen.controller.request_enter_selected()
	_expect(routes.size() == 1, "输入锁没有阻止重复进入章节")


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
	payload: Dictionary
) -> void:
	overlays.append({
		"kind": kind,
		"payload": payload.duplicate(true),
	})


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C08_CHAPTER_SELECT_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
