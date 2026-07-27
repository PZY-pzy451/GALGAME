extends Control

const QUESTION_SCENE := preload(
	"res://features/battle/ui/question_overlay.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"QuestionMask": Rect2(0.0, 0.0, 1920.0, 1080.0),
	"QuestionMainPanel": Rect2(536.0, 144.0, 848.0, 458.0),
	"PlayNormalButton": Rect2(1218.0, 166.0, 72.0, 72.0),
	"PlaySlowButton": Rect2(1302.0, 166.0, 54.0, 72.0),
	"TargetDisplay": Rect2(642.0, 238.0, 636.0, 110.0),
	"AnswerInputRegion": Rect2(592.0, 378.0, 736.0, 170.0),
	"AssistStateLabel": Rect2(584.0, 554.0, 520.0, 32.0),
	"QuestionInputLock": Rect2(536.0, 144.0, 848.0, 458.0),
}

var failures: Array[String] = []
var legacy_answers: Array[StringName] = []
var payload_answers: Array[Dictionary] = []
var overlay: QuestionOverlay


func _ready() -> void:
	AudioService.stop_voice()
	overlay = QUESTION_SCENE.instantiate() as QuestionOverlay
	overlay.answer_submitted.connect(
		func(option_id: StringName) -> void:
			legacy_answers.append(option_id)
	)
	overlay.answer_payload_submitted.connect(
		func(answer: Dictionary) -> void:
			payload_answers.append(answer.duplicate(true))
	)
	overlay.play_audio_requested.connect(_play_audio)
	add_child(overlay)
	await _settle()

	_check_layout()
	await _check_audio_and_assist()
	await _check_selection_submit_once()
	await _check_text_input()
	await _check_sort_input()
	AudioService.stop_voice()
	_finish()


func _check_layout() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := overlay.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少题目节点：%s" % node_name)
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
		overlay.controller is QuestionController
		and overlay.controller.current_view_state is QuestionViewState,
		"题目覆盖层缺少 Controller 或 ViewState"
	)


func _check_audio_and_assist() -> void:
	await _click_control(
		overlay.normal_button,
		"PlayNormalButton"
	)
	_expect(
		AudioService._active_key == &"question_a"
		and overlay.slow_button.disabled,
		"标准音没有进入单实例语音或禁用第二入口"
	)
	_expect(
		not overlay.controller.request_audio(true)
		and AudioService._active_key == &"question_a",
		"播放中慢速音请求没有被互斥状态拒绝"
	)
	AudioService.stop_voice()
	await get_tree().process_frame
	await _click_control(
		overlay.slow_button,
		"PlaySlowButton"
	)
	_expect(
		overlay.controller.current_view_state.assist_used
		and overlay.assist_label.text.contains("已使用慢速")
		and AudioService._active_key == &"question_a",
		"慢速音没有记录并显示非负面辅助状态"
	)
	AudioService.stop_voice()
	await get_tree().process_frame


func _check_selection_submit_once() -> void:
	var answer_i := overlay.find_child(
		"AnswerIButton",
		true,
		false
	) as Control
	await _click_control(answer_i, "AnswerIButton")
	_expect(
		legacy_answers.size() == 1
		and legacy_answers[0] == &"i"
		and payload_answers.size() == 1
		and StringName(payload_answers[0].get("mode", &""))
		== &"SELECT",
		"选择题没有同时提供兼容答案和结构化答案"
	)
	_expect(
		overlay.submitted
		and overlay.input_lock.visible,
		"选择提交后没有立即锁定题目面板"
	)
	overlay._submit(&"a")
	overlay.controller.submit()
	_expect(
		legacy_answers.size() == 1
		and payload_answers.size() == 1,
		"题目提交锁没有阻止重复答案"
	)


func _check_text_input() -> void:
	overlay.present_question({
		"mode": &"INPUT",
		"prompt": "输入你听见的假名",
		"target_text": "♪　あさ　♪",
		"audio_key": &"question_asa",
	})
	await get_tree().process_frame
	_expect(
		overlay.text_input.visible
		and not overlay.selection_grid.visible
		and overlay.text_submit_button.disabled,
		"输入题模板或初始提交状态不正确"
	)
	overlay.text_input.text = "あさ"
	overlay.text_input.text_changed.emit("あさ")
	await get_tree().process_frame
	_expect(
		not overlay.text_submit_button.disabled,
		"有效文本没有开放提交"
	)
	await _click_control(
		overlay.text_submit_button,
		"SubmitTextAnswerButton"
	)
	_expect(
		payload_answers.size() == 2
		and StringName(payload_answers[1].get("mode", &""))
		== &"INPUT"
		and str(payload_answers[1].get("value", "")) == "あさ"
		and overlay.input_lock.visible,
		"输入题没有唯一提交结构化文本"
	)


func _check_sort_input() -> void:
	overlay.present_question({
		"mode": &"SORT",
		"prompt": "按正确顺序排列声音",
		"target_text": "早晨",
		"sort_tokens": ["さ", "あ"],
	})
	await get_tree().process_frame
	_expect(
		overlay.sort_row.visible
		and overlay.sort_buttons.size() == 2
		and overlay.sort_buttons[0].text == "さ",
		"排序题模板没有渲染 Token"
	)
	await _click_control(
		overlay.sort_buttons[0],
		"SortToken0"
	)
	await get_tree().process_frame
	_expect(
		overlay.controller.current_view_state.sort_tokens
		== ["あ", "さ"],
		"排序 Token 操作没有刷新顺序"
	)
	await _click_control(
		overlay.sort_submit_button,
		"SubmitSortAnswerButton"
	)
	_expect(
		payload_answers.size() == 3
		and StringName(payload_answers[2].get("mode", &""))
		== &"SORT"
		and payload_answers[2].get("value", []) == ["あ", "さ"],
		"排序题没有唯一提交结构化顺序"
	)
	overlay.controller.submit()
	_expect(payload_answers.size() == 3, "排序题重复提交未被锁定")


func _play_audio(audio_key: StringName, slow: bool) -> void:
	AudioService.play_voice(audio_key, slow)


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
		print("C13_QUESTION_OVERLAY_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
