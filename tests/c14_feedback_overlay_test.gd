extends Control

const FEEDBACK_SCENE := preload(
	"res://features/battle/ui/feedback_overlay.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"FeedbackWorldEffects": Rect2(0.0, 0.0, 1920.0, 1080.0),
	"CorrectResultBar": Rect2(596.0, 610.0, 728.0, 76.0),
	"CorrectionPanel": Rect2(540.0, 594.0, 840.0, 148.0),
	"ReplayFeedbackButton": Rect2(1160.0, 674.0, 180.0, 54.0),
	"ContinueFeedbackButton": Rect2(900.0, 674.0, 240.0, 54.0),
	"ResourceFloatLayer": Rect2(0.0, 0.0, 1920.0, 1080.0),
	"FeedbackInputLock": Rect2(0.0, 0.0, 1920.0, 1080.0),
}

var failures: Array[String] = []
var completion_count: int = 0
var replay_count: int = 0
var bottom_press_count: int = 0
var overlay: FeedbackOverlay


func _ready() -> void:
	var bottom := V6Button.new()
	bottom.name = "BottomBattleProbe"
	bottom.text = "底层操作"
	bottom.pressed.connect(
		func() -> void: bottom_press_count += 1
	)
	add_child(bottom)
	UIFactory.place(
		bottom,
		Vector2(80.0, 80.0),
		Vector2(220.0, 80.0)
	)
	overlay = FEEDBACK_SCENE.instantiate() as FeedbackOverlay
	overlay.feedback_completed.connect(
		func() -> void: completion_count += 1
	)
	overlay.replay_requested.connect(
		func() -> void: replay_count += 1
	)
	add_child(overlay)
	await _settle()

	_check_layout_and_lock()
	await _check_correct_feedback()
	await _check_error_feedback()
	_finish()


func _check_layout_and_lock() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := overlay.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少反馈节点：%s" % node_name)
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
	_expect(
		overlay.controller is FeedbackController
		and overlay.controller.current_view_state
		is FeedbackViewState,
		"反馈覆盖层缺少 Controller 或 ViewState"
	)
	var point := Vector2(190.0, 120.0)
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
	_expect(
		bottom_press_count == 0
		and get_viewport().gui_get_hovered_control()
		== overlay.input_lock,
		"反馈输入锁没有阻断底层战斗操作"
	)


func _check_correct_feedback() -> void:
	overlay.present(true, "あ")
	await get_tree().create_timer(0.24).timeout
	_expect(
		overlay.correct_panel.visible
		and not overlay.correction_panel.visible
		and not overlay.replay_button.visible
		and overlay.correct_detail_label.text.contains("正确：あ"),
		"正确反馈条没有呈现答案与鼓励"
	)
	_expect(
		not overlay.controller.current_view_state.animation_locked
		and overlay.resource_float_label.text.contains("敌方生命"),
		"正确反馈动画未结束或资源浮字缺失"
	)
	await _click_control(
		overlay.continue_button,
		"ContinueFeedbackButton"
	)
	_expect(completion_count == 1, "正确反馈没有唯一完成 Signal")
	overlay.controller.request_complete()
	_expect(completion_count == 1, "正确反馈重复完成未被锁定")


func _check_error_feedback() -> void:
	overlay.present(
		false,
		"い",
	)
	await get_tree().create_timer(0.24).timeout
	_expect(
		not overlay.correct_panel.visible
		and overlay.correction_panel.visible
		and overlay.replay_button.visible,
		"错误反馈没有切换到纠音面板"
	)
	_expect(
		overlay.selected_answer_label.text == "你的选择 · い"
		and overlay.correct_answer_label.text == "正确答案 · あ"
		and overlay.distinction_label.text.begins_with("区分提示 ·"),
		"错误反馈没有完整呈现选择、答案和区分提示"
	)
	await _click_control(
		overlay.replay_button,
		"ReplayFeedbackButton"
	)
	_expect(
		replay_count == 1
		and completion_count == 1,
		"再听一次错误改变了完成状态或没有发出重播"
	)
	await _click_control(
		overlay.continue_button,
		"ContinueFeedbackButton"
	)
	_expect(completion_count == 2, "错误反馈没有唯一完成 Signal")
	overlay.controller.request_complete()
	overlay.controller.request_replay()
	_expect(
		completion_count == 2 and replay_count == 1,
		"完成后的反馈仍接受重复操作"
	)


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
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C14_FEEDBACK_OVERLAY_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
