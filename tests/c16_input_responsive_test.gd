extends Control

const ACTION_ITEM_SCENE := preload(
	"res://features/battle/ui/action_item_view.tscn"
)
const TEST_WINDOW_SIZES: Array[Vector2] = [
	Vector2(1920.0, 1080.0),
	Vector2(2160.0, 1080.0),
	Vector2(2400.0, 1080.0),
	Vector2(1920.0, 1200.0),
	Vector2(1440.0, 1080.0),
	Vector2(1280.0, 720.0),
]

var failures: Array[String] = []


func _ready() -> void:
	_check_project_stretch_policy()
	_check_all_aspect_ratios()
	await _check_focus_filtering()
	await _check_mouse_touch_parity()
	_check_android_back()
	_finish()


func _check_project_stretch_policy() -> void:
	_expect(
		ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items",
		"项目没有使用 canvas_items 拉伸"
	)
	_expect(
		ProjectSettings.get_setting("display/window/stretch/aspect") == "expand",
		"项目没有使用 expand 多画幅策略"
	)


func _check_all_aspect_ratios() -> void:
	for window_size: Vector2 in TEST_WINDOW_SIZES:
		var logical_size := ResponsiveLayout.expanded_logical_size(window_size)
		var mapped_canvas := ResponsiveLayout.map_reference_rect(
			Rect2(Vector2.ZERO, ResponsiveLayout.REFERENCE_SIZE),
			window_size
		)
		var safe_rect := ResponsiveLayout.mapped_safe_rect(window_size)
		var window_rect := Rect2(Vector2.ZERO, window_size)
		_expect(
			logical_size.x + 0.01 >= ResponsiveLayout.REFERENCE_SIZE.x
			and logical_size.y + 0.01 >= ResponsiveLayout.REFERENCE_SIZE.y,
			"%s 的逻辑画布小于 1920×1080" % window_size
		)
		_expect(
			ResponsiveLayout.reference_canvas_is_visible(window_size)
			and window_rect.encloses(mapped_canvas),
			"%s 裁切了参考画布" % window_size
		)
		_expect(
			window_rect.encloses(safe_rect)
			and safe_rect.position.x > 0.0
			and safe_rect.position.y > 0.0
			and safe_rect.end.x < window_size.x + 0.01
			and safe_rect.end.y < window_size.y + 0.01,
			"%s 的 SafeArea 越过窗口边界" % window_size
		)


func _check_focus_filtering() -> void:
	var probe := Control.new()
	probe.name = "FocusProbe"
	add_child(probe)
	var hidden := Button.new()
	hidden.name = "HiddenButton"
	hidden.focus_mode = Control.FOCUS_ALL
	hidden.visible = false
	probe.add_child(hidden)
	var disabled := Button.new()
	disabled.name = "DisabledButton"
	disabled.focus_mode = Control.FOCUS_ALL
	disabled.disabled = true
	probe.add_child(disabled)
	var enabled := Button.new()
	enabled.name = "EnabledButton"
	enabled.focus_mode = Control.FOCUS_ALL
	probe.add_child(enabled)
	await get_tree().process_frame
	var focusable := InputFocusPolicy.link_focus_cycle(probe)
	_expect(
		focusable.size() == 1
		and focusable[0] == enabled
		and InputFocusPolicy.first_focusable(probe) == enabled,
		"焦点策略没有跳过隐藏或禁用控件"
	)
	probe.queue_free()
	await get_tree().process_frame


func _check_mouse_touch_parity() -> void:
	var item := ACTION_ITEM_SCENE.instantiate() as ActionItemView
	item.setup({
		"item_id": &"input_probe",
		"display_name": "输入探针",
		"cost": 1,
		"short_description": "验证鼠标与触摸同语义。",
	})
	add_child(item)
	var selected_count := {"value": 0}
	var detail_count := {"value": 0}
	item.hand_item_selected.connect(
		func(_item_id: StringName) -> void: selected_count.value += 1
	)
	item.detail_requested.connect(
		func(_item_id: StringName) -> void: detail_count.value += 1
	)
	await get_tree().process_frame

	var mouse_down := InputEventMouseButton.new()
	mouse_down.button_index = MOUSE_BUTTON_LEFT
	mouse_down.pressed = true
	item._on_gui_input(mouse_down)
	var mouse_up := InputEventMouseButton.new()
	mouse_up.button_index = MOUSE_BUTTON_LEFT
	mouse_up.pressed = false
	item._on_gui_input(mouse_up)

	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 7
	touch_down.pressed = true
	item._on_gui_input(touch_down)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 7
	touch_up.pressed = false
	item._on_gui_input(touch_up)
	_expect(selected_count.value == 2, "鼠标与触摸没有产生相同的点击语义")

	item._on_gui_input(touch_down)
	item._press_started_ms = Time.get_ticks_msec() - 500
	item._on_gui_input(touch_up)
	_expect(detail_count.value == 1, "触摸长按没有打开行动项详情")

	var slot := ActionSlot.new()
	add_child(slot)
	var slot_press_count := {"value": 0}
	slot.slot_pressed.connect(
		func(_slot_index: int) -> void: slot_press_count.value += 1
	)
	await get_tree().process_frame
	slot._on_gui_input(mouse_down)
	slot._on_gui_input(touch_down)
	_expect(slot_press_count.value == 2, "行动槽鼠标与触摸语义不一致")
	item.queue_free()
	slot.queue_free()
	await get_tree().process_frame


func _check_android_back() -> void:
	var android_back := InputEventKey.new()
	android_back.keycode = KEY_BACK
	android_back.pressed = true
	_expect(
		InputFocusPolicy.is_back_event(android_back),
		"Android 返回键没有映射到统一返回语义"
	)
	android_back.echo = true
	_expect(
		not InputFocusPolicy.is_back_event(android_back),
		"Android 返回键连发不应重复触发返回"
	)
	var cancel_action := InputEventAction.new()
	cancel_action.action = &"ui_cancel"
	cancel_action.pressed = true
	_expect(
		InputFocusPolicy.is_back_event(cancel_action),
		"ui_cancel 没有映射到统一返回语义"
	)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C16_INPUT_RESPONSIVE_OK: 6 aspect ratios")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
