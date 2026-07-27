extends Control

const OVERLAY_SCENE := preload("res://app/shared/common_overlay_layer.tscn")

var failures: Array[String] = []
var _background_press_count: int = 0
var _transition_finish_count: int = 0
var _dismissed_toasts: Array[int] = []
var _lock_states: Array[bool] = []
var _background_button: V6Button
var _overlay: CommonOverlayLayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background_button()
	_overlay = OVERLAY_SCENE.instantiate()
	add_child(_overlay)
	_overlay.transition_finished.connect(_on_transition_finished)
	_overlay.toast_dismissed.connect(_on_toast_dismissed)
	_overlay.global_lock_changed.connect(_on_global_lock_changed)
	await get_tree().process_frame
	await get_tree().process_frame

	await _check_transparent_host_and_modal_stack()
	await _check_toast_queue()
	await _check_transition_blocking()
	await _check_reference_counted_global_lock()

	if failures.is_empty():
		print("C02_COMMON_OVERLAY_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)


func _build_background_button() -> void:
	_background_button = V6Button.new()
	_background_button.name = "BackgroundAction"
	_background_button.text = "底层操作"
	_background_button.size = Vector2(240.0, 80.0)
	_background_button.position = get_viewport_rect().size * 0.5 - _background_button.size * 0.5
	_background_button.pressed.connect(_on_background_pressed)
	add_child(_background_button)


func _check_transparent_host_and_modal_stack() -> void:
	var overlay_root := _overlay.find_child("OverlayRoot", true, false) as Control
	_expect(
		overlay_root != null and overlay_root.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"无覆盖内容时 OverlayRoot 必须允许底层输入"
	)

	await _click_background()
	_expect(_background_press_count == 1, "透明覆盖层错误阻止了底层按钮")
	_background_button.grab_focus()

	_overlay.show_modal(&"settings")
	await _settle()
	_expect(_overlay.modal_depth() == 1, "首个模态没有进入模态栈")
	_expect(_overlay.active_modal_kind() == &"settings", "模态栈顶部类型错误")
	_expect(_overlay.modal_root.visible, "模态栈非空时遮罩必须可见")
	var focus_owner := get_viewport().gui_get_focus_owner()
	_expect(
		focus_owner != null and _overlay.modal_panel.is_ancestor_of(focus_owner),
		"打开模态后焦点必须进入模态容器"
	)

	await _click_background()
	_expect(_background_press_count == 1, "模态没有阻止底层鼠标输入")
	_expect(_overlay.modal_depth() == 1, "点击模态内容不应关闭模态")

	_overlay.show_modal(
		&"help",
		{"title": "嵌套帮助", "body": "关闭后必须回到设置模态。"}
	)
	await _settle()
	_expect(_overlay.modal_depth() == 2, "嵌套模态没有压入栈")
	_expect(_overlay.active_modal_kind() == &"help", "嵌套模态没有成为栈顶")

	_overlay.close_modal()
	await _settle()
	_expect(_overlay.modal_depth() == 1, "关闭栈顶后没有保留上一层模态")
	_expect(_overlay.active_modal_kind() == &"settings", "关闭栈顶后没有恢复上一层内容")
	focus_owner = get_viewport().gui_get_focus_owner()
	_expect(
		focus_owner != null and _overlay.modal_panel.is_ancestor_of(focus_owner),
		"恢复上一层模态后焦点没有留在模态内"
	)

	_overlay.close_modal()
	await _settle()
	_expect(not _overlay.is_modal_open(), "关闭最后一层后模态仍然可见")
	_expect(
		get_viewport().gui_get_focus_owner() == _background_button,
		"关闭最后一层模态后没有恢复原焦点"
	)


func _check_toast_queue() -> void:
	var first_id := _overlay.show_toast("第一条信息", &"info", 10.0)
	_overlay.show_toast("第二条成功", &"success", 10.0)
	_overlay.show_toast("第三条警告", &"warning", 10.0)
	var newest_id := _overlay.show_toast("第四条错误", &"error", 10.0)
	await _settle()

	_expect(_overlay.toast_count() == 3, "Toast 队列必须限制为最多三条")
	_expect(_overlay.toast_root.get_child_count() == 3, "Toast 可见节点不得超过三条")
	_expect(first_id in _dismissed_toasts, "第四条 Toast 到来时必须淘汰最早一条")

	var entries := _overlay.toast_entries()
	var tones: Array[StringName] = []
	for entry: Dictionary in entries:
		tones.append(StringName(entry.get("tone", &"")))
	_expect(&"success" in tones and &"warning" in tones and &"error" in tones, "Toast 语义状态缺失")

	for node: Node in _overlay.toast_root.get_children():
		var toast_button := node as Button
		_expect(toast_button != null, "Toast 必须支持点击和焦点关闭")
		if toast_button != null:
			_expect(
				toast_button.custom_minimum_size.x >= DesignTokens.TOUCH_MINIMUM.x
				and toast_button.custom_minimum_size.y >= DesignTokens.TOUCH_MINIMUM.y,
				"Toast 触控区必须至少为 64×64"
			)
			_expect(
				toast_button.text.begins_with("✓")
				or toast_button.text.begins_with("△")
				or toast_button.text.begins_with("!"),
				"Toast 状态不得只依赖颜色"
			)

	_expect(_overlay.dismiss_toast(newest_id), "Toast 必须支持主动关闭")
	await get_tree().process_frame
	_expect(_overlay.toast_count() == 2, "主动关闭没有更新 Toast 队列")
	_expect(newest_id in _dismissed_toasts, "主动关闭没有发出 toast_dismissed")


func _check_transition_blocking() -> void:
	var presses_before := _background_press_count
	var completion_target := _transition_finish_count + 1
	_overlay.fade_to(1.0)
	await get_tree().process_frame
	_expect(_overlay.is_transition_active(), "场景淡入期间过渡层必须处于活动状态")
	_expect(_overlay.transition_rect.visible, "场景淡入期间过渡层必须可见")
	_expect(
		_overlay.transition_rect.mouse_filter == Control.MOUSE_FILTER_STOP,
		"场景过渡层必须阻止底层输入"
	)
	await _click_background()
	_expect(_background_press_count == presses_before, "场景过渡期间底层按钮仍收到输入")
	await _wait_for(
		func() -> bool: return _transition_finish_count >= completion_target,
		"场景淡入完成"
	)
	_expect(_overlay.transition_rect.color.a >= 0.99, "场景淡入结束时遮罩不完整")

	await _overlay.fade_to(0.0)
	_expect(not _overlay.is_transition_active(), "场景淡出结束后过渡状态未释放")
	_expect(not _overlay.transition_rect.visible, "场景淡出结束后过渡层未隐藏")


func _check_reference_counted_global_lock() -> void:
	var first_token := _overlay.acquire_global_lock(&"save")
	var second_token := _overlay.acquire_global_lock(&"load")
	await get_tree().process_frame
	_expect(_overlay.global_lock_count() == 2, "全局输入锁必须支持重叠操作")
	_expect(_overlay.global_input_lock.visible, "存在锁令牌时全局输入锁必须可见")
	_expect(_lock_states == [true], "重叠加锁不应重复发出锁定状态")

	_expect(_overlay.release_global_lock(first_token), "第一个锁令牌释放失败")
	_expect(_overlay.is_global_locked(), "仍有锁令牌时不应解除全局输入锁")

	_background_button.grab_focus()
	var presses_before := _background_press_count
	await _click_background()
	await _press_accept()
	_expect(
		_background_press_count == presses_before,
		"全局输入锁没有同时阻止指针和确认输入"
	)

	_expect(_overlay.release_global_lock(second_token), "第二个锁令牌释放失败")
	await get_tree().process_frame
	_expect(not _overlay.is_global_locked(), "全部锁令牌释放后仍处于锁定状态")
	_expect(not _overlay.global_input_lock.visible, "全部锁令牌释放后锁层仍可见")
	_expect(_lock_states == [true, false], "全局锁状态 Signal 次数错误")


func _click_background() -> void:
	await _click_point(_background_button.get_global_rect().get_center())


func _click_point(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.pressed = true
	pressed.position = point
	pressed.global_position = point
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.pressed = false
	released.position = point
	released.global_position = point
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _press_accept() -> void:
	var pressed := InputEventAction.new()
	pressed.action = &"ui_accept"
	pressed.pressed = true
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventAction.new()
	released.action = &"ui_accept"
	released.pressed = false
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _wait_for(predicate: Callable, label: String, timeout_ms: int = 2000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	failures.append("等待超时：%s" % label)
	return false


func _on_background_pressed() -> void:
	_background_press_count += 1


func _on_transition_finished() -> void:
	_transition_finish_count += 1


func _on_toast_dismissed(toast_id: int) -> void:
	_dismissed_toasts.append(toast_id)


func _on_global_lock_changed(locked: bool) -> void:
	_lock_states.append(locked)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
